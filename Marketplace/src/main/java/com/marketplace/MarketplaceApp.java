package com.marketplace;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;

@SpringBootApplication
@org.springframework.scheduling.annotation.EnableScheduling // the morning expiry alerts
public class MarketplaceApp {
    public static void main(String[] args) {
        SpringApplication.run(MarketplaceApp.class, args);
    }
}
