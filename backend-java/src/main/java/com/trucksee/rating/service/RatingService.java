package com.trucksee.rating.service;

import com.trucksee.auth.domain.User;
import com.trucksee.auth.domain.UserRole;
import com.trucksee.common.exception.ConflictException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.rating.domain.Rating;
import com.trucksee.rating.dto.CreateRatingRequest;
import com.trucksee.rating.dto.RatingResponse;
import com.trucksee.rating.dto.TripHistoryItemResponse;
import com.trucksee.rating.dto.TripRatingsSummaryResponse;
import com.trucksee.rating.repository.RatingRepository;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.trip.repository.TripRepository;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.List;
import java.util.Map;
import java.util.UUID;
import java.util.stream.Collectors;

@Service
public class RatingService {

    private final RatingRepository ratingRepository;
    private final TripRepository tripRepository;
    private final DriverRepository driverRepository;
    private final CompanyRepository companyRepository;

    public RatingService(
            RatingRepository ratingRepository,
            TripRepository tripRepository,
            DriverRepository driverRepository,
            CompanyRepository companyRepository
    ) {
        this.ratingRepository = ratingRepository;
        this.tripRepository = tripRepository;
        this.driverRepository = driverRepository;
        this.companyRepository = companyRepository;
    }

    @Transactional
    public RatingResponse submitRating(UUID requesterUserId, UUID tripId, CreateRatingRequest request) {
        Trip trip = tripRepository.findByIdWithFullDetails(tripId)
                .orElseThrow(() -> new ResourceNotFoundException("Viaje no encontrado"));

        if (trip.getStatus() != TripStatus.COMPLETED) {
            throw new ConflictException(
                    "Solo se pueden calificar viajes completados (estado actual: " + trip.getStatus() + ")");
        }

        User companyUser = trip.getLoad().getCompany().getUser();
        User driverUser = trip.getDriver().getUser();

        boolean isCompany = companyUser.getId().equals(requesterUserId);
        boolean isDriver = driverUser.getId().equals(requesterUserId);
        if (!isCompany && !isDriver) {
            throw new AccessDeniedException("Solo la empresa o el chofer del viaje pueden calificarlo");
        }

        if (ratingRepository.existsByTripIdAndReviewerUserId(trip.getId(), requesterUserId)) {
            throw new ConflictException("Ya calificaste este viaje anteriormente");
        }

        Rating rating = new Rating();
        rating.setTrip(trip);
        rating.setReviewerUser(isCompany ? companyUser : driverUser);
        rating.setReviewedUser(isCompany ? driverUser : companyUser);
        rating.setReviewerRole(isCompany ? UserRole.COMPANY : UserRole.DRIVER);
        rating.setScore(request.score().shortValue());
        rating.setComment(trimToNull(request.comment()));

        Rating saved = ratingRepository.saveAndFlush(rating);

        if (isCompany) {
            recalculateDriverReputation(trip.getDriver().getId(), driverUser.getId());
        } else {
            recalculateCompanyReputation(trip.getLoad().getCompany().getId(), companyUser.getId());
        }

        return RatingResponse.from(saved);
    }

    @Transactional(readOnly = true)
    public TripRatingsSummaryResponse getTripRatings(UUID requesterUserId, UUID tripId) {
        Trip trip = tripRepository.findByIdWithFullDetails(tripId)
                .orElseThrow(() -> new ResourceNotFoundException("Viaje no encontrado"));

        assertParticipantAccess(trip, requesterUserId);

        List<Rating> ratings = ratingRepository.findAllByTripIdOrderByCreatedAtAsc(trip.getId());
        boolean alreadyRated = ratings.stream()
                .anyMatch(r -> r.getReviewerUser().getId().equals(requesterUserId));
        boolean canRate = trip.getStatus() == TripStatus.COMPLETED && !alreadyRated;

        return new TripRatingsSummaryResponse(
                trip.getId(),
                canRate,
                alreadyRated,
                ratings.stream().map(RatingResponse::from).toList()
        );
    }

    @Transactional(readOnly = true)
    public List<TripHistoryItemResponse> getTripHistory(UUID requesterUserId, UserRole role) {
        List<Trip> completedTrips;
        if (role == UserRole.COMPANY) {
            Company company = companyRepository.findByUserId(requesterUserId)
                    .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
            completedTrips = tripRepository.findCompletedTripsForCompany(company.getId());
        } else if (role == UserRole.DRIVER) {
            Driver driver = driverRepository.findByUserId(requesterUserId)
                    .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));
            completedTrips = tripRepository.findCompletedTripsForDriver(driver.getId());
        } else {
            return List.of();
        }

        if (completedTrips.isEmpty()) {
            return List.of();
        }

        List<UUID> tripIds = completedTrips.stream().map(Trip::getId).toList();
        Map<UUID, List<Rating>> ratingsByTrip = ratingRepository.findAllByTripIdIn(tripIds)
                .stream()
                .collect(Collectors.groupingBy(r -> r.getTrip().getId()));

        return completedTrips.stream()
                .map(trip -> toHistoryItem(trip, requesterUserId, ratingsByTrip.getOrDefault(trip.getId(), List.of())))
                .toList();
    }

    @Transactional(readOnly = true)
    public TripHistoryItemResponse getCompletedTripByLoadId(UUID requesterUserId, UUID loadId) {
        List<Trip> trips = tripRepository.findCompletedByLoadId(loadId);
        if (trips.isEmpty()) {
            throw new ResourceNotFoundException("No se encontró un viaje completado para esa carga");
        }
        Trip trip = trips.get(0);
        assertParticipantAccess(trip, requesterUserId);
        List<Rating> ratings = ratingRepository.findAllByTripIdOrderByCreatedAtAsc(trip.getId());
        return toHistoryItem(trip, requesterUserId, ratings);
    }

    private void recalculateDriverReputation(UUID driverId, UUID driverUserId) {
        Driver lockedDriver = driverRepository.findByIdForUpdate(driverId)
                .orElseThrow(() -> new ResourceNotFoundException("Chofer no encontrado"));
        long count = ratingRepository.countByReviewedUserId(driverUserId);
        long sum = ratingRepository.sumScoresByReviewedUserId(driverUserId);

        lockedDriver.setRatingCount((int) count);
        lockedDriver.setRatingAvg(computeAverage(sum, count));
        driverRepository.save(lockedDriver);
    }

    private void recalculateCompanyReputation(UUID companyId, UUID companyUserId) {
        Company lockedCompany = companyRepository.findByIdForUpdate(companyId)
                .orElseThrow(() -> new ResourceNotFoundException("Empresa no encontrada"));
        long count = ratingRepository.countByReviewedUserId(companyUserId);
        long sum = ratingRepository.sumScoresByReviewedUserId(companyUserId);

        lockedCompany.setRatingCount((int) count);
        lockedCompany.setRatingAvg(computeAverage(sum, count));
        companyRepository.save(lockedCompany);
    }

    private BigDecimal computeAverage(long sum, long count) {
        if (count <= 0) {
            return BigDecimal.ZERO.setScale(2, RoundingMode.HALF_UP);
        }
        return BigDecimal.valueOf(sum)
                .divide(BigDecimal.valueOf(count), 2, RoundingMode.HALF_UP);
    }

    private void assertParticipantAccess(Trip trip, UUID userId) {
        boolean isDriver = trip.getDriver().getUser().getId().equals(userId);
        boolean isCompany = trip.getLoad().getCompany().getUser().getId().equals(userId);
        if (!isDriver && !isCompany) {
            throw new AccessDeniedException("No tenés permisos para consultar este viaje");
        }
    }

    private TripHistoryItemResponse toHistoryItem(
            Trip trip,
            UUID requesterUserId,
            List<Rating> ratings
    ) {
        Rating myRating = ratings.stream()
                .filter(r -> r.getReviewerUser().getId().equals(requesterUserId))
                .findFirst()
                .orElse(null);

        Rating receivedRating = ratings.stream()
                .filter(r -> r.getReviewedUser().getId().equals(requesterUserId))
                .findFirst()
                .orElse(null);

        String driverFullName = (trip.getDriver().getFirstName() + " " + trip.getDriver().getLastName()).trim();

        return new TripHistoryItemResponse(
                trip.getId(),
                trip.getLoad().getId(),
                trip.getLoad().getTitle(),
                trip.getLoad().getCompany().getBusinessName(),
                driverFullName,
                trip.getTruck().getPlateNumber(),
                trip.getLoad().getOriginAddress(),
                trip.getLoad().getDestinationAddress(),
                trip.getAgreedPrice(),
                trip.getLoad().getCurrency(),
                trip.getStatus(),
                trip.getCompletedAt(),
                trip.getStatus() == TripStatus.COMPLETED && myRating == null,
                myRating != null ? (int) myRating.getScore() : null,
                receivedRating != null ? (int) receivedRating.getScore() : null,
                receivedRating != null ? receivedRating.getComment() : null
        );
    }

    private String trimToNull(String value) {
        if (value == null) return null;
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
