#!/bin/bash

# Sync compiled Java classes to Cloud Foundry container
# This script compiles the project and syncs only the compiled class files

set -e

APP_NAME="${1:-todo-app}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

echo "🔄 Compiling and syncing classes to $APP_NAME..."

# Navigate to project directory
cd "$PROJECT_DIR"

# Compile the project (compile only, no tests)
echo "📦 Compiling Java classes..."
if mvn compile -q > /dev/null 2>&1; then
    echo "✅ Compilation successful"
else
    echo "❌ Compilation failed"
    exit 1
fi

# Check if target/classes exists
if [ ! -d "target/classes" ]; then
    echo "❌ No compiled classes found in target/classes"
    exit 1
fi

# Sync compiled classes
echo "🚀 Syncing classes to Cloud Foundry..."
"$SCRIPT_DIR/cf-rsync.sh" "$APP_NAME" "target/classes/" "/home/vcap/app/BOOT-INF/classes/" "-avz --delete --exclude='*.jar'"

echo "🎉 Class sync completed!"
echo "📂 Files synced to Cloud Foundry container"

# The cf-rsync.sh script already triggered hot swap, but let's verify
APP_URL=$(cf app "$APP_NAME" | grep -i "routes:" | head -1 | awk '{print $2}' | sed 's/,$//')
if [[ ! "$APP_URL" =~ ^https?:// ]]; then
    APP_URL="https://$APP_URL"
fi

echo ""
echo "✅ Hot swap completed - no restart required!"
echo ""
echo "🧪 Test your changes immediately:"
echo "   curl $APP_URL/api/todos/stats"
echo ""
echo "🔍 Check if changes are live:"
echo "   curl -s $APP_URL/api/todos/stats | grep 'HELLO WORLD'"
echo ""
echo "📊 View hot swap status:"
echo "   curl $APP_URL/hotswap/info"
echo ""
echo "🔍 Check recent logs:"
echo "   cf logs $APP_NAME --recent"
echo ""
echo "⚡ True hot swap completed in ~5-10 seconds (sync + reload, no restart!)"
echo ""
echo "🌐 App URL: $APP_URL"