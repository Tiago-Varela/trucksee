package com.trucksee.trip.repository;

import com.trucksee.trip.domain.TripLocationLog;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;
import java.util.UUID;

public interface TripLocationLogRepository extends JpaRepository<TripLocationLog, Long> {

    List<TripLocationLog> findAllByTripIdOrderByRecordedAtAsc(UUID tripId);
}
