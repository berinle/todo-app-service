package com.example.todoapp.controller;

import com.example.todoapp.entity.Todo;
import com.example.todoapp.service.TodoService;
import jakarta.validation.Valid;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.util.List;
import java.util.Map;

import org.springframework.cloud.context.config.annotation.RefreshScope;

@RestController
@RequestMapping("/api/todos")
@CrossOrigin(origins = "*")
public class TodoController {
    
    private final TodoService todoService;
    
    @Autowired
    public TodoController(TodoService todoService) {
        this.todoService = todoService;
    }
    
    @GetMapping
    public ResponseEntity<List<Todo>> getAllTodos(
            @RequestParam(required = false) Boolean completed,
            @RequestParam(required = false) String search) {
        
        List<Todo> todos;
        
        if (search != null && !search.trim().isEmpty()) {
            todos = todoService.searchTodosByTitle(search);
        } else if (completed != null) {
            todos = todoService.getTodosByCompletionStatus(completed);
        } else {
            todos = todoService.getAllTodos();
        }
        
        return ResponseEntity.ok(todos);
    }
    
    @GetMapping("/{id}")
    public ResponseEntity<Todo> getTodoById(@PathVariable Long id) {
        return todoService.getTodoById(id)
                .map(todo -> ResponseEntity.ok(todo))
                .orElse(ResponseEntity.notFound().build());
    }
    
    @PostMapping
    public ResponseEntity<Todo> createTodo(@Valid @RequestBody Todo todo) {
        try {
            Todo createdTodo = todoService.createTodo(todo);
            return ResponseEntity.status(HttpStatus.CREATED).body(createdTodo);
        } catch (IllegalArgumentException e) {
            return ResponseEntity.badRequest().build();
        }
    }
    
    @PutMapping("/{id}")
    public ResponseEntity<Todo> updateTodo(@PathVariable Long id, @Valid @RequestBody Todo todo) {
        return todoService.updateTodo(id, todo)
                .map(updatedTodo -> ResponseEntity.ok(updatedTodo))
                .orElse(ResponseEntity.notFound().build());
    }
    
    @DeleteMapping("/{id}")
    public ResponseEntity<Void> deleteTodo(@PathVariable Long id) {
        if (todoService.deleteTodo(id)) {
            return ResponseEntity.noContent().build();
        } else {
            return ResponseEntity.notFound().build();
        }
    }
    
    @GetMapping("/stats")
    public ResponseEntity<Map<String, Long>> getTodoStats() {
        System.out.println("Getting todo stats == HELLO WORLD 112!!");
        Map<String, Long> stats = Map.of(
                "total", todoService.getTodoCount(),
                "completed", todoService.getCompletedTodoCount(),
                "pending", todoService.getPendingTodoCount()
        );
        return ResponseEntity.ok(stats);
    }
    
    @PatchMapping("/{id}/complete")
    public ResponseEntity<Todo> markTodoAsCompleted(@PathVariable Long id) {
        return todoService.getTodoById(id)
                .map(todo -> {
                    todo.setCompleted(true);
                    return todoService.updateTodo(id, todo)
                            .map(updatedTodo -> ResponseEntity.ok(updatedTodo))
                            .orElse(ResponseEntity.notFound().build());
                })
                .orElse(ResponseEntity.notFound().build());
    }
    
    @PatchMapping("/{id}/incomplete")
    public ResponseEntity<Todo> markTodoAsIncomplete(@PathVariable Long id) {
        return todoService.getTodoById(id)
                .map(todo -> {
                    todo.setCompleted(false);
                    return todoService.updateTodo(id, todo)
                            .map(updatedTodo -> ResponseEntity.ok(updatedTodo))
                            .orElse(ResponseEntity.notFound().build());
                })
                .orElse(ResponseEntity.notFound().build());
    }

    @GetMapping("/devtools/ping")
    public ResponseEntity<Map<String, String>> devtoolsPing() {
        return ResponseEntity.ok(Map.of("version", "v2"));
    }

    @GetMapping("/devtools/ping2")
    public ResponseEntity<Map<String, String>> devtoolsPing2() {
        return ResponseEntity.ok(Map.of("message", "pong"));
    }
}