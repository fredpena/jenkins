package edu.pucmm.app;

import edu.pucmm.app.domain.Task;
import edu.pucmm.app.domain.TaskInput;
import edu.pucmm.app.domain.TaskNotFoundException;
import edu.pucmm.app.domain.TaskService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;

class TaskServiceTest {

    private TaskService service;

    @BeforeEach
    void setUp() {
        service = new TaskService();
    }

    @Test
    void createAssignsIncrementalId() {
        Task first = service.create(new TaskInput("Preparar demo"));
        Task second = service.create(new TaskInput("Grabar reporte"));

        assertThat(first.id()).isEqualTo(1L);
        assertThat(second.id()).isEqualTo(2L);
        assertThat(second.done()).isFalse();
    }

    @Test
    void getReturnsCreatedTask() {
        Task created = service.create(new TaskInput("Revisar Jenkinsfile"));

        Task fetched = service.get(created.id());

        assertThat(fetched).isEqualTo(created);
    }

    @Test
    void getUnknownIdThrows() {
        assertThatThrownBy(() -> service.get(999L))
                .isInstanceOf(TaskNotFoundException.class);
    }

    @Test
    void listReturnsAllCreatedTasks() {
        service.create(new TaskInput("Tarea 1"));
        service.create(new TaskInput("Tarea 2"));

        assertThat(service.list()).hasSize(2);
    }
}
