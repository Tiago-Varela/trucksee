package com.trucksee.load.service;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.load.dto.CreateLoadRequest;
import com.trucksee.load.dto.LoadResponse;
import com.trucksee.load.repository.LoadRepository;
import com.trucksee.truck.domain.CargoType;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.ArgumentCaptor;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.test.util.ReflectionTestUtils;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.Optional;
import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class LoadServiceTest {

    @Mock
    private LoadRepository loadRepository;

    @Mock
    private CompanyRepository companyRepository;

    private LoadService loadService;
    private UUID userId;
    private Company company;

    @BeforeEach
    void setUp() {
        loadService = new LoadService(loadRepository, companyRepository);
        userId = UUID.randomUUID();
        company = new Company();
        ReflectionTestUtils.setField(company, "id", UUID.randomUUID());
    }

    @Test
    void createLoadPersistsPostGisPointsAndReturnsPublishedStatus() {
        when(companyRepository.findByUserId(userId)).thenReturn(Optional.of(company));
        when(loadRepository.save(any(Load.class))).thenAnswer(inv -> {
            Load saved = inv.getArgument(0);
            ReflectionTestUtils.setField(saved, "id", UUID.randomUUID());
            return saved;
        });

        Instant start = Instant.now().plus(2, ChronoUnit.HOURS);
        Instant end = start.plus(4, ChronoUnit.HOURS);

        CreateLoadRequest req = new CreateLoadRequest(
                "Pallets de alimentos refrigerados",
                "Mantener cadena de frío a 4°C",
                CargoType.REFRIGERATED,
                new BigDecimal("14500.00"),
                new BigDecimal("42.00"),
                "Parque Industrial Pilar, Buenos Aires",
                new CoordinatesDto(-34.4587, -58.9142),
                "Puerto de Rosario, Santa Fe",
                new CoordinatesDto(-32.9587, -60.6393),
                start,
                end,
                new BigDecimal("850000.00"),
                "ars"
        );

        LoadResponse res = loadService.createLoad(userId, req);

        ArgumentCaptor<Load> captor = ArgumentCaptor.forClass(Load.class);
        verify(loadRepository).save(captor.capture());
        Load persisted = captor.getValue();

        assertThat(persisted.getOriginLocation().getSRID()).isEqualTo(4326);
        assertThat(persisted.getOriginLocation().getX()).isEqualTo(-58.9142);
        assertThat(persisted.getOriginLocation().getY()).isEqualTo(-34.4587);
        assertThat(persisted.getDestinationLocation().getSRID()).isEqualTo(4326);
        assertThat(res.status()).isEqualTo(LoadStatus.PUBLISHED);
        assertThat(res.currency()).isEqualTo("ARS");
        assertThat(res.originLocation().latitude()).isEqualTo(-34.4587);
        assertThat(res.destinationLocation().longitude()).isEqualTo(-60.6393);
    }

    @Test
    void createLoadRejectsInvalidPickupWindow() {
        when(companyRepository.findByUserId(userId)).thenReturn(Optional.of(company));

        Instant start = Instant.now().plus(4, ChronoUnit.HOURS);
        Instant end = start.minus(1, ChronoUnit.HOURS);

        CreateLoadRequest req = new CreateLoadRequest(
                "Carga general",
                null,
                CargoType.GENERAL,
                new BigDecimal("5000"),
                null,
                "Buenos Aires",
                new CoordinatesDto(-34.6037, -58.3816),
                "Córdoba",
                new CoordinatesDto(-31.4201, -64.1888),
                start,
                end,
                new BigDecimal("450000"),
                "ARS"
        );

        assertThatThrownBy(() -> loadService.createLoad(userId, req))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessageContaining("posterior");
    }
}
