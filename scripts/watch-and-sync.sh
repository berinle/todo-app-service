#!/bin/bash

# File watcher with automatic sync to Cloud Foundry
# Watches for changes in Java files and resources, automatically compiles and syncs

set -e

APP_NAME="${1:-todo-app}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

echo_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

echo_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

echo_warning() {
    echo -e "${YELLOW}⚠️  $1${NC}"
}

echo_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Check if required tools are available
check_dependencies() {
    local missing_deps=()
    
    # Check for file watching tool
    if command -v fswatch >/dev/null 2>&1; then
        WATCH_CMD="fswatch"
    elif command -v inotifywait >/dev/null 2>&1; then
        WATCH_CMD="inotifywait"
    else
        missing_deps+=("fswatch or inotifywait")
    fi
    
    # Check for cf CLI
    if ! command -v cf >/dev/null 2>&1; then
        missing_deps+=("cf")
    fi
    
    # Check for rsync
    if ! command -v rsync >/dev/null 2>&1; then
        missing_deps+=("rsync")
    fi
    
    # Check for mvn
    if ! command -v mvn >/dev/null 2>&1; then
        missing_deps+=("maven")
    fi
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo_error "Missing dependencies: ${missing_deps[*]}"
        echo_info "Install instructions:"
        for dep in "${missing_deps[@]}"; do
            case $dep in
                "fswatch or inotifywait")
                    echo "  - macOS: brew install fswatch"
                    echo "  - Linux: apt-get install inotify-tools (Ubuntu/Debian) or yum install inotify-tools (CentOS/RHEL)"
                    ;;
                "cf")
                    echo "  - Install Cloud Foundry CLI from: https://github.com/cloudfoundry/cli"
                    ;;
                "rsync")
                    echo "  - Usually pre-installed. If missing, install via package manager"
                    ;;
                "maven")
                    echo "  - Install Maven from: https://maven.apache.org/install.html"
                    ;;
            esac
        done
        exit 1
    fi
}

# Function to handle file changes
handle_change() {
    local file_path="$1"
    local change_type="$2"
    
    echo_info "Change detected: $file_path ($change_type)"
    
    # Determine what type of change and sync accordingly
    if [[ "$file_path" == *.java ]]; then
        echo_info "Java file changed, compiling and syncing classes..."
        if "$SCRIPT_DIR/sync-classes.sh" "$APP_NAME"; then
            echo_success "Java classes synced successfully"
        else
            echo_error "Failed to sync Java classes"
        fi
    elif [[ "$file_path" == *.yml ]] || [[ "$file_path" == *.yaml ]] || [[ "$file_path" == *.properties ]] || [[ "$file_path" == *.xml ]] || [[ "$file_path" == *.json ]] || [[ "$file_path" == src/main/resources/* ]]; then
        echo_info "Resource file changed, syncing resources..."
        if "$SCRIPT_DIR/sync-resources.sh" "$APP_NAME"; then
            echo_success "Resources synced successfully"
        else
            echo_error "Failed to sync resources"
        fi
    else
        echo_warning "Unknown file type, skipping sync"
    fi
    
    echo_info "---"
}

# Main function
main() {
    echo_info "Starting file watcher for Cloud Foundry hot swapping"
    echo_info "App: $APP_NAME"
    echo_info "Project: $PROJECT_DIR"
    echo_info "Using: $WATCH_CMD for file watching"
    echo_info "Press Ctrl+C to stop"
    echo_info "---"
    
    # Navigate to project directory
    cd "$PROJECT_DIR"
    
    # Start file watching based on available tool
    if [ "$WATCH_CMD" = "fswatch" ]; then
        # macOS fswatch
        fswatch -o \
            --recursive \
            --exclude="target/.*" \
            --exclude=".git/.*" \
            --exclude=".idea/.*" \
            --exclude=".*\.class$" \
            --exclude=".*\.jar$" \
            src/ pom.xml | while read event
        do
            # fswatch doesn't give us the file path in batch mode, so we need to check what changed
            echo_info "File system change detected, determining what changed..."
            
            # Simple approach: sync everything when any change is detected
            if "$SCRIPT_DIR/sync-classes.sh" "$APP_NAME" 2>/dev/null; then
                echo_success "Auto-sync completed"
            else
                echo_warning "Auto-sync had issues, but continuing..."
            fi
            echo_info "---"
        done
    else
        # Linux inotifywait
        inotifywait -m -r -e close_write,moved_to,create \
            --exclude="target/.*" \
            --exclude=".git/.*" \
            --exclude=".idea/.*" \
            --exclude=".*\.class$" \
            --exclude=".*\.jar$" \
            src/ pom.xml 2>/dev/null | while read path action file
        do
            handle_change "$path$file" "$action"
        done
    fi
}

# Cleanup function
cleanup() {
    echo_info ""
    echo_info "Stopping file watcher..."
    exit 0
}

# Trap Ctrl+C
trap cleanup INT

# Check dependencies and start
check_dependencies
main