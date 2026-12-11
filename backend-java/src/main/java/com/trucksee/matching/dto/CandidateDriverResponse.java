package com.trucksee.matching.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.truck.domain.CargoType;

import java.math.BigDecimal;
import java.util.UUID;

public record CandidateDriverResponse(
        UUID driverId,
        String driverName,
        BigDecimal ratingAvg,
        int ratingCount,
        double bayesianRating,
        double distanceKm,
        double proximityScore,
        double ratingScore,
        double matchScore,
        UUID truckId,
        String plateNumber,
        String truckBrand,
        String truckModel,
        CargoType cargoType,
        BigDecimal maxWeightKg,
        CoordinatesDto driverLocation
) {
}
