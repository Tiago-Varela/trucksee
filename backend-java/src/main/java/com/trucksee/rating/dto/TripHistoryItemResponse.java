package com.trucksee.rating.dto;

import com.trucksee.trip.domain.TripStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record TripHistoryItemResponse(
        UUID tripId,
        UUID loadId,
        String loadTitle,
        String companyName,
        String driverName,
        String truckPlate,
        String originAddress,
        String destinationAddress,
        BigDecimal agreedPrice,
        String currency,
        TripStatus status,
        Instant completedAt,
        boolean canRate,
        Integer myGivenScore,
        Integer receivedScore,
        String receivedComment
) {
}
