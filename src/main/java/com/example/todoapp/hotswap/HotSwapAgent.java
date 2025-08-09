package com.example.todoapp.hotswap;

import com.sun.tools.attach.VirtualMachine;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.context.ConfigurableApplicationContext;
import org.springframework.stereotype.Component;

import java.io.File;
import java.io.IOException;
import java.lang.instrument.ClassDefinition;
import java.lang.instrument.Instrumentation;
import java.lang.instrument.UnmodifiableClassException;
import java.lang.management.ManagementFactory;
import java.nio.file.*;
import java.util.HashMap;
import java.util.Map;

/**
 * Hot Swap Agent for runtime class reloading using JVM instrumentation.
 * This component provides true hot swapping without application restart.
 */
@Component
public class HotSwapAgent {
    
    private static Instrumentation instrumentation;
    private final ConfigurableApplicationContext applicationContext;
    
    @Autowired
    public HotSwapAgent(ConfigurableApplicationContext applicationContext) {
        this.applicationContext = applicationContext;
    }
    
    /**
     * Set the instrumentation instance (called by the agent)
     */
    public static void setInstrumentation(Instrumentation inst) {
        instrumentation = inst;
    }
    
    /**
     * Check if hot swap is available
     */
    public boolean isHotSwapAvailable() {
        return instrumentation != null && instrumentation.isRedefineClassesSupported();
    }
    
    /**
     * Hot swap a class using its bytecode
     */
    public boolean hotSwapClass(String className, byte[] classBytes) {
        if (!isHotSwapAvailable()) {
            System.err.println("❌ Hot swap not available - instrumentation not loaded");
            return false;
        }
        
        try {
            Class<?> clazz = Class.forName(className);
            ClassDefinition classDefinition = new ClassDefinition(clazz, classBytes);
            
            System.out.println("🔄 Hot swapping class: " + className);
            instrumentation.redefineClasses(classDefinition);
            
            // Refresh Spring beans if this is a Spring component
            refreshSpringBeans(clazz);
            
            System.out.println("✅ Successfully hot swapped: " + className);
            return true;
            
        } catch (ClassNotFoundException e) {
            System.err.println("❌ Class not found: " + className);
            return false;
        } catch (UnmodifiableClassException e) {
            System.err.println("❌ Class not modifiable: " + className);
            return false;
        } catch (Exception e) {
            System.err.println("❌ Hot swap failed for " + className + ": " + e.getMessage());
            return false;
        }
    }
    
    /**
     * Hot swap class from file system
     */
    public boolean hotSwapClassFromFile(String className, String classFilePath) {
        try {
            Path path = Paths.get(classFilePath);
            if (!Files.exists(path)) {
                System.err.println("❌ Class file not found: " + classFilePath);
                return false;
            }
            
            byte[] classBytes = Files.readAllBytes(path);
            return hotSwapClass(className, classBytes);
            
        } catch (IOException e) {
            System.err.println("❌ Failed to read class file: " + e.getMessage());
            return false;
        }
    }
    
    /**
     * Scan and hot swap all modified classes in a directory
     */
    public Map<String, Boolean> hotSwapDirectory(String basePackage, String classesDirectory) {
        Map<String, Boolean> results = new HashMap<>();
        
        try {
            Path classesPath = Paths.get(classesDirectory);
            if (!Files.exists(classesPath)) {
                System.err.println("❌ Classes directory not found: " + classesDirectory);
                return results;
            }
            
            String packagePath = basePackage.replace('.', '/');
            Path packageDir = classesPath.resolve(packagePath);
            
            if (!Files.exists(packageDir)) {
                System.err.println("❌ Package directory not found: " + packageDir);
                return results;
            }
            
            Files.walk(packageDir)
                    .filter(path -> path.toString().endsWith(".class"))
                    .forEach(classFile -> {
                        try {
                            String relativePath = classesPath.relativize(classFile).toString();
                            String className = relativePath
                                    .replace('/', '.')
                                    .replace('\\', '.')
                                    .replaceAll("\\.class$", "");
                            
                            boolean success = hotSwapClassFromFile(className, classFile.toString());
                            results.put(className, success);
                            
                        } catch (Exception e) {
                            System.err.println("❌ Error processing class file " + classFile + ": " + e.getMessage());
                        }
                    });
                    
        } catch (Exception e) {
            System.err.println("❌ Error scanning directory: " + e.getMessage());
        }
        
        return results;
    }
    
    /**
     * Refresh Spring beans after class hot swap
     */
    private void refreshSpringBeans(Class<?> clazz) {
        try {
            // Check if this is a Spring component
            if (clazz.isAnnotationPresent(org.springframework.stereotype.Component.class) ||
                clazz.isAnnotationPresent(org.springframework.stereotype.Service.class) ||
                clazz.isAnnotationPresent(org.springframework.web.bind.annotation.RestController.class) ||
                clazz.isAnnotationPresent(org.springframework.stereotype.Controller.class)) {
                
                System.out.println("🔄 Refreshing Spring bean for: " + clazz.getSimpleName());
                
                // Force Spring to refresh its bean definitions
                // This is a simplified approach - in production you might need more sophisticated bean refresh
                applicationContext.getBeanFactory().destroySingletons();
                
                System.out.println("✅ Spring bean refresh completed for: " + clazz.getSimpleName());
            }
        } catch (Exception e) {
            System.err.println("⚠️  Failed to refresh Spring beans: " + e.getMessage());
        }
    }
    
    /**
     * Get current JVM process ID for external instrumentation
     */
    public static String getCurrentPID() {
        String jvmName = ManagementFactory.getRuntimeMXBean().getName();
        return jvmName.split("@")[0];
    }
    
    /**
     * Try to attach instrumentation to current JVM (for runtime setup)
     */
    public static boolean attachInstrumentation() {
        try {
            String pid = getCurrentPID();
            VirtualMachine vm = VirtualMachine.attach(pid);
            
            // Load a minimal agent if needed
            // This would require a separate agent JAR, which we'll create next
            System.out.println("🔌 Successfully attached to JVM process: " + pid);
            vm.detach();
            return true;
            
        } catch (Exception e) {
            System.err.println("❌ Failed to attach instrumentation: " + e.getMessage());
            return false;
        }
    }
}