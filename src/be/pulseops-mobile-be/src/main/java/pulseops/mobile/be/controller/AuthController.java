package pulseops.mobile.be.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import pulseops.mobile.be.dto.auth.AuthResponse;
import pulseops.mobile.be.dto.auth.DeviceRegistrationRequest;
import pulseops.mobile.be.dto.auth.LoginRequest;
import pulseops.mobile.be.dto.auth.RegisterRequest;
import pulseops.mobile.be.service.AuthService;

import java.util.Map;

@RestController
@RequestMapping("/api/auth")
@RequiredArgsConstructor
@Tag(name = "Authentication", description = "Login, registration, and device management APIs")
public class AuthController {

    private final AuthService authService;

    @PostMapping("/login")
    @Operation(
        summary = "Login and receive JWT token",
        description = "Only requires username and password. Device FCM token should be registered separately via /register-device."
    )
    public ResponseEntity<AuthResponse> login(@Valid @RequestBody LoginRequest request) {
        return ResponseEntity.ok(authService.login(request));
    }

    @PostMapping("/register")
    @Operation(summary = "Register a new user (VIEWER role)")
    public ResponseEntity<AuthResponse> register(@Valid @RequestBody RegisterRequest request) {
        return ResponseEntity.ok(authService.register(request));
    }

    @PostMapping("/register-device")
    @SecurityRequirement(name = "bearerAuth")
    @Operation(
        summary = "Register device FCM token",
        description = """
            Links the current device's FCM token to a user account.
            Call this AFTER login, once per device (or after app reinstall).
            Replaces any previously registered token for the same user.
            Backend uses this token to send push notifications when anomalies are detected.
            """
    )
    public ResponseEntity<Map<String, String>> registerDevice(
            @Valid @RequestBody DeviceRegistrationRequest request) {
        String message = authService.registerDevice(request);
        return ResponseEntity.ok(Map.of(
                "message", message,
                "username", request.getUsername()
        ));
    }
}
