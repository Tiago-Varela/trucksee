package com.trucksee.load.service;

import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.common.geo.GeoPointFactory;
import com.trucksee.company.domain.Company;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.load.domain.Load;
import com.trucksee.load.domain.LoadStatus;
import com.trucksee.load.dto.CreateLoadRequest;
import com.trucksee.load.dto.LoadResponse;
import com.trucksee.load.repository.LoadRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.List;
import java.util.Locale;
import java.util.UUID;

@Service
public class LoadService {

    private final LoadRepository loadRepository;
    private final CompanyRepository companyRepository;

    public LoadService(LoadRepository loadRepository, CompanyRepository companyRepository) {
        this.loadRepository = loadRepository;
        this.companyRepository = companyRepository;
    }

    @Transactional
    public LoadResponse createLoad(UUID userId, CreateLoadRequest request) {
        Company company = findCompanyByUserId(userId);

        if (!request.pickupWindowEnd().isAfter(request.pickupWindowStart())) {
            throw new IllegalArgumentException(
                    "La fecha de fin de retiro debe ser posterior a la fecha de inicio");
        }

        Load load = new Load();
        load.setCompany(company);
        load.setTitle(request.title().trim());
        load.setDescription(trimToNull(request.description()));
        load.setRequiredCargoType(request.requiredCargoType());
        load.setWeightKg(request.weightKg());
        load.setVolumeM3(request.volumeM3());
        load.setOriginAddress(request.originAddress().trim());
        load.setOriginLocation(GeoPointFactory.createPoint(
                request.originLocation().latitude(),
                request.originLocation().longitude()
        ));
        load.setDestinationAddress(request.destinationAddress().trim());
        load.setDestinationLocation(GeoPointFactory.createPoint(
                request.destinationLocation().latitude(),
                request.destinationLocation().longitude()
        ));
        load.setPickupWindowStart(request.pickupWindowStart());
        load.setPickupWindowEnd(request.pickupWindowEnd());
        load.setOfferedPrice(request.offeredPrice());
        load.setCurrency(normalizeCurrency(request.currency()));
        load.setStatus(LoadStatus.PUBLISHED);

        return LoadResponse.from(loadRepository.save(load));
    }

    @Transactional(readOnly = true)
    public List<LoadResponse> listMyLoads(UUID userId) {
        Company company = findCompanyByUserId(userId);
        return loadRepository.findAllByCompanyIdOrderByCreatedAtDesc(company.getId())
                .stream()
                .map(LoadResponse::from)
                .toList();
    }

    @Transactional(readOnly = true)
    public LoadResponse getMyLoadById(UUID userId, UUID loadId) {
        Company company = findCompanyByUserId(userId);
        Load load = loadRepository.findByIdAndCompanyId(loadId, company.getId())
                .orElseThrow(() -> new ResourceNotFoundException("Carga no encontrada"));
        return LoadResponse.from(load);
    }

    private Company findCompanyByUserId(UUID userId) {
        return companyRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
    }

    private String normalizeCurrency(String currency) {
        if (currency == null || currency.isBlank()) {
            return "ARS";
        }
        return currency.trim().toUpperCase(Locale.ROOT);
    }

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
