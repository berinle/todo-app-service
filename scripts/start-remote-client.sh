#!/bin/bash

# Start Spring Boot DevTools Remote Client
# This connects to the deployed Cloud Foundry application for hot swapping

set -e

APP_NAME="${1:-todo-app}"
APP_URL="${2}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Colors for output
GREEN='\033[0;32m'
BLUE='\033[0;34m'
RED='\033[0;31m'
NC='\033[0m' # No Color

echo_info() {
    echo -e "${BLUE}ℹ️  $1${NC}"
}

echo_success() {
    echo -e "${GREEN}✅ $1${NC}"
}

echo_error() {
    echo -e "${RED}❌ $1${NC}"
}

# Function to get app URL from CF
get_app_url() {
    local app_name="$1"
    
    echo_info "Getting app URL from Cloud Foundry..."
    
    if ! cf app "$app_name" > /dev/null 2>&1; then
        echo_error "App '$app_name' not found. Make sure it's deployed to Cloud Foundry."
        exit 1
    fi
    
    # Extract the URL from cf app output
    local url=$(cf app "$app_name" | grep -i "routes:" | head -1 | awk '{print $2}' | sed 's/,$//')
    
    if [ -z "$url" ]; then
        echo_error "Could not determine app URL. Please provide it manually:"
        echo_info "Usage: $0 $app_name https://your-app-url.cfapps.io"
        exit 1
    fi
    
    # Add https:// if not present
    if [[ ! "$url" =~ ^https?:// ]]; then
        url="https://$url"
    fi
    
    echo "$url"
}

# Main function
main() {
    echo_info "Starting Spring Boot DevTools Remote Client"
    echo_info "App Name: $APP_NAME"
    
    # Navigate to project directory
    cd "$PROJECT_DIR"
    
    # Determine app URL
    if [ -z "$APP_URL" ]; then
        APP_URL=$(get_app_url "$APP_NAME")
    fi
    
    echo_info "App URL: $APP_URL"
    echo_info "Remote Secret: my-secret-key"
    
    # Verify the app is accessible
    echo_info "Verifying app accessibility..."
    if ! curl -s --connect-timeout 10 "$APP_URL/actuator/health" > /dev/null; then
        echo_error "App at $APP_URL is not accessible. Please check if it's running."
        exit 1
    fi
    
    echo_success "App is accessible!"
    
    # Ensure project is compiled
    echo_info "Ensuring project is compiled..."
    if mvn compile -q > /dev/null 2>&1; then
        echo_success "Project compiled successfully"
    else
        echo_error "Failed to compile project"
        exit 1
    fi
    
    echo_info "Note: Spring Boot 3.x removed RemoteSpringApplication"
    echo_info "The file sync approach provides the same functionality with better performance!"
    echo_info "---"
    
    # Show information about the Spring Boot 3.x approach
    java -cp target/classes com.example.todoapp.RemoteDevClient "$APP_URL"
    
    echo_info ""
    echo_info "For hot swapping in Spring Boot 3.x, use the file watcher approach:"
    echo_info "In another terminal, run: ./scripts/watch-and-sync.sh"
    echo_info ""
    echo_info "This provides:"
    echo_info "- Automatic file sync to Cloud Foundry"
    echo_info "- DevTools remote restart functionality"
    echo_info "- Better performance than the old RemoteSpringApplication"
}

# Show usage if help requested
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    echo "Usage: $0 [app-name] [app-url]"
    echo ""
    echo "Arguments:"
    echo "  app-name    Cloud Foundry app name (default: todo-app)"
    echo "  app-url     Full URL to the deployed app (auto-detected if not provided)"
    echo ""
    echo "Examples:"
    echo "  $0                                          # Use defaults, auto-detect URL"
    echo "  $0 my-todo-app                              # Use specific app name"
    echo "  $0 todo-app https://my-app.cfapps.io        # Specify app and URL"
    echo ""
    echo "Prerequisites:"
    echo "  1. App must be deployed to Cloud Foundry"
    echo "  2. App must be built with spring-boot-devtools dependency"
    echo "  3. DEVTOOLS_SECRET environment variable must be set on the app"
    exit 0
fi

# Start the main function
main