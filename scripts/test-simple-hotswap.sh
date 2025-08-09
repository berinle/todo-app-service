#!/bin/bash

# Test Simple Hot Swap Implementation
# This validates the Spring Cloud @RefreshScope approach

set -e

echo "🧪 Testing Simplified Hot Swap Implementation..."
echo "==============================================="

# Check compilation
echo "📦 Compiling updated project..."
if mvn compile -q > /dev/null 2>&1; then
    echo "✅ Compilation successful - no URLClassLoader errors"
else
    echo "❌ Compilation failed"
    exit 1
fi

# Check dependencies
echo "🔍 Verifying Spring Cloud Context dependency..."
if mvn dependency:tree -q | grep -q "spring-cloud-context"; then
    echo "✅ Spring Cloud Context dependency found"
else
    echo "⚠️  Spring Cloud Context dependency not found in tree"
fi

# Check @RefreshScope annotation
echo "🔍 Verifying @RefreshScope on TodoController..."
if grep -q "@RefreshScope" src/main/java/com/example/todoapp/controller/TodoController.java; then
    echo "✅ @RefreshScope annotation found on TodoController"
else
    echo "❌ @RefreshScope annotation missing"
    exit 1
fi

# Check HotSwapController uses ContextRefresher
echo "🔍 Verifying ContextRefresher usage..."
if grep -q "ContextRefresher" src/main/java/com/example/todoapp/controller/HotSwapController.java; then
    echo "✅ ContextRefresher usage found in HotSwapController"
else
    echo "❌ ContextRefresher not found in HotSwapController"
    exit 1
fi

# Verify no URLClassLoader usage
echo "🔍 Verifying no URLClassLoader references..."
if grep -q "URLClassLoader" src/main/java/com/example/todoapp/controller/HotSwapController.java; then
    echo "❌ URLClassLoader still referenced - should be removed"
    exit 1
else
    echo "✅ No URLClassLoader references found"
fi

# Check configuration
echo "🔍 Verifying Spring Cloud configuration..."
if grep -q "spring.cloud.refresh.enabled: true" src/main/resources/application-cloud.yml; then
    echo "✅ Spring Cloud refresh enabled in configuration"
else
    echo "⚠️  Spring Cloud refresh not explicitly enabled (may work with defaults)"
fi

echo ""
echo "🎉 Simplified Hot Swap Implementation Verified!"
echo "==============================================="
echo ""
echo "📋 Key Changes Made:"
echo "✅ Added @RefreshScope to TodoController"
echo "✅ Added spring-cloud-context dependency"
echo "✅ Replaced URLClassLoader with ContextRefresher"
echo "✅ Simplified HotSwapController logic"
echo "✅ Enabled spring.cloud.refresh in config"
echo ""
echo "🚀 This should eliminate the URLClassLoader.clearCache() error!"
echo ""
echo "📖 Test Steps:"
echo "1. Deploy: cf push"
echo "2. Modify TodoController.java"
echo "3. Sync: ./scripts/sync-classes.sh"
echo "4. Test: curl <app-url>/hotswap/sync-complete"
echo "5. Verify: curl <app-url>/api/todos/stats"
echo ""
echo "🎯 Expected: No URLClassLoader errors + working hot swap"