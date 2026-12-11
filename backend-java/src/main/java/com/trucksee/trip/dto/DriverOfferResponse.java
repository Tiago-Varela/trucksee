package com.trucksee.trip.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.truck.domain.CargoType;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record DriverOfferResponse(
        UUID loadId,
        UUID tripId,
        String offerType,
        String title,
        String description,
        CargoType requiredCargoType,
        BigDecimal weightKg,
        BigDecimal volumeM3,
        String originAddress,
        CoordinatesDto originLocation,
        String destinationAddress,
        CoordinatesDto destinationLocation,
        Instant pickupWindowStart,
        Instant pickupWindowEnd,
        BigDecimal offeredPrice,
        String currency,
        Double distanceToPickupKm,
        Instant offerExpiresAt
) {
}
