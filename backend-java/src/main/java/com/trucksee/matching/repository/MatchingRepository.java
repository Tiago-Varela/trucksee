package com.trucksee.matching.repository;

import com.trucksee.driver.domain.Driver;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.Repository;
import org.springframework.data.repository.query.Param;

import java.time.Instant;
import java.util.List;
import java.util.UUID;

public interface MatchingRepository extends Repository<Driver, UUID> {

    @Query(value = """
            SELECT
                d.id AS driverId,
                d.first_name AS firstName,
                d.last_name AS lastName,
                d.rating_avg AS ratingAvg,
                d.rating_count AS ratingCount,
                t.id AS truckId,
                t.plate_number AS plateNumber,
                t.brand AS brand,
                t.model AS model,
                t.cargo_type AS cargoType,
                t.max_weight_kg AS maxWeightKg,
                t.max_volume_m3 AS maxVolumeM3,
                ST_Distance(d.current_location, l.origin_location) AS distanceMeters,
                ST_Y(d.current_location::geometry) AS driverLat,
                ST_X(d.current_location::geometry) AS driverLng
            FROM drivers d
            INNER JOIN users u ON u.id = d.user_id
            INNER JOIN trucks t ON t.driver_id = d.id AND t.is_active = TRUE
            INNER JOIN loads l ON l.id = :loadId
            WHERE u.is_active = TRUE
              AND d.availability_status = 'AVAILABLE'
              AND d.current_location IS NOT NULL
              AND d.last_location_updated_at >= :freshSince
              AND t.cargo_type = l.required_cargo_type
              AND t.max_weight_kg >= l.weight_kg
              AND (l.volume_m3 IS NULL OR t.max_volume_m3 IS NULL OR t.max_volume_m3 >= l.volume_m3)
              AND ST_DWithin(d.current_location, l.origin_location, :radiusMeters)
              AND NOT EXISTS (
                  SELECT 1 FROM trips tr
                  WHERE tr.load_id = l.id
                    AND tr.driver_id = d.id
                    AND tr.status = 'REJECTED'
              )
            """, nativeQuery = true)
    List<CandidateDriverProjection> findCompatibleCandidatesWithinRadius(
            @Param("loadId") UUID loadId,
            @Param("freshSince") Instant freshSince,
            @Param("radiusMeters") double radiusMeters
    );

    @Query(value = """
            SELECT
                l.id AS loadId,
                ST_Distance(d.current_location, l.origin_location) AS distanceMeters
            FROM loads l
            INNER JOIN drivers d ON d.id = :driverId
            INNER JOIN trucks t ON t.driver_id = d.id AND t.is_active = TRUE
            WHERE l.status = 'MATCHING'
              AND t.cargo_type = l.required_cargo_type
              AND t.max_weight_kg >= l.weight_kg
              AND (l.volume_m3 IS NULL OR t.max_volume_m3 IS NULL OR t.max_volume_m3 >= l.volume_m3)
              AND d.current_location IS NOT NULL
              AND ST_DWithin(d.current_location, l.origin_location, :maxRadiusMeters)
              AND NOT EXISTS (
                  SELECT 1 FROM trips tr
                  WHERE tr.load_id = l.id
                    AND tr.status IN ('OFFERED', 'ACCEPTED', 'EN_ROUTE_TO_PICKUP', 'AT_PICKUP', 'IN_TRANSIT', 'AT_DROPOFF')
                    AND (tr.status <> 'OFFERED' OR tr.offer_expires_at IS NULL OR tr.offer_expires_at > NOW())
              )
              AND NOT EXISTS (
                  SELECT 1 FROM trips tr
                  WHERE tr.load_id = l.id
                    AND tr.driver_id = d.id
                    AND tr.status = 'REJECTED'
              )
            ORDER BY distanceMeters ASC
            """, nativeQuery = true)
    List<OpenOfferLoadProjection> findOpenMatchingLoadsForDriver(
            @Param("driverId") UUID driverId,
            @Param("maxRadiusMeters") double maxRadiusMeters
    );

    @Query(value = """
            SELECT ST_Distance(d.current_location, l.origin_location)
            FROM drivers d, loads l
            WHERE d.id = :driverId
              AND l.id = :loadId
              AND d.current_location IS NOT NULL
            """, nativeQuery = true)
    Double computeDistanceMeters(
            @Param("driverId") UUID driverId,
            @Param("loadId") UUID loadId
    );
}
