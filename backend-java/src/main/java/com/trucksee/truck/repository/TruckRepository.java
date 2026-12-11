package com.trucksee.truck.repository;

import com.trucksee.truck.domain.Truck;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Modifying;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

import java.util.List;
import java.util.Optional;
import java.util.UUID;

public interface TruckRepository extends JpaRepository<Truck, UUID> {

    List<Truck> findAllByDriverIdOrderByActiveDescCreatedAtDesc(UUID driverId);

    Optional<Truck> findByIdAndDriverId(UUID id, UUID driverId);

    boolean existsByPlateNumberIgnoreCase(String plateNumber);

    boolean existsByDriverIdAndActiveTrue(UUID driverId);

    Optional<Truck> findByDriverIdAndActiveTrue(UUID driverId);

    @Modifying(flushAutomatically = true, clearAutomatically = true)
    @Query("UPDATE Truck t SET t.active = false WHERE t.driver.id = :driverId AND t.active = true")
    int deactivateActiveTrucksByDriverId(@Param("driverId") UUID driverId);
}
