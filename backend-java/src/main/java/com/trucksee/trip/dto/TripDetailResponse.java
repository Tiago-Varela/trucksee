package com.trucksee.trip.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.truck.domain.CargoType;
import org.locationtech.jts.geom.Point;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record TripDetailResponse(
        UUID id,
        UUID loadId,
        String loadTitle,
        CargoType cargoType,
        BigDecimal weightKg,
        String companyName,
        UUID driverId,
        String driverName,
        UUID truckId,
        String truckPlate,
        String truckBrand,
        String truckModel,
        String originAddress,
        CoordinatesDto originLocation,
        String destinationAddress,
        CoordinatesDto destinationLocation,
        CoordinatesDto driverLocation,
        BigDecimal agreedPrice,
        String currency,
        TripStatus status,
        LoadStatus loadStatus,
        Instant acceptedAt,
        Instant startedAt,
        Instant completedAt,
        Instant createdAt
) {
    public static TripDetailResponse from(Trip trip) {
        Load load = trip.getLoad();
        String driverFullName = (trip.getDriver().getFirstName() + " " + trip.getDriver().getLastName()).trim();
        Point drvPoint = trip.getDriver().getCurrentLocation();

        return new TripDetailResponse(
                trip.getId(),
                load.getId(),
                load.getTitle(),
                load.getRequiredCargoType(),
                load.getWeightKg(),
                load.getCompany().getBusinessName(),
                trip.getDriver().getId(),
                driverFullName,
                trip.getTruck().getId(),
                trip.getTruck().getPlateNumber(),
                trip.getTruck().getBrand(),
                trip.getTruck().getModel(),
                load.getOriginAddress(),
                new CoordinatesDto(load.getOriginLocation().getY(), load.getOriginLocation().getX()),
                load.getDestinationAddress(),
                new CoordinatesDto(load.getDestinationLocation().getY(), load.getDestinationLocation().getX()),
                drvPoint != null ? new CoordinatesDto(drvPoint.getY(), drvPoint.getX()) : null,
                trip.getAgreedPrice(),
                load.getCurrency(),
                trip.getStatus(),
                load.getStatus(),
                trip.getAcceptedAt(),
                trip.getStartedAt(),
                trip.getCompletedAt(),
                trip.getCreatedAt()
        );
    }
}
