package com.example.demo.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import java.time.Instant;

@Entity
@Table(name = "crop_observations")
public class CropObservation {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) public Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "crop_id", nullable = false) public Crop crop;
    @NotBlank @Column(nullable = false, length = 1200) public String note;
    @Column(nullable = false) public Instant createdAt = Instant.now();
    public CropObservation() {}
}
