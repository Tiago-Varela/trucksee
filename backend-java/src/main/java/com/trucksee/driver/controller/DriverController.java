package com.trucksee.driver.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.driver.dto.DriverProfileDto;
import com.trucksee.driver.dto.UpdateAvailabilityRequest;
import com.trucksee.driver.dto.UpdateDriverProfileRequest;
import com.trucksee.driver.service.DriverService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PatchMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/drivers")
@PreAuthorize("hasRole('DRIVER')")
public class DriverController {

    private final DriverService driverService;

    public DriverController(DriverService driverService) {
        this.driverService = driverService;
    }

    @GetMapping("/me")
    public DriverProfileDto getMyProfile(@AuthenticationPrincipal UserPrincipal principal) {
        return driverService.getMyProfile(principal.getId());
    }

    @PutMapping("/me")
    public DriverProfileDto updateMyProfile(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody UpdateDriverProfileRequest request
    ) {
        return driverService.updateMyProfile(principal.getId(), request);
    }

    @PatchMapping("/me/availability")
    public DriverProfileDto updateAvailability(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody UpdateAvailabilityRequest request
    ) {
        return driverService.updateAvailability(principal.getId(), request);
    }

    @PatchMapping("/me/location")
    public DriverProfileDto updateLocation(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody CoordinatesDto coordinates
    ) {
        return driverService.updateLocation(principal.getId(), coordinates);
    }
}
