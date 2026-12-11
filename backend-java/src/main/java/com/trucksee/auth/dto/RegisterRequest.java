package com.trucksee.auth.dto;

import com.trucksee.auth.domain.UserRole;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.LocalDate;

public record RegisterRequest(
        @NotBlank(message = "El email es obligatorio")
        @Email(message = "Formato de email inválido")
        String email,

        @NotBlank(message = "La contraseña es obligatoria")
        @Size(min = 8, max = 100, message = "La contraseña debe tener al menos 8 caracteres")
        String password,

        @NotNull(message = "El rol es obligatorio (COMPANY o DRIVER)")
        UserRole role,

        @Size(max = 32)
        String phone,

        // Campos de Empresa (obligatorios cuando role = COMPANY)
        @Size(max = 200)
        String businessName,

        @Size(max = 40)
        String taxId,

        @Size(max = 300)
        String billingAddress,

        // Campos de Chofer (obligatorios cuando role = DRIVER)
        @Size(max = 100)
        String firstName,

        @Size(max = 100)
        String lastName,

        @Size(max = 64)
        String licenseNumber,

        LocalDate licenseExpiry
) {
}
