package com.trucksee.company.service;

import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.company.domain.Company;
import com.trucksee.company.dto.CompanyProfileDto;
import com.trucksee.company.dto.UpdateCompanyProfileRequest;
import com.trucksee.company.repository.CompanyRepository;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.UUID;

@Service
public class CompanyService {

    private final CompanyRepository companyRepository;

    public CompanyService(CompanyRepository companyRepository) {
        this.companyRepository = companyRepository;
    }

    @Transactional(readOnly = true)
    public CompanyProfileDto getMyProfile(UUID userId) {
        Company company = companyRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
        return CompanyProfileDto.from(company);
    }

    @Transactional
    public CompanyProfileDto updateMyProfile(UUID userId, UpdateCompanyProfileRequest request) {
        Company company = companyRepository.findByUserId(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Perfil de empresa no encontrado"));
        company.setBusinessName(request.businessName().trim());
        company.setBillingAddress(request.billingAddress() != null ? request.billingAddress().trim() : null);
        if (request.phone() != null) {
            company.getUser().setPhone(request.phone().trim());
        }
        return CompanyProfileDto.from(companyRepository.save(company));
    }
}
