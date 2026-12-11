package com.trucksee.company.dto;

import com.trucksee.company.domain.Company;

import java.math.BigDecimal;
import java.util.UUID;

public record CompanyProfileDto(
        UUID id,
        String businessName,
        String taxId,
        String billingAddress,
        boolean verified,
        BigDecimal ratingAvg,
        int ratingCount
) {
    public static CompanyProfileDto from(Company company) {
        return new CompanyProfileDto(
                company.getId(),
                company.getBusinessName(),
                company.getTaxId(),
                company.getBillingAddress(),
                company.isVerified(),
                company.getRatingAvg(),
                company.getRatingCount()
        );
    }
}
