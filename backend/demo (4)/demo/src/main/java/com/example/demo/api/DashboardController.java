package com.example.demo.api;

import com.example.demo.model.Crop;
import com.example.demo.model.IrrigationLog;
import com.example.demo.model.ScanHistory;
import com.example.demo.model.SoilMeasurement;
import com.example.demo.repo.CropRepo;
import com.example.demo.repo.FarmRepo;
import com.example.demo.repo.IrrigationRepo;
import com.example.demo.repo.ScanRepo;
import com.example.demo.repo.SoilRepo;
import com.example.demo.security.Sessions;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.time.Duration;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

@RestController
@RequestMapping("/api/dashboard")
public class DashboardController {
    private final FarmRepo farms;
    private final CropRepo crops;
    private final ScanRepo scans;
    private final IrrigationRepo irrigation;
    private final SoilRepo soil;
    private final ObjectMapper json = new ObjectMapper();

    public DashboardController(FarmRepo farms, CropRepo crops, ScanRepo scans,
            IrrigationRepo irrigation, SoilRepo soil) {
        this.farms = farms;
        this.crops = crops;
        this.scans = scans;
        this.irrigation = irrigation;
        this.soil = soil;
    }

    @GetMapping("/{farmId}")
    public Map<String, Object> get(@RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long farmId) {
        Long ownerId = Sessions.user(auth);
        if (ownerId == null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        var farm = farms.findByIdAndOwnerId(farmId, ownerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND));
        List<Crop> farmCrops = crops.findByFarmIdAndFarmOwnerId(farmId, ownerId);
        List<Map<String, Object>> cropViews = farmCrops.stream().map(crop -> {
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("id", crop.id);
            row.put("cropType", crop.cropType);
            row.put("status", crop.status);
            row.put("growthStage", crop.growthStage);
            row.put("plantingDate", crop.plantingDate);
            row.put("expectedHarvestDate", crop.expectedHarvestDate);
            return row;
        }).toList();

        List<ScanHistory> scanRows = new ArrayList<>();
        List<IrrigationLog> irrigationRows = new ArrayList<>();
        List<SoilMeasurement> soilRows = new ArrayList<>();
        for (Crop crop : farmCrops) {
            scanRows.addAll(scans.findByCropIdAndCropFarmOwnerIdOrderByScanDateDesc(crop.id, ownerId));
            irrigationRows.addAll(irrigation.findByCropIdAndCropFarmOwnerIdOrderByIrrigationDateDesc(crop.id, ownerId));
            soilRows.addAll(soil.findByCropIdAndCropFarmOwnerIdOrderByMeasurementDateDesc(crop.id, ownerId));
        }
        scanRows.sort(Comparator.comparing(s -> s.scanDate, Comparator.reverseOrder()));
        irrigationRows.sort(Comparator.comparing(i -> i.irrigationDate, Comparator.reverseOrder()));
        soilRows.sort(Comparator.comparing(m -> m.measurementDate, Comparator.reverseOrder()));

        Map<String, Object> result = new LinkedHashMap<>();
        result.put("farmId", farm.id);
        result.put("farmName", farm.name);
        result.put("totalCrops", farmCrops.size());
        result.put("healthyCrops", farmCrops.stream().filter(c -> "Healthy".equalsIgnoreCase(c.status)).count());
        result.put("cropsRequiringAttention", farmCrops.stream().filter(c -> !"Healthy".equalsIgnoreCase(c.status)).count());
        result.put("crops", cropViews);
        result.put("weather", weather(farm.latitude, farm.longitude));
        result.put("latestScans", scanRows.stream().limit(5).map(s -> Map.of(
                "id", s.id, "cropId", s.crop.id, "cropType", s.crop.cropType,
                "predictedDisease", s.predictedDisease, "confidence", s.confidence, "scanDate", s.scanDate)).toList());
        result.put("soilMoisture", soilRows.stream().limit(7).map(m -> Map.of(
                "cropId", m.crop.id, "cropType", m.crop.cropType, "moisture", m.moisturePercentage,
                "measurementDate", m.measurementDate)).toList());
        result.put("recentIrrigation", irrigationRows.stream().limit(5).map(i -> {
            Map<String, Object> event = new LinkedHashMap<>();
            event.put("cropId", i.crop.id);
            event.put("cropType", i.crop.cropType);
            event.put("waterAmount", i.waterAmount);
            event.put("soilMoisture", i.soilMoisture);
            event.put("irrigationDate", i.irrigationDate);
            event.put("notes", i.notes == null ? "" : i.notes);
            return event;
        }).toList());
        return result;
    }

    private Map<String, Object> weather(Double farmLatitude, Double farmLongitude) {
        double latitude = farmLatitude == null ? 29.987 : farmLatitude;
        double longitude = farmLongitude == null ? 31.211 : farmLongitude;
        try {
            String url = "https://api.open-meteo.com/v1/forecast?latitude=" + latitude
                    + "&longitude=" + longitude
                    + "&current=temperature_2m,relative_humidity_2m,precipitation,weather_code"
                    + "&hourly=precipitation_probability&forecast_days=1&timezone=auto";
            HttpRequest request = HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(6)).GET().build();
            HttpResponse<String> response = HttpClient.newHttpClient().send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() != 200) throw new IllegalStateException("Weather provider unavailable");
            JsonNode root = json.readTree(response.body());
            JsonNode current = root.path("current");
            Map<String, Object> data = new LinkedHashMap<>();
            data.put("available", true);
            data.put("temperature", current.path("temperature_2m").asDouble());
            data.put("humidity", current.path("relative_humidity_2m").asInt());
            data.put("rainProbability", root.path("hourly").path("precipitation_probability").path(0).asInt(0));
            data.put("condition", current.path("weather_code").asInt());
            data.put("time", current.path("time").asText());
            return data;
        } catch (Exception e) {
            return Map.of("available", false, "message", "Weather is temporarily unavailable; manual readings remain available");
        }
    }
}
