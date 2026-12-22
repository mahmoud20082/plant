package com.example.demo.repo;

import com.example.demo.model.CropObservation;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;

public interface CropObservationRepo extends JpaRepository<CropObservation, Long> {
    List<CropObservation> findByCropIdAndCropFarmOwnerIdOrderByCreatedAtDesc(Long cropId, Long ownerId);
    void deleteAllByCropIdAndCropFarmOwnerId(Long cropId, Long ownerId);
}
