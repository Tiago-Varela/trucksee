package com.trucksee.trip.dto;

import java.util.UUID;

public record SendOfferRequest(
        UUID driverId,
        Boolean broadcastToTopN,
        Integer expiresInMinutes
) {
}
