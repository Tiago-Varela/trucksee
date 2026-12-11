package com.trucksee.driver.dto;

import com.trucksee.driver.domain.AvailabilityStatus;
import jakarta.validation.constraints.NotNull;

public record UpdateAvailabilityRequest(
        @NotNull(message = "El estado de disponibilidad es obligatorio (AVAILABLE u OFFLINE)")
        AvailabilityStatus status
) {
}
