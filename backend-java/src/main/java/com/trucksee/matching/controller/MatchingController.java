package com.trucksee.matching.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.matching.dto.MatchingCandidatesResponse;
import com.trucksee.matching.service.MatchingService;
import com.trucksee.trip.dto.OfferResultResponse;
import com.trucksee.trip.dto.SendOfferRequest;
import com.trucksee.trip.dto.TripResponse;
import com.trucksee.trip.service.TripAssignmentService;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

import java.util.UUID;

@RestController
@RequestMapping("/api/v1/loads")
public class MatchingController {

    private final MatchingService matchingService;
    private final TripAssignmentService tripAssignmentService;

    public MatchingController(
            MatchingService matchingService,
            TripAssignmentService tripAssignmentService
    ) {
        this.matchingService = matchingService;
        this.tripAssignmentService = tripAssignmentService;
    }

    @GetMapping("/{id}/candidates")
    @PreAuthorize("hasRole('COMPANY')")
    public MatchingCandidatesResponse getCandidates(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id,
            @RequestParam(required = false) Integer limit
    ) {
        return matchingService.findCandidatesForCompanyLoad(principal.getId(), id, limit);
    }

    @PostMapping("/{id}/offers")
    @PreAuthorize("hasRole('COMPANY')")
    public OfferResultResponse sendOfferOrBroadcast(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id,
            @RequestBody(required = false) SendOfferRequest request
    ) {
        return tripAssignmentService.sendOfferOrOpenMatching(principal.getId(), id, request);
    }

    @PostMapping("/{id}/accept")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<TripResponse> acceptLoad(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id
    ) {
        return ResponseEntity.ok(tripAssignmentService.acceptLoad(principal.getId(), id));
    }
}
