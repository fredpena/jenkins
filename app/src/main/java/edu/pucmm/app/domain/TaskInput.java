package edu.pucmm.app.domain;

import jakarta.validation.constraints.NotBlank;

public record TaskInput(@NotBlank(message = "title no puede estar vacio") String title) {
}
