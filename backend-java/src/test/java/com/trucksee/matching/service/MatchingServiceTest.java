package com.trucksee.matching.service;

import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.config.MatchingProperties;
import com.trucksee.load.domain.Load;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.matching.dto.MatchingCandidatesResponse;
import com.trucksee.matching.repository.CandidateDriverProjection;
import com.trucksee.matching.repository.MatchingRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class MatchingServiceTest {

    @Mock
    private MatchingRepository matchingRepository;

    @Mock
    private LoadRepository loadRepository;

    @Mock
    private CompanyRepository companyRepository;

    private MatchingService matchingService;
    private MatchingProperties properties;

    @BeforeEach
    void setUp() {
        properties = new MatchingProperties(
                50.0,
                100.0,
                200.0,
                15,
                0.65,
                0.35,
                4.0,
                5,
                15
        );
        matchingService = new MatchingService(
                matchingRepository,
                loadRepository,
                companyRepository,
                properties
        );
    }

    @Test
    void higherReputationOutranksSlightlyCloserDriver() {
        // Radio de búsqueda: 50 km
        double maxRadiusMeters = 50_000.0;

        // Chofer A: más cerca (5 km) pero mala reputación (2.0 estrellas en 10 viajes)
        MatchingService.ScoreBreakdown closerLowRating =
                matchingService.computeScore(5_000.0, maxRadiusMeters, 2.0, 10);

        // Chofer B: un poco más lejos (10 km) pero excelente reputación (4.95 estrellas en 30 viajes)
        MatchingService.ScoreBreakdown fartherHighRating =
                matchingService.computeScore(10_000.0, maxRadiusMeters, 4.95, 30);

        assertThat(fartherHighRating.matchScore()).isGreaterThan(closerLowRating.matchScore());
        assertThat(fartherHighRating.bayesianRating()).isGreaterThan(4.8);
        assertThat(closerLowRating.bayesianRating()).isLessThan(3.0);
    }

    @Test
    void bayesianSmoothingAvoidsSingleFiveStarReviewBeatingProvenVeteran() {
        double maxRadiusMeters = 50_000.0;

        // Chofer novato con 1 sola reseña de 5.0
        MatchingService.ScoreBreakdown rookie =
                matchingService.computeScore(10_000.0, maxRadiusMeters, 5.0, 1);

        // Chofer veterano con 40 reseñas de 4.9 a la misma distancia
        MatchingService.ScoreBreakdown veteran =
                matchingService.computeScore(10_000.0, maxRadiusMeters, 4.9, 40);

        // Chofer nuevo sin reseñas (0 viajes) recibe prior m=4.0
        MatchingService.ScoreBreakdown brandNew =
                matchingService.computeScore(10_000.0, maxRadiusMeters, 0.0, 0);

        assertThat(veteran.matchScore()).isGreaterThan(rookie.matchScore());
        assertThat(brandNew.bayesianRating()).isEqualTo(4.0);
    }

    @Test
    void expandsSearchRadiusProgressivelyAndRanksByScoreDescending() {
        UUID userId = UUID.randomUUID();
        UUID companyId = UUID.randomUUID();
        UUID loadId = UUID.randomUUID();

        Company company = new Company();
        ReflectionTestUtils.setField(company, "id", companyId);
        Load load = new Load();
        ReflectionTestUtils.setField(load, "id", loadId);

        when(companyRepository.findByUserId(userId)).thenReturn(Optional.of(company));
        when(loadRepository.findByIdAndCompanyId(loadId, companyId)).thenReturn(Optional.of(load));

        // 50 km vacío -> expande automáticamente a 100 km
        when(matchingRepository.findCompatibleCandidatesWithinRadius(eq(loadId), any(), eq(50_000.0)))
                .thenReturn(List.of());

        CandidateDriverProjection closerLow = stubProjection(
                "Pedro", "Cercano", new BigDecimal("2.00"), 12, 55_000.0);
        CandidateDriverProjection fartherTop = stubProjection(
                "Laura", "Estrella", new BigDecimal("4.95"), 30, 62_000.0);

        when(matchingRepository.findCompatibleCandidatesWithinRadius(eq(loadId), any(), eq(100_000.0)))
                .thenReturn(List.of(closerLow, fartherTop));

        MatchingCandidatesResponse response =
                matchingService.findCandidatesForCompanyLoad(userId, loadId, 10);

        assertThat(response.searchRadiusKm()).isEqualTo(100.0);
        assertThat(response.candidates()).hasSize(2);
        assertThat(response.candidates().get(0).driverName()).isEqualTo("Laura Estrella");
        assertThat(response.candidates().get(1).driverName()).isEqualTo("Pedro Cercano");
    }

    private CandidateDriverProjection stubProjection(
            String firstName,
            String lastName,
            BigDecimal ratingAvg,
            int ratingCount,
            double distanceMeters
    ) {
        UUID driverId = UUID.randomUUID();
        UUID truckId = UUID.randomUUID();
        return new CandidateDriverProjection() {
            @Override public UUID getDriverId() { return driverId; }
            @Override public String getFirstName() { return firstName; }
            @Override public String getLastName() { return lastName; }
            @Override public BigDecimal getRatingAvg() { return ratingAvg; }
            @Override public Integer getRatingCount() { return ratingCount; }
            @Override public UUID getTruckId() { return truckId; }
            @Override public String getPlateNumber() { return "AE123BC"; }
            @Override public String getBrand() { return "Scania"; }
            @Override public String getModel() { return "R450"; }
            @Override public String getCargoType() { return "REFRIGERATED"; }
            @Override public BigDecimal getMaxWeightKg() { return new BigDecimal("28000"); }
            @Override public BigDecimal getMaxVolumeM3() { return new BigDecimal("85"); }
            @Override public Double getDistanceMeters() { return distanceMeters; }
            @Override public Double getDriverLat() { return -34.50; }
            @Override public Double getDriverLng() { return -58.80; }
        };
    }
}
