# CF-Rsync PowerShell: Native rsync over CF SSH wrapper script for Windows
# Usage: .\cf-rsync.ps1 -AppName <app-name> -LocalPath <local-path> -RemotePath <remote-path> [-RsyncOptions <options>]

param(
    [Parameter(Mandatory=$true)]
    [string]$AppName,
    
    [Parameter(Mandatory=$true)]
    [string]$LocalPath,
    
    [Parameter(Mandatory=$true)]
    [string]$RemotePath,
    
    [Parameter(Mandatory=$false)]
    [string]$RsyncOptions = "-avz --delete"
)

function Write-Info {
    param([string]$Message)
    Write-Host "ℹ️  $Message" -ForegroundColor Cyan
}

function Write-Success {
    param([string]$Message)
    Write-Host "✅ $Message" -ForegroundColor Green
}

function Write-Error {
    param([string]$Message)
    Write-Host "❌ $Message" -ForegroundColor Red
}

Write-Info "Syncing to Cloud Foundry app: $AppName"
Write-Info "Local path: $LocalPath"
Write-Info "Remote path: $RemotePath"
Write-Info "Options: $RsyncOptions"

# Verify CF connectivity
try {
    $null = cf target 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "CF not logged in"
    }
} catch {
    Write-Error "Not logged into Cloud Foundry. Please run 'cf login' first."
    exit 1
}

# Verify app exists
try {
    $null = cf app $AppName 2>$null
    if ($LASTEXITCODE -ne 0) {
        throw "App not found"
    }
} catch {
    Write-Error "App '$AppName' not found or not accessible."
    exit 1
}

# Check if local path exists
if (-not (Test-Path $LocalPath)) {
    Write-Error "Local path '$LocalPath' does not exist."
    exit 1
}

# Create temporary batch file for cf ssh command
$tempBatch = [System.IO.Path]::GetTempFileName() + ".bat"
@"
@echo off
cf ssh %*
"@ | Out-File -FilePath $tempBatch -Encoding ASCII

try {
    Write-Info "Starting file synchronization..."
    
    # Execute rsync with cf ssh as remote shell
    $rsyncArgs = @(
        $RsyncOptions.Split(' ')
        "--rsh=$tempBatch $AppName -c"
        $LocalPath
        ":$RemotePath"
    )
    
    & rsync @rsyncArgs
    
    if ($LASTEXITCODE -eq 0) {
        Write-Success "Sync completed successfully!"
        Write-Info "Files have been synchronized to ${AppName}:${RemotePath}"
    } else {
        Write-Error "Sync failed with exit code $LASTEXITCODE"
        exit 1
    }
} finally {
    # Cleanup temp file
    if (Test-Path $tempBatch) {
        Remove-Item $tempBatch -Force
    }
}