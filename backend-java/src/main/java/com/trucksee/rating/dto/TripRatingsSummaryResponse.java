package com.trucksee.rating.dto;

import java.util.List;
import java.util.UUID;

public record TripRatingsSummaryResponse(
        UUID tripId,
        boolean canRate,
        boolean alreadyRated,
        List<RatingResponse> ratings
) {
}
