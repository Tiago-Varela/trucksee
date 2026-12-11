package com.trucksee.truck.dto;

import com.trucksee.truck.domain.CargoType;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;

public record CreateTruckRequest(
        @NotBlank(message = "La patente es obligatoria")
        @Size(max = 32, message = "La patente no puede superar los 32 caracteres")
        String plateNumber,

        @NotBlank(message = "La marca es obligatoria")
        @Size(max = 100)
        String brand,

        @NotBlank(message = "El modelo es obligatorio")
        @Size(max = 100)
        String model,

        @NotNull(message = "El año es obligatorio")
        @Min(value = 1970, message = "El año mínimo permitido es 1970")
        @Max(value = 2100, message = "Año inválido")
        Integer year,

        @NotNull(message = "El tipo de carga es obligatorio")
        CargoType cargoType,

        @NotNull(message = "El peso máximo es obligatorio")
        @DecimalMin(value = "0.01", message = "El peso máximo debe ser mayor a 0")
        BigDecimal maxWeightKg,

        @DecimalMin(value = "0.01", message = "El volumen máximo debe ser mayor a 0")
        BigDecimal maxVolumeM3,

        Boolean activate
) {
}
