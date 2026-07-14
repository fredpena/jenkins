package edu.pucmm.app.domain;

import org.springframework.stereotype.Service;

import java.util.Collection;
import java.util.Map;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.atomic.AtomicLong;

/**
 * Repositorio en memoria a proposito: esta app es material didactico para el
 * pipeline de Jenkins, no un servicio de produccion. Sin base de datos externa
 * el pipeline completo (build, test, docker run, health check) corre sin
 * levantar servicios adicionales.
 */
@Service
public class TaskService {

    private final Map<Long, Task> tasks = new ConcurrentHashMap<>();
    private final AtomicLong sequence = new AtomicLong(0);

    public Collection<Task> list() {
        return tasks.values();
    }

    public Task get(Long id) {
        Task task = tasks.get(id);
        if (task == null) {
            throw new TaskNotFoundException(id);
        }
        return task;
    }

    public Task create(TaskInput input) {
        long id = sequence.incrementAndGet();
        Task task = new Task(id, input.title(), false);
        tasks.put(id, task);
        return task;
    }
}
