package com.example.demo.api;

import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.net.URLEncoder;
import java.nio.charset.StandardCharsets;
import java.time.Duration;
import java.util.*;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import tools.jackson.databind.JsonNode;
import tools.jackson.databind.ObjectMapper;

@RestController
@RequestMapping("/api/weather")
public class WeatherController {
    private final ObjectMapper json = new ObjectMapper();

    @GetMapping
    public ResponseEntity<?> get(@RequestParam(required = false) Double latitude,
                                 @RequestParam(required = false) Double longitude,
                                 @RequestParam(required = false) String location) {
        if ((latitude == null) != (longitude == null)) {
            return ResponseEntity.badRequest().body(Map.of("error", "Provide both latitude and longitude"));
        }
        if (latitude == null && location != null && !location.isBlank()) {
            try {
                String place = URLEncoder.encode(location, StandardCharsets.UTF_8);
                var geocode = HttpRequest.newBuilder(URI.create(
                                "https://geocoding-api.open-meteo.com/v1/search?name=" + place
                                        + "&count=1&language=en&format=json"))
                        .timeout(Duration.ofSeconds(5)).GET().build();
                var matchResponse = HttpClient.newHttpClient().send(geocode, HttpResponse.BodyHandlers.ofString());
                JsonNode matches = json.readTree(matchResponse.body()).path("results");
                if (matchResponse.statusCode() != 200 || !matches.isArray() || matches.isEmpty()) {
                    return ResponseEntity.status(HttpStatus.BAD_GATEWAY)
                            .body(Map.of("available", false, "error", "Farm location could not be resolved"));
                }
                latitude = matches.get(0).path("latitude").asDouble();
                longitude = matches.get(0).path("longitude").asDouble();
            } catch (Exception e) {
                return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                        .body(Map.of("available", false, "error", "Farm location lookup is temporarily unavailable"));
            }
        }
        if (latitude == null) latitude = 29.987;
        if (longitude == null) longitude = 31.211;
        if (latitude < -90 || latitude > 90 || longitude < -180 || longitude > 180) {
            return ResponseEntity.badRequest().body(Map.of("error", "Invalid coordinates"));
        }
        try {
            String url = "https://api.open-meteo.com/v1/forecast?latitude=" + latitude
                    + "&longitude=" + longitude
                    + "&current=temperature_2m,relative_humidity_2m,precipitation,weather_code"
                    + "&hourly=precipitation_probability"
                    + "&daily=temperature_2m_max,temperature_2m_min,precipitation_probability_max,weather_code"
                    + "&forecast_days=5&timezone=auto";
            var request = HttpRequest.newBuilder(URI.create(url)).timeout(Duration.ofSeconds(8)).GET().build();
            var response = HttpClient.newHttpClient().send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() != 200) {
                return ResponseEntity.status(HttpStatus.BAD_GATEWAY).body(Map.of("error", "Weather provider unavailable"));
            }
            JsonNode root = json.readTree(response.body());
            JsonNode current = root.path("current");
            JsonNode hourly = root.path("hourly");
            JsonNode daily = root.path("daily");
            List<Map<String, Object>> forecast = new ArrayList<>();
            int count = daily.path("time").size();
            for (int i = 0; i < count; i++) {
                Map<String, Object> day = new LinkedHashMap<>();
                day.put("date", daily.path("time").path(i).asText());
                day.put("high", daily.path("temperature_2m_max").path(i).asDouble());
                day.put("low", daily.path("temperature_2m_min").path(i).asDouble());
                day.put("rainProbability", daily.path("precipitation_probability_max").path(i).asInt(0));
                day.put("condition", condition(daily.path("weather_code").path(i).asInt()));
                forecast.add(day);
            }
            Map<String, Object> result = new LinkedHashMap<>();
            result.put("available", true);
            result.put("temperature", current.path("temperature_2m").asDouble());
            result.put("humidity", current.path("relative_humidity_2m").asInt());
            result.put("rainProbability", hourly.path("precipitation_probability").path(0).asInt(0));
            result.put("condition", condition(current.path("weather_code").asInt()));
            result.put("location", String.format(Locale.ROOT, "%.4f, %.4f", latitude, longitude));
            result.put("time", current.path("time").asText());
            result.put("forecast", forecast);
            return ResponseEntity.ok(result);
        } catch (Exception e) {
            return ResponseEntity.status(HttpStatus.SERVICE_UNAVAILABLE)
                    .body(Map.of("available", false, "error", "Weather information is temporarily unavailable"));
        }
    }

    private String condition(int code) {
        if (code == 0) return "Clear sky";
        if (code <= 3) return "Partly cloudy";
        if (code == 45 || code == 48) return "Foggy";
        if (code >= 51 && code <= 67) return "Drizzle or rain";
        if (code >= 71 && code <= 77) return "Snow";
        if (code >= 80 && code <= 82) return "Rain showers";
        if (code >= 95) return "Thunderstorm";
        return "Cloudy";
    }
}
