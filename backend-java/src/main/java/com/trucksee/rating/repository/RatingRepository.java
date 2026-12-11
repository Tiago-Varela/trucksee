package com.trucksee.rating.repository;

import com.trucksee.rating.domain.Rating;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;
import java.util.UUID;

public interface RatingRepository extends JpaRepository<Rating, UUID> {

    boolean existsByTripIdAndReviewerUserId(UUID tripId, UUID reviewerUserId);

    List<Rating> findAllByTripIdOrderByCreatedAtAsc(UUID tripId);

    List<Rating> findAllByTripIdIn(Collection<UUID> tripIds);

    long countByReviewedUserId(UUID reviewedUserId);

    @Query("SELECT COALESCE(SUM(r.score), 0) FROM Rating r WHERE r.reviewedUser.id = :userId")
    long sumScoresByReviewedUserId(@Param("userId") UUID userId);
}
