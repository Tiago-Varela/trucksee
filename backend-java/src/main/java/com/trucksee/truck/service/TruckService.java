package com.trucksee.truck.service;

import com.trucksee.common.exception.DuplicateResourceException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.truck.domain.Truck;
import com.trucksee.truck.dto.CreateTruckRequest;
import com.trucksee.truck.dto.TruckResponse;
import com.trucksee.truck.repository.TruckRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
public class TruckService {

    private final TruckRepository truckRepository;
    private final DriverRepository driverRepository;

    public TruckService(TruckRepository truckRepository, DriverRepository driverRepository) {
        this.truckRepository = truckRepository;
        this.driverRepository = driverRepository;
    }

    @Transactional
    public TruckResponse createTruck(UUID userId, CreateTruckRequest request) {
        Driver driver = findDriverByUserId(userId);
        String normalizedPlate = request.plateNumber().trim().toUpperCase(Locale.ROOT);

        if (truckRepository.existsByPlateNumberIgnoreCase(normalizedPlate)) {
            throw new DuplicateResourceException("Ya existe un camión registrado con la patente " + normalizedPlate);
        }

        boolean shouldActivate = Boolean.TRUE.equals(request.activate())
                || !truckRepository.existsByDriverIdAndActiveTrue(driver.getId());

        if (shouldActivate) {
            truckRepository.deactivateActiveTrucksByDriverId(driver.getId());
        }

        Truck truck = new Truck();
        truck.setDriver(driverRepository.getReferenceById(driver.getId()));
        truck.setPlateNumber(normalizedPlate);
        truck.setBrand(request.brand().trim());
        truck.setModel(request.model().trim());
        truck.setYear(request.year());
        truck.setCargoType(request.cargoType());
        truck.setMaxWeightKg(request.maxWeightKg());
        truck.setMaxVolumeM3(request.maxVolumeM3());
        truck.setActive(shouldActivate);

        return TruckResponse.from(truckRepository.save(truck));
    }

    @Transactional(readOnly = true)
    public List<TruckResponse> listMyTrucks(UUID userId) {
        Driver driver = findDriverByUserId(userId);
        return truckRepository.findAllByDriverIdOrderByActiveDescCreatedAtDesc(driver.getId())
                .stream()
                .map(TruckResponse::from)
                .toList();
    }

    @Transactional
    public TruckResponse activateTruck(UUID userId, UUID truckId) {
        Driver driver = findDriverByUserId(userId);
        Truck existing = truckRepository.findByIdAndDriverId(truckId, driver.getId())
                .orElseThrow(() -> new ResourceNotFoundException("Camión no encontrado en tu flota"));

        if (existing.isActive()) {
            return TruckResponse.from(existing);
        }

        truckRepository.deactivateActiveTrucksByDriverId(driver.getId());

        Truck toActivate = truckRepository.findByIdAndDriverId(truckId, driver.getId())
                .orElseThrow(() -> new ResourceNotFoundException("Camión no encontrado en tu flota"));
        toActivate.setActive(true);
        return TruckResponse.from(truckRepository.save(toActivate));
    }

    private Driver findDriverByUserId(UUID userId) {
        return driverRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de chofer no encontrado"));
    }
}
