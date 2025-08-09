package com.example.todoapp.service;

import com.example.todoapp.entity.Todo;
import com.example.todoapp.repository.TodoRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;

import java.util.Arrays;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.*;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

@ExtendWith(MockitoExtension.class)
class TodoServiceTest {

    @Mock
    private TodoRepository todoRepository;

    @InjectMocks
    private TodoService todoService;

    private Todo testTodo;

    @BeforeEach
    void setUp() {
        testTodo = new Todo("Test Todo", "Test Description");
        testTodo.setId(1L);
    }

    @Test
    void getAllTodos_ShouldReturnAllTodos() {
        List<Todo> todos = Arrays.asList(testTodo);
        when(todoRepository.findAllOrderByCreatedAtDesc()).thenReturn(todos);

        List<Todo> result = todoService.getAllTodos();

        assertEquals(1, result.size());
        assertEquals(testTodo.getTitle(), result.get(0).getTitle());
        verify(todoRepository).findAllOrderByCreatedAtDesc();
    }

    @Test
    void getTodoById_WithValidId_ShouldReturnTodo() {
        when(todoRepository.findById(1L)).thenReturn(Optional.of(testTodo));

        Optional<Todo> result = todoService.getTodoById(1L);

        assertTrue(result.isPresent());
        assertEquals(testTodo.getTitle(), result.get().getTitle());
        verify(todoRepository).findById(1L);
    }

    @Test
    void getTodoById_WithInvalidId_ShouldReturnEmpty() {
        when(todoRepository.findById(anyLong())).thenReturn(Optional.empty());

        Optional<Todo> result = todoService.getTodoById(999L);

        assertFalse(result.isPresent());
        verify(todoRepository).findById(999L);
    }

    @Test
    void getTodoById_WithNullId_ShouldReturnEmpty() {
        Optional<Todo> result = todoService.getTodoById(null);

        assertFalse(result.isPresent());
        verify(todoRepository, never()).findById(any());
    }

    @Test
    void createTodo_WithValidTodo_ShouldReturnCreatedTodo() {
        Todo todoToCreate = new Todo("New Todo", "New Description");
        when(todoRepository.save(any(Todo.class))).thenReturn(testTodo);

        Todo result = todoService.createTodo(todoToCreate);

        assertNotNull(result);
        assertEquals(testTodo.getId(), result.getId());
        verify(todoRepository).save(any(Todo.class));
    }

    @Test
    void createTodo_WithNullTodo_ShouldThrowException() {
        assertThrows(IllegalArgumentException.class, () -> {
            todoService.createTodo(null);
        });
        verify(todoRepository, never()).save(any());
    }

    @Test
    void createTodo_WithEmptyTitle_ShouldThrowException() {
        Todo invalidTodo = new Todo("", "Description");
        
        assertThrows(IllegalArgumentException.class, () -> {
            todoService.createTodo(invalidTodo);
        });
        verify(todoRepository, never()).save(any());
    }

    @Test
    void updateTodo_WithValidData_ShouldReturnUpdatedTodo() {
        Todo updateData = new Todo("Updated Title", "Updated Description");
        updateData.setCompleted(true);
        
        when(todoRepository.findById(1L)).thenReturn(Optional.of(testTodo));
        when(todoRepository.save(any(Todo.class))).thenReturn(testTodo);

        Optional<Todo> result = todoService.updateTodo(1L, updateData);

        assertTrue(result.isPresent());
        verify(todoRepository).findById(1L);
        verify(todoRepository).save(any(Todo.class));
    }

    @Test
    void updateTodo_WithNonExistentId_ShouldReturnEmpty() {
        when(todoRepository.findById(999L)).thenReturn(Optional.empty());

        Optional<Todo> result = todoService.updateTodo(999L, testTodo);

        assertFalse(result.isPresent());
        verify(todoRepository).findById(999L);
        verify(todoRepository, never()).save(any());
    }

    @Test
    void deleteTodo_WithValidId_ShouldReturnTrue() {
        when(todoRepository.existsById(1L)).thenReturn(true);

        boolean result = todoService.deleteTodo(1L);

        assertTrue(result);
        verify(todoRepository).existsById(1L);
        verify(todoRepository).deleteById(1L);
    }

    @Test
    void deleteTodo_WithNonExistentId_ShouldReturnFalse() {
        when(todoRepository.existsById(999L)).thenReturn(false);

        boolean result = todoService.deleteTodo(999L);

        assertFalse(result);
        verify(todoRepository).existsById(999L);
        verify(todoRepository, never()).deleteById(any());
    }

    @Test
    void getTodosByCompletionStatus_ShouldReturnFilteredTodos() {
        List<Todo> completedTodos = Arrays.asList(testTodo);
        when(todoRepository.findByCompleted(true)).thenReturn(completedTodos);

        List<Todo> result = todoService.getTodosByCompletionStatus(true);

        assertEquals(1, result.size());
        verify(todoRepository).findByCompleted(true);
    }

    @Test
    void getTodoCount_ShouldReturnCount() {
        when(todoRepository.count()).thenReturn(5L);

        long result = todoService.getTodoCount();

        assertEquals(5L, result);
        verify(todoRepository).count();
    }
}