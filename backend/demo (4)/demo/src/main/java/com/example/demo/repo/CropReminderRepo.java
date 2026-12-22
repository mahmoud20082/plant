package com.example.demo.repo;

import com.example.demo.model.CropReminder;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CropReminderRepo extends JpaRepository<CropReminder, Long> {
    List<CropReminder> findByCropIdAndCropFarmOwnerIdOrderByReminderAtAsc(Long cropId, Long ownerId);
    void deleteAllByCropIdAndCropFarmOwnerId(Long cropId, Long ownerId);
}
