package pulseops.mobile.be.service;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import pulseops.mobile.be.domain.AnomalyEvent;
import pulseops.mobile.be.domain.ServiceEntity;
import pulseops.mobile.be.dto.notification.PushNotificationRequest;
import pulseops.mobile.be.repository.AnomalyEventRepository;
import pulseops.mobile.be.repository.UserRepository;

import java.util.HashMap;
import java.util.Map;

@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationService {

    private final UserRepository userRepository;
    private final AnomalyEventRepository anomalyEventRepository;

    @Value("${pulseops.fcm.enabled:false}")
    private boolean fcmEnabled;

    @Value("${pulseops.anomaly.threshold:0.7}")
    private double anomalyThreshold;

    /**
     * Send push notification to a specific FCM token or user.
     * When FCM is disabled, logs the notification instead.
     */
    public String sendNotification(PushNotificationRequest request) {
        String token = resolveToken(request);
        if (token == null || token.isBlank()) {
            return "No FCM token available for this target";
        }

        if (!fcmEnabled) {
            log.info("[FCM-MOCK] Would send to token={}: title='{}' body='{}'",
                    token.substring(0, Math.min(20, token.length())), request.getTitle(), request.getBody());
            return "Notification logged (FCM disabled – set pulseops.fcm.enabled=true to send real notifications)";
        }

        return sendViaFirebase(token, request.getTitle(), request.getBody(), buildData(request));
    }

    /**
     * Auto-send alert notification for anomaly events that haven't been notified yet.
     * Called after anomaly evaluation.
     */
    public void sendAnomalyAlert(AnomalyEvent event, ServiceEntity service) {
        if (event.getScore() < anomalyThreshold) return;

        String title = "🚨 " + service.getName() + " – " + event.getSeverity();
        String body = event.getReason();

        // Send to all admin/viewer users with FCM tokens
        userRepository.findAll().stream()
                .filter(u -> u.getFcmToken() != null && !u.getFcmToken().isBlank())
                .forEach(user -> {
                    if (!fcmEnabled) {
                        log.info("[FCM-MOCK] Alert → user={} title='{}' body='{}'", user.getUsername(), title, body);
                    } else {
                        sendViaFirebase(user.getFcmToken(), title, body, Map.of(
                                "serviceId", String.valueOf(service.getId()),
                                "severity", event.getSeverity(),
                                "score", String.valueOf(event.getScore())
                        ));
                    }
                });

        // Mark as sent
        event.setNotificationSent(true);
        anomalyEventRepository.save(event);
    }

    // ────────────────────────────────────────────────────────────────────────

    private String sendViaFirebase(String token, String title, String body, Map<String, String> data) {
        try {
            com.google.firebase.messaging.Message message = com.google.firebase.messaging.Message.builder()
                    .setToken(token)
                    .setNotification(com.google.firebase.messaging.Notification.builder()
                            .setTitle(title)
                            .setBody(body)
                            .build())
                    .putAllData(data)
                    .build();

            String messageId = com.google.firebase.messaging.FirebaseMessaging.getInstance().send(message);
            log.info("[FCM] Sent message: {}", messageId);
            return "Message sent: " + messageId;
        } catch (Exception e) {
            log.error("[FCM] Failed to send notification: {}", e.getMessage());
            return "Failed: " + e.getMessage();
        }
    }

    private String resolveToken(PushNotificationRequest request) {
        if (request.getFcmToken() != null) return request.getFcmToken();
        if (request.getUserId() != null) {
            return userRepository.findById(request.getUserId())
                    .map(u -> u.getFcmToken())
                    .orElse(null);
        }
        return null;
    }

    private Map<String, String> buildData(PushNotificationRequest request) {
        Map<String, String> data = new HashMap<>();
        if (request.getServiceId() != null) data.put("serviceId", String.valueOf(request.getServiceId()));
        if (request.getSeverity() != null) data.put("severity", request.getSeverity());
        return data;
    }
}
