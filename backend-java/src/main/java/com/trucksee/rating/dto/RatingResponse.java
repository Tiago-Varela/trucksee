package com.trucksee.rating.dto;

import com.trucksee.auth.domain.UserRole;
import com.trucksee.rating.domain.Rating;

import java.time.Instant;
import java.util.UUID;

public record RatingResponse(
        UUID id,
        UUID tripId,
        UUID reviewerUserId,
        UUID reviewedUserId,
        UserRole reviewerRole,
        int score,
        String comment,
        Instant createdAt
) {
    public static RatingResponse from(Rating rating) {
        return new RatingResponse(
                rating.getId(),
                rating.getTrip().getId(),
                rating.getReviewerUser().getId(),
                rating.getReviewedUser().getId(),
                rating.getReviewerRole(),
                rating.getScore(),
                rating.getComment(),
                rating.getCreatedAt()
        );
    }
}
