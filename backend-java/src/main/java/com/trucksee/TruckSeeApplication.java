package com.trucksee;

import org.springframework.boot.SpringApplication;
import org.springframework.boot.autoconfigure.SpringBootApplication;
import org.springframework.boot.context.properties.ConfigurationPropertiesScan;

@SpringBootApplication
@ConfigurationPropertiesScan
public class TruckSeeApplication {

    public static void main(String[] args) {
        SpringApplication.run(TruckSeeApplication.class, args);
    }
}
