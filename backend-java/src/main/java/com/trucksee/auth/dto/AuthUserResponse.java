package com.trucksee.auth.dto;

import com.trucksee.auth.domain.UserRole;
import com.trucksee.company.dto.CompanyProfileDto;
import com.trucksee.driver.dto.DriverProfileDto;

import java.util.UUID;

public record AuthUserResponse(
        UUID id,
        String email,
        UserRole role,
        String phone,
        CompanyProfileDto companyProfile,
        DriverProfileDto driverProfile
) {
}
