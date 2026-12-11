package com.trucksee.auth.security;

import com.trucksee.auth.domain.User;
import com.trucksee.auth.domain.UserRole;
import com.trucksee.config.JwtProperties;
import io.jsonwebtoken.Claims;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.UUID;

import static org.assertj.core.api.Assertions.assertThat;

class JwtServiceTest {

    private static final String TEST_SECRET =
            "VHJ1Y2tTZWVEZXZTZWNyZXRLZXlNdXN0QmVBdExlYXN0MjU2Qml0c0xvbmcxMjM0NTY=";

    @Test
    void generatesAndValidatesAccessTokenWithRoleAndEmailClaims() {
        JwtService jwtService = new JwtService(new JwtProperties(TEST_SECRET, 60_000L, 600_000L));
        UUID userId = UUID.randomUUID();

        User user = new User();
        ReflectionTestUtils.setField(user, "id", userId);
        user.setEmail("empresa@trucksee.com");
        user.setRole(UserRole.COMPANY);

        String token = jwtService.generateAccessToken(user);
        Claims claims = jwtService.parseAndValidateAccessToken(token);

        assertThat(jwtService.extractUserId(token)).isEqualTo(userId);
        assertThat(claims.get("email", String.class)).isEqualTo("empresa@trucksee.com");
        assertThat(claims.get("role", String.class)).isEqualTo("COMPANY");
    }

    @Test
    void hashesRefreshTokensDeterministicallyWithSha256Hex() {
        JwtService jwtService = new JwtService(new JwtProperties(TEST_SECRET, 60_000L, 600_000L));

        String raw = jwtService.generateOpaqueRefreshToken();
        String hash1 = jwtService.hashToken(raw);
        String hash2 = jwtService.hashToken(raw);

        assertThat(raw).hasSizeGreaterThanOrEqualTo(60);
        assertThat(hash1).hasSize(64).isEqualTo(hash2);
    }
}
