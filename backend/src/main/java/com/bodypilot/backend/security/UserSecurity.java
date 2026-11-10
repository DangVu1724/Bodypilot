package com.bodypilot.backend.security;

import com.bodypilot.backend.repository.UserRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.security.authorization.AuthorizationDecision;
import org.springframework.security.core.Authentication;
import org.springframework.security.web.access.intercept.RequestAuthorizationContext;
import org.springframework.stereotype.Component;

import java.util.UUID;
import java.util.function.Supplier;

@Component
@RequiredArgsConstructor
public class UserSecurity {

    private final UserRepository userRepository;

    public AuthorizationDecision checkOwnerOrAdmin(
            Supplier<? extends Authentication> authenticationSupplier,
            RequestAuthorizationContext context) {
        Authentication auth = authenticationSupplier.get();
        if (auth == null || !auth.isAuthenticated() || "anonymousUser".equals(auth.getPrincipal())) {
            return new AuthorizationDecision(false);
        }

        boolean isAdmin = auth.getAuthorities().stream()
                .anyMatch(a -> "ROLE_ADMIN".equals(a.getAuthority()));
        if (isAdmin) {
            return new AuthorizationDecision(true);
        }

        String userIdStr = context.getVariables().get("userId");
        if (userIdStr == null || userIdStr.isBlank()) {
            // Fallback: trích xuất userId từ Request URI (/users/{userId})
            String uri = context.getRequest().getRequestURI();
            java.util.regex.Matcher m = java.util.regex.Pattern.compile("/users/([^/]+)").matcher(uri);
            if (m.find()) {
                userIdStr = m.group(1);
            }
        }

        if (userIdStr == null || userIdStr.isBlank()) {
            return new AuthorizationDecision(false);
        }

        if ("me".equalsIgnoreCase(userIdStr)) {
            return new AuthorizationDecision(true);
        }

        try {
            UUID targetUserId = UUID.fromString(userIdStr);
            String identifier = auth.getName();

            // 1. Nếu identifier chính là targetUserId (trực tiếp khớp chuỗi UUID)
            if (identifier != null && identifier.equalsIgnoreCase(userIdStr)) {
                return new AuthorizationDecision(true);
            }

            // 2. Tìm theo Email hoặc theo UUID
            boolean isOwner = userRepository.findByEmail(identifier)
                    .or(() -> {
                        try {
                            return userRepository.findById(UUID.fromString(identifier));
                        } catch (Exception ignored) {
                            return java.util.Optional.empty();
                        }
                    })
                    .map(user -> user.getId().equals(targetUserId))
                    .orElse(false);

            // 3. Fallback: tìm theo targetUserId rồi so sánh email
            if (!isOwner) {
                isOwner = userRepository.findById(targetUserId)
                        .map(user -> user.getEmail().equalsIgnoreCase(identifier))
                        .orElse(false);
            }

            return new AuthorizationDecision(isOwner);
        } catch (IllegalArgumentException e) {
            return new AuthorizationDecision(false);
        }
    }
}
