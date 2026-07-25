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
import java.util.List;

@Slf4j
@Service
@RequiredArgsConstructor
public class NotificationService {

    private final UserRepository userRepository;
    private final AnomalyEventRepository anomalyEventRepository;

    public java.util.List<pulseops.mobile.be.dto.anomaly.AnomalyResponse> getNotificationHistory() {
        return anomalyEventRepository.findByNotificationSentTrueOrderByEvaluatedAtDesc().stream()
                .map(event -> {
                    ServiceEntity service = event.getService();
                    return pulseops.mobile.be.dto.anomaly.AnomalyResponse.builder()
                            .serviceId(service.getId())
                            .serviceName(service.getName())
                            .serviceKey(service.getServiceKey())
                            .systemId(service.getSystem() != null ? service.getSystem().getId() : null)
                            .systemName(service.getSystem() != null ? service.getSystem().getName() : null)
                            .systemDomain(service.getSystem() != null ? service.getSystem().getDomain() : null)
                            .score(event.getScore())
                            .severity(event.getSeverity())
                            .reason(event.getReason())
                            .evaluatedAt(event.getEvaluatedAt())
                            .build();
                })
                .collect(java.util.stream.Collectors.toList());
    }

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
     * Send anomaly alert notification.
     * Strategy:
     *   1. Always notify the service OWNER (by ownerUsername) if they have an FCM token.
     *   2. Also notify all ADMIN users with FCM tokens.
     * Falls back to all users with tokens if no owner is assigned.
     */
    public void sendAnomalyAlert(AnomalyEvent event, ServiceEntity service) {
        String emoji  = "CRITICAL".equals(event.getSeverity()) ? "🚨" : "⚠️";
        String title  = emoji + " " + service.getName() + " – " + event.getSeverity();
        String body   = event.getReason();
        Map<String, String> data = Map.of(
                "serviceId", String.valueOf(service.getId()),
                "severity",  event.getSeverity(),
                "score",     String.valueOf(event.getScore())
        );

        String ownerUsername = service.getOwnerUsername();

        // Collect recipients: owner + all admins (deduplicated by username)
        userRepository.findAll().stream()
                .filter(u -> u.getFcmToken() != null && !u.getFcmToken().isBlank())
                .filter(u -> {
                    boolean isOwner = u.getUsername().equals(ownerUsername);
                    boolean isAdmin = u.getRoles().stream()
                            .anyMatch(r -> "ADMIN".equalsIgnoreCase(r.getName()));
                    return isOwner || isAdmin;
                })
                .forEach(user -> {
                    if (!fcmEnabled) {
                        String tag = user.getUsername().equals(ownerUsername) ? "[owner]" : "[admin]";
                        log.info("[FCM-MOCK] Alert {} → user={} title='{}' body='{}'",
                                tag, user.getUsername(), title, body);
                    } else {
                        sendViaFirebase(user.getFcmToken(), title, body, data);
                    }
                });

        // Mark as sent
        event.setNotificationSent(true);
        anomalyEventRepository.save(event);
    }

    /**
     * Send notification when service status changes:
     *   - RUNNING → DOWN : urgent alert, team needs to act
     *   - DOWN → RUNNING  : recovery notice, issue may be auto-closed
     * Skip if service is in MAINTENANCE (planned downtime).
     */
    public void sendStatusChangeAlert(ServiceEntity service, String previousStatus, String newStatus) {
        // MAINTENANCE services suppress all status-change notifications
        if ("MAINTENANCE".equals(service.getStatus())) {
            log.info("[Notify] Service '{}' is MAINTENANCE – status-change notification suppressed ({} → {}).",
                    service.getName(), previousStatus, newStatus);
            return;
        }

        String title;
        String body;
        String eventType;

        if ("DOWN".equals(newStatus)) {
            title = "🔴 " + service.getName() + " – SERVICE DOWN";
            body  = service.getName() + " is DOWN. Issue opened automatically. Please investigate.";
            eventType = "STATUS_DOWN";
        } else if ("RUNNING".equals(newStatus) && "DOWN".equals(previousStatus)) {
            title = "✅ " + service.getName() + " – SERVICE RECOVERED";
            body  = service.getName() + " has recovered and is back to RUNNING.";
            eventType = "STATUS_RECOVERED";
        } else {
            // No notification for other transitions (e.g. MAINTENANCE changes)
            return;
        }

        Map<String, String> data = Map.of(
                "serviceId", String.valueOf(service.getId()),
                "eventType", eventType,
                "previousStatus", previousStatus,
                "newStatus", newStatus
        );

        final String titleFinal = title;
        final String bodyFinal  = body;
        String ownerUsername = service.getOwnerUsername();

        userRepository.findAll().stream()
                .filter(u -> u.getFcmToken() != null && !u.getFcmToken().isBlank())
                .filter(u -> {
                    boolean isOwner = u.getUsername().equals(ownerUsername);
                    boolean isAdmin = u.getRoles().stream()
                            .anyMatch(r -> "ADMIN".equalsIgnoreCase(r.getName()));
                    return isOwner || isAdmin;
                })
                .forEach(user -> {
                    if (!fcmEnabled) {
                        String tag = user.getUsername().equals(ownerUsername) ? "[owner]" : "[admin]";
                        log.info("[FCM-MOCK] StatusChange {} → user={} title='{}'",
                                tag, user.getUsername(), titleFinal);
                    } else {
                        sendViaFirebase(user.getFcmToken(), titleFinal, bodyFinal, data);
                    }
                });

        log.info("[Notify] Status-change alert sent: service='{}' {} → {}",
                service.getName(), previousStatus, newStatus);
    }

    // ────────────────────────────────────────────────────────────────────────

    private String sendViaFirebase(String token, String title, String body, Map<String, String> data) {
        try {
            com.google.firebase.messaging.AndroidConfig androidConfig = com.google.firebase.messaging.AndroidConfig.builder()
                    .setPriority(com.google.firebase.messaging.AndroidConfig.Priority.HIGH)
                    .setNotification(com.google.firebase.messaging.AndroidNotification.builder()
                            .setChannelId("pulseops_alerts")
                            .build())
                    .build();

            com.google.firebase.messaging.Message message = com.google.firebase.messaging.Message.builder()
                    .setToken(token)
                    .setNotification(com.google.firebase.messaging.Notification.builder()
                            .setTitle(title)
                            .setBody(body)
                            .build())
                    .setAndroidConfig(androidConfig)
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
