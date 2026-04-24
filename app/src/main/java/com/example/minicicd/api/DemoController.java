package com.example.minicicd.api;

import com.example.minicicd.config.AppProperties;
import java.time.OffsetDateTime;
import java.util.Map;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@EnableConfigurationProperties(AppProperties.class)
public class DemoController {
    private final AppProperties appProperties;

    public DemoController(AppProperties appProperties) {
        this.appProperties = appProperties;
    }

    @GetMapping("/health")
    public Map<String, String> health() {
        return Map.of("status", "UP");
    }

    @GetMapping("/version")
    public Map<String, String> version() {
        return Map.of(
            "name", appProperties.name(),
            "version", appProperties.version(),
            "time", OffsetDateTime.now().toString()
        );
    }

    @GetMapping("/hello")
    public Map<String, String> hello() {
        return Map.of("message", "hello from mini-cicd-mvp");
    }
}
