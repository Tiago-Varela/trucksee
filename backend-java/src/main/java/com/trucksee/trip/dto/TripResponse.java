package com.trucksee.trip.dto;

import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record TripResponse(
        UUID id,
        UUID loadId,
        String loadTitle,
        UUID driverId,
        String driverName,
        UUID truckId,
        String truckPlate,
        BigDecimal agreedPrice,
        String currency,
        TripStatus status,
        Instant offerExpiresAt,
        Instant acceptedAt,
        Instant createdAt
) {
    public static TripResponse from(Trip trip) {
        String fullName = (trip.getDriver().getFirstName() + " " + trip.getDriver().getLastName()).trim();
        return new TripResponse(
                trip.getId(),
                trip.getLoad().getId(),
                trip.getLoad().getTitle(),
                trip.getDriver().getId(),
                fullName,
                trip.getTruck().getId(),
                trip.getTruck().getPlateNumber(),
                trip.getAgreedPrice(),
                trip.getLoad().getCurrency(),
                trip.getStatus(),
                trip.getOfferExpiresAt(),
                trip.getAcceptedAt(),
                trip.getCreatedAt()
        );
    }
}
