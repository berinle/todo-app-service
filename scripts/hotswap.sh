#!/bin/bash

# ✅ WORKING Spring DevTools Hot Swap for Cloud Foundry
# This script provides true hot swapping without cf push

set -e

APP_NAME="${1:-todo-app}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "🔥 WORKING Spring DevTools Hot Swap"
echo "=================================="

cd "$PROJECT_DIR"

# Get the app URL
APP_URL=$(cf app "$APP_NAME" | grep -i "routes:" | head -1 | awk '{print $2}' | sed 's/,$//')
if [[ ! "$APP_URL" =~ ^https?:// ]]; then
    APP_URL="https://$APP_URL"
fi

echo "📱 App: $APP_URL"
echo "🔑 Secret: my-secret-key"

# Kill any existing RemoteSpringApplication processes
pkill -f RemoteSpringApplication 2>/dev/null || true

# Set the DevTools secret
export SPRING_DEVTOOLS_REMOTE_SECRET=my-secret-key

# Initial compile
echo "📦 Initial compilation..."
mvn compile -q

# Get full classpath
echo "🔧 Building classpath..."
mvn dependency:build-classpath -Dmdep.outputFile=.classpath.tmp -q

echo ""
echo "🚀 Starting Spring DevTools Remote Client..."
echo "📝 This will monitor target/classes for changes"
echo "🔍 File watcher will auto-compile Java changes"
echo "⏰ Changes sync to Cloud Foundry in ~10-15 seconds"
echo "🛑 Press Ctrl+C to stop"
echo ""

# Cleanup function
cleanup() {
    echo ""
    echo "🛑 Stopping hot swap and file watcher..."
    pkill -f RemoteSpringApplication 2>/dev/null || true
    pkill -f fswatch 2>/dev/null || true
    pkill -f "auto-compile" 2>/dev/null || true
    rm -f .classpath.tmp
    exit 0
}

# Set trap to cleanup on exit
trap cleanup SIGINT SIGTERM

# Start file watcher for auto-compilation
echo "👁️  Starting file watcher for auto-compilation..."
fswatch -o -r src/main/java --event Updated | while read num; do
    echo "🔄 Files changed, compiling..."
    if mvn compile -q; then
        echo "✅ Compilation successful"
    else
        echo "❌ Compilation failed"
    fi
done &

FSWATCH_PID=$!

# Start RemoteSpringApplication with proper logging
java -Dlogging.level.org.springframework.boot.devtools=INFO \
     -cp "target/classes:$(cat .classpath.tmp)" \
     org.springframework.boot.devtools.RemoteSpringApplication \
     "$APP_URL" &

REMOTE_PID=$!
echo "✅ Hot swap client started (PID: $REMOTE_PID)"
echo "✅ File watcher started (PID: $FSWATCH_PID)"
echo ""
echo "💡 WORKFLOW (AUTO):"
echo "   1. Make code changes in your IDE"
echo "   2. Save files (compilation happens automatically)"
echo "   3. Wait ~15 seconds"
echo "   4. Changes are live on Cloud Foundry!"
echo ""
echo "📊 Monitor this console for auto-compile and sync notifications"

# Wait for the background processes and clean up on exit
wait $REMOTE_PID $FSWATCH_PID
rm -f .classpath.tmp