package com.trucksee.config;

import com.trucksee.auth.repository.UserRepository;
import com.trucksee.auth.security.JwtService;
import com.trucksee.auth.security.UserPrincipal;
import io.jsonwebtoken.JwtException;
import org.springframework.http.HttpHeaders;
import org.springframework.messaging.Message;
import org.springframework.messaging.MessageChannel;
import org.springframework.messaging.MessageDeliveryException;
import org.springframework.messaging.simp.stomp.StompCommand;
import org.springframework.messaging.simp.stomp.StompHeaderAccessor;
import org.springframework.messaging.support.ChannelInterceptor;
import org.springframework.messaging.support.MessageHeaderAccessor;
import org.springframework.security.authentication.UsernamePasswordAuthenticationToken;
import org.springframework.stereotype.Component;

import java.util.UUID;

@Component
public class StompJwtChannelInterceptor implements ChannelInterceptor {

    private static final String BEARER_PREFIX = "Bearer ";

    private final JwtService jwtService;
    private final UserRepository userRepository;

    public StompJwtChannelInterceptor(JwtService jwtService, UserRepository userRepository) {
        this.jwtService = jwtService;
        this.userRepository = userRepository;
    }

    @Override
    public Message<?> preSend(Message<?> message, MessageChannel channel) {
        StompHeaderAccessor accessor = MessageHeaderAccessor.getAccessor(message, StompHeaderAccessor.class);
        if (accessor == null || accessor.getCommand() != StompCommand.CONNECT) {
            return message;
        }

        String authHeader = accessor.getFirstNativeHeader(HttpHeaders.AUTHORIZATION);
        if (authHeader == null || !authHeader.startsWith(BEARER_PREFIX)) {
            throw new MessageDeliveryException("Token JWT requerido en el frame CONNECT de STOMP");
        }

        String token = authHeader.substring(BEARER_PREFIX.length()).trim();
        try {
            UUID userId = jwtService.extractUserId(token);
            UserPrincipal principal = userRepository.findById(userId)
                    .filter(user -> user.isActive())
                    .map(UserPrincipal::from)
                    .orElseThrow(() -> new MessageDeliveryException("Usuario inactivo o no encontrado"));

            UsernamePasswordAuthenticationToken authentication =
                    new UsernamePasswordAuthenticationToken(principal, null, principal.getAuthorities());
            accessor.setUser(authentication);
            return message;
        } catch (JwtException | IllegalArgumentException ex) {
            throw new MessageDeliveryException("Token JWT inválido o expirado");
        }
    }
}
