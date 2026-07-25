package pulseops.mobile.be;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.scheduling.annotation.EnableScheduling;

@SpringBootApplication(scanBasePackages = "pulseops")
@EnableScheduling
public class MobileBeApp {
    public static void main(String[] args) {
        SpringApplication.run(MobileBeApp.class, args);
    }
}
