package com.trucksee.auth.service;

import com.trucksee.auth.domain.RefreshToken;
import com.trucksee.auth.domain.User;
import com.trucksee.auth.domain.UserRole;
import com.trucksee.auth.dto.AuthResponse;
import com.trucksee.auth.dto.AuthUserResponse;
import com.trucksee.auth.dto.LoginRequest;
import com.trucksee.auth.dto.RefreshTokenRequest;
import com.trucksee.auth.dto.RegisterRequest;
import com.trucksee.auth.repository.RefreshTokenRepository;
import com.trucksee.auth.repository.UserRepository;
import com.trucksee.auth.security.JwtService;
import com.trucksee.common.exception.DuplicateResourceException;
import com.trucksee.common.exception.InvalidTokenException;
import com.trucksee.common.exception.ResourceNotFoundException;
import com.trucksee.company.domain.Company;
import com.trucksee.company.dto.CompanyProfileDto;
import com.trucksee.company.repository.CompanyRepository;
import com.trucksee.driver.domain.Driver;
import com.trucksee.driver.dto.DriverProfileDto;
import com.trucksee.driver.repository.DriverRepository;
import org.springframework.security.authentication.AuthenticationManager;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.security.crypto.password.PasswordEncoder;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.time.Instant;
import java.util.Locale;
import java.util.UUID;

@Service
public class AuthService {

    private final UserRepository userRepository;
    private final RefreshTokenRepository refreshTokenRepository;
    private final CompanyRepository companyRepository;
    private final DriverRepository driverRepository;
    private final PasswordEncoder passwordEncoder;
    private final AuthenticationManager authenticationManager;
    private final JwtService jwtService;

    public AuthService(
            UserRepository userRepository,
            RefreshTokenRepository refreshTokenRepository,
            CompanyRepository companyRepository,
            DriverRepository driverRepository,
            PasswordEncoder passwordEncoder,
            AuthenticationManager authenticationManager,
            JwtService jwtService
    ) {
        this.userRepository = userRepository;
        this.refreshTokenRepository = refreshTokenRepository;
        this.companyRepository = companyRepository;
        this.driverRepository = driverRepository;
        this.passwordEncoder = passwordEncoder;
        this.authenticationManager = authenticationManager;
        this.jwtService = jwtService;
    }

    @Transactional
    public AuthResponse register(RegisterRequest request) {
        if (request.role() != UserRole.COMPANY && request.role() != UserRole.DRIVER) {
            throw new IllegalArgumentException("Solo se permite el registro con rol COMPANY o DRIVER");
        }

        String normalizedEmail = request.email().trim().toLowerCase(Locale.ROOT);
        if (userRepository.existsByEmailIgnoreCase(normalizedEmail)) {
            throw new DuplicateResourceException("Ya existe una cuenta registrada con ese email");
        }

        validateRoleSpecificFields(request);

        User user = new User();
        user.setEmail(normalizedEmail);
        user.setPasswordHash(passwordEncoder.encode(request.password()));
        user.setRole(request.role());
        user.setPhone(trimToNull(request.phone()));
        user = userRepository.save(user);

        CompanyProfileDto companyProfile = null;
        DriverProfileDto driverProfile = null;

        if (request.role() == UserRole.COMPANY) {
            String normalizedTaxId = request.taxId().trim();
            if (companyRepository.existsByTaxIdIgnoreCase(normalizedTaxId)) {
                throw new DuplicateResourceException("Ya existe una empresa registrada con ese CUIT/Tax ID");
            }
            Company company = new Company();
            company.setUser(user);
            company.setBusinessName(request.businessName().trim());
            company.setTaxId(normalizedTaxId);
            company.setBillingAddress(trimToNull(request.billingAddress()));
            companyProfile = CompanyProfileDto.from(companyRepository.save(company));
        } else {
            String normalizedLicense = request.licenseNumber().trim();
            if (driverRepository.existsByLicenseNumberIgnoreCase(normalizedLicense)) {
                throw new DuplicateResourceException("Ya existe un chofer registrado con ese número de licencia");
            }
            Driver driver = new Driver();
            driver.setUser(user);
            driver.setFirstName(request.firstName().trim());
            driver.setLastName(request.lastName().trim());
            driver.setLicenseNumber(normalizedLicense);
            driver.setLicenseExpiry(request.licenseExpiry());
            driverProfile = DriverProfileDto.from(driverRepository.save(driver));
        }

        return issueTokens(user, new AuthUserResponse(
                user.getId(),
                user.getEmail(),
                user.getRole(),
                user.getPhone(),
                companyProfile,
                driverProfile
        ));
    }

    @Transactional
    public AuthResponse login(LoginRequest request) {
        String normalizedEmail = request.email().trim().toLowerCase(Locale.ROOT);
        authenticationManager.authenticate(
                new UsernamePasswordAuthenticationToken(normalizedEmail, request.password())
        );

        User user = userRepository.findByEmailIgnoreCase(normalizedEmail)
                .orElseThrow(() -> new ResourceNotFoundException("Usuario no encontrado"));

        return issueTokens(user, buildUserResponse(user));
    }

    @Transactional
    public AuthResponse refresh(RefreshTokenRequest request) {
        String tokenHash = jwtService.hashToken(request.refreshToken().trim());
        RefreshToken storedToken = refreshTokenRepository.findByTokenHash(tokenHash)
                .orElseThrow(() -> new InvalidTokenException("Refresh token inválido"));

        if (storedToken.isRevoked() || storedToken.getExpiresAt().isBefore(Instant.now())) {
            throw new InvalidTokenException("Refresh token expirado o revocado");
        }

        User user = storedToken.getUser();
        if (!user.isActive()) {
            throw new InvalidTokenException("La cuenta de usuario está desactivada");
        }

        // Rotación de refresh token
        storedToken.setRevoked(true);
        refreshTokenRepository.save(storedToken);

        return issueTokens(user, buildUserResponse(user));
    }

    @Transactional
    public void logout(RefreshTokenRequest request) {
        String tokenHash = jwtService.hashToken(request.refreshToken().trim());
        refreshTokenRepository.findByTokenHash(tokenHash).ifPresent(token -> {
            token.setRevoked(true);
            refreshTokenRepository.save(token);
        });
    }

    @Transactional(readOnly = true)
    public AuthUserResponse getCurrentUser(UUID userId) {
        User user = userRepository.findById(userId)
                .orElseThrow(() -> new ResourceNotFoundException("Usuario no encontrado"));
        return buildUserResponse(user);
    }

    private AuthResponse issueTokens(User user, AuthUserResponse userResponse) {
        String accessToken = jwtService.generateAccessToken(user);
        String rawRefreshToken = jwtService.generateOpaqueRefreshToken();

        RefreshToken refreshToken = new RefreshToken();
        refreshToken.setUser(user);
        refreshToken.setTokenHash(jwtService.hashToken(rawRefreshToken));
        refreshToken.setExpiresAt(jwtService.calculateRefreshExpiry());
        refreshTokenRepository.save(refreshToken);

        return new AuthResponse(
                accessToken,
                rawRefreshToken,
                "Bearer",
                jwtService.getAccessExpirationSeconds(),
                userResponse
        );
    }

    private AuthUserResponse buildUserResponse(User user) {
        CompanyProfileDto companyProfile = null;
        DriverProfileDto driverProfile = null;

        if (user.getRole() == UserRole.COMPANY) {
            companyProfile = companyRepository.findByUserId(user.getId())
                    .map(CompanyProfileDto::from)
                    .orElse(null);
        } else if (user.getRole() == UserRole.DRIVER) {
            driverProfile = driverRepository.findByUserId(user.getId())
                    .map(DriverProfileDto::from)
                    .orElse(null);
        }

        return new AuthUserResponse(
                user.getId(),
                user.getEmail(),
                user.getRole(),
                user.getPhone(),
                companyProfile,
                driverProfile
        );
    }

    private void validateRoleSpecificFields(RegisterRequest request) {
        if (request.role() == UserRole.COMPANY) {
            if (isBlank(request.businessName()) || isBlank(request.taxId())) {
                throw new IllegalArgumentException(
                        "Para registrar una empresa son obligatorios businessName y taxId");
            }
        } else if (request.role() == UserRole.DRIVER) {
            if (isBlank(request.firstName()) || isBlank(request.lastName()) || isBlank(request.licenseNumber())) {
                throw new IllegalArgumentException(
                        "Para registrar un chofer son obligatorios firstName, lastName y licenseNumber");
            }
        }
    }

    private boolean isBlank(String value) {
        return value == null || value.trim().isEmpty();
    }

    private String trimToNull(String value) {
        if (value == null) {
            return null;
        }
        String trimmed = value.trim();
        return trimmed.isEmpty() ? null : trimmed;
    }
}
