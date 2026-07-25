package pulseops.mobile.be.dto.auth;

import jakarta.validation.constraints.NotBlank;
import lombok.Data;

/**
 * Request body for POST /api/auth/register-device
 * Called by Flutter after login to link this device's FCM token to the user account.
 */
@Data
public class DeviceRegistrationRequest {

    @NotBlank(message = "Username is required")
    private String username;

    @NotBlank(message = "FCM token is required")
    private String fcmToken;
}
