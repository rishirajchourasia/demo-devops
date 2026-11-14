package com.devops.demo;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

    @RestController
    public class DevOpsController {

        @GetMapping("/api/hello")
        public Map<String, String> hello() {
            return Map.of(
                    "message", "Hello from AWS!",
                    "status", "Application successfully deployed"
            );
        }

        @GetMapping("/api/health")
        public Map<String, String> health() {
            return Map.of(
                    "status", "UP"
            );
        }

        @GetMapping("/api/info")
        public Map<String, String> info() {
            return Map.of(
                    "application", "DevOps Demo API",
                    "environment", "AWS EC2",
                    "version", "1.0.0"
            );
        }
    }


