#!/bin/bash

# Setup Hot Swap Development Environment for Cloud Foundry
# This script sets up everything needed for local-to-CF hot swapping

set -e

APP_NAME="${1:-todo-app}"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
BOLD='\033[1m'
NC='\033[0m' # No Color

echo_header() {
    echo -e "${BOLD}${BLUE}$1${NC}"
    echo -e "${BLUE}$(printf '=%.0s' {1..60})${NC}"
}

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

echo_step() {
    echo -e "${BOLD}${YELLOW}🔧 $1${NC}"
}

# Check prerequisites
check_prerequisites() {
    echo_header "Checking Prerequisites"
    
    local missing_deps=()
    
    # Check for required commands
    commands=("cf" "mvn" "rsync" "java" "curl")
    for cmd in "${commands[@]}"; do
        if ! command -v "$cmd" >/dev/null 2>&1; then
            missing_deps+=("$cmd")
        else
            echo_success "$cmd is available"
        fi
    done
    
    # Check for file watcher
    if command -v fswatch >/dev/null 2>&1; then
        echo_success "fswatch is available (macOS file watcher)"
    elif command -v inotifywait >/dev/null 2>&1; then
        echo_success "inotifywait is available (Linux file watcher)"
    else
        missing_deps+=("file watcher (fswatch or inotifywait)")
    fi
    
    if [ ${#missing_deps[@]} -gt 0 ]; then
        echo_error "Missing required dependencies:"
        for dep in "${missing_deps[@]}"; do
            echo "  - $dep"
        done
        echo_info "Install missing dependencies and run this script again."
        exit 1
    fi
    
    echo_success "All prerequisites are met!"
}

# Check Cloud Foundry connectivity
check_cf_connectivity() {
    echo_header "Checking Cloud Foundry Connectivity"
    
    if ! cf target > /dev/null 2>&1; then
        echo_error "Not logged into Cloud Foundry"
        echo_info "Please run 'cf login' first and try again"
        exit 1
    fi
    
    local org=$(cf target | grep org: | awk '{print $2}')
    local space=$(cf target | grep space: | awk '{print $2}')
    
    echo_success "Logged into Cloud Foundry"
    echo_info "  Organization: $org"
    echo_info "  Space: $space"
}

# Build and deploy the application
deploy_application() {
    echo_header "Building and Deploying Application"
    
    cd "$PROJECT_DIR"
    
    echo_step "Building application..."
    if mvn clean package -DskipTests -q; then
        echo_success "Application built successfully"
    else
        echo_error "Failed to build application"
        exit 1
    fi
    
    echo_step "Deploying to Cloud Foundry..."
    if cf push -f manifest.yml; then
        echo_success "Application deployed successfully"
    else
        echo_error "Failed to deploy application"
        exit 1
    fi
    
    # Wait for app to start
    echo_step "Waiting for application to start..."
    sleep 5
    
    if cf app "$APP_NAME" | grep -q "running"; then
        echo_success "Application is running"
    else
        echo_warning "Application may still be starting"
    fi
}

# Test the setup
test_setup() {
    echo_header "Testing Hot Swap Setup"
    
    # Get app URL
    local app_url=$(cf app "$APP_NAME" | grep -i "routes:" | head -1 | awk '{print $2}' | sed 's/,$//')
    if [[ ! "$app_url" =~ ^https?:// ]]; then
        app_url="https://$app_url"
    fi
    
    echo_info "Testing app at: $app_url"
    
    # Test basic connectivity
    if curl -s --connect-timeout 10 "$app_url/actuator/health" > /dev/null; then
        echo_success "Application is accessible"
    else
        echo_error "Application is not accessible"
        exit 1
    fi
    
    # Test devtools endpoint
    if curl -s --connect-timeout 10 "$app_url/.~~spring-boot!~/restart" > /dev/null 2>&1; then
        echo_success "DevTools remote endpoint is accessible"
    else
        echo_warning "DevTools remote endpoint may not be accessible (this might be expected)"
    fi
}

# Show usage instructions
show_usage() {
    echo_header "Hot Swap Development Setup Complete!"
    
    echo_info "Your hot swap development environment is ready!"
    echo ""
    echo_step "To start hot swap development:"
    echo "1. Start the file watcher (this handles everything):"
    echo "   ./scripts/watch-and-sync.sh $APP_NAME"
    echo ""
    echo "2. (Optional) For remote client info:"
    echo "   ./scripts/start-remote-client.sh $APP_NAME"
    echo ""
    echo_step "Manual sync commands:"
    echo "• Sync Java classes:    ./scripts/sync-classes.sh $APP_NAME"
    echo "• Sync resources:       ./scripts/sync-resources.sh $APP_NAME"
    echo ""
    echo_step "Development workflow:"
    echo "1. Make changes to your Java or resource files"
    echo "2. Save the files (file watcher will detect changes)"
    echo "3. Files are automatically compiled and synced"
    echo "4. Remote application restarts automatically"
    echo "5. Changes are live within seconds!"
    echo ""
    local app_url=$(cf app "$APP_NAME" | grep -i "routes:" | head -1 | awk '{print $2}' | sed 's/,$//')
    if [[ ! "$app_url" =~ ^https?:// ]]; then
        app_url="https://$app_url"
    fi
    echo_success "Your app is running at: $app_url"
}

# Main function
main() {
    echo_header "Cloud Foundry Hot Swap Setup"
    echo_info "Setting up hot swap development for: $APP_NAME"
    echo ""
    
    check_prerequisites
    check_cf_connectivity
    deploy_application
    test_setup
    show_usage
    
    echo ""
    echo_success "Setup complete! Happy hot swapping! 🚀"
}

# Show help
if [ "$1" = "-h" ] || [ "$1" = "--help" ]; then
    echo "Cloud Foundry Hot Swap Setup"
    echo ""
    echo "Usage: $0 [app-name]"
    echo ""
    echo "This script sets up hot swap development environment for Cloud Foundry."
    echo "It will build, deploy, and configure your application for hot swapping."
    echo ""
    echo "Arguments:"
    echo "  app-name    Cloud Foundry app name (default: todo-app)"
    echo ""
    echo "What this script does:"
    echo "1. Checks all prerequisites"
    echo "2. Builds and deploys your application to Cloud Foundry"
    echo "3. Tests the deployment and devtools configuration"
    echo "4. Provides instructions for hot swap development"
    echo ""
    echo "After setup, you can:"
    echo "• Make local changes to your code"
    echo "• Have them automatically synced to the cloud"
    echo "• See changes live without full redeployment"
    exit 0
fi

# Run main function
main