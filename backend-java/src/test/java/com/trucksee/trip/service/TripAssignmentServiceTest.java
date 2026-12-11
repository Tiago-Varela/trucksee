package com.trucksee.trip.service;

import com.trucksee.common.exception.ConflictException;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.config.MatchingProperties;
import com.trucksee.driver.domain.AvailabilityStatus;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.matching.repository.MatchingRepository;
import com.trucksee.matching.service.MatchingService;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.trip.dto.TripResponse;
import com.trucksee.trip.repository.TripRepository;
import com.trucksee.truck.domain.CargoType;
import com.trucksee.truck.domain.Truck;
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
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TripAssignmentServiceTest {

    @Mock private LoadRepository loadRepository;
    @Mock private CompanyRepository companyRepository;
    @Mock private DriverRepository driverRepository;
    @Mock private TruckRepository truckRepository;
    @Mock private TripRepository tripRepository;
    @Mock private MatchingRepository matchingRepository;
    @Mock private MatchingService matchingService;

    private TripAssignmentService service;
    private UUID driverUserId;
    private Driver driver;
    private Truck truck;
    private Load load;

    @BeforeEach
    void setUp() {
        MatchingProperties props = new MatchingProperties(50, 100, 200, 15, 0.65, 0.35, 4.0, 5, 15);
        service = new TripAssignmentService(
                loadRepository, companyRepository, driverRepository, truckRepository,
                tripRepository, matchingRepository, matchingService, props
        );

        driverUserId = UUID.randomUUID();
        driver = new Driver();
        ReflectionTestUtils.setField(driver, "id", UUID.randomUUID());
        driver.setFirstName("Juan");
        driver.setLastName("Pérez");
        driver.setAvailabilityStatus(AvailabilityStatus.AVAILABLE);

        truck = new Truck();
        ReflectionTestUtils.setField(truck, "id", UUID.randomUUID());
        truck.setDriver(driver);
        truck.setPlateNumber("AE123BC");
        truck.setCargoType(CargoType.REFRIGERATED);
        truck.setMaxWeightKg(new BigDecimal("28000"));
        truck.setActive(true);

        load = new Load();
        ReflectionTestUtils.setField(load, "id", UUID.randomUUID());
        load.setTitle("Carga Refrigerada");
        load.setRequiredCargoType(CargoType.REFRIGERATED);
        load.setWeightKg(new BigDecimal("15000"));
        load.setOfferedPrice(new BigDecimal("900000"));
        load.setCurrency("ARS");
        load.setStatus(LoadStatus.MATCHING);
    }

    @Test
    void acceptLoadAssignsAtomicallyAndMovesDriverToOnTrip() {
        when(driverRepository.findByUserId(driverUserId)).thenReturn(Optional.of(driver));
        when(truckRepository.findByDriverIdAndActiveTrue(driver.getId())).thenReturn(Optional.of(truck));
        when(loadRepository.findByIdForUpdate(load.getId())).thenReturn(Optional.of(load));
        when(tripRepository.findActiveByLoadId(load.getId(), TripStatus.ACTIVE_STATUSES))
                .thenReturn(Optional.empty());
        when(tripRepository.save(any(Trip.class))).thenAnswer(inv -> {
            Trip t = inv.getArgument(0);
            ReflectionTestUtils.setField(t, "id", UUID.randomUUID());
            return t;
        });

        TripResponse response = service.acceptLoad(driverUserId, load.getId());

        assertThat(response.status()).isEqualTo(TripStatus.ACCEPTED);
        assertThat(load.getStatus()).isEqualTo(LoadStatus.ASSIGNED);
        assertThat(driver.getAvailabilityStatus()).isEqualTo(AvailabilityStatus.ON_TRIP);
    }

    @Test
    void acceptLoadThrowsConflictWhenAlreadyAssignedToAnotherDriver() {
        load.setStatus(LoadStatus.ASSIGNED);
        when(driverRepository.findByUserId(driverUserId)).thenReturn(Optional.of(driver));
        when(truckRepository.findByDriverIdAndActiveTrue(driver.getId())).thenReturn(Optional.of(truck));
        when(loadRepository.findByIdForUpdate(load.getId())).thenReturn(Optional.of(load));

        assertThatThrownBy(() -> service.acceptLoad(driverUserId, load.getId()))
                .isInstanceOf(ConflictException.class);
    }
}
