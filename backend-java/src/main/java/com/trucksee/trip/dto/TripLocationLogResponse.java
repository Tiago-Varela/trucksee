package com.trucksee.trip.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.trip.domain.TripLocationLog;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record TripLocationLogResponse(
        Long id,
        UUID tripId,
        CoordinatesDto location,
        BigDecimal speedKmh,
        Instant recordedAt
) {
    public static TripLocationLogResponse from(TripLocationLog log) {
        return new TripLocationLogResponse(
                log.getId(),
                log.getTrip().getId(),
                new CoordinatesDto(log.getLocation().getY(), log.getLocation().getX()),
                log.getSpeedKmh(),
                log.getRecordedAt()
        );
    }
}
