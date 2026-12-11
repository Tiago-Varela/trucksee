package com.trucksee.truck.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.truck.dto.CreateTruckRequest;
import com.trucksee.truck.dto.TruckResponse;
import com.trucksee.truck.service.TruckService;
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
@RequestMapping("/api/v1/trucks")
@PreAuthorize("hasRole('DRIVER')")
public class TruckController {

    private final TruckService truckService;

    public TruckController(TruckService truckService) {
        this.truckService = truckService;
    }

    @PostMapping
    public ResponseEntity<TruckResponse> createTruck(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody CreateTruckRequest request
    ) {
        return ResponseEntity.status(HttpStatus.CREATED)
                .body(truckService.createTruck(principal.getId(), request));
    }

    @GetMapping("/me")
    public List<TruckResponse> listMyTrucks(@AuthenticationPrincipal UserPrincipal principal) {
        return truckService.listMyTrucks(principal.getId());
    }

    @PatchMapping("/{id}/activate")
    public TruckResponse activateTruck(
            @AuthenticationPrincipal UserPrincipal principal,
            @PathVariable UUID id
    ) {
        return truckService.activateTruck(principal.getId(), id);
    }
}
