package com.trucksee.company.controller;

import com.trucksee.auth.security.UserPrincipal;
import com.trucksee.company.dto.CompanyProfileDto;
import com.trucksee.company.dto.UpdateCompanyProfileRequest;
import com.trucksee.company.service.CompanyService;
import jakarta.validation.Valid;
import org.springframework.security.access.prepost.PreAuthorize;
import org.springframework.security.core.annotation.AuthenticationPrincipal;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/v1/companies")
@PreAuthorize("hasRole('COMPANY')")
public class CompanyController {

    private final CompanyService companyService;

    public CompanyController(CompanyService companyService) {
        this.companyService = companyService;
    }

    @GetMapping("/me")
    public CompanyProfileDto getMyProfile(@AuthenticationPrincipal UserPrincipal principal) {
        return companyService.getMyProfile(principal.getId());
    }

    @PutMapping("/me")
    public CompanyProfileDto updateMyProfile(
            @AuthenticationPrincipal UserPrincipal principal,
            @Valid @RequestBody UpdateCompanyProfileRequest request
    ) {
        return companyService.updateMyProfile(principal.getId(), request);
    }
}
