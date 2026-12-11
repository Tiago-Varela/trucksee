package com.trucksee.config;

import org.springframework.boot.context.properties.ConfigurationProperties;

@ConfigurationProperties(prefix = "app.matching")
public record MatchingProperties(
        double initialRadiusKm,
        double expandedRadiusKm,
        double maxRadiusKm,
        int locationFreshnessMinutes,
        double distanceWeight,
        double ratingWeight,
        double bayesianPriorMean,
        int bayesianMinVotes,
        int defaultLimit
) {
}
