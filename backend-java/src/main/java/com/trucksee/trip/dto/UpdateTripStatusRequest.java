package com.trucksee.trip.dto;

import com.trucksee.trip.domain.TripStatus;
import jakarta.validation.constraints.NotNull;

public record UpdateTripStatusRequest(
        @NotNull(message = "El nuevo estado del viaje es obligatorio")
        TripStatus status
) {
}
