# Cloud Foundry Deployment Guide

## Prerequisites
- Cloud Foundry CLI installed
- Access to a Cloud Foundry environment
- Maven installed locally

## Deployment Options

### Standard Deployment

#### 1. Build the Application
```bash
mvn clean package -DskipTests
```

#### 2. Login to Cloud Foundry
```bash
cf login -a <api-endpoint>
```

#### 3. Deploy the Application
```bash
cf push
```

#### 4. Verify Deployment
```bash
# Check application status
cf apps

# View application logs
cf logs todo-app --recent

# Get application URL
cf app todo-app
```

### 🔥 Hot Swap Development Deployment

For development with instant code changes, use our hot swap setup:

#### Quick Setup
```bash
./scripts/setup-hot-swap.sh [app-name]
```

This will build, deploy, and configure hot swapping automatically.

#### Manual Hot Swap Setup
```bash
# Build and deploy with DevTools enabled
mvn clean package -DskipTests
cf push

# Start development mode (two terminals)
./scripts/start-remote-client.sh    # Terminal 1
./scripts/watch-and-sync.sh         # Terminal 2
```

#### Hot Swap Benefits
- 🚀 **5-10 second** code change cycle (vs minutes for full redeploy)
- 🔄 **Auto-sync** of Java classes and resources
- 💾 **File watching** with automatic compilation
- 🔒 **Secure** sync over CF SSH tunnels
- 📁 **No plugins required** - uses native rsync

See [HOT-SWAP-GUIDE.md](./HOT-SWAP-GUIDE.md) for complete documentation.

## Manifest Configuration

The `manifest.yml` includes:
- **Application name:** `todo-app`
- **Memory allocation:** 1GB
- **Instances:** 1 (can be scaled)
- **Java buildpack:** Automatically detects Spring Boot
- **Java version:** 17
- **Cloud profile:** Activated for cloud-specific configuration
- **DevTools secret:** For hot swap development

## Environment Variables

The application automatically activates the `cloud` profile which:
- Uses production-ready logging levels
- Reduces Actuator endpoint exposure for security
- Configures database for cloud environment
- Uses `hibernate.ddl-auto: update` for persistence
- **Enables DevTools remote** for hot swapping

## Database Binding

### Automatic Service Binding
Cloud Foundry will automatically bind any database service if available:
```bash
# Create a database service (example with PostgreSQL)
cf create-service postgresql shared-psql todo-db

# Bind to application
cf bind-service todo-app todo-db

# Restart application to pick up binding
cf restart todo-app
```

### H2 Fallback
If no database service is bound, the application will use H2 in-memory database.

## Scaling

```bash
# Scale instances
cf scale todo-app -i 3

# Scale memory
cf scale todo-app -m 2G
```

**Note:** For hot swap development, use single instance (`-i 1`) for best experience.

## API Endpoints

Once deployed, the application will be available at the assigned route:

```
https://<app-name>.<domain>/api/todos
https://<app-name>.<domain>/actuator/health
```

### Hot Swap Endpoints
When DevTools is enabled, additional endpoints are available:
```
https://<app-name>.<domain>/.~~spring-boot!~/restart
```

## Development Scripts

| Script | Purpose |
|--------|---------|
| `scripts/setup-hot-swap.sh` | Complete hot swap setup |
| `scripts/start-remote-client.sh` | Start DevTools client |
| `scripts/watch-and-sync.sh` | Auto-watch file changes |
| `scripts/sync-classes.sh` | Manual class sync |
| `scripts/sync-resources.sh` | Manual resource sync |

## Security Considerations

For production deployment:
1. Bind to a persistent database service
2. Configure environment-specific secrets
3. Enable HTTPS routing
4. Consider implementing authentication
5. Monitor application logs and metrics
6. **Remove DevTools dependency** for production builds

For development:
- DevTools remote access is secured with `DEVTOOLS_SECRET`
- File sync uses encrypted CF SSH tunnels
- Hot swap should only be used in development environments

## Troubleshooting

### Standard Deployment
```bash
# View recent logs
cf logs todo-app --recent

# SSH into application container
cf ssh todo-app

# Check environment variables
cf env todo-app

# View application events
cf events todo-app
```

### Hot Swap Issues
```bash
# Test CF SSH connectivity
cf ssh todo-app -c "ls -la"

# Check file sync
./scripts/cf-rsync.sh todo-app target/classes/ /home/vcap/app/BOOT-INF/classes/

# Test DevTools connection
curl https://your-app.cfapps.io/.~~spring-boot!~/restart
```

See [HOT-SWAP-GUIDE.md](./HOT-SWAP-GUIDE.md) for comprehensive troubleshooting.

## Development Workflow Comparison

| Method | Build Time | Deploy Time | Change Cycle | Best For |
|--------|------------|-------------|--------------|----------|
| **Standard cf push** | 30-60s | 60-120s | 2-5 min | Production, major changes |
| **Hot Swap** | 1-3s | 0s | 5-10s | Development, quick iterations |

## Getting Started with Hot Swap

1. **Deploy once**: `./scripts/setup-hot-swap.sh`
2. **Develop quickly**: Make changes, save files, see results in seconds
3. **Deploy for real**: Use standard `cf push` for production

The hot swap setup transforms Cloud Foundry development from slow deployment cycles to near-instant feedback loops, while still testing against real cloud services and configurations.