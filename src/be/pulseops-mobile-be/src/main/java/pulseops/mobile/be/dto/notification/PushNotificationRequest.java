package pulseops.mobile.be.dto.notification;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

@Data
public class PushNotificationRequest {

    /** Target FCM device token (optional, uses user's stored token if null) */
    private String fcmToken;

    /** Target user ID (optional, looks up their fcmToken from DB) */
    private Long userId;

    @NotBlank
    private String title;

    @NotBlank
    private String body;

    /** Optional: service ID for deep-link in mobile */
    private Long serviceId;

    /** NORMAL | WARNING | CRITICAL */
    private String severity;
}
