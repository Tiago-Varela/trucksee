package com.trucksee.truck.dto;

import com.trucksee.truck.domain.CargoType;
import com.trucksee.truck.domain.Truck;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record TruckResponse(
        UUID id,
        UUID driverId,
        String plateNumber,
        String brand,
        String model,
        int year,
        CargoType cargoType,
        BigDecimal maxWeightKg,
        BigDecimal maxVolumeM3,
        boolean active,
        boolean verified,
        Instant createdAt
) {
    public static TruckResponse from(Truck truck) {
        return new TruckResponse(
                truck.getId(),
                truck.getDriver().getId(),
                truck.getPlateNumber(),
                truck.getBrand(),
                truck.getModel(),
                truck.getYear(),
                truck.getCargoType(),
                truck.getMaxWeightKg(),
                truck.getMaxVolumeM3(),
                truck.isActive(),
                truck.isVerified(),
                truck.getCreatedAt()
        );
    }
}
