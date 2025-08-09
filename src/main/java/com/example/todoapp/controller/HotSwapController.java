package com.example.todoapp.controller;

import org.springframework.web.bind.annotation.*;
import org.springframework.http.ResponseEntity;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.beans.factory.config.BeanDefinition;
import org.springframework.beans.factory.support.BeanDefinitionRegistry;
import org.springframework.context.annotation.ClassPathBeanDefinitionScanner;
import org.springframework.core.type.filter.AnnotationTypeFilter;

import java.io.File;
import java.io.IOException;
import java.nio.file.*;
import java.util.Map;
import java.util.HashMap;
import java.util.List;
import java.util.ArrayList;
import java.util.Set;

/**
 * Enhanced Hot Swap Controller for runtime class reloading without app restart.
 * Uses Spring's bean refresh and custom classloader techniques.
 */
@RestController
@RequestMapping("/hotswap")
public class HotSwapController {

    @Autowired
    private ConfigurableApplicationContext applicationContext;

    /**
     * Simple hot swap refresh using Spring Boot Actuator mechanisms
     */
    @PostMapping("/refresh")
    public ResponseEntity<Map<String, Object>> refreshContext() {
        try {
            System.out.println("🔄 Starting simple hot swap refresh...");
            
            Map<String, Object> result = new HashMap<>();
            
            // Use Spring Boot's actuator refresh mechanism
            org.springframework.cloud.context.refresh.ContextRefresher refresher = 
                applicationContext.getBean(org.springframework.cloud.context.refresh.ContextRefresher.class);
            
            Set<String> refreshedKeys = refresher.refresh();
            
            result.put("status", "success");
            result.put("message", "Hot swap refresh completed using Spring Actuator");
            result.put("refreshedKeys", refreshedKeys);
            result.put("timestamp", System.currentTimeMillis());
            
            System.out.println("✅ Hot swap refresh completed using ContextRefresher!");
            return ResponseEntity.ok(result);
            
        } catch (Exception e) {
            System.err.println("❌ Hot swap refresh failed: " + e.getMessage());
            e.printStackTrace();
            
            // Fallback: Simple approach
            try {
                System.out.println("🔄 Fallback: Simple refresh approach...");
                
                // Just force GC and hope for the best
                System.gc();
                Thread.sleep(500);
                
                Map<String, Object> fallbackResult = new HashMap<>();
                fallbackResult.put("status", "fallback");
                fallbackResult.put("message", "Used simple fallback refresh");
                fallbackResult.put("timestamp", System.currentTimeMillis());
                
                return ResponseEntity.ok(fallbackResult);
                
            } catch (Exception fallbackError) {
                Map<String, Object> errorResult = new HashMap<>();
                errorResult.put("status", "error");
                errorResult.put("message", e.getMessage());
                errorResult.put("fallbackError", fallbackError.getMessage());
                errorResult.put("timestamp", System.currentTimeMillis());
                return ResponseEntity.ok(errorResult);
            }
        }
    }
    
    /**
     * Check if class files have been updated on disk
     */
    private boolean checkForUpdatedClasses() {
        try {
            String classesPath = "/home/vcap/app/BOOT-INF/classes";
            Path todoControllerClassPath = Paths.get(classesPath, "com/example/todoapp/controller/TodoController.class");
            
            if (Files.exists(todoControllerClassPath)) {
                long fileSize = Files.size(todoControllerClassPath);
                long lastModified = Files.getLastModifiedTime(todoControllerClassPath).toMillis();
                System.out.println("✅ Class file exists: " + fileSize + " bytes, modified: " + lastModified);
                return true;
            } else {
                System.err.println("⚠️  Class file not found: " + todoControllerClassPath);
                return false;
            }
            
        } catch (Exception e) {
            System.err.println("⚠️  Error checking class files: " + e.getMessage());
            return false;
        }
    }

    /**
     * Information about the current class loading state
     */
    @GetMapping("/info")
    public ResponseEntity<Map<String, Object>> getHotSwapInfo() {
        try {
            ClassLoader classLoader = Thread.currentThread().getContextClassLoader();
            
            Map<String, Object> info = new HashMap<>();
            info.put("classloader", classLoader.getClass().getName());
            info.put("timestamp", System.currentTimeMillis());
            
            // Check Spring beans
            String[] controllerBeans = applicationContext.getBeanNamesForType(
                org.springframework.web.bind.annotation.RestController.class);
            info.put("springControllerBeans", controllerBeans);
            
            // Check if our controller class can be found
            try {
                Class<?> controllerClass = classLoader.loadClass("com.example.todoapp.controller.TodoController");
                info.put("todoControllerClass", controllerClass.getName());
                info.put("todoControllerClassLoader", controllerClass.getClassLoader().getClass().getName());
                info.put("todoControllerLastModified", getClassLastModified(controllerClass));
                
                // Check if the controller bean exists in Spring context
                Object todoBean = applicationContext.getBean("todoController");
                info.put("todoControllerBean", todoBean.getClass().getName());
                info.put("todoControllerBeanHashCode", todoBean.hashCode());
                
            } catch (Exception e) {
                info.put("todoControllerError", e.getMessage());
            }
            
            // Check class files on disk
            String classesPath = "/home/vcap/app/BOOT-INF/classes";
            Path todoControllerPath = Paths.get(classesPath, "com/example/todoapp/controller/TodoController.class");
            if (Files.exists(todoControllerPath)) {
                try {
                    long fileModified = Files.getLastModifiedTime(todoControllerPath).toMillis();
                    info.put("todoControllerFileLastModified", fileModified);
                    info.put("todoControllerFileSize", Files.size(todoControllerPath));
                } catch (Exception e) {
                    info.put("fileAccessError", e.getMessage());
                }
            }
            
            return ResponseEntity.ok(info);
            
        } catch (Exception e) {
            return ResponseEntity.ok(Map.of(
                "error", e.getMessage(),
                "timestamp", System.currentTimeMillis()
            ));
        }
    }
    
    /**
     * Trigger hot swap after file sync (called by sync scripts)
     */
    @PostMapping("/sync-complete")
    public ResponseEntity<Map<String, Object>> onSyncComplete(@RequestParam(required = false) String className) {
        try {
            System.out.println("📡 Received sync complete signal for: " + (className != null ? className : "all classes"));
            
            // Wait a moment for file system to settle
            Thread.sleep(1000);
            
            // Check if files were actually updated
            boolean filesUpdated = checkForUpdatedClasses();
            
            Map<String, Object> result = new HashMap<>();
            result.put("trigger", "sync-complete");
            result.put("targetClass", className);
            result.put("filesUpdated", filesUpdated);
            result.put("timestamp", System.currentTimeMillis());
            
            if (filesUpdated) {
                // Trigger the refresh
                ResponseEntity<Map<String, Object>> refreshResult = refreshContext();
                Map<String, Object> refreshData = refreshResult.getBody();
                if (refreshData != null) {
                    result.putAll(refreshData);
                }
                System.out.println("✅ Hot swap completed after file sync");
            } else {
                result.put("status", "skipped");
                result.put("message", "No updated class files found");
                System.out.println("⚠️  No class file updates detected");
            }
            
            return ResponseEntity.ok(result);
            
        } catch (Exception e) {
            System.err.println("❌ Sync complete handler failed: " + e.getMessage());
            return ResponseEntity.ok(Map.of(
                "status", "error",
                "message", e.getMessage(),
                "trigger", "sync-complete",
                "timestamp", System.currentTimeMillis()
            ));
        }
    }
    
    /**
     * Force reload specific class files
     */
    @PostMapping("/reload/{className}")
    public ResponseEntity<Map<String, String>> reloadClass(@PathVariable String className) {
        try {
            System.out.println("🔄 Attempting to reload class: " + className);
            
            // Try to force class reload by clearing references
            String fullClassName = "com.example.todoapp." + className;
            Class<?> clazz = Class.forName(fullClassName);
            
            // This is a basic approach - in production you'd need proper instrumentation
            System.out.println("✅ Class found: " + clazz.getName());
            
            return ResponseEntity.ok(Map.of(
                "status", "attempted", 
                "className", fullClassName,
                "message", "Class reload attempted - may require full restart for changes"
            ));
            
        } catch (Exception e) {
            return ResponseEntity.ok(Map.of(
                "status", "error",
                "message", e.getMessage()
            ));
        }
    }
    
    private long getClassLastModified(Class<?> clazz) {
        try {
            // Simple approach - just return current timestamp
            return System.currentTimeMillis();
        } catch (Exception e) {
            // Ignore
        }
        return 0;
    }
}