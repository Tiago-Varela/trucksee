package com.trucksee.trip.service;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.common.exception.ConflictException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.common.geo.GeoPointFactory;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.driver.domain.AvailabilityStatus;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripLocationLog;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.trip.dto.TripDetailResponse;
import com.trucksee.trip.dto.TripLocationLogResponse;
import com.trucksee.trip.dto.TripLocationUpdateRequest;
import com.trucksee.trip.dto.TripTrackingEvent;
import com.trucksee.trip.repository.TripLocationLogRepository;
import com.trucksee.trip.repository.TripRepository;
import org.locationtech.jts.geom.Point;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

@Service
public class TripLifecycleService {

    public static final String TRACKING_TOPIC_PREFIX = "/topic/trips/";

    private final TripRepository tripRepository;
    private final TripLocationLogRepository locationLogRepository;
    private final LoadRepository loadRepository;
    private final DriverRepository driverRepository;
    private final CompanyRepository companyRepository;
    private final SimpMessagingTemplate messagingTemplate;

    public TripLifecycleService(
            TripRepository tripRepository,
            TripLocationLogRepository locationLogRepository,
            LoadRepository loadRepository,
            DriverRepository driverRepository,
            CompanyRepository companyRepository,
            SimpMessagingTemplate messagingTemplate
    ) {
        this.tripRepository = tripRepository;
        this.locationLogRepository = locationLogRepository;
        this.loadRepository = loadRepository;
        this.driverRepository = driverRepository;
        this.companyRepository = companyRepository;
        this.messagingTemplate = messagingTemplate;
    }

    @Transactional
    public TripDetailResponse advanceStatus(UUID driverUserId, UUID tripId, TripStatus targetStatus) {
        Trip trip = tripRepository.findByIdWithFullDetails(tripId)
                .orElseThrow(() -> new ResourceNotFoundException("Viaje no encontrado"));

        assertDriverOwnership(trip, driverUserId);

        TripStatus current = trip.getStatus();
        if (current == TripStatus.COMPLETED || current == TripStatus.CANCELLED || current == TripStatus.REJECTED) {
            throw new ConflictException("El viaje ya finalizó en estado " + current);
        }

        if (!current.canTransitionTo(targetStatus)) {
            TripStatus expected = current.nextLifecycleStatus();
            throw new IllegalArgumentException(
                    "Transición inválida de " + current + " a " + targetStatus
                            + (expected != null ? ". El siguiente estado permitido es " + expected : "")
            );
        }

        Instant now = Instant.now();
        Load load = trip.getLoad();
        Driver driver = trip.getDriver();

        trip.setStatus(targetStatus);
        if (targetStatus == TripStatus.IN_TRANSIT) {
            trip.setStartedAt(now);
            load.setStatus(LoadStatus.IN_TRANSIT);
            loadRepository.save(load);
        } else if (targetStatus == TripStatus.COMPLETED) {
            trip.setCompletedAt(now);
            load.setStatus(LoadStatus.DELIVERED);
            driver.setAvailabilityStatus(AvailabilityStatus.AVAILABLE);
            loadRepository.save(load);
            driverRepository.save(driver);
        }

        Trip saved = tripRepository.save(trip);

        Point currentLoc = driver.getCurrentLocation();
        CoordinatesDto coords = currentLoc != null
                ? new CoordinatesDto(currentLoc.getY(), currentLoc.getX())
                : null;

        broadcastTrackingEvent(new TripTrackingEvent(
                "STATUS_CHANGE",
                saved.getId(),
                saved.getStatus(),
                load.getStatus(),
                coords,
                null,
                now
        ));

        return TripDetailResponse.from(saved);
    }

    @Transactional
    public TripLocationLogResponse recordLocation(
            UUID driverUserId,
            UUID tripId,
            TripLocationUpdateRequest request
    ) {
        Trip trip = tripRepository.findByIdWithFullDetails(tripId)
                .orElseThrow(() -> new ResourceNotFoundException("Viaje no encontrado"));

        assertDriverOwnership(trip, driverUserId);

        if (!trip.getStatus().isInProgress()) {
            throw new ConflictException(
                    "Solo se puede enviar telemetría GPS para viajes en curso (estado actual: "
                            + trip.getStatus() + ")");
        }

        Instant now = Instant.now();
        Point point = GeoPointFactory.createPoint(request.latitude(), request.longitude());

        TripLocationLog logEntry = new TripLocationLog();
        logEntry.setTrip(trip);
        logEntry.setLocation(point);
        logEntry.setSpeedKmh(request.speedKmh());
        logEntry.setRecordedAt(now);
        TripLocationLog savedLog = locationLogRepository.save(logEntry);

        Driver driver = trip.getDriver();
        driver.setCurrentLocation(point);
        driver.setLastLocationUpdatedAt(now);
        driverRepository.save(driver);

        broadcastTrackingEvent(new TripTrackingEvent(
                "LOCATION_UPDATE",
                trip.getId(),
                trip.getStatus(),
                trip.getLoad().getStatus(),
                new CoordinatesDto(request.latitude(), request.longitude()),
                request.speedKmh(),
                now
        ));

        return TripLocationLogResponse.from(savedLog);
    }

    @Transactional(readOnly = true)
    public TripDetailResponse getTripDetail(UUID requesterUserId, UUID tripId) {
        Trip trip = tripRepository.findByIdWithFullDetails(tripId)
                .orElseThrow(() -> new ResourceNotFoundException("Viaje no encontrado"));
        assertParticipantAccess(trip, requesterUserId);
        return TripDetailResponse.from(trip);
    }

    @Transactional(readOnly = true)
    public List<TripLocationLogResponse> getTripLocations(UUID requesterUserId, UUID tripId) {
        Trip trip = tripRepository.findByIdWithFullDetails(tripId)
                .orElseThrow(() -> new ResourceNotFoundException("Viaje no encontrado"));
        assertParticipantAccess(trip, requesterUserId);
        return locationLogRepository.findAllByTripIdOrderByRecordedAtAsc(trip.getId())
                .stream()
                .map(TripLocationLogResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<TripDetailResponse> getActiveTripsForDriver(UUID driverUserId) {
        Driver driver = driverRepository.findByUserId(driverUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));
        return tripRepository.findActiveTripsForDriver(driver.getId())
                .stream()
                .map(TripDetailResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public List<TripDetailResponse> getActiveTripsForCompany(UUID companyUserId) {
        Company company = companyRepository.findByUserId(companyUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
        return tripRepository.findActiveTripsForCompany(company.getId())
                .stream()
                .map(TripDetailResponse::from)
                .toList();
    }

    private void assertDriverOwnership(Trip trip, UUID driverUserId) {
        if (!trip.getDriver().getUser().getId().equals(driverUserId)) {
            throw new AccessDeniedException("Solo el chofer asignado puede operar este viaje");
        }
    }

    private void assertParticipantAccess(Trip trip, UUID userId) {
        boolean isDriver = trip.getDriver().getUser().getId().equals(userId);
        boolean isCompany = trip.getLoad().getCompany().getUser().getId().equals(userId);
        if (!isDriver && !isCompany) {
            throw new AccessDeniedException("No tenés permisos para consultar este viaje");
        }
    }

    private void broadcastTrackingEvent(TripTrackingEvent event) {
        messagingTemplate.convertAndSend(
                TRACKING_TOPIC_PREFIX + event.tripId() + "/tracking",
                event
        );
    }
}
