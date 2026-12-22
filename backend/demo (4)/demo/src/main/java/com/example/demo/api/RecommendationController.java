package com.example.demo.api;

import com.example.demo.model.Crop;
import com.example.demo.model.IrrigationLog;
import com.example.demo.model.SoilMeasurement;
import com.example.demo.repo.CropRepo;
import com.example.demo.repo.IrrigationRepo;
import com.example.demo.repo.SoilRepo;
import com.example.demo.security.Sessions;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.time.Instant;
import java.time.LocalDateTime;
import java.time.ZoneOffset;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

@RestController
@RequestMapping("/api/irrigation/recommendation")
public class RecommendationController {
    private final CropRepo crops;
    private final IrrigationRepo logs;
    private final SoilRepo soil;
    private final ObjectMapper json = new ObjectMapper();
    private final HttpClient http = HttpClient.newBuilder().connectTimeout(Duration.ofSeconds(4)).build();

    public RecommendationController(CropRepo crops, IrrigationRepo logs, SoilRepo soil) {
        this.crops = crops;
        this.logs = logs;
        this.soil = soil;
    }

    @GetMapping("/{cropId}")
    public Map<String, Object> recommend(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId,
            @RequestParam(required = false) Integer soilMoisture) {
        Long ownerId = Sessions.user(auth);
        if (ownerId == null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        Crop crop = crops.findByIdAndFarmOwnerId(cropId, ownerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));

        List<SoilMeasurement> readings = soil
                .findByCropIdAndCropFarmOwnerIdOrderByMeasurementDateDesc(cropId, ownerId);
        List<IrrigationLog> watering = logs
                .findByCropIdAndCropFarmOwnerIdOrderByIrrigationDateDesc(cropId, ownerId);
        SoilMeasurement latestReading = readings.isEmpty() ? null : readings.getFirst();
        Integer measured = soilMoisture != null ? soilMoisture
                : latestReading == null ? null : latestReading.moisturePercentage;

        Weather weather = loadWeather(crop);
        String source = measured == null ? "estimated" : "measured";
        String level = null;
        String estimateExplanation = null;
        Instant lastWatered = watering.isEmpty() ? null : watering.getFirst().irrigationDate;
        int moisture = measured == null ? -1 : measured;

        if (measured == null && lastWatered != null && knownSoil(crop.farm.soilType)) {
            long elapsedHours = Math.max(0, Duration.between(lastWatered, Instant.now()).toHours());
            level = estimateLevel(crop, crop.farm.soilType, elapsedHours, weather);
            estimateExplanation = "Estimate only. Based on recorded irrigation time, soil texture, crop and growth stage, temperature, and rain forecast; verify the soil by hand before watering.";
        } else if (measured == null) {
            source = "unavailable";
            estimateExplanation = lastWatered == null
                    ? "No soil reading or recorded irrigation is available yet. Record each watering to start a rough estimate."
                    : "Soil type is missing. Edit the farm and select Sandy, Loam, Silt, or Clay to estimate moisture.";
        }

        int threshold = cropThreshold(crop.cropType, crop.growthStage);
        String recommendation;
        String explanation;
        String nextCheck;
        if (measured != null) {
            if (measured < threshold) {
                recommendation = weather.rainProbability >= 70 && measured >= threshold - 8
                        ? "Recheck before watering" : "Check irrigation today";
                explanation = "The measured soil reading is below the crop-stage guide (" + threshold + "%). "
                        + weatherSummary(weather);
                nextCheck = weather.rainProbability >= 70 ? "After the expected rain" : "Within the next few hours";
            } else {
                recommendation = "No irrigation indicated by the current reading";
                explanation = "The measured reading is at or above the crop-stage guide (" + threshold + "%). "
                        + weatherSummary(weather);
                nextCheck = "Recheck tomorrow";
            }
        } else if ("estimated".equals(source)) {
            if ("Likely dry".equals(level)) {
                recommendation = weather.rainProbability >= 70
                        ? "Check the soil before watering; rain may be near"
                        : "The estimate suggests checking irrigation today";
                nextCheck = weather.rainProbability >= 70 ? "After the expected rain" : "Today";
            } else if ("Possibly moist".equals(level)) {
                recommendation = "The estimate suggests moisture may be adequate; check before watering";
                nextCheck = "Later today";
            } else {
                recommendation = "The estimate suggests recently watered soil; verify before the next irrigation";
                nextCheck = "Tomorrow";
            }
            explanation = estimateExplanation + " " + weatherSummary(weather);
        } else {
            recommendation = "Record an irrigation and choose the farm soil type to start an estimate";
            explanation = estimateExplanation;
            nextCheck = "After recording the next watering";
        }

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("cropId", cropId);
        result.put("cropType", crop.cropType);
        result.put("growthStage", crop.growthStage);
        result.put("soilType", crop.farm.soilType == null ? "Unknown" : crop.farm.soilType);
        result.put("moistureSource", source);
        result.put("soilMoisture", moisture >= 0 ? moisture : null);
        result.put("moistureEstimate", level);
        result.put("estimateExplanation", estimateExplanation);
        result.put("lastIrrigatedAt", lastWatered == null ? null : lastWatered.toString());
        result.put("temperature", weather.temperature);
        result.put("rainProbability", weather.rainProbability);
        result.put("weatherAvailable", weather.available);
        result.put("recommendation", recommendation);
        result.put("explanation", explanation);
        result.put("nextCheck", nextCheck);
        return result;
    }

    private int cropThreshold(String crop, String growthStage) {
        int threshold = switch (crop.toLowerCase(Locale.ROOT)) {
            case "tomato" -> 35;
            case "potato" -> 30;
            case "corn", "maize" -> 33;
            case "wheat" -> 28;
            case "pepper" -> 32;
            default -> 33;
        };
        String stage = growthStage.toLowerCase(Locale.ROOT);
        if (stage.contains("flower") || stage.contains("fruit") || stage.contains("heading")) threshold += 5;
        else if (stage.contains("matur") || stage.contains("senesc")) threshold -= 3;
        return threshold;
    }

    private boolean knownSoil(String type) {
        return type != null && List.of("sandy", "loam", "silt", "clay")
                .contains(type.toLowerCase(Locale.ROOT));
    }

    private String estimateLevel(Crop crop, String soilType, long hours, Weather weather) {
        String soil = soilType.toLowerCase(Locale.ROOT);
        double retention = switch (soil) {
            case "sandy" -> 0.72;
            case "clay" -> 1.45;
            case "silt" -> 1.18;
            default -> 1.0;
        };
        String type = crop.cropType.toLowerCase(Locale.ROOT);
        double cropDemand = switch (type) {
            case "tomato", "corn", "maize", "pepper" -> 1.15;
            case "wheat" -> 0.82;
            default -> 1.0;
        };
        String stage = crop.growthStage.toLowerCase(Locale.ROOT);
        if (stage.contains("flower") || stage.contains("fruit") || stage.contains("heading")) cropDemand *= 1.15;
        else if (stage.contains("seedling")) cropDemand *= 0.85;
        double heat = 1.0;
        if (weather.available && weather.temperature >= 35) heat = 1.3;
        else if (weather.available && weather.temperature >= 30) heat = 1.15;
        double effectiveHours = hours * cropDemand * heat / retention;
        if (weather.available && weather.rainProbability >= 70) effectiveHours = Math.max(0, effectiveHours - 10);
        if (effectiveHours < 18) return "Recently watered";
        if (effectiveHours < 42) return "Possibly moist";
        return "Likely dry";
    }

    private String weatherSummary(Weather weather) {
        if (!weather.available) return "Weather is unavailable, so this estimate is less reliable.";
        return "Current temperature is " + weather.temperature + "°C; rain probability in the next hours is "
                + weather.rainProbability + "%.";
    }

    private Weather loadWeather(Crop crop) {
        try {
            Double latitude = crop.farm.latitude;
            Double longitude = crop.farm.longitude;
            if (latitude == null || longitude == null) {
                String place = URLEncoder.encode(crop.farm.location, StandardCharsets.UTF_8);
                HttpRequest geocodeRequest = HttpRequest.newBuilder(URI.create(
                                "https://geocoding-api.open-meteo.com/v1/search?name=" + place
                                        + "&count=1&language=en&format=json"))
                        .timeout(Duration.ofSeconds(5)).GET().build();
                HttpResponse<String> geocodeResponse = http.send(
                        geocodeRequest, HttpResponse.BodyHandlers.ofString());
                if (geocodeResponse.statusCode() != 200) return Weather.unavailable();
                JsonNode matches = json.readTree(geocodeResponse.body()).path("results");
                if (!matches.isArray() || matches.isEmpty()) return Weather.unavailable();
                latitude = matches.get(0).path("latitude").asDouble();
                longitude = matches.get(0).path("longitude").asDouble();
            }
            String url = "https://api.open-meteo.com/v1/forecast?latitude=" + latitude
                    + "&longitude=" + longitude
                    + "&current=temperature_2m&hourly=precipitation_probability&forecast_days=1&timezone=UTC";
            HttpRequest request = HttpRequest.newBuilder(URI.create(url))
                    .timeout(Duration.ofSeconds(5)).GET().build();
            HttpResponse<String> response = http.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() != 200) return Weather.unavailable();
            JsonNode root = json.readTree(response.body());
            JsonNode probabilities = root.path("hourly").path("precipitation_probability");
            JsonNode times = root.path("hourly").path("time");
            int rain = 0;
            int considered = 0;
            LocalDateTime now = LocalDateTime.ofInstant(Instant.now(), ZoneOffset.UTC);
            for (int i = 0; i < Math.min(probabilities.size(), times.size()) && considered < 6; i++) {
                LocalDateTime forecastTime = LocalDateTime.parse(times.get(i).asText());
                if (forecastTime.isBefore(now)) continue;
                rain = Math.max(rain, probabilities.get(i).asInt(0));
                considered++;
            }
            double temp = root.path("current").path("temperature_2m").asDouble(0);
            return new Weather(true, temp, rain);
        } catch (Exception ignored) {
            return Weather.unavailable();
        }
    }

    private record Weather(boolean available, double temperature, int rainProbability) {
        static Weather unavailable() { return new Weather(false, 0, 0); }
    }
}
