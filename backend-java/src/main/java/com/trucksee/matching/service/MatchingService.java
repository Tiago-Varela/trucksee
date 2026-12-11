package com.trucksee.matching.service;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.config.MatchingProperties;
import com.trucksee.load.domain.Load;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.matching.dto.CandidateDriverResponse;
import com.trucksee.matching.dto.MatchingCandidatesResponse;
import com.trucksee.matching.repository.CandidateDriverProjection;
import com.trucksee.matching.repository.MatchingRepository;
import com.trucksee.truck.domain.CargoType;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Comparator;
import java.util.List;
import java.util.UUID;

@Service
public class MatchingService {

    private final MatchingRepository matchingRepository;
    private final LoadRepository loadRepository;
    private final CompanyRepository companyRepository;
    private final MatchingProperties properties;

    public MatchingService(
            MatchingRepository matchingRepository,
            LoadRepository loadRepository,
            CompanyRepository companyRepository,
            MatchingProperties properties
    ) {
        this.matchingRepository = matchingRepository;
        this.loadRepository = loadRepository;
        this.companyRepository = companyRepository;
        this.properties = properties;
    }

    public record ScoreBreakdown(
            double distanceKm,
            double proximityScore,
            double bayesianRating,
            double ratingScore,
            double matchScore
    ) {
    }

    @Transactional(readOnly = true)
    public MatchingCandidatesResponse findCandidatesForCompanyLoad(
            UUID companyUserId,
            UUID loadId,
            Integer limit
    ) {
        Company company = companyRepository.findByUserId(companyUserId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
        Load load = loadRepository.findByIdAndCompanyId(loadId, company.getId())
                .orElseThrow(() -> new ResourceNotFoundException("Carga no encontrada"));

        return findCandidatesInternal(load.getId(), limit);
    }

    @Transactional(readOnly = true)
    public MatchingCandidatesResponse findCandidatesInternal(UUID loadId, Integer limit) {
        int effectiveLimit = (limit != null && limit > 0) ? Math.min(limit, 50) : properties.defaultLimit();
        Instant freshSince = Instant.now().minus(properties.locationFreshnessMinutes(), ChronoUnit.MINUTES);

        double[] searchRadiiKm = new double[]{
                properties.initialRadiusKm(),
                properties.expandedRadiusKm(),
                properties.maxRadiusKm()
        };

        List<CandidateDriverProjection> rawCandidates = List.of();
        double usedRadiusKm = searchRadiiKm[0];

        for (double radiusKm : searchRadiiKm) {
            usedRadiusKm = radiusKm;
            rawCandidates = matchingRepository.findCompatibleCandidatesWithinRadius(
                    loadId,
                    freshSince,
                    radiusKm * 1000.0
            );
            if (!rawCandidates.isEmpty()) {
                break;
            }
        }

        double maxRadiusMeters = usedRadiusKm * 1000.0;
        List<CandidateDriverResponse> ranked = rawCandidates.stream()
                .map(projection -> toCandidateResponse(projection, maxRadiusMeters))
                .sorted(Comparator
                        .comparingDouble(CandidateDriverResponse::matchScore).reversed()
                        .thenComparingDouble(CandidateDriverResponse::distanceKm))
                .limit(effectiveLimit)
                .toList();

        return new MatchingCandidatesResponse(loadId, usedRadiusKm, ranked.size(), ranked);
    }

    /**
     * Score combinado ponderado:
     * S_dist = 1 - min(d, R_max) / R_max
     * R_bayes = (C * m + rating_avg * rating_count) / (C + rating_count)
     * S_rating = R_bayes / 5.0
     * S_total = w_dist * S_dist + w_rating * S_rating
     */
    public ScoreBreakdown computeScore(
            double distanceMeters,
            double maxRadiusMeters,
            double ratingAvg,
            int ratingCount
    ) {
        double safeRadius = Math.max(maxRadiusMeters, 1.0);
        double clampedDist = Math.max(0.0, Math.min(distanceMeters, safeRadius));
        double proximityScore = 1.0 - (clampedDist / safeRadius);

        int safeCount = Math.max(0, ratingCount);
        double c = properties.bayesianMinVotes();
        double m = properties.bayesianPriorMean();
        double bayesianRating = (c * m + ratingAvg * safeCount) / (c + safeCount);
        double ratingScore = Math.max(0.0, Math.min(1.0, bayesianRating / 5.0));

        double matchScore = properties.distanceWeight() * proximityScore
                + properties.ratingWeight() * ratingScore;

        return new ScoreBreakdown(
                round(distanceMeters / 1000.0, 2),
                round(proximityScore, 4),
                round(bayesianRating, 2),
                round(ratingScore, 4),
                round(matchScore, 4)
        );
    }

    private CandidateDriverResponse toCandidateResponse(
            CandidateDriverProjection p,
            double maxRadiusMeters
    ) {
        double ratingAvg = p.getRatingAvg() != null ? p.getRatingAvg().doubleValue() : 0.0;
        int ratingCount = p.getRatingCount() != null ? p.getRatingCount() : 0;
        double distanceMeters = p.getDistanceMeters() != null ? p.getDistanceMeters() : maxRadiusMeters;

        ScoreBreakdown score = computeScore(distanceMeters, maxRadiusMeters, ratingAvg, ratingCount);
        String fullName = (p.getFirstName() + " " + p.getLastName()).trim();

        return new CandidateDriverResponse(
                p.getDriverId(),
                fullName,
                p.getRatingAvg() != null ? p.getRatingAvg() : BigDecimal.ZERO,
                ratingCount,
                score.bayesianRating(),
                score.distanceKm(),
                score.proximityScore(),
                score.ratingScore(),
                score.matchScore(),
                p.getTruckId(),
                p.getPlateNumber(),
                p.getBrand(),
                p.getModel(),
                CargoType.valueOf(p.getCargoType()),
                p.getMaxWeightKg(),
                new CoordinatesDto(p.getDriverLat(), p.getDriverLng())
        );
    }

    private double round(double value, int scale) {
        return BigDecimal.valueOf(value)
                .setScale(scale, RoundingMode.HALF_UP)
                .doubleValue();
    }
}
