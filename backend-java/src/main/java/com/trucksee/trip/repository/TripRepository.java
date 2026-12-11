package com.trucksee.trip.repository;

import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.Collection;
import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface TripRepository extends JpaRepository<Trip, UUID> {

    @Query("""
            SELECT t FROM Trip t
            WHERE t.load.id = :loadId
              AND t.status IN :activeStatuses
            """)
    Optional<Trip> findActiveByLoadId(
            @Param("loadId") UUID loadId,
            @Param("activeStatuses") Collection<TripStatus> activeStatuses
    );

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load l
            JOIN FETCH l.company c
            JOIN FETCH c.user
            JOIN FETCH t.driver d
            JOIN FETCH d.user
            JOIN FETCH t.truck
            WHERE t.id = :id
            """)
    Optional<Trip> findByIdWithFullDetails(@Param("id") UUID id);

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load
            JOIN FETCH t.truck
            WHERE t.driver.id = :driverId
              AND t.status = :status
            ORDER BY t.createdAt DESC
            """)
    List<Trip> findAllByDriverIdAndStatusWithDetails(
            @Param("driverId") UUID driverId,
            @Param("status") TripStatus status
    );

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load l
            JOIN FETCH l.company
            JOIN FETCH t.driver
            JOIN FETCH t.truck
            WHERE t.driver.id = :driverId
              AND t.status IN ('ACCEPTED', 'EN_ROUTE_TO_PICKUP', 'AT_PICKUP', 'IN_TRANSIT', 'AT_DROPOFF')
            ORDER BY t.acceptedAt DESC
            """)
    List<Trip> findActiveTripsForDriver(@Param("driverId") UUID driverId);

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load l
            JOIN FETCH l.company
            JOIN FETCH t.driver
            JOIN FETCH t.truck
            WHERE l.company.id = :companyId
              AND t.status IN ('ACCEPTED', 'EN_ROUTE_TO_PICKUP', 'AT_PICKUP', 'IN_TRANSIT', 'AT_DROPOFF')
            ORDER BY t.acceptedAt DESC
            """)
    List<Trip> findActiveTripsForCompany(@Param("companyId") UUID companyId);

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load l
            JOIN FETCH l.company c
            JOIN FETCH c.user
            JOIN FETCH t.driver d
            JOIN FETCH d.user
            JOIN FETCH t.truck
            WHERE d.id = :driverId
              AND t.status = 'COMPLETED'
            ORDER BY t.completedAt DESC
            """)
    List<Trip> findCompletedTripsForDriver(@Param("driverId") UUID driverId);

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load l
            JOIN FETCH l.company c
            JOIN FETCH c.user
            JOIN FETCH t.driver d
            JOIN FETCH d.user
            JOIN FETCH t.truck
            WHERE c.id = :companyId
              AND t.status = 'COMPLETED'
            ORDER BY t.completedAt DESC
            """)
    List<Trip> findCompletedTripsForCompany(@Param("companyId") UUID companyId);

    @Query("""
            SELECT t FROM Trip t
            JOIN FETCH t.load l
            JOIN FETCH l.company c
            JOIN FETCH c.user
            JOIN FETCH t.driver d
            JOIN FETCH d.user
            JOIN FETCH t.truck
            WHERE l.id = :loadId
              AND t.status = 'COMPLETED'
            ORDER BY t.completedAt DESC
            """)
    List<Trip> findCompletedByLoadId(@Param("loadId") UUID loadId);
}
