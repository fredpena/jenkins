package edu.pucmm.app.web;

import org.springframework.beans.factory.annotation.Value;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RestController;

import java.util.Map;

/**
 * Endpoint simple para validar, tras un "docker run" en el pipeline, que la
 * imagen desplegada corresponde al build esperado (tag = BUILD_NUMBER).
 */
@RestController
public class InfoController {

    @Value("${app.build.number:local}")
    private String buildNumber;

    @GetMapping("/api/info")
    public Map<String, String> info() {
        return Map.of(
                "app", "tasks-api",
                "buildNumber", buildNumber
        );
    }
}
