package com.trucksee.rating.service;

import com.trucksee.auth.domain.User;
import com.trucksee.auth.domain.UserRole;
import com.trucksee.common.exception.ConflictException;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.rating.domain.Rating;
import com.trucksee.rating.dto.CreateRatingRequest;
import com.trucksee.rating.dto.RatingResponse;
import com.trucksee.rating.repository.RatingRepository;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.trip.repository.TripRepository;
import com.trucksee.truck.domain.Truck;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class RatingServiceTest {

    @Mock private RatingRepository ratingRepository;
    @Mock private TripRepository tripRepository;
    @Mock private DriverRepository driverRepository;
    @Mock private CompanyRepository companyRepository;

    private RatingService ratingService;
    private UUID companyUserId;
    private UUID driverUserId;
    private UUID tripId;
    private Company company;
    private Driver driver;
    private Trip trip;

    @BeforeEach
    void setUp() {
        ratingService = new RatingService(
                ratingRepository,
                tripRepository,
                driverRepository,
                companyRepository
        );

        companyUserId = UUID.randomUUID();
        driverUserId = UUID.randomUUID();
        tripId = UUID.randomUUID();

        User companyUser = new User();
        ReflectionTestUtils.setField(companyUser, "id", companyUserId);
        companyUser.setRole(UserRole.COMPANY);

        User driverUser = new User();
        ReflectionTestUtils.setField(driverUser, "id", driverUserId);
        driverUser.setRole(UserRole.DRIVER);

        company = new Company();
        ReflectionTestUtils.setField(company, "id", UUID.randomUUID());
        company.setUser(companyUser);
        company.setBusinessName("Logística Sur S.A.");

        driver = new Driver();
        ReflectionTestUtils.setField(driver, "id", UUID.randomUUID());
        driver.setUser(driverUser);
        driver.setFirstName("Martín");
        driver.setLastName("Sosa");

        Truck truck = new Truck();
        ReflectionTestUtils.setField(truck, "id", UUID.randomUUID());
        truck.setDriver(driver);
        truck.setPlateNumber("AE123BC");

        Load load = new Load();
        ReflectionTestUtils.setField(load, "id", UUID.randomUUID());
        load.setCompany(company);
        load.setTitle("Flete Pilar - Rosario");

        trip = new Trip();
        ReflectionTestUtils.setField(trip, "id", tripId);
        trip.setLoad(load);
        trip.setDriver(driver);
        trip.setTruck(truck);
        trip.setStatus(TripStatus.COMPLETED);
    }

    @Test
    void companyRatingDriverRecalculatesExactDriverAverageAndCount() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));
        when(ratingRepository.existsByTripIdAndReviewerUserId(tripId, companyUserId)).thenReturn(false);
        when(ratingRepository.saveAndFlush(any(Rating.class))).thenAnswer(inv -> {
            Rating r = inv.getArgument(0);
            ReflectionTestUtils.setField(r, "id", UUID.randomUUID());
            return r;
        });
        when(driverRepository.findByIdForUpdate(driver.getId())).thenReturn(Optional.of(driver));
        // Simula 3 calificaciones acumuladas: 5 + 4 + 5 = 14 -> promedio exacto 4.67
        when(ratingRepository.countByReviewedUserId(driverUserId)).thenReturn(3L);
        when(ratingRepository.sumScoresByReviewedUserId(driverUserId)).thenReturn(14L);

        RatingResponse response = ratingService.submitRating(
                companyUserId,
                tripId,
                new CreateRatingRequest(5, "Excelente puntualidad y cuidado de carga")
        );

        assertThat(response.score()).isEqualTo(5);
        assertThat(response.reviewerRole()).isEqualTo(UserRole.COMPANY);
        assertThat(driver.getRatingCount()).isEqualTo(3);
        assertThat(driver.getRatingAvg()).isEqualByComparingTo(new BigDecimal("4.67"));
        verify(driverRepository).save(driver);
    }

    @Test
    void driverRatingCompanyRecalculatesExactCompanyAverageAndCount() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));
        when(ratingRepository.existsByTripIdAndReviewerUserId(tripId, driverUserId)).thenReturn(false);
        when(ratingRepository.saveAndFlush(any(Rating.class))).thenAnswer(inv -> {
            Rating r = inv.getArgument(0);
            ReflectionTestUtils.setField(r, "id", UUID.randomUUID());
            return r;
        });
        when(companyRepository.findByIdForUpdate(company.getId())).thenReturn(Optional.of(company));
        // Simula 2 calificaciones: 5 + 4 = 9 -> 4.50
        when(ratingRepository.countByReviewedUserId(companyUserId)).thenReturn(2L);
        when(ratingRepository.sumScoresByReviewedUserId(companyUserId)).thenReturn(9L);

        RatingResponse response = ratingService.submitRating(
                driverUserId,
                tripId,
                new CreateRatingRequest(4, "Descarga rápida en depósito")
        );

        assertThat(response.score()).isEqualTo(4);
        assertThat(response.reviewerRole()).isEqualTo(UserRole.DRIVER);
        assertThat(company.getRatingCount()).isEqualTo(2);
        assertThat(company.getRatingAvg()).isEqualByComparingTo(new BigDecimal("4.50"));
        verify(companyRepository).save(company);
    }

    @Test
    void rejectsDuplicateRatingWithConflict409() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));
        when(ratingRepository.existsByTripIdAndReviewerUserId(tripId, companyUserId)).thenReturn(true);

        assertThatThrownBy(() -> ratingService.submitRating(
                companyUserId,
                tripId,
                new CreateRatingRequest(5, "Repetida")
        )).isInstanceOf(ConflictException.class);
    }

    @Test
    void rejectsRatingWhenTripNotCompleted() {
        trip.setStatus(TripStatus.IN_TRANSIT);
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));

        assertThatThrownBy(() -> ratingService.submitRating(
                companyUserId,
                tripId,
                new CreateRatingRequest(5, "Todavía en viaje")
        )).isInstanceOf(ConflictException.class);
    }

    @Test
    void rejectsRatingFromForeignUserWithAccessDenied() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));

        assertThatThrownBy(() -> ratingService.submitRating(
                UUID.randomUUID(),
                tripId,
                new CreateRatingRequest(5, "Intruso")
        )).isInstanceOf(AccessDeniedException.class);
    }
}
