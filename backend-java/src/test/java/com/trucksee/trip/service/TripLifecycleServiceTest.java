package com.trucksee.trip.service;

import com.trucksee.auth.domain.User;
import com.trucksee.auth.domain.UserRole;
import com.trucksee.common.exception.ConflictException;
import com.trucksee.common.geo.GeoPointFactory;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.driver.domain.AvailabilityStatus;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.repository.DriverRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.trip.domain.Trip;
import com.trucksee.trip.domain.TripLocationLog;
import com.trucksee.trip.domain.TripStatus;
import com.trucksee.trip.dto.TripDetailResponse;
import com.trucksee.trip.dto.TripLocationLogResponse;
import com.trucksee.trip.dto.TripLocationUpdateRequest;
import com.trucksee.trip.dto.TripTrackingEvent;
import com.trucksee.trip.repository.TripLocationLogRepository;
import com.trucksee.trip.repository.TripRepository;
import com.trucksee.truck.domain.CargoType;
import com.trucksee.truck.domain.Truck;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.messaging.simp.SimpMessagingTemplate;
import org.springframework.security.access.AccessDeniedException;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class TripLifecycleServiceTest {

    @Mock private TripRepository tripRepository;
    @Mock private TripLocationLogRepository locationLogRepository;
    @Mock private LoadRepository loadRepository;
    @Mock private DriverRepository driverRepository;
    @Mock private CompanyRepository companyRepository;
    @Mock private SimpMessagingTemplate messagingTemplate;

    private TripLifecycleService service;
    private UUID driverUserId;
    private UUID companyUserId;
    private UUID tripId;
    private Driver driver;
    private Load load;
    private Trip trip;

    @BeforeEach
    void setUp() {
        service = new TripLifecycleService(
                tripRepository,
                locationLogRepository,
                loadRepository,
                driverRepository,
                companyRepository,
                messagingTemplate
        );

        driverUserId = UUID.randomUUID();
        companyUserId = UUID.randomUUID();
        tripId = UUID.randomUUID();

        User driverUser = new User();
        ReflectionTestUtils.setField(driverUser, "id", driverUserId);
        driverUser.setRole(UserRole.DRIVER);

        User companyUser = new User();
        ReflectionTestUtils.setField(companyUser, "id", companyUserId);
        companyUser.setRole(UserRole.COMPANY);

        Company company = new Company();
        ReflectionTestUtils.setField(company, "id", UUID.randomUUID());
        company.setUser(companyUser);
        company.setBusinessName("Logística Norte S.A.");

        driver = new Driver();
        ReflectionTestUtils.setField(driver, "id", UUID.randomUUID());
        driver.setUser(driverUser);
        driver.setFirstName("Carlos");
        driver.setLastName("Gómez");
        driver.setAvailabilityStatus(AvailabilityStatus.ON_TRIP);

        Truck truck = new Truck();
        ReflectionTestUtils.setField(truck, "id", UUID.randomUUID());
        truck.setDriver(driver);
        truck.setPlateNumber("AE123BC");
        truck.setBrand("Scania");
        truck.setModel("R450");
        truck.setCargoType(CargoType.REFRIGERATED);

        load = new Load();
        ReflectionTestUtils.setField(load, "id", UUID.randomUUID());
        load.setCompany(company);
        load.setTitle("Envío Refrigerado");
        load.setRequiredCargoType(CargoType.REFRIGERATED);
        load.setWeightKg(new BigDecimal("15000"));
        load.setOriginAddress("Pilar");
        load.setOriginLocation(GeoPointFactory.createPoint(-34.4587, -58.9142));
        load.setDestinationAddress("Rosario");
        load.setDestinationLocation(GeoPointFactory.createPoint(-32.9587, -60.6393));
        load.setCurrency("ARS");
        load.setStatus(LoadStatus.ASSIGNED);

        trip = new Trip();
        ReflectionTestUtils.setField(trip, "id", tripId);
        trip.setLoad(load);
        trip.setDriver(driver);
        trip.setTruck(truck);
        trip.setAgreedPrice(new BigDecimal("850000"));
        trip.setStatus(TripStatus.ACCEPTED);
    }

    @Test
    void advancesThroughFullSequentialLifecycleAndUpdatesLoadAndDriver() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));
        when(tripRepository.save(any(Trip.class))).thenAnswer(inv -> inv.getArgument(0));

        TripDetailResponse s1 = service.advanceStatus(driverUserId, tripId, TripStatus.EN_ROUTE_TO_PICKUP);
        assertThat(s1.status()).isEqualTo(TripStatus.EN_ROUTE_TO_PICKUP);

        TripDetailResponse s2 = service.advanceStatus(driverUserId, tripId, TripStatus.AT_PICKUP);
        assertThat(s2.status()).isEqualTo(TripStatus.AT_PICKUP);

        TripDetailResponse s3 = service.advanceStatus(driverUserId, tripId, TripStatus.IN_TRANSIT);
        assertThat(s3.status()).isEqualTo(TripStatus.IN_TRANSIT);
        assertThat(s3.startedAt()).isNotNull();
        assertThat(load.getStatus()).isEqualTo(LoadStatus.IN_TRANSIT);

        TripDetailResponse s4 = service.advanceStatus(driverUserId, tripId, TripStatus.AT_DROPOFF);
        assertThat(s4.status()).isEqualTo(TripStatus.AT_DROPOFF);

        TripDetailResponse s5 = service.advanceStatus(driverUserId, tripId, TripStatus.COMPLETED);
        assertThat(s5.status()).isEqualTo(TripStatus.COMPLETED);
        assertThat(s5.completedAt()).isNotNull();
        assertThat(load.getStatus()).isEqualTo(LoadStatus.DELIVERED);
        assertThat(driver.getAvailabilityStatus()).isEqualTo(AvailabilityStatus.AVAILABLE);

        verify(messagingTemplate, org.mockito.Mockito.times(5))
                .convertAndSend(eq("/topic/trips/" + tripId + "/tracking"), any(TripTrackingEvent.class));
    }

    @Test
    void rejectsOutOfOrderTransition() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));

        assertThatThrownBy(() -> service.advanceStatus(driverUserId, tripId, TripStatus.IN_TRANSIT))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("EN_ROUTE_TO_PICKUP");
    }

    @Test
    void rejectsTransitionWhenTripAlreadyCompleted() {
        trip.setStatus(TripStatus.COMPLETED);
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));

        assertThatThrownBy(() -> service.advanceStatus(driverUserId, tripId, TripStatus.AT_DROPOFF))
                .isInstanceOf(ConflictException.class);
    }

    @Test
    void rejectsStatusChangeByForeignDriver() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));

        assertThatThrownBy(() -> service.advanceStatus(UUID.randomUUID(), tripId, TripStatus.EN_ROUTE_TO_PICKUP))
                .isInstanceOf(AccessDeniedException.class);
    }

    @Test
    void recordLocationPersistsPointUpdatesDriverAndBroadcastsToStompTopic() {
        when(tripRepository.findByIdWithFullDetails(tripId)).thenReturn(Optional.of(trip));
        when(locationLogRepository.save(any(TripLocationLog.class))).thenAnswer(inv -> {
            TripLocationLog entry = inv.getArgument(0);
            ReflectionTestUtils.setField(entry, "id", 101L);
            return entry;
        });

        TripLocationUpdateRequest req = new TripLocationUpdateRequest(
                -33.8000, -59.5000, new BigDecimal("78.50")
        );

        TripLocationLogResponse response = service.recordLocation(driverUserId, tripId, req);

        assertThat(response.id()).isEqualTo(101L);
        assertThat(response.location().latitude()).isEqualTo(-33.8000);
        assertThat(driver.getCurrentLocation().getSRID()).isEqualTo(4326);
        assertThat(driver.getCurrentLocation().getX()).isEqualTo(-59.5000);

        ArgumentCaptor<TripTrackingEvent> eventCaptor = ArgumentCaptor.forClass(TripTrackingEvent.class);
        verify(messagingTemplate).convertAndSend(
                eq("/topic/trips/" + tripId + "/tracking"),
                eventCaptor.capture()
        );
        assertThat(eventCaptor.getValue().eventType()).isEqualTo("LOCATION_UPDATE");
        assertThat(eventCaptor.getValue().speedKmh()).isEqualByComparingTo("78.50");
    }
}
