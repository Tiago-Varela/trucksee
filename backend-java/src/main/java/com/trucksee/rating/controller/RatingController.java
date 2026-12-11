package com.trucksee.rating.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.rating.dto.CreateRatingRequest;
import com.trucksee.rating.dto.RatingResponse;
import com.trucksee.rating.dto.TripHistoryItemResponse;
import com.trucksee.rating.dto.TripRatingsSummaryResponse;
import com.trucksee.rating.service.RatingService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/trips")
@PreAuthorize("hasAnyRole('COMPANY', 'DRIVER')")
public class RatingController {

    private final RatingService ratingService;

    public RatingController(RatingService ratingService) {
        this.ratingService = ratingService;
    }

    @PostMapping("/{id}/rating")
    public ResponseEntity<RatingResponse> submitRating(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id,
            @Valid @RequestBody CreateRatingRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(ratingService.submitRating(principal.getId(), id, request));
    }

    @GetMapping("/{id}/ratings")
    public TripRatingsSummaryResponse getTripRatings(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id
    ) {
        return ratingService.getTripRatings(principal.getId(), id);
    }

    @GetMapping("/history")
    public List<TripHistoryItemResponse> getTripHistory(
            @AuthenticationPrincipal UserPrincipal principal
    ) {
        return ratingService.getTripHistory(principal.getId(), principal.getRole());
    }

    @GetMapping("/by-load/{loadId}")
    public TripHistoryItemResponse getCompletedTripByLoad(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID loadId
    ) {
        return ratingService.getCompletedTripByLoadId(principal.getId(), loadId);
    }
}
