package com.trucksee.matching.dto;

import java.util.List;
import java.util.UUID;

public record MatchingCandidatesResponse(
        UUID loadId,
        double searchRadiusKm,
        int totalCandidates,
        List<CandidateDriverResponse> candidates
) {
}
