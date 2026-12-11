package com.trucksee.driver.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.driver.domain.AvailabilityStatus;
import com.trucksee.driver.domain.Driver;
import org.locationtech.jts.geom.Point;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;
import java.util.UUID;

public record DriverProfileDto(
        UUID id,
        String firstName,
        String lastName,
        String licenseNumber,
        LocalDate licenseExpiry,
        AvailabilityStatus availabilityStatus,
        CoordinatesDto currentLocation,
        Instant lastLocationUpdatedAt,
        BigDecimal ratingAvg,
        int ratingCount,
        boolean verified
) {
    public static DriverProfileDto from(Driver driver) {
        Point location = driver.getCurrentLocation();
        CoordinatesDto coords = location != null
                ? new CoordinatesDto(location.getY(), location.getX())
                : null;
        return new DriverProfileDto(
                driver.getId(),
                driver.getFirstName(),
                driver.getLastName(),
                driver.getLicenseNumber(),
                driver.getLicenseExpiry(),
                driver.getAvailabilityStatus(),
                coords,
                driver.getLastLocationUpdatedAt(),
                driver.getRatingAvg(),
                driver.getRatingCount(),
                driver.isVerified()
        );
    }
}
