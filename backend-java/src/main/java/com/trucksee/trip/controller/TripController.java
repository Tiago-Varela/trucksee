package com.trucksee.trip.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.trip.dto.DriverOfferResponse;
import com.trucksee.trip.dto.TripDetailResponse;
import com.trucksee.trip.dto.TripLocationLogResponse;
import com.trucksee.trip.dto.TripLocationUpdateRequest;
import com.trucksee.trip.dto.UpdateTripStatusRequest;
import com.trucksee.trip.service.TripAssignmentService;
import com.trucksee.trip.service.TripLifecycleService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.UUID;

@RestController
@RequestMapping("/api/v1/trips")
public class TripController {

    private final TripAssignmentService tripAssignmentService;
    private final TripLifecycleService tripLifecycleService;

    public TripController(
            TripAssignmentService tripAssignmentService,
            TripLifecycleService tripLifecycleService
    ) {
        this.tripAssignmentService = tripAssignmentService;
        this.tripLifecycleService = tripLifecycleService;
    }

    @GetMapping("/offers")
    @PreAuthorize("hasRole('DRIVER')")
    public List<DriverOfferResponse> listMyOffers(@AuthenticationPrincipal UserPrincipal principal) {
        return tripAssignmentService.listOffersForDriver(principal.getId());
    }

    @GetMapping("/active")
    @PreAuthorize("hasRole('DRIVER')")
    public List<TripDetailResponse> listMyActiveTrips(@AuthenticationPrincipal UserPrincipal principal) {
        return tripLifecycleService.getActiveTripsForDriver(principal.getId());
    }

    @GetMapping("/company/active")
    @PreAuthorize("hasRole('COMPANY')")
    public List<TripDetailResponse> listCompanyActiveTrips(@AuthenticationPrincipal UserPrincipal principal) {
        return tripLifecycleService.getActiveTripsForCompany(principal.getId());
    }

    @GetMapping("/{id}")
    @PreAuthorize("hasAnyRole('DRIVER', 'COMPANY')")
    public TripDetailResponse getTripDetail(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id
    ) {
        return tripLifecycleService.getTripDetail(principal.getId(), id);
    }

    @GetMapping("/{id}/locations")
    @PreAuthorize("hasAnyRole('DRIVER', 'COMPANY')")
    public List<TripLocationLogResponse> getTripLocations(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id
    ) {
        return tripLifecycleService.getTripLocations(principal.getId(), id);
    }

    @PatchMapping("/{id}/status")
    @PreAuthorize("hasRole('DRIVER')")
    public TripDetailResponse updateTripStatus(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id,
            @Valid @RequestBody UpdateTripStatusRequest request
    ) {
        return tripLifecycleService.advanceStatus(principal.getId(), id, request.status());
    }

    @PostMapping("/{id}/location")
    @PreAuthorize("hasRole('DRIVER')")
    public ResponseEntity<TripLocationLogResponse> recordTripLocation(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id,
            @Valid @RequestBody TripLocationUpdateRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(tripLifecycleService.recordLocation(principal.getId(), id, request));
    }
}
