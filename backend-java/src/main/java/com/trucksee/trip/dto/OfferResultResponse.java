package com.trucksee.trip.dto;

import com.trucksee.load.domain.LoadStatus;

public record OfferResultResponse(
        String mode,
        LoadStatus loadStatus,
        TripResponse trip,
        int eligibleDriversCount
) {
}
