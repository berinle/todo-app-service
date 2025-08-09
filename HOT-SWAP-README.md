# Spring DevTools Hot Swap for Cloud Foundry

## Quick Start

### 1. Deploy to Cloud Foundry (one time)
```bash
cf push
```

### 2. Start Hot Swap Client
```bash
./scripts/hotswap.sh
```

### 3. Develop with Hot Swap
```bash
# Make code changes in your IDE
vim src/main/java/com/example/todoapp/controller/TodoController.java

# Compile changes (triggers automatic hot swap)
mvn compile

# Wait 10-15 seconds - changes are live on Cloud Foundry!
curl https://todo-app.apps.tanzuwld.xyz/api/todos/devtools/ping2
```

## What It Does

- **File Watcher** monitors `target/classes` for compiled changes
- **ClassPathChangeUploader** sends class deltas to Cloud Foundry  
- **LiveReload** triggers remote application restart
- **10-15 second sync** vs 60+ second cf push
- **Zero downtime** - application context restart only

## No cf push needed for code changes! 🚀