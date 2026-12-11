package com.trucksee.trip.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.trip.dto.TripLocationUpdateRequest;
import com.trucksee.trip.service.TripLifecycleService;
import jakarta.validation.Valid;
import org.springframework.messaging.handler.annotation.DestinationVariable;
import org.springframework.messaging.handler.annotation.MessageMapping;
import org.springframework.messaging.handler.annotation.Payload;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.security.core.Authentication;
import org.springframework.stereotype.Controller;

import java.security.Principal;
import java.util.UUID;

@Controller
public class TripTrackingWebSocketController {

    private final TripLifecycleService tripLifecycleService;

    public TripTrackingWebSocketController(TripLifecycleService tripLifecycleService) {
        this.tripLifecycleService = tripLifecycleService;
    }

    @MessageMapping("/trips/{tripId}/location")
    public void handleLocationUpdate(
            @DestinationVariable UUID tripId,
            @Valid @Payload TripLocationUpdateRequest payload,
            Principal principal
    ) {
        if (principal instanceof Authentication auth && auth.getPrincipal() instanceof UserPrincipal userPrincipal) {
            tripLifecycleService.recordLocation(userPrincipal.getId(), tripId, payload);
            return;
        }
        throw new AccessDeniedException("Sesión STOMP no autenticada");
    }
}
