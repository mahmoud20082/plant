package com.example.demo.api;

import com.example.demo.security.Sessions;
import com.example.demo.service.CropActivityService;
import jakarta.validation.Valid;
import jakarta.validation.constraints.*;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import org.springframework.http.*;
import org.springframework.web.bind.annotation.*;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/crops")
public class CropActivityController {
    public record ObservationInput(@NotBlank @Size(max = 1200) String note) {}
    public record ReminderInput(@NotBlank @Size(max = 240) String message, @NotNull Instant reminderAt) {}
    public record ReminderUpdate(@NotNull Boolean completed) {}

    private final CropActivityService service;

    public CropActivityController(CropActivityService service) {
        this.service = service;
    }

    private Long user(String auth) {
        Long id = Sessions.user(auth);
        if (id == null) throw new ResponseStatusException(HttpStatus.UNAUTHORIZED);
        return id;
    }

    @GetMapping("/{cropId}/observations")
    public List<Map<String, Object>> observations(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId) {
        return service.observations(cropId, user(auth));
    }

    @PostMapping("/{cropId}/observations")
    public ResponseEntity<?> addObservation(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId, @Valid @RequestBody ObservationInput input) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.addObservation(cropId, user(auth), input.note()));
    }

    @GetMapping("/{cropId}/reminders")
    public List<Map<String, Object>> reminders(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId) {
        return service.reminders(cropId, user(auth));
    }

    @PostMapping("/{cropId}/reminders")
    public ResponseEntity<?> addReminder(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId, @Valid @RequestBody ReminderInput input) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(service.addReminder(cropId, user(auth), input.message(), input.reminderAt()));
    }

    @PatchMapping("/{cropId}/reminders/{reminderId}")
    public Map<String, Object> updateReminder(
            @RequestHeader(value = "Authorization", required = false) String auth,
            @PathVariable Long cropId, @PathVariable Long reminderId,
            @Valid @RequestBody ReminderUpdate input) {
        return service.updateReminder(cropId, reminderId, user(auth), input.completed());
    }
}
