package edu.pucmm.app.domain;

public class TaskNotFoundException extends RuntimeException {

    public TaskNotFoundException(Long id) {
        super("Task no encontrada: " + id);
    }
}
