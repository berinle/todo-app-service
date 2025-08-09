#!/bin/bash

# Sync static resources to Cloud Foundry container
# This includes application.yml, static files, templates, etc.

set -e

APP_NAME="${1:-todo-app}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "🔄 Syncing resources to $APP_NAME..."

# Navigate to project directory
cd "$PROJECT_DIR"

# Sync main resources
if [ -d "src/main/resources" ]; then
    echo "📁 Syncing main resources..."
    "$SCRIPT_DIR/cf-rsync.sh" "$APP_NAME" "src/main/resources/" "/home/vcap/app/BOOT-INF/classes/" "-avz --delete"
else
    echo "⚠️  No src/main/resources directory found"
fi

# Sync compiled resources if they exist
if [ -d "target/classes" ] && [ "$(find target/classes -name '*.properties' -o -name '*.yml' -o -name '*.yaml' -o -name '*.xml' | head -1)" ]; then
    echo "📦 Syncing compiled resources..."
    "$SCRIPT_DIR/cf-rsync.sh" "$APP_NAME" "target/classes/" "/home/vcap/app/BOOT-INF/classes/" "-avz --include='*.properties' --include='*.yml' --include='*.yaml' --include='*.xml' --include='*.json' --exclude='*.class' --exclude='*'"
fi

# Sync static web resources if they exist
if [ -d "src/main/resources/static" ]; then
    echo "🌐 Syncing static web resources..."
    "$SCRIPT_DIR/cf-rsync.sh" "$APP_NAME" "src/main/resources/static/" "/home/vcap/app/BOOT-INF/classes/static/" "-avz --delete"
fi

# Sync templates if they exist
if [ -d "src/main/resources/templates" ]; then
    echo "📄 Syncing templates..."
    "$SCRIPT_DIR/cf-rsync.sh" "$APP_NAME" "src/main/resources/templates/" "/home/vcap/app/BOOT-INF/classes/templates/" "-avz --delete"
fi

echo "🎉 Resource sync completed! Changes should be visible immediately or after restart."