package pulseops.mobile.be.controller;

import io.swagger.v3.oas.annotations.Operation;
import io.swagger.v3.oas.annotations.security.SecurityRequirement;
import io.swagger.v3.oas.annotations.tags.Tag;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import pulseops.mobile.be.dto.notification.PushNotificationRequest;
import pulseops.mobile.be.service.NotificationService;

import java.util.Map;

@RestController
@RequestMapping("/api/notifications")
@RequiredArgsConstructor
@Tag(name = "Notifications", description = "Push notification via Firebase Cloud Messaging")
@SecurityRequirement(name = "bearerAuth")
public class NotificationController {

    private final NotificationService notificationService;

    @PostMapping("/push")
    @Operation(summary = "Send a push notification to a specific device or user")
    public ResponseEntity<Map<String, String>> push(@Valid @RequestBody PushNotificationRequest request) {
        String result = notificationService.sendNotification(request);
        return ResponseEntity.ok(Map.of("result", result));
    }

    @GetMapping
    @Operation(summary = "Get push notification history (recently sent alerts)")
    public ResponseEntity<java.util.List<pulseops.mobile.be.dto.anomaly.AnomalyResponse>> getHistory() {
        return ResponseEntity.ok(notificationService.getNotificationHistory());
    }
}
