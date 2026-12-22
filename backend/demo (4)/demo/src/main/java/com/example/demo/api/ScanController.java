package com.example.demo.api;

import com.example.demo.model.Crop;
import com.example.demo.model.ScanHistory;
import com.example.demo.repo.CropRepo;
import com.example.demo.repo.ScanRepo;
import com.example.demo.security.Sessions;
import java.io.IOException;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.Duration;
import java.util.*;
import org.springframework.core.io.ByteArrayResource;
import org.springframework.http.HttpEntity;
import org.springframework.http.HttpHeaders;
import org.springframework.http.client.SimpleClientHttpRequestFactory;
import org.springframework.util.LinkedMultiValueMap;
import org.springframework.util.MultiValueMap;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpStatus;
import org.springframework.http.MediaType;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.multipart.MultipartFile;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;
import tools.jackson.databind.node.ObjectNode;

@RestController
@RequestMapping("/api/scans")
public class ScanController {
    private static final long MAX_IMAGE_SIZE = 10_000_000;
    private final CropRepo crops;
    private final ScanRepo scans;
    private final ObjectMapper json = new ObjectMapper();
    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(5)).build();

    @Value("${farmmind.ai-url:http://localhost:8000}")
    private String aiUrl;
    @Value("${farmmind.upload-dir:uploads}")
    private String uploadDir;

    public ScanController(CropRepo crops, ScanRepo scans) {
        this.crops = crops;
        this.scans = scans;
    }

    @GetMapping("/health")
    public ResponseEntity<?> health(@RequestHeader(value = "Authorization", required = false) String auth) {
        if (Sessions.user(auth) == null) {
            return ResponseEntity.status(HttpStatus.UNAUTHORIZED)
                    .body(Map.of("status", "unauthorized", "message", "Bearer token required"));
        }
        try {
            HttpRequest request = HttpRequest.newBuilder(URI.create(aiUrl + "/health"))
                    .timeout(Duration.ofSeconds(8)).GET().build();
            HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
            return ResponseEntity.status(response.statusCode()).contentType(MediaType.APPLICATION_JSON).body(response.body());
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE).body(Map.of(
                    "status", "unavailable",
                    "message", "AI service is not reachable at " + aiUrl + ". Start the Python service and check AI_SERVICE_URL."));
        }
    }

    @PostMapping(consumes = MediaType.MULTIPART_FORM_DATA_VALUE)
    public ResponseEntity<?> scan(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @RequestParam("image") MultipartFile image,
            @RequestParam(value = "cropId", required = false) Long cropId,
            @RequestParam(value = "language", required = false, defaultValue = "en") String language) {
        Long ownerId = Sessions.user(auth);
        if (ownerId == null) return ResponseEntity.status(HttpStatus.UNAUTHORIZED).body(Map.of("error", "Bearer token required"));
        if (image.isEmpty() || image.getSize() > MAX_IMAGE_SIZE) {
            return ResponseEntity.badRequest().body(Map.of("error", "Provide a leaf image under 10 MB"));
        }

        Crop crop = cropId == null ? null : crops.findByIdAndFarmOwnerId(cropId, ownerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Crop not found"));
        try {
            byte[] data = image.getBytes();
            String contentType = Optional.ofNullable(image.getContentType()).orElse("image/jpeg");
            String filename = contentType.equalsIgnoreCase("image/png") ? "leaf.png"
                    : contentType.equalsIgnoreCase("image/webp") ? "leaf.webp" : "leaf.jpg";

            HttpHeaders partHeaders = new HttpHeaders();
            partHeaders.setContentType(MediaType.parseMediaType(contentType));
            ByteArrayResource photo = new ByteArrayResource(data) {
                @Override
                public String getFilename() { return filename; }
            };
            MultiValueMap<String, Object> parts = new LinkedMultiValueMap<>();
            parts.add("file", new HttpEntity<>(photo, partHeaders));
            parts.add("language", "ar".equalsIgnoreCase(language) ? "ar" : "en");
            if (crop != null) parts.add("crop_name", crop.cropType);
            SimpleClientHttpRequestFactory requestFactory = new SimpleClientHttpRequestFactory();
            requestFactory.setConnectTimeout(Duration.ofSeconds(5));
            requestFactory.setReadTimeout(Duration.ofSeconds(120));
            ResponseEntity<String> response = null;
            ResourceAccessException transportError = null;
            // Let Spring generate the multipart boundary and part headers. Retry once
            // on a fresh HTTP client if the AI process is restarting.
            for (int attempt = 0; attempt < 2; attempt++) {
                try {
                    RestClient scanClient = RestClient.builder()
                            .requestFactory(requestFactory)
                            .build();
                    response = scanClient.post()
                            .uri(aiUrl + "/predict")
                            .contentType(MediaType.MULTIPART_FORM_DATA)
                            .body(parts)
                            .retrieve()
                            .toEntity(String.class);
                    transportError = null;
                    break;
                } catch (ResourceAccessException e) {
                    transportError = e;
                    if (attempt == 0) {
                        try {
                            Thread.sleep(300);
                        } catch (InterruptedException interrupted) {
                            Thread.currentThread().interrupt();
                            throw new ResourceAccessException("Interrupted while retrying the AI request",
                                    new IOException("Request retry interrupted", interrupted));
                        }
                    }
                }
            }
            if (response == null) {
                throw transportError == null
                        ? new ResourceAccessException("AI service returned no response")
                        : transportError;
            }
            if (!response.getStatusCode().is2xxSuccessful()) {
                return ResponseEntity.status(response.getStatusCode())
                        .contentType(MediaType.APPLICATION_JSON).body(response.getBody());
            }

            JsonNode parsed = json.readTree(response.getBody());
            if (!(parsed instanceof ObjectNode result)) return ResponseEntity.ok(parsed);
            if (!result.path("supported").asBoolean(true)) return ResponseEntity.ok(result);

            String plantType = result.path("plant_type").asText(result.path("plant").asText(""));
            boolean cropMatches = crop != null && sameCropType(crop.cropType, plantType);
            result.put("crop_linked", cropMatches);
            if (crop != null && !cropMatches) {
                result.put("crop_link_warning", "The photo was identified as " + plantType
                        + ", which does not match the selected " + crop.cropType + " crop. This scan was not added to that crop's history.");
            }

            if (cropMatches) saveScan((ObjectNode) result, crop, data, contentType);
            return ResponseEntity.ok(result);
        } catch (RestClientResponseException e) {
            return ResponseEntity.status(e.getStatusCode())
                    .contentType(MediaType.APPLICATION_JSON).body(e.getResponseBodyAsString());
        } catch (ResourceAccessException e) {
            return ResponseEntity.status(HttpStatus.BAD_GATEWAY).body(Map.of(
                    "error", "The AI service closed the connection before completing the scan. Check its /health status, then retry the photo."));
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.BAD_GATEWAY).body(Map.of("error", "AI service could not analyze this image: " + e.getMessage()));
        }
    }

    @GetMapping("/{cropId}")
    public List<Map<String, Object>> history(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId) {
        Long ownerId = Sessions.user(auth);
        if (ownerId == null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        return scans.findByCropIdAndCropFarmOwnerIdOrderByScanDateDesc(cropId, ownerId).stream()
                .map(scan -> Map.<String, Object>of(
                        "id", scan.id, "cropId", scan.crop.id, "predictedDisease", scan.predictedDisease,
                        "confidence", scan.confidence, "scanDate", scan.scanDate,
                        "recommendations", scan.recommendations == null ? "" : scan.recommendations))
                .toList();
    }

    private void saveScan(ObjectNode result, Crop crop, byte[] data, String contentType) throws Exception {
        Path directory = Path.of(uploadDir).toAbsolutePath().normalize();
        Files.createDirectories(directory);
        String extension = "image/png".equalsIgnoreCase(contentType) ? ".png"
                : "image/webp".equalsIgnoreCase(contentType) ? ".webp" : ".jpg";
        Path saved = directory.resolve(UUID.randomUUID() + extension).normalize();
        if (!saved.startsWith(directory)) throw new IllegalStateException("Invalid scan path");
        Files.write(saved, data);

        ScanHistory record = new ScanHistory();
        record.crop = crop;
        record.imagePath = saved.toString();
        record.predictedDisease = result.path("predicted_disease").asText("Uncertain");
        record.confidence = result.path("confidence").asDouble();
        record.recommendations = result.path("preventive_actions").toString();
        scans.save(record);
    }

    private boolean sameCropType(String selected, String detected) {
        return canonicalCrop(selected).equals(canonicalCrop(detected));
    }

    private String canonicalCrop(String value) {
        String normalized = value.toLowerCase(Locale.ROOT).replaceAll("[^a-z]", "");
        if (normalized.contains("tomato")) return "tomato";
        if (normalized.contains("potato")) return "potato";
        if (normalized.contains("corn") || normalized.contains("maize")) return "corn";
        if (normalized.contains("pepper")) return "pepper";
        return normalized;
    }
}
