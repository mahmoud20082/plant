package com.example.demo.model;

import jakarta.persistence.*;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import java.time.Instant;

@Entity
@Table(name = "crop_reminders")
public class CropReminder {
    @Id @GeneratedValue(strategy = GenerationType.IDENTITY) public Long id;
    @ManyToOne(optional = false) @JoinColumn(name = "crop_id", nullable = false) public Crop crop;
    @NotBlank @Column(nullable = false, length = 240) public String message;
    @NotNull @Column(nullable = false) public Instant reminderAt;
    @Column(nullable = false) public boolean completed = false;
    public CropReminder() {}
}
