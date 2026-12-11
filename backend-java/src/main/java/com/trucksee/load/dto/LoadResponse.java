package com.trucksee.load.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.truck.domain.CargoType;
import org.locationtech.jts.geom.Point;

import java.math.BigDecimal;
import java.time.Instant;
import java.util.UUID;

public record LoadResponse(
        UUID id,
        UUID companyId,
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
        LoadStatus status,
        Long version,
        Instant createdAt
) {
    public static LoadResponse from(Load load) {
        return new LoadResponse(
                load.getId(),
                load.getCompany().getId(),
                load.getTitle(),
                load.getDescription(),
                load.getRequiredCargoType(),
                load.getWeightKg(),
                load.getVolumeM3(),
                load.getOriginAddress(),
                toCoordinates(load.getOriginLocation()),
                load.getDestinationAddress(),
                toCoordinates(load.getDestinationLocation()),
                load.getPickupWindowStart(),
                load.getPickupWindowEnd(),
                load.getOfferedPrice(),
                load.getCurrency(),
                load.getStatus(),
                load.getVersion(),
                load.getCreatedAt()
        );
    }

    private static CoordinatesDto toCoordinates(Point point) {
        return new CoordinatesDto(point.getY(), point.getX());
    }
}
