package pulseops.mobile.be;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication(scanBasePackages = "pulseops")
public class MobileBeApp {
    public static void main(String[] args) {
        SpringApplication.run(MobileBeApp.class, args);
    }
}
