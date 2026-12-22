package com.example.demo.service;

import com.example.demo.model.*;
import com.example.demo.repo.*;
import java.util.*;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.web.server.ResponseStatusException;

@Service
public class CropActivityService {
    private final CropRepo crops;
    private final CropObservationRepo observations;
    private final CropReminderRepo reminders;

    public CropActivityService(CropRepo crops, CropObservationRepo observations, CropReminderRepo reminders) {
        this.crops = crops;
        this.observations = observations;
        this.reminders = reminders;
    }

    public void requireOwnedCrop(Long cropId, Long ownerId) {
        crops.findByIdAndFarmOwnerId(cropId, ownerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Crop not found"));
    }

    public List<Map<String, Object>> observations(Long cropId, Long ownerId) {
        requireOwnedCrop(cropId, ownerId);
        return observations.findByCropIdAndCropFarmOwnerIdOrderByCreatedAtDesc(cropId, ownerId)
                .stream().map(this::observationView).toList();
    }

    public Map<String, Object> addObservation(Long cropId, Long ownerId, String note) {
        CropObservation item = new CropObservation();
        item.crop = crops.findByIdAndFarmOwnerId(cropId, ownerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Crop not found"));
        item.note = note.trim();
        return observationView(observations.save(item));
    }

    public List<Map<String, Object>> reminders(Long cropId, Long ownerId) {
        requireOwnedCrop(cropId, ownerId);
        return reminders.findByCropIdAndCropFarmOwnerIdOrderByReminderAtAsc(cropId, ownerId)
                .stream().map(this::reminderView).toList();
    }

    public Map<String, Object> addReminder(Long cropId, Long ownerId, String message, java.time.Instant at) {
        CropReminder item = new CropReminder();
        item.crop = crops.findByIdAndFarmOwnerId(cropId, ownerId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Crop not found"));
        item.message = message.trim();
        item.reminderAt = at;
        return reminderView(reminders.save(item));
    }

    public Map<String, Object> updateReminder(Long cropId, Long reminderId, Long ownerId, boolean completed) {
        requireOwnedCrop(cropId, ownerId);
        CropReminder item = reminders.findById(reminderId)
                .filter(r -> Objects.equals(r.crop.id, cropId) && Objects.equals(r.crop.farm.owner.id, ownerId))
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Reminder not found"));
        item.completed = completed;
        return reminderView(reminders.save(item));
    }

    public void deleteForCrop(Long cropId, Long ownerId) {
        observations.deleteAllByCropIdAndCropFarmOwnerId(cropId, ownerId);
        reminders.deleteAllByCropIdAndCropFarmOwnerId(cropId, ownerId);
    }

    private Map<String, Object> observationView(CropObservation item) {
        return Map.of("id", item.id, "cropId", item.crop.id, "note", item.note, "createdAt", item.createdAt);
    }

    private Map<String, Object> reminderView(CropReminder item) {
        return Map.of("id", item.id, "cropId", item.crop.id, "message", item.message,
                "reminderAt", item.reminderAt, "completed", item.completed);
    }
}
