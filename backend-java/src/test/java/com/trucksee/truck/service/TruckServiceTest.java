package com.trucksee.truck.service;

import com.trucksee.common.exception.DuplicateResourceException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.truck.domain.CargoType;
import com.trucksee.truck.domain.Truck;
import com.trucksee.truck.dto.CreateTruckRequest;
import com.trucksee.truck.dto.TruckResponse;
import com.trucksee.truck.repository.TruckRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TruckServiceTest {

    @Mock
    private TruckRepository truckRepository;

    @Mock
    private DriverRepository driverRepository;

    private TruckService truckService;
    private UUID userId;
    private UUID driverId;
    private Driver driver;

    @BeforeEach
    void setUp() {
        truckService = new TruckService(truckRepository, driverRepository);
        userId = UUID.randomUUID();
        driverId = UUID.randomUUID();
        driver = new Driver();
        ReflectionTestUtils.setField(driver, "id", driverId);
    }

    @Test
    void createFirstTruckAutoActivatesAndNormalizesPlate() {
        when(driverRepository.findByUserId(userId)).thenReturn(Optional.of(driver));
        when(driverRepository.getReferenceById(driverId)).thenReturn(driver);
        when(truckRepository.existsByPlateNumberIgnoreCase("AB123CD")).thenReturn(false);
        when(truckRepository.existsByDriverIdAndActiveTrue(driverId)).thenReturn(false);
        when(truckRepository.save(any(Truck.class))).thenAnswer(inv -> {
            Truck saved = inv.getArgument(0);
            ReflectionTestUtils.setField(saved, "id", UUID.randomUUID());
            return saved;
        });

        CreateTruckRequest req = new CreateTruckRequest(
                " ab123cd ",
                "Scania",
                "R450",
                2022,
                CargoType.REFRIGERATED,
                new BigDecimal("28000.00"),
                new BigDecimal("85.50"),
                false
        );

        TruckResponse res = truckService.createTruck(userId, req);

        assertThat(res.plateNumber()).isEqualTo("AB123CD");
        assertThat(res.active()).isTrue();
        assertThat(res.cargoType()).isEqualTo(CargoType.REFRIGERATED);
        verify(truckRepository).deactivateActiveTrucksByDriverId(driverId);
    }

    @Test
    void createTruckRejectsDuplicatePlate() {
        when(driverRepository.findByUserId(userId)).thenReturn(Optional.of(driver));
        when(truckRepository.existsByPlateNumberIgnoreCase("AE999ZZ")).thenReturn(true);

        CreateTruckRequest req = new CreateTruckRequest(
                "AE999ZZ", "Volvo", "FH", 2021, CargoType.GENERAL,
                new BigDecimal("25000"), null, true
        );

        assertThatThrownBy(() -> truckService.createTruck(userId, req))
                .isInstanceOf(DuplicateResourceException.class);
    }

    @Test
    void activateTruckDeactivatesPreviousAndActivatesTarget() {
        UUID truckId = UUID.randomUUID();
        Truck inactiveTruck = new Truck();
        ReflectionTestUtils.setField(inactiveTruck, "id", truckId);
        inactiveTruck.setDriver(driver);
        inactiveTruck.setPlateNumber("AD456EF");
        inactiveTruck.setBrand("Mercedes-Benz");
        inactiveTruck.setModel("Actros");
        inactiveTruck.setYear(2023);
        inactiveTruck.setCargoType(CargoType.FLATBED);
        inactiveTruck.setMaxWeightKg(new BigDecimal("30000"));
        inactiveTruck.setActive(false);

        when(driverRepository.findByUserId(userId)).thenReturn(Optional.of(driver));
        when(truckRepository.findByIdAndDriverId(truckId, driverId)).thenReturn(Optional.of(inactiveTruck));
        when(truckRepository.save(any(Truck.class))).thenAnswer(inv -> inv.getArgument(0));

        TruckResponse res = truckService.activateTruck(userId, truckId);

        assertThat(res.active()).isTrue();
        verify(truckRepository).deactivateActiveTrucksByDriverId(driverId);
    }

    @Test
    void activateTruckThrowsNotFoundWhenTruckNotOwnedByDriver() {
        UUID foreignTruckId = UUID.randomUUID();
        when(driverRepository.findByUserId(userId)).thenReturn(Optional.of(driver));
        when(truckRepository.findByIdAndDriverId(foreignTruckId, driverId)).thenReturn(Optional.empty());

        assertThatThrownBy(() -> truckService.activateTruck(userId, foreignTruckId))
                .isInstanceOf(ResourceNotFoundException.class);
    }
}
