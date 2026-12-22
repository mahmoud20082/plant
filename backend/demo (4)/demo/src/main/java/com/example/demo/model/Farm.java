package com.example.demo.model;
import jakarta.persistence.*;
import jakarta.validation.constraints.*;
@Entity @Table(name="farms") public class Farm {
 @Id @GeneratedValue(strategy=GenerationType.IDENTITY) public Long id;
 @NotBlank @Column(nullable=false) public String name;
 @NotBlank @Column(nullable=false) public String location;
 @Positive @Column(nullable=false) public double area;
 @Column(name="soil_type") public String soilType="Unknown";
 @DecimalMin("-90.0") @DecimalMax("90.0") public Double latitude;
 @DecimalMin("-180.0") @DecimalMax("180.0") public Double longitude;
 @ManyToOne(optional=false,fetch=FetchType.LAZY) @JoinColumn(name="user_id",nullable=false) public Farmer owner;
 public Farm() {}
}
