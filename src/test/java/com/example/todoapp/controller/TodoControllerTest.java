package com.example.todoapp.controller;

import com.example.todoapp.entity.Todo;
import com.example.todoapp.service.TodoService;
import com.fasterxml.jackson.databind.ObjectMapper;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.autoconfigure.web.servlet.WebMvcTest;
import org.springframework.boot.test.mock.mockito.MockBean;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;

import java.time.LocalDateTime;
import java.util.Arrays;
import java.util.List;
import java.util.Optional;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.when;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.*;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.*;

@WebMvcTest(TodoController.class)
class TodoControllerTest {

    @Autowired
    private MockMvc mockMvc;

    @MockBean
    private TodoService todoService;

    @Autowired
    private ObjectMapper objectMapper;

    private Todo testTodo;

    @BeforeEach
    void setUp() {
        testTodo = new Todo("Test Todo", "Test Description");
        testTodo.setId(1L);
        testTodo.setCreatedAt(LocalDateTime.now());
        testTodo.setUpdatedAt(LocalDateTime.now());
    }

    @Test
    void getAllTodos_ShouldReturnTodoList() throws Exception {
        List<Todo> todos = Arrays.asList(testTodo);
        when(todoService.getAllTodos()).thenReturn(todos);

        mockMvc.perform(get("/api/todos"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(jsonPath("$").isArray())
                .andExpect(jsonPath("$[0].id").value(1))
                .andExpect(jsonPath("$[0].title").value("Test Todo"))
                .andExpect(jsonPath("$[0].description").value("Test Description"))
                .andExpect(jsonPath("$[0].completed").value(false));
    }

    @Test
    void getAllTodos_WithCompletedFilter_ShouldReturnFilteredTodos() throws Exception {
        List<Todo> completedTodos = Arrays.asList(testTodo);
        when(todoService.getTodosByCompletionStatus(true)).thenReturn(completedTodos);

        mockMvc.perform(get("/api/todos").param("completed", "true"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$").isArray());
    }

    @Test
    void getTodoById_WithValidId_ShouldReturnTodo() throws Exception {
        when(todoService.getTodoById(1L)).thenReturn(Optional.of(testTodo));

        mockMvc.perform(get("/api/todos/1"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.title").value("Test Todo"));
    }

    @Test
    void getTodoById_WithInvalidId_ShouldReturnNotFound() throws Exception {
        when(todoService.getTodoById(999L)).thenReturn(Optional.empty());

        mockMvc.perform(get("/api/todos/999"))
                .andExpect(status().isNotFound());
    }

    @Test
    void createTodo_WithValidData_ShouldReturnCreatedTodo() throws Exception {
        Todo todoToCreate = new Todo("New Todo", "New Description");
        when(todoService.createTodo(any(Todo.class))).thenReturn(testTodo);

        mockMvc.perform(post("/api/todos")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(todoToCreate)))
                .andExpect(status().isCreated())
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(jsonPath("$.id").value(1))
                .andExpect(jsonPath("$.title").value("Test Todo"));
    }

    @Test
    void createTodo_WithInvalidData_ShouldReturnBadRequest() throws Exception {
        Todo invalidTodo = new Todo("", "Description");
        when(todoService.createTodo(any(Todo.class))).thenThrow(new IllegalArgumentException("Invalid data"));

        mockMvc.perform(post("/api/todos")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(invalidTodo)))
                .andExpect(status().isBadRequest());
    }

    @Test
    void updateTodo_WithValidData_ShouldReturnUpdatedTodo() throws Exception {
        Todo updatedTodo = new Todo("Updated Todo", "Updated Description");
        when(todoService.updateTodo(eq(1L), any(Todo.class))).thenReturn(Optional.of(testTodo));

        mockMvc.perform(put("/api/todos/1")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(updatedTodo)))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_JSON));
    }

    @Test
    void updateTodo_WithInvalidId_ShouldReturnNotFound() throws Exception {
        Todo updatedTodo = new Todo("Updated Todo", "Updated Description");
        when(todoService.updateTodo(eq(999L), any(Todo.class))).thenReturn(Optional.empty());

        mockMvc.perform(put("/api/todos/999")
                .contentType(MediaType.APPLICATION_JSON)
                .content(objectMapper.writeValueAsString(updatedTodo)))
                .andExpect(status().isNotFound());
    }

    @Test
    void deleteTodo_WithValidId_ShouldReturnNoContent() throws Exception {
        when(todoService.deleteTodo(1L)).thenReturn(true);

        mockMvc.perform(delete("/api/todos/1"))
                .andExpect(status().isNoContent());
    }

    @Test
    void deleteTodo_WithInvalidId_ShouldReturnNotFound() throws Exception {
        when(todoService.deleteTodo(999L)).thenReturn(false);

        mockMvc.perform(delete("/api/todos/999"))
                .andExpect(status().isNotFound());
    }

    @Test
    void getTodoStats_ShouldReturnStats() throws Exception {
        when(todoService.getTodoCount()).thenReturn(10L);
        when(todoService.getCompletedTodoCount()).thenReturn(5L);
        when(todoService.getPendingTodoCount()).thenReturn(5L);

        mockMvc.perform(get("/api/todos/stats"))
                .andExpect(status().isOk())
                .andExpect(content().contentType(MediaType.APPLICATION_JSON))
                .andExpect(jsonPath("$.total").value(10))
                .andExpect(jsonPath("$.completed").value(5))
                .andExpect(jsonPath("$.pending").value(5));
    }

    @Test
    void markTodoAsCompleted_WithValidId_ShouldReturnUpdatedTodo() throws Exception {
        when(todoService.getTodoById(1L)).thenReturn(Optional.of(testTodo));
        when(todoService.updateTodo(eq(1L), any(Todo.class))).thenReturn(Optional.of(testTodo));

        mockMvc.perform(patch("/api/todos/1/complete"))
                .andExpect(status().isOk());
    }

    @Test
    void markTodoAsCompleted_WithInvalidId_ShouldReturnNotFound() throws Exception {
        when(todoService.getTodoById(999L)).thenReturn(Optional.empty());

        mockMvc.perform(patch("/api/todos/999/complete"))
                .andExpect(status().isNotFound());
    }
}