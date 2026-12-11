package com.trucksee.matching.repository;

import java.math.BigDecimal;
import java.util.UUID;

public interface CandidateDriverProjection {
    UUID getDriverId();
    String getFirstName();
    String getLastName();
    BigDecimal getRatingAvg();
    Integer getRatingCount();
    UUID getTruckId();
    String getPlateNumber();
    String getBrand();
    String getModel();
    String getCargoType();
    BigDecimal getMaxWeightKg();
    BigDecimal getMaxVolumeM3();
    Double getDistanceMeters();
    Double getDriverLat();
    Double getDriverLng();
}
