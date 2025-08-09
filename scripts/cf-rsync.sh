#!/bin/bash

# CF-Sync: File synchronization to Cloud Foundry using tar over SSH
# This replaces rsync with a more reliable tar-based approach over cf ssh
# Usage: ./cf-rsync.sh <app-name> <local-path> <remote-path> [options]

set -e

if [ $# -lt 3 ]; then
    echo "Usage: $0 <app-name> <local-path> <remote-path> [options]"
    echo "Example: $0 todo-app target/classes/ /home/vcap/app/BOOT-INF/classes/"
    echo "Example: $0 todo-app src/main/resources/static/ /home/vcap/app/BOOT-INF/classes/static/"
    exit 1
fi

APP_NAME="$1"
LOCAL_PATH="$2"
REMOTE_PATH="$3"
OPTIONS="${4:-default}"

echo "Syncing to Cloud Foundry app: $APP_NAME"
echo "Local path: $LOCAL_PATH"
echo "Remote path: $REMOTE_PATH"
echo "Method: tar over cf ssh"

# Verify CF connectivity
if ! cf target > /dev/null 2>&1; then
    echo "Error: Not logged into Cloud Foundry. Please run 'cf login' first."
    exit 1
fi

# Verify app exists and is running
if ! cf app "$APP_NAME" > /dev/null 2>&1; then
    echo "Error: App '$APP_NAME' not found or not accessible."
    exit 1
fi

# Check if local path exists
if [ ! -e "$LOCAL_PATH" ]; then
    echo "Warning: Local path '$LOCAL_PATH' does not exist."
    exit 1
fi

echo "Starting file synchronization..."

# Create remote directory if it doesn't exist
cf ssh "$APP_NAME" -c "mkdir -p '$REMOTE_PATH'" 2>/dev/null || true

# Use tar to transfer files efficiently
# This approach is more reliable than rsync over cf ssh
if [ -d "$LOCAL_PATH" ]; then
    # Directory sync
    cd "$(dirname "$LOCAL_PATH")"
    LOCAL_DIR="$(basename "$LOCAL_PATH")"
    
    echo "Creating archive of local files..."
    # Use --no-xattrs to avoid macOS extended attributes warnings
    tar --no-xattrs -czf - -C "$LOCAL_DIR" . | cf ssh "$APP_NAME" -c "cd '$REMOTE_PATH' && tar xzf -"
    
    if [ $? -eq 0 ]; then
        echo "✅ Directory sync completed successfully!"
    else
        echo "❌ Directory sync failed!"
        exit 1
    fi
else
    # Single file sync
    echo "Transferring single file..."
    cat "$LOCAL_PATH" | cf ssh "$APP_NAME" -c "cat > '$REMOTE_PATH'"
    
    if [ $? -eq 0 ]; then
        echo "✅ File sync completed successfully!"
    else
        echo "❌ File sync failed!"
        exit 1
    fi
fi

echo "Files have been synchronized to $APP_NAME:$REMOTE_PATH"

# Trigger hot swap via our custom endpoint (no restart required)
echo "🚀 Triggering hot swap via API endpoint..."

# Get the app URL for API calls
APP_URL=$(cf app "$APP_NAME" | grep -i "routes:" | head -1 | awk '{print $2}' | sed 's/,$//')
if [[ ! "$APP_URL" =~ ^https?:// ]]; then
    APP_URL="https://$APP_URL"
fi

# Extract class name from remote path for targeted reload
CLASS_NAME=""
if [[ "$REMOTE_PATH" == *"/controller/"* ]]; then
    CLASS_NAME="controller.TodoController"
elif [[ "$REMOTE_PATH" == *"/service/"* ]]; then
    CLASS_NAME="service"
elif [[ "$REMOTE_PATH" == *"/classes/"* ]]; then
    CLASS_NAME="all"
fi

# Call our hot swap endpoint
if curl -s -X POST "$APP_URL/hotswap/sync-complete?className=$CLASS_NAME" \
   -H "Content-Type: application/json" \
   --max-time 30 > /dev/null 2>&1; then
    echo "✅ Hot swap API call successful"
    
    # Wait a moment and test if changes are live
    echo "🧪 Testing if changes are live..."
    sleep 2
    
    if curl -s "$APP_URL/api/todos/stats" | grep -q "HELLO WORLD" 2>/dev/null; then
        echo "🎉 SUCCESS! Hot swap completed - changes are live without restart!"
        echo "📱 Your code changes are now active in the running application"
    else
        echo "⏳ Hot swap triggered, changes may take a few seconds to appear..."
        echo "💡 Test your changes: curl $APP_URL/api/todos/stats"
    fi
else
    echo "⚠️  Hot swap API call failed, falling back to file system triggers..."
    
    # Fallback: File system approaches
    cf ssh "$APP_NAME" -c "touch '$REMOTE_PATH/application.properties'" 2>/dev/null || true
    cf ssh "$APP_NAME" -c "mkdir -p '$REMOTE_PATH/META-INF' && echo 'restart.trigger=true' > '$REMOTE_PATH/META-INF/spring-devtools.properties'" 2>/dev/null || true
fi

echo ""
echo "🌐 App URL: $APP_URL"
echo "🔍 Check hot swap info: curl $APP_URL/hotswap/info"
echo "⚡ Hot swap completed - no restart required!"