package com.example.todoapp.service;

import com.example.todoapp.entity.Todo;
import com.example.todoapp.repository.TodoRepository;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.stereotype.Service;

import java.util.List;
import java.util.Optional;

@Service
public class TodoService {
    
    private final TodoRepository todoRepository;
    
    @Autowired
    public TodoService(TodoRepository todoRepository) {
        this.todoRepository = todoRepository;
    }
    
    public List<Todo> getAllTodos() {
        return todoRepository.findAllOrderByCreatedAtDesc();
    }
    
    public Optional<Todo> getTodoById(Long id) {
        if (id == null || id <= 0) {
            return Optional.empty();
        }
        return todoRepository.findById(id);
    }
    
    public Todo createTodo(Todo todo) {
        if (todo == null || todo.getTitle() == null || todo.getTitle().trim().isEmpty()) {
            throw new IllegalArgumentException("Todo title cannot be null or empty");
        }
        
        Todo newTodo = new Todo();
        newTodo.setTitle(todo.getTitle().trim());
        newTodo.setDescription(todo.getDescription() != null ? todo.getDescription().trim() : null);
        newTodo.setCompleted(false);
        
        return todoRepository.save(newTodo);
    }
    
    public Optional<Todo> updateTodo(Long id, Todo todoUpdate) {
        if (id == null || id <= 0) {
            return Optional.empty();
        }
        
        return todoRepository.findById(id).map(existingTodo -> {
            if (todoUpdate.getTitle() != null && !todoUpdate.getTitle().trim().isEmpty()) {
                existingTodo.setTitle(todoUpdate.getTitle().trim());
            }
            
            if (todoUpdate.getDescription() != null) {
                existingTodo.setDescription(todoUpdate.getDescription().trim());
            }
            
            existingTodo.setCompleted(todoUpdate.isCompleted());
            
            return todoRepository.save(existingTodo);
        });
    }
    
    public boolean deleteTodo(Long id) {
        if (id == null || id <= 0) {
            return false;
        }
        
        if (todoRepository.existsById(id)) {
            todoRepository.deleteById(id);
            return true;
        }
        return false;
    }
    
    public List<Todo> getTodosByCompletionStatus(boolean completed) {
        return todoRepository.findByCompleted(completed);
    }
    
    public List<Todo> searchTodosByTitle(String title) {
        if (title == null || title.trim().isEmpty()) {
            return getAllTodos();
        }
        return todoRepository.findByTitleContainingIgnoreCase(title.trim());
    }
    
    public long getTodoCount() {
        return todoRepository.count();
    }
    
    public long getCompletedTodoCount() {
        return todoRepository.findByCompleted(true).size();
    }
    
    public long getPendingTodoCount() {
        return todoRepository.findByCompleted(false).size();
    }
}