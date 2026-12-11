package com.trucksee.driver.service;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.common.exception.ConflictException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.common.geo.GeoPointFactory;
import com.trucksee.driver.domain.AvailabilityStatus;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.dto.DriverProfileDto;
import com.trucksee.driver.dto.UpdateAvailabilityRequest;
import com.trucksee.driver.dto.UpdateDriverProfileRequest;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.truck.repository.TruckRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.UUID;

@Service
public class DriverService {

    private final DriverRepository driverRepository;
    private final TruckRepository truckRepository;

    public DriverService(DriverRepository driverRepository, TruckRepository truckRepository) {
        this.driverRepository = driverRepository;
        this.truckRepository = truckRepository;
    }

    @Transactional(readOnly = true)
    public DriverProfileDto getMyProfile(UUID userId) {
        Driver driver = findDriverByUserId(userId);
        return DriverProfileDto.from(driver);
    }

    @Transactional
    public DriverProfileDto updateMyProfile(UUID userId, UpdateDriverProfileRequest request) {
        Driver driver = findDriverByUserId(userId);
        driver.setFirstName(request.firstName().trim());
        driver.setLastName(request.lastName().trim());
        driver.setLicenseExpiry(request.licenseExpiry());
        if (request.phone() != null) {
            driver.getUser().setPhone(request.phone().trim());
        }
        return DriverProfileDto.from(driverRepository.save(driver));
    }

    @Transactional
    public DriverProfileDto updateAvailability(UUID userId, UpdateAvailabilityRequest request) {
        Driver driver = findDriverByUserId(userId);
        AvailabilityStatus target = request.status();

        if (target == AvailabilityStatus.ON_TRIP) {
            throw new IllegalArgumentException(
                    "El estado ON_TRIP solo puede establecerse automáticamente al aceptar un viaje");
        }
        if (driver.getAvailabilityStatus() == AvailabilityStatus.ON_TRIP) {
            throw new ConflictException(
                    "No podés cambiar tu disponibilidad manualmente mientras tenés un viaje activo");
        }
        if (target == AvailabilityStatus.AVAILABLE
                && !truckRepository.existsByDriverIdAndActiveTrue(driver.getId())) {
            throw new IllegalArgumentException(
                    "Necesitás registrar y activar al menos un camión antes de ponerte disponible");
        }

        driver.setAvailabilityStatus(target);
        return DriverProfileDto.from(driverRepository.save(driver));
    }

    @Transactional
    public DriverProfileDto updateLocation(UUID userId, CoordinatesDto coordinates) {
        Driver driver = findDriverByUserId(userId);
        driver.setCurrentLocation(
                GeoPointFactory.createPoint(coordinates.latitude(), coordinates.longitude())
        );
        driver.setLastLocationUpdatedAt(Instant.now());
        return DriverProfileDto.from(driverRepository.save(driver));
    }

    private Driver findDriverByUserId(UUID userId) {
        return driverRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));
    }
}
