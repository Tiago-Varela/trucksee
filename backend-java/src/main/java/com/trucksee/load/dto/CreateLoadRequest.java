package com.trucksee.load.dto;

import com.trucksee.common.dto.CoordinatesDto;
import com.trucksee.truck.domain.CargoType;
import jakarta.validation.Valid;
import jakarta.validation.constraints.DecimalMin;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

import java.math.BigDecimal;
import java.time.Instant;

public record CreateLoadRequest(
        @NotBlank(message = "El título de la carga es obligatorio")
        @Size(max = 200)
        String title,

        @Size(max = 2000)
        String description,

        @NotNull(message = "El tipo de carga requerido es obligatorio")
        CargoType requiredCargoType,

        @NotNull(message = "El peso es obligatorio")
        @DecimalMin(value = "0.01", message = "El peso debe ser mayor a 0")
        BigDecimal weightKg,

        @DecimalMin(value = "0.01", message = "El volumen debe ser mayor a 0")
        BigDecimal volumeM3,

        @NotBlank(message = "La dirección de origen es obligatoria")
        @Size(max = 300)
        String originAddress,

        @NotNull(message = "Las coordenadas de origen son obligatorias")
        @Valid
        CoordinatesDto originLocation,

        @NotBlank(message = "La dirección de destino es obligatoria")
        @Size(max = 300)
        String destinationAddress,

        @NotNull(message = "Las coordenadas de destino son obligatorias")
        @Valid
        CoordinatesDto destinationLocation,

        @NotNull(message = "El inicio de ventana de retiro es obligatorio")
        Instant pickupWindowStart,

        @NotNull(message = "El fin de ventana de retiro es obligatorio")
        Instant pickupWindowEnd,

        @NotNull(message = "El precio ofrecido es obligatorio")
        @DecimalMin(value = "0.01", message = "El precio ofrecido debe ser mayor a 0")
        BigDecimal offeredPrice,

        @Pattern(regexp = "^[A-Za-z]{3}$", message = "La moneda debe ser un código ISO de 3 letras (ej. ARS, USD)")
        String currency
) {
}
