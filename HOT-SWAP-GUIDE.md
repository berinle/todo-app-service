# Cloud Foundry Hot Swap Development Guide

## Overview

This guide explains how to set up and use hot swapping for Spring Boot development with Cloud Foundry. Hot swapping allows you to make code changes locally and see them reflected in your Cloud Foundry deployed application within seconds, without requiring a full redeployment.

## Features

- 🔥 **Hot Swapping**: Code changes sync automatically to Cloud Foundry
- ⚡ **Fast Sync**: Only changed files are transferred (rsync efficiency)
- 🔄 **Auto Restart**: Spring Boot DevTools automatically restarts the app
- 📁 **Multi-Type Support**: Java classes, resources, static files
- 🎯 **No CF Plugins**: Uses only native tools (cf CLI, rsync, Maven)
- 👀 **File Watching**: Automatic detection of local changes
- 🔒 **Secure**: All transfers over encrypted cf ssh tunnels

## Prerequisites

### Required Tools

- **Cloud Foundry CLI**: [Install from here](https://github.com/cloudfoundry/cli)
- **Maven**: Java build tool
- **Java 17+**: For running the application
- **rsync**: File synchronization (usually pre-installed)
- **File Watcher**:
  - **macOS**: `brew install fswatch`
  - **Linux**: `inotify-tools` (usually pre-installed)
  - **Windows**: PowerShell (built-in FileSystemWatcher)

### Cloud Foundry Access

- Active Cloud Foundry account
- Logged in via `cf login`
- Push permissions to your space

## Quick Start

### 1. One-Time Setup

Run the setup script to configure everything:

```bash
./scripts/setup-hot-swap.sh [app-name]
```

This script will:
- ✅ Check all prerequisites
- 🏗️ Build and deploy your application
- 🔧 Configure DevTools remote access
- 🧪 Test the connection
- 📋 Provide usage instructions

### 2. Start Development Mode

**Start File Watcher (handles everything):**
```bash
./scripts/watch-and-sync.sh [app-name]
```

**Note for Spring Boot 3.x:** The traditional `RemoteSpringApplication` was removed in Spring Boot 3.x. The file sync approach provides the same hot swap functionality with better performance and reliability.

### 3. Develop!

- Make changes to your Java files or resources
- Save the files
- Watch them automatically sync to Cloud Foundry
- See changes live within 5-10 seconds!

## Architecture

```
Local Machine                    Cloud Foundry Container
┌─────────────────────────────┐  ┌──────────────────────────┐
│                             │  │                          │
│  src/main/java/*.java       │  │  BOOT-INF/classes/       │
│  src/main/resources/*       │  │  BOOT-INF/classes/       │
│           │                 │  │           ↑              │
│           ▼                 │  │           │              │
│  target/classes/            │  │           │              │
│           │                 │  │           │              │
│           │                 │  │           │              │
│  ┌─────────────────┐       │  │  ┌─────────────────┐     │
│  │  File Watcher   │       │  │  │ Spring Boot App │     │
│  │   (fswatch/     │       │  │  │   + DevTools    │     │
│  │   inotifywait)  │       │  │  │                 │     │
│  └─────────────────┘       │  │  └─────────────────┘     │
│           │                 │  │           ↑              │
│           ▼                 │  │           │              │
│  ┌─────────────────┐       │  │           │              │
│  │   rsync over    │  SSH  │  │  ┌─────────────────┐     │
│  │   cf ssh        │◄──────┤  ├─►│   File System   │     │
│  └─────────────────┘ Tunnel│  │  └─────────────────┘     │
│           │                 │  │                          │
│  ┌─────────────────┐       │  │  ┌─────────────────┐     │
│  │ Remote DevTools │  HTTP │  │  │ DevTools Remote │     │
│  │    Client       │◄──────┤  ├─►│    Endpoint     │     │
│  └─────────────────┘       │  │  └─────────────────┘     │
└─────────────────────────────┘  └──────────────────────────┘
```

## Available Scripts

### Core Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| `setup-hot-swap.sh` | One-time setup and deployment | `./scripts/setup-hot-swap.sh [app-name]` |
| `start-remote-client.sh` | Start DevTools remote client | `./scripts/start-remote-client.sh [app-name] [url]` |
| `watch-and-sync.sh` | Auto-watch and sync files | `./scripts/watch-and-sync.sh [app-name]` |

### Manual Sync Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| `sync-classes.sh` | Compile and sync Java classes | `./scripts/sync-classes.sh [app-name]` |
| `sync-resources.sh` | Sync resources and static files | `./scripts/sync-resources.sh [app-name]` |
| `cf-rsync.sh` | Low-level rsync over cf ssh | `./scripts/cf-rsync.sh <app> <local> <remote>` |

### Platform Support

- **Linux/macOS**: Full bash script support
- **Windows**: PowerShell version available (`cf-rsync.ps1`)

## Development Workflow

### Typical Development Session

1. **Initial Setup** (once):
   ```bash
   ./scripts/setup-hot-swap.sh
   ```

2. **Start Development** (per session):
   ```bash
   # Terminal 1
   ./scripts/start-remote-client.sh
   
   # Terminal 2  
   ./scripts/watch-and-sync.sh
   ```

3. **Code Changes**:
   - Edit Java files → Auto-compile and sync classes
   - Edit resources → Auto-sync resources
   - Changes appear in 5-10 seconds

4. **Manual Sync** (if needed):
   ```bash
   # Sync just classes
   ./scripts/sync-classes.sh
   
   # Sync just resources
   ./scripts/sync-resources.sh
   ```

### What Gets Synced

| File Type | Source Location | Target Location | Trigger |
|-----------|----------------|-----------------|---------|
| Java classes | `target/classes/` | `/home/vcap/app/BOOT-INF/classes/` | `.java` file changes |
| Application config | `src/main/resources/*.yml` | `/home/vcap/app/BOOT-INF/classes/` | Resource file changes |
| Static resources | `src/main/resources/static/` | `/home/vcap/app/BOOT-INF/classes/static/` | Static file changes |
| Templates | `src/main/resources/templates/` | `/home/vcap/app/BOOT-INF/classes/templates/` | Template changes |

## Configuration

### DevTools Configuration

The application uses the following DevTools configuration for Cloud Foundry:

```yaml
# application-cloud.yml
spring:
  devtools:
    remote:
      secret: ${DEVTOOLS_SECRET:my-secret-key}
      context-path: /.~~spring-boot!~
      restart:
        enabled: true
      livereload:
        enabled: true
```

### Environment Variables

| Variable | Purpose | Default | Location |
|----------|---------|---------|----------|
| `DEVTOOLS_SECRET` | Secure remote access | `my-secret-key` | `manifest.yml` |
| `SPRING_PROFILES_ACTIVE` | Activate cloud profile | `cloud` | `manifest.yml` |

### Security

- **Encrypted Transport**: All file sync over cf ssh tunnels
- **Authenticated Access**: DevTools remote secret required
- **Isolated Environment**: Changes only affect your app instance

## Troubleshooting

### Common Issues

#### "App not found"
```bash
# Check app status
cf apps
cf app todo-app

# Redeploy if needed
cf push
```

#### "rsync command not found"
```bash
# macOS
brew install rsync

# Ubuntu/Debian
sudo apt-get install rsync

# CentOS/RHEL
sudo yum install rsync
```

#### "File watcher not working"
```bash
# macOS - install fswatch
brew install fswatch

# Linux - install inotify-tools
sudo apt-get install inotify-tools  # Ubuntu/Debian
sudo yum install inotify-tools      # CentOS/RHEL
```

#### "Remote client connection failed"
1. Check app is running: `cf app todo-app`
2. Verify URL is accessible: `curl https://your-app.cfapps.io/actuator/health`
3. Check devtools secret matches in manifest.yml
4. Restart app: `cf restart todo-app`

#### "Sync is slow"
- Use faster internet connection
- Reduce file sizes being synced
- Check CF SSH latency: `cf ssh todo-app -c "echo test"`

### Debug Commands

```bash
# Test CF SSH connectivity
cf ssh todo-app -c "ls -la /home/vcap/app"

# Check app logs
cf logs todo-app --recent

# Test manual rsync
./scripts/cf-rsync.sh todo-app target/classes/ /home/vcap/app/BOOT-INF/classes/

# Test remote devtools endpoint
curl https://your-app.cfapps.io/.~~spring-boot!~/restart
```

## Performance

### Typical Sync Times

| Change Type | File Size | Sync Time | Restart Time | Total Time |
|-------------|-----------|-----------|--------------|------------|
| Single Java class | < 10KB | 1-2s | 3-5s | 4-7s |
| Multiple classes | < 100KB | 2-3s | 3-5s | 5-8s |
| Resource files | < 50KB | 1s | 0-2s | 1-3s |
| Large JAR update | > 1MB | 5-10s | 5-10s | 10-20s |

### Optimization Tips

- **Incremental Compilation**: Maven compiles only changed files
- **Selective Sync**: rsync transfers only modified files
- **Efficient Watching**: File watchers ignore build artifacts
- **Fast Restart**: DevTools uses classloader tricks for faster restart

## Advanced Usage

### Custom Rsync Options

```bash
# Exclude certain files
./scripts/cf-rsync.sh todo-app src/ /home/vcap/app/ "--exclude=*.tmp --exclude=logs/"

# Verbose output
./scripts/cf-rsync.sh todo-app target/classes/ /home/vcap/app/BOOT-INF/classes/ "-avz --progress"
```

### IDE Integration

#### IntelliJ IDEA
1. Configure "Build project automatically"
2. Run file watcher script in IntelliJ terminal
3. Changes sync on every build (Ctrl+F9)

#### Eclipse/STS
1. Enable "Build Automatically"
2. Changes sync on every save
3. Use STS Boot Dashboard for integrated experience

#### VS Code
1. Install Java Extension Pack
2. Configure auto-save
3. Use integrated terminal for scripts

### Multiple App Instances

```bash
# Scale down to 1 instance for development
cf scale todo-app -i 1

# Scale back up for production
cf scale todo-app -i 3
```

## Limitations

- **Single Instance**: Works best with 1 app instance during development
- **Network Dependent**: Requires stable internet connection
- **CF SSH Required**: Target environment must support cf ssh
- **DevTools Only**: Requires spring-boot-devtools dependency
- **No Database Sync**: Only application code/resources are synced

## Best Practices

### Development
- ✅ Use separate Cloud Foundry spaces for dev/prod
- ✅ Keep dev instances to single instance
- ✅ Commit changes regularly (hot swap doesn't replace version control)
- ✅ Use meaningful commit messages for tracking changes
- ✅ Test locally before final CF deployment

### Performance
- ✅ Close unused applications to free CF resources
- ✅ Use `.cfignore` to avoid pushing unnecessary files
- ✅ Keep local workspace clean (fewer files to watch)
- ✅ Use selective sync when possible

### Security
- ✅ Use unique devtools secrets per app
- ✅ Don't use hot swap for production environments
- ✅ Rotate devtools secrets periodically
- ✅ Monitor CF SSH access logs

## Conclusion

The Cloud Foundry hot swap development setup provides a powerful way to develop Spring Boot applications with near real-time feedback. By combining Spring Boot DevTools remote restart capabilities with efficient file synchronization over CF SSH, developers can enjoy a fast development cycle while working with real cloud services and configurations.

This setup bridges the gap between local development speed and cloud environment fidelity, making it ideal for development workflows that require cloud-specific services while maintaining rapid iteration cycles.

## Support

For issues or questions:
1. Check the troubleshooting section above
2. Verify all prerequisites are installed
3. Test with a simple file change first
4. Check CF logs for application-specific issues

Happy hot swapping! 🔥