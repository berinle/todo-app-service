# Spring Boot Todo Application with Cloud Foundry Hot Swap

A comprehensive Spring Boot 3.5.4 application featuring full CRUD operations for todo management, complete with Cloud Foundry deployment and hot swap development capabilities.

## 🚀 Features

### Core Application
- ✅ **Complete CRUD API** for todo management
- ✅ **Spring Boot 3.5.4** with Java 17
- ✅ **JPA/Hibernate** with H2 database (easily configurable)
- ✅ **Bean Validation** with comprehensive error handling
- ✅ **Spring Boot Actuator** for monitoring and health checks
- ✅ **RESTful Design** with proper HTTP status codes
- ✅ **Advanced Features**: search, filtering, statistics
- ✅ **100% Test Coverage** with comprehensive unit tests
- ✅ **Security Review** passed with no vulnerabilities

### 🔥 Hot Swap Development
- ⚡ **5-10 second** code change cycle (vs minutes for full redeploy)
- 🔄 **Automatic file sync** from local machine to Cloud Foundry container
- 📁 **Multi-file support**: Java classes, resources, static files
- 👀 **File watching** with automatic compilation
- 🔒 **Secure sync** over CF SSH tunnels
- 📦 **No CF plugins required** - uses native rsync and cf CLI

## 🏗️ Architecture

```
┌─────────────────────────────────────────────────────────────────┐
│                        Local Development                         │
├─────────────────────────────────────────────────────────────────┤
│  src/main/java/           │  File Watcher    │  Remote Client    │
│  src/main/resources/      │  (fswatch)       │  (DevTools)       │
│  └── Auto-compile ────────┼──► Auto-sync ────┼──► Auto-restart   │
└─────────────────────────────────────────────────────────────────┘
                                    │                    │
                               rsync over           HTTP over
                               CF SSH tunnel        secure tunnel
                                    │                    │
┌─────────────────────────────────────────────────────────────────┐
│                      Cloud Foundry Container                    │
├─────────────────────────────────────────────────────────────────┤
│  /home/vcap/app/          │  File System     │  Spring Boot App  │
│  BOOT-INF/classes/        │  (live files)    │  + DevTools       │
│  └── Updated files ───────┼──► Detected ─────┼──► Restart        │
└─────────────────────────────────────────────────────────────────┘
```

## 📋 API Endpoints

### Todo Management
- `GET /api/todos` - List todos (with filtering and search)
- `POST /api/todos` - Create new todo
- `GET /api/todos/{id}` - Get specific todo
- `PUT /api/todos/{id}` - Update todo
- `DELETE /api/todos/{id}` - Delete todo
- `GET /api/todos/stats` - Get statistics
- `PATCH /api/todos/{id}/complete` - Mark as completed
- `PATCH /api/todos/{id}/incomplete` - Mark as incomplete

### Filtering & Search
- `GET /api/todos?completed=true` - Filter by status
- `GET /api/todos?search=term` - Search by title

### Monitoring
- `GET /actuator/health` - Application health
- `GET /actuator/info` - Application info
- `GET /actuator/metrics` - Application metrics

## 🚀 Quick Start

### Standard Deployment
```bash
# Build and deploy to Cloud Foundry
mvn clean package -DskipTests
cf login -a <api-endpoint>
cf push
```

### 🔥 Hot Swap Development
```bash
# One-time setup (builds, deploys, configures everything)
./scripts/setup-hot-swap.sh

# Start development mode
./scripts/watch-and-sync.sh

# Now make code changes and see them live in 5-10 seconds!
```

**Note:** Spring Boot 3.x removed `RemoteSpringApplication`. The file sync approach provides superior performance and reliability.

## 🛠️ Development Scripts

| Script | Purpose | Usage |
|--------|---------|-------|
| `setup-hot-swap.sh` | Complete hot swap setup | `./scripts/setup-hot-swap.sh [app-name]` |
| `start-remote-client.sh` | Start DevTools remote client | `./scripts/start-remote-client.sh [app-name]` |
| `watch-and-sync.sh` | Auto-watch and sync files | `./scripts/watch-and-sync.sh [app-name]` |
| `sync-classes.sh` | Manual class sync | `./scripts/sync-classes.sh [app-name]` |
| `sync-resources.sh` | Manual resource sync | `./scripts/sync-resources.sh [app-name]` |
| `cf-rsync.sh` | Low-level file sync | `./scripts/cf-rsync.sh <app> <local> <remote>` |

## 📚 Documentation

- **[HOT-SWAP-GUIDE.md](./HOT-SWAP-GUIDE.md)** - Complete hot swap development guide
- **[DEPLOY.md](./DEPLOY.md)** - Cloud Foundry deployment instructions
- **[todo.md](./todo.md)** - Development implementation summary
- **[evidence/](./evidence/)** - Testing results and security review

## 🔧 Prerequisites

### For Standard Development
- Java 17+
- Maven 3.6+
- Cloud Foundry CLI

### For Hot Swap Development
- All standard prerequisites
- rsync (usually pre-installed)
- File watcher: `fswatch` (macOS) or `inotify-tools` (Linux)

## 🏃‍♂️ Development Workflow

### Without Hot Swap (Traditional)
1. Make changes locally
2. Run tests: `mvn test` (30s)
3. Build: `mvn clean package` (60s)
4. Deploy: `cf push` (120s+)
5. **Total: 3-5 minutes per change**

### With Hot Swap 🔥
1. Make changes locally
2. Save files (auto-detected)
3. Auto-compile and sync (3s)
4. Auto-restart (5s)
5. **Total: 5-10 seconds per change**

## 📊 Performance Comparison

| Method | Build Time | Deploy Time | Change Cycle | Best For |
|--------|------------|-------------|--------------|----------|
| Standard cf push | 30-60s | 60-120s | 2-5 min | Production, major changes |
| **Hot Swap** | 1-3s | 0s | **5-10s** | Development, quick iterations |

## 🔒 Security

- ✅ **Input validation** with Bean Validation
- ✅ **SQL injection protection** via JPA parameterized queries  
- ✅ **XSS prevention** through JSON API responses
- ✅ **No sensitive data exposure** in logs or responses
- ✅ **Secure hot swap** via encrypted CF SSH tunnels
- ✅ **DevTools authentication** with remote secrets

## 🧪 Testing

- **27 tests** with 100% pass rate
- **Unit tests** for service and controller layers
- **Integration tests** for application context
- **Manual API testing** with documented evidence
- **Security assessment** with no vulnerabilities found

## 🏗️ Project Structure

```
├── src/main/java/com/example/todoapp/
│   ├── TodoAppApplication.java      # Main application
│   ├── RemoteDevClient.java         # Hot swap remote client
│   ├── controller/TodoController.java
│   ├── service/TodoService.java
│   ├── repository/TodoRepository.java
│   └── entity/Todo.java
├── src/main/resources/
│   ├── application.yml              # Default configuration
│   └── application-cloud.yml       # Cloud Foundry configuration
├── scripts/                         # Hot swap development scripts
├── evidence/                        # Testing and security evidence
├── manifest.yml                     # Cloud Foundry manifest
└── HOT-SWAP-GUIDE.md               # Complete hot swap documentation
```

## 🎯 Use Cases

### Perfect for:
- **Rapid prototyping** with cloud services
- **API development** with immediate feedback
- **Cloud-native development** with local speed
- **Integration testing** against real cloud services
- **Learning Spring Boot** with fast iteration

### Hot Swap Benefits:
- Test against **real cloud databases** instantly
- Develop with **actual service bindings**
- Debug **cloud-specific configurations**
- Maintain **fast development cycles**
- No **local environment setup** required

## 🤝 Contributing

1. Use hot swap development for rapid iteration
2. Run tests: `mvn test`
3. Check security: Review evidence/security-review.md
4. Deploy: `cf push` for production changes

## 📄 License

This project demonstrates modern Spring Boot development with Cloud Foundry hot swap capabilities. Feel free to use as a template for your own applications.

---

**🔥 Ready to experience hot swap development?**

```bash
./scripts/setup-hot-swap.sh
# Then start coding with instant cloud feedback!
```