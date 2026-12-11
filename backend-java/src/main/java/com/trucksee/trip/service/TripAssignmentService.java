package com.trucksee.trip.service;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.common.exception.ConflictException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.config.MatchingProperties;
import com.trucksee.driver.domain.AvailabilityStatus;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.matching.dto.MatchingCandidatesResponse;
import com.trucksee.matching.repository.MatchingRepository;
import com.trucksee.matching.repository.OpenOfferLoadProjection;
import com.trucksee.matching.service.MatchingService;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.trip.dto.DriverOfferResponse;
import com.trucksee.trip.dto.OfferResultResponse;
import com.trucksee.trip.dto.SendOfferRequest;
import com.trucksee.trip.dto.TripResponse;
import com.trucksee.trip.repository.TripRepository;
import com.trucksee.truck.domain.Truck;
import com.trucksee.truck.repository.TruckRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.UUID;

@Service
public class TripAssignmentService {

    private static final int DEFAULT_OFFER_TTL_MINUTES = 30;

    private final LoadRepository loadRepository;
    private final CompanyRepository companyRepository;
    private final DriverRepository driverRepository;
    private final TruckRepository truckRepository;
    private final TripRepository tripRepository;
    private final MatchingRepository matchingRepository;
    private final MatchingService matchingService;
    private final MatchingProperties matchingProperties;

    public TripAssignmentService(
            LoadRepository loadRepository,
            CompanyRepository companyRepository,
            DriverRepository driverRepository,
            TruckRepository truckRepository,
            TripRepository tripRepository,
            MatchingRepository matchingRepository,
            MatchingService matchingService,
            MatchingProperties matchingProperties
    ) {
        this.loadRepository = loadRepository;
        this.companyRepository = companyRepository;
        this.driverRepository = driverRepository;
        this.truckRepository = truckRepository;
        this.tripRepository = tripRepository;
        this.matchingRepository = matchingRepository;
        this.matchingService = matchingService;
        this.matchingProperties = matchingProperties;
    }

    @Transactional
    public OfferResultResponse sendOfferOrOpenMatching(
            UUID companyUserId,
            UUID loadId,
            SendOfferRequest request
    ) {
        Company company = companyRepository.findByUserId(companyUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
        Load load = loadRepository.findByIdForUpdate(loadId)
                .filter(l -> l.getCompany().getId().equals(company.getId()))
                .orElseThrow(() -> new ResourceNotFoundException("Carga no encontrada"));

        if (load.getStatus() != LoadStatus.PUBLISHED && load.getStatus() != LoadStatus.MATCHING) {
            throw new ConflictException("La carga ya no admite ofertas en estado " + load.getStatus());
        }

        // Liberar oferta vencida si existiera
        Optional<Trip> existingActive = tripRepository.findActiveByLoadId(load.getId(), TripStatus.ACTIVE_STATUSES);
        if (existingActive.isPresent()) {
            Trip activeTrip = existingActive.get();
            if (isExpiredOffer(activeTrip)) {
                activeTrip.setStatus(TripStatus.CANCELLED);
                tripRepository.saveAndFlush(activeTrip);
            } else {
                throw new ConflictException("La carga ya tiene una oferta o asignación activa");
            }
        }

        boolean isBroadcast = request == null
                || Boolean.TRUE.equals(request.broadcastToTopN())
                || request.driverId() == null;

        if (isBroadcast) {
            load.setStatus(LoadStatus.MATCHING);
            loadRepository.save(load);
            MatchingCandidatesResponse candidates = matchingService.findCandidatesInternal(load.getId(), null);
            return new OfferResultResponse(
                    "OPEN_TOP_N",
                    load.getStatus(),
                    null,
                    candidates.totalCandidates()
            );
        }

        Driver driver = driverRepository.findById(request.driverId())
                .orElseThrow(() -> new ResourceNotFoundException("Chofer candidato no encontrado"));

        if (driver.getAvailabilityStatus() != AvailabilityStatus.AVAILABLE) {
            throw new ConflictException("El chofer seleccionado ya no está disponible");
        }

        Truck activeTruck = truckRepository.findByDriverIdAndActiveTrue(driver.getId())
                .orElseThrow(() -> new ConflictException("El chofer seleccionado no tiene camión activo"));

        validateTruckCompatibility(activeTruck, load);

        int ttlMinutes = (request.expiresInMinutes() != null && request.expiresInMinutes() > 0)
                ? request.expiresInMinutes()
                : DEFAULT_OFFER_TTL_MINUTES;

        Trip offerTrip = new Trip();
        offerTrip.setLoad(load);
        offerTrip.setDriver(driver);
        offerTrip.setTruck(activeTruck);
        offerTrip.setAgreedPrice(load.getOfferedPrice());
        offerTrip.setStatus(TripStatus.OFFERED);
        offerTrip.setOfferExpiresAt(Instant.now().plus(ttlMinutes, ChronoUnit.MINUTES));

        load.setStatus(LoadStatus.MATCHING);
        loadRepository.save(load);
        Trip savedTrip = tripRepository.save(offerTrip);

        return new OfferResultResponse(
                "DIRECTED",
                load.getStatus(),
                TripResponse.from(savedTrip),
                1
        );
    }

    @Transactional(readOnly = true)
    public List<DriverOfferResponse> listOffersForDriver(UUID driverUserId) {
        Driver driver = driverRepository.findByUserId(driverUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));

        Map<UUID, DriverOfferResponse> offersByLoadId = new LinkedHashMap<>();

        // 1. Ofertas dirigidas vigentes al chofer
        List<Trip> directedTrips = tripRepository.findAllByDriverIdAndStatusWithDetails(
                driver.getId(),
                TripStatus.OFFERED
        );
        for (Trip trip : directedTrips) {
            if (isExpiredOffer(trip)) {
                continue;
            }
            Load load = trip.getLoad();
            Double distMeters = matchingRepository.computeDistanceMeters(driver.getId(), load.getId());
            offersByLoadId.put(load.getId(), toDriverOffer(load, trip.getId(), "DIRECTED", distMeters, trip.getOfferExpiresAt()));
        }

        // 2. Cargas abiertas en modo MATCHING compatibles por camión y radio máximo
        if (driver.getAvailabilityStatus() == AvailabilityStatus.AVAILABLE
                && driver.getCurrentLocation() != null
                && truckRepository.existsByDriverIdAndActiveTrue(driver.getId())) {
            List<OpenOfferLoadProjection> openLoads = matchingRepository.findOpenMatchingLoadsForDriver(
                    driver.getId(),
                    matchingProperties.maxRadiusKm() * 1000.0
            );
            if (!openLoads.isEmpty()) {
                List<UUID> loadIds = openLoads.stream().map(OpenOfferLoadProjection::getLoadId).toList();
                Map<UUID, Load> loadsMap = new LinkedHashMap<>();
                for (Load l : loadRepository.findAllById(loadIds)) {
                    loadsMap.put(l.getId(), l);
                }
                for (OpenOfferLoadProjection proj : openLoads) {
                    if (offersByLoadId.containsKey(proj.getLoadId())) {
                        continue;
                    }
                    Load load = loadsMap.get(proj.getLoadId());
                    if (load != null) {
                        offersByLoadId.put(
                                load.getId(),
                                toDriverOffer(load, null, "OPEN_TOP_N", proj.getDistanceMeters(), null)
                        );
                    }
                }
            }
        }

        return new ArrayList<>(offersByLoadId.values());
    }

    @Transactional
    public TripResponse acceptLoad(UUID driverUserId, UUID loadId) {
        Driver driver = driverRepository.findByUserId(driverUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));

        if (driver.getAvailabilityStatus() != AvailabilityStatus.AVAILABLE) {
            throw new ConflictException("Debés estar en estado AVAILABLE para aceptar un viaje");
        }

        Truck activeTruck = truckRepository.findByDriverIdAndActiveTrue(driver.getId())
                .orElseThrow(() -> new ConflictException("Necesitás un camión activo para aceptar un viaje"));

        // Lock pesimista sobre la carga para serializar aceptaciones concurrentes
        Load load = loadRepository.findByIdForUpdate(loadId)
                .orElseThrow(() -> new ResourceNotFoundException("Carga no encontrada"));

        if (load.getStatus() != LoadStatus.PUBLISHED && load.getStatus() != LoadStatus.MATCHING) {
            throw new ConflictException("La carga ya fue asignada o no está disponible");
        }

        validateTruckCompatibility(activeTruck, load);

        Optional<Trip> existingActive = tripRepository.findActiveByLoadId(load.getId(), TripStatus.ACTIVE_STATUSES);
        Trip tripToAccept;

        if (existingActive.isPresent()) {
            Trip current = existingActive.get();
            if (current.getStatus() == TripStatus.OFFERED
                    && current.getDriver().getId().equals(driver.getId())
                    && !isExpiredOffer(current)) {
                tripToAccept = current;
            } else if (isExpiredOffer(current)) {
                current.setStatus(TripStatus.CANCELLED);
                tripRepository.saveAndFlush(current);
                tripToAccept = buildNewTrip(load, driver, activeTruck);
            } else {
                throw new ConflictException("Esta carga ya fue tomada o reservada por otro chofer");
            }
        } else {
            tripToAccept = buildNewTrip(load, driver, activeTruck);
        }

        Instant now = Instant.now();
        tripToAccept.setTruck(activeTruck);
        tripToAccept.setStatus(TripStatus.ACCEPTED);
        tripToAccept.setAcceptedAt(now);

        load.setStatus(LoadStatus.ASSIGNED);
        driver.setAvailabilityStatus(AvailabilityStatus.ON_TRIP);

        loadRepository.save(load);
        driverRepository.save(driver);
        Trip savedTrip = tripRepository.save(tripToAccept);

        return TripResponse.from(savedTrip);
    }

    @Transactional(readOnly = true)
    public List<TripResponse> getActiveTripsForDriver(UUID driverUserId) {
        Driver driver = driverRepository.findByUserId(driverUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));
        return tripRepository.findActiveTripsForDriver(driver.getId())
                .stream()
                .map(TripResponse::from)
                .toList();
    }

    private Trip buildNewTrip(Load load, Driver driver, Truck truck) {
        Trip trip = new Trip();
        trip.setLoad(load);
        trip.setDriver(driver);
        trip.setTruck(truck);
        trip.setAgreedPrice(load.getOfferedPrice());
        return trip;
    }

    private boolean isExpiredOffer(Trip trip) {
        return trip.getStatus() == TripStatus.OFFERED
                && trip.getOfferExpiresAt() != null
                && trip.getOfferExpiresAt().isBefore(Instant.now());
    }

    private void validateTruckCompatibility(Truck truck, Load load) {
        if (truck.getCargoType() != load.getRequiredCargoType()) {
            throw new IllegalArgumentException(
                    "Tu camión activo (" + truck.getCargoType() + ") no es compatible con "
                            + load.getRequiredCargoType());
        }
        if (truck.getMaxWeightKg().compareTo(load.getWeightKg()) < 0) {
            throw new IllegalArgumentException(
                    "El peso de la carga supera la capacidad máxima de tu camión activo");
        }
        if (load.getVolumeM3() != null
                && truck.getMaxVolumeM3() != null
                && truck.getMaxVolumeM3().compareTo(load.getVolumeM3()) < 0) {
            throw new IllegalArgumentException(
                    "El volumen de la carga supera la capacidad máxima de tu camión activo");
        }
    }

    private DriverOfferResponse toDriverOffer(
            Load load,
            UUID tripId,
            String offerType,
            Double distanceMeters,
            Instant offerExpiresAt
    ) {
        Double distKm = distanceMeters != null
                ? BigDecimal.valueOf(distanceMeters / 1000.0).setScale(2, RoundingMode.HALF_UP).doubleValue()
                : null;
        return new DriverOfferResponse(
                load.getId(),
                tripId,
                offerType,
                load.getTitle(),
                load.getDescription(),
                load.getRequiredCargoType(),
                load.getWeightKg(),
                load.getVolumeM3(),
                load.getOriginAddress(),
                new CoordinatesDto(load.getOriginLocation().getY(), load.getOriginLocation().getX()),
                load.getDestinationAddress(),
                new CoordinatesDto(load.getDestinationLocation().getY(), load.getDestinationLocation().getX()),
                load.getPickupWindowStart(),
                load.getPickupWindowEnd(),
                load.getOfferedPrice(),
                load.getCurrency(),
                distKm,
                offerExpiresAt
        );
    }
}
