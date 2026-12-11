package com.trucksee.trip.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.trip.domain.TripStatus;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record TripTrackingEvent(
        String eventType,
        UUID tripId,
        TripStatus status,
        LoadStatus loadStatus,
        CoordinatesDto location,
        BigDecimal speedKmh,
        Instant recordedAt
) {
}
