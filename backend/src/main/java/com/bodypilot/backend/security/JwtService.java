package com.bodypilot.backend.security;

import io.jsonwebtoken.Claims;
import io.jsonwebtoken.Header;
import io.jsonwebtoken.Jwts;
import io.jsonwebtoken.io.Decoders;
import io.jsonwebtoken.security.Jwk;
import io.jsonwebtoken.security.JwkSet;
import io.jsonwebtoken.security.Jwks;
import io.jsonwebtoken.security.Keys;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.security.core.userdetails.UserDetails;
import org.springframework.stereotype.Service;

import javax.crypto.SecretKey;
import java.net.URI;
import java.net.http.HttpClient;
import java.net.http.HttpRequest;
import java.net.http.HttpResponse;
import java.security.Key;
import java.time.Duration;
import java.util.Date;
import java.util.HashMap;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.function.Function;

@Service
public class JwtService {

    @Value("${supabase.jwks-url:}")
    private String jwksUrl;

    @Value("${application.security.jwt.secret-key:}")
    private String secretKey;

    @Value("${application.security.jwt.expiration:86400000}")
    private long jwtExpiration;

    private final Map<String, Key> jwksCache = new ConcurrentHashMap<>();
    private volatile long lastJwksFetchTime = 0;
    private static final long JWKS_CACHE_TTL_MS = 60 * 60 * 1000; // 1 hour

    public String extractUsername(String token) {
        return extractClaim(token, Claims::getSubject);
    }

    public String extractEmail(String token) {
        try {
            Claims claims = extractAllClaims(token);
            String email = claims.get("email", String.class);
            if (email != null && !email.trim().isEmpty()) {
                return email;
            }
            return claims.getSubject();
        } catch (Exception e) {
            return null;
        }
    }

    public String extractUserId(String token) {
        try {
            return extractClaim(token, Claims::getSubject);
        } catch (Exception e) {
            return null;
        }
    }

    public <T> T extractClaim(String token, Function<Claims, T> claimsResolver) {
        final Claims claims = extractAllClaims(token);
        return claimsResolver.apply(claims);
    }

    public String generateToken(UserDetails userDetails) {
        return generateToken(new HashMap<>(), userDetails);
    }

    public String generateToken(Map<String, Object> extraClaims, UserDetails userDetails) {
        return buildToken(extraClaims, userDetails, jwtExpiration);
    }

    private String buildToken(
            Map<String, Object> extraClaims,
            UserDetails userDetails,
            long expiration
    ) {
        return Jwts.builder()
                .claims(extraClaims)
                .subject(userDetails.getUsername())
                .issuedAt(new Date())
                .expiration(new Date(System.currentTimeMillis() + expiration))
                .signWith(getSignInKey(), Jwts.SIG.HS256)
                .compact();
    }

    public boolean isTokenValid(String token, UserDetails userDetails) {
        try {
            final String email = extractEmail(token);
            final String subject = extractClaim(token, Claims::getSubject);
            boolean usernameMatches = (email != null && email.equalsIgnoreCase(userDetails.getUsername()))
                    || (subject != null && subject.equalsIgnoreCase(userDetails.getUsername()));
            return usernameMatches && !isTokenExpired(token);
        } catch (Exception e) {
            return false;
        }
    }

    private boolean isTokenExpired(String token) {
        return extractExpiration(token).before(new Date());
    }

    private Date extractExpiration(String token) {
        return extractClaim(token, Claims::getExpiration);
    }

    private Claims extractAllClaims(String token) {
        return Jwts.parser()
                .keyLocator(this::locateVerificationKey)
                .build()
                .parseSignedClaims(token)
                .getPayload();
    }

    private Key locateVerificationKey(Header header) {
        String kid = (header != null && header.get("kid") != null) ? header.get("kid").toString() : null;
        if (kid != null) {
            Key key = getKeyByKid(kid);
            if (key != null) {
                return key;
            }
        }
        // Fallback to symmetric secret key if configured
        if (secretKey != null && !secretKey.trim().isEmpty()) {
            return getSignInKey();
        }
        // Fallback to available JWKS keys if kid is omitted
        if (!jwksCache.isEmpty()) {
            return jwksCache.values().iterator().next();
        }
        refreshJwksCache();
        if (!jwksCache.isEmpty()) {
            return jwksCache.values().iterator().next();
        }
        return getSignInKey();
    }

    private Key getKeyByKid(String kid) {
        Key key = jwksCache.get(kid);
        if (key != null && (System.currentTimeMillis() - lastJwksFetchTime < JWKS_CACHE_TTL_MS)) {
            return key;
        }
        refreshJwksCache();
        return jwksCache.get(kid);
    }

    private synchronized void refreshJwksCache() {
        if (jwksUrl == null || jwksUrl.trim().isEmpty()) {
            return;
        }
        try {
            HttpClient client = HttpClient.newBuilder()
                    .connectTimeout(Duration.ofSeconds(5))
                    .build();
            HttpRequest request = HttpRequest.newBuilder()
                    .uri(URI.create(jwksUrl))
                    .timeout(Duration.ofSeconds(5))
                    .GET()
                    .build();
            HttpResponse<String> response = client.send(request, HttpResponse.BodyHandlers.ofString());
            if (response.statusCode() == 200) {
                JwkSet jwkSet = Jwks.setParser().build().parse(response.body());
                for (Jwk<?> jwk : jwkSet.getKeys()) {
                    if (jwk.getId() != null) {
                        jwksCache.put(jwk.getId(), jwk.toKey());
                    }
                }
                lastJwksFetchTime = System.currentTimeMillis();
            }
        } catch (Exception ignored) {
        }
    }

    private SecretKey getSignInKey() {
        if (secretKey == null || secretKey.trim().isEmpty()) {
            byte[] fallbackKey = "default-fallback-secret-key-32-chars-long!".getBytes(java.nio.charset.StandardCharsets.UTF_8);
            return Keys.hmacShaKeyFor(fallbackKey);
        }
        byte[] keyBytes;
        try {
            keyBytes = Decoders.BASE64.decode(secretKey);
            if (keyBytes.length < 32) {
                keyBytes = secretKey.getBytes(java.nio.charset.StandardCharsets.UTF_8);
            }
        } catch (Exception e) {
            keyBytes = secretKey.getBytes(java.nio.charset.StandardCharsets.UTF_8);
        }
        return Keys.hmacShaKeyFor(keyBytes);
    }
}
