package com.trucksee.company.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

public record UpdateCompanyProfileRequest(
        @NotBlank(message = "La razón social es obligatoria")
        @Size(max = 200)
        String businessName,

        @Size(max = 300)
        String billingAddress,

        @Size(max = 32)
        String phone
) {
}
