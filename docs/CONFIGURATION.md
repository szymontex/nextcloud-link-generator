# Advanced Configuration Guide

This guide covers advanced configuration options for the Nextcloud Link Generator.

## Configuration Variables

### Basic Settings

```powershell
# Nextcloud server configuration
$NEXTCLOUD_SERVER = "https://your-nextcloud-server.com"
$NEXTCLOUD_USERNAME = "your-username" 
$NEXTCLOUD_PASSWORD = "your-password"

# Debug mode
$DEBUG = $false  # Set to $true for detailed logging
```

### Path Mappings

Path mappings are the heart of the script - they tell it how to convert Windows paths to Nextcloud paths.

#### Basic Structure

```powershell
$PATH_MAPPINGS = @(
    @{ Pattern = "regex_pattern"; Replacement = "/nextcloud/path" },
    @{ Pattern = "another_pattern"; Replacement = "/another/path" }
)
```

#### Pattern Types

**1. Exact Path Matching**
```powershell
@{ Pattern = "^C:\\Users\\John\\Documents"; Replacement = "/JohnDocs" }
```
- Maps `C:\Users\John\Documents\file.txt` → `/JohnDocs/file.txt`

**2. Drive Mapping**
```powershell
@{ Pattern = "^D:\\"; Replacement = "/DriveD" }
```
- Maps `D:\anything\here\file.txt` → `/DriveD/anything/here/file.txt`

**3. Network Share Mapping**
```powershell
@{ Pattern = "^\\\\server\\share"; Replacement = "/NetworkFiles" }
```
- Maps `\\server\share\folder\file.txt` → `/NetworkFiles/folder/file.txt`

**4. Wildcard Drive Mapping**
```powershell
@{ Pattern = "^[A-Z]:\\"; Replacement = "/LocalDrives" }
```
- Maps any drive letter to the same Nextcloud folder

#### Advanced Patterns

**Case-Insensitive Matching**
```powershell
@{ Pattern = "(?i)^C:\\users\\john"; Replacement = "/JohnHome" }
```

**Multiple Path Components**
```powershell
@{ Pattern = "^C:\\(Users|Documents)\\"; Replacement = "/UserData" }
```

**Conditional Mapping**
```powershell
$PATH_MAPPINGS = @(
    # Specific user folders first
    @{ Pattern = "^C:\\Users\\Admin"; Replacement = "/AdminFiles" },
    @{ Pattern = "^C:\\Users\\Guest"; Replacement = "/GuestFiles" },
    # General users folder (catch remaining)
    @{ Pattern = "^C:\\Users\\"; Replacement = "/UserFiles" },
    # System folders
    @{ Pattern = "^C:\\Program Files"; Replacement = "/Software" },
    # Catch-all for C: drive
    @{ Pattern = "^C:\\"; Replacement = "/SystemDrive" }
)
```

## Environment-Specific Examples

### Home User Setup
```powershell
$PATH_MAPPINGS = @(
    @{ Pattern = "^C:\\Users\\$env:USERNAME\\Desktop"; Replacement = "/Desktop" },
    @{ Pattern = "^C:\\Users\\$env:USERNAME\\Documents"; Replacement = "/Documents" },
    @{ Pattern = "^C:\\Users\\$env:USERNAME\\Downloads"; Replacement = "/Downloads" },
    @{ Pattern = "^C:\\Users\\$env:USERNAME"; Replacement = "/Home" },
    @{ Pattern = "^D:\\"; Replacement = "/ExternalDrive" }
)
```

### Office Environment
```powershell
$PATH_MAPPINGS = @(
    @{ Pattern = "^\\\\fileserver\\shared"; Replacement = "/Shared" },
    @{ Pattern = "^\\\\fileserver\\projects"; Replacement = "/Projects" },
    @{ Pattern = "^C:\\Work"; Replacement = "/LocalWork" },
    @{ Pattern = "^C:\\Users\\$env:USERNAME\\Desktop"; Replacement = "/Desktop" },
    @{ Pattern = "^C:\\"; Replacement = "/LocalC" }
)
```

### Developer Setup
```powershell
$PATH_MAPPINGS = @(
    @{ Pattern = "^C:\\dev\\projects"; Replacement = "/Development/Projects" },
    @{ Pattern = "^C:\\dev\\tools"; Replacement = "/Development/Tools" },
    @{ Pattern = "^D:\\git"; Replacement = "/Repositories" },
    @{ Pattern = "^C:\\Users\\$env:USERNAME\\Documents"; Replacement = "/Documents" },
    @{ Pattern = "^C:\\"; Replacement = "/System" }
)
```

## Security Configuration

### Using Environment Variables
```powershell
$NEXTCLOUD_SERVER = $env:NEXTCLOUD_SERVER
$NEXTCLOUD_USERNAME = $env:NEXTCLOUD_USER
$NEXTCLOUD_PASSWORD = $env:NEXTCLOUD_PASS
```

### Using Windows Credential Manager
```powershell
$credential = Get-StoredCredential -Target "NextcloudLinkGenerator"
$NEXTCLOUD_USERNAME = $credential.UserName
$NEXTCLOUD_PASSWORD = $credential.GetNetworkCredential().Password
```

### Using Encrypted Files
```powershell
$encryptedPassword = Get-Content "C:\secure\nextcloud.txt" | ConvertTo-SecureString
$credential = New-Object System.Management.Automation.PSCredential($NEXTCLOUD_USERNAME, $encryptedPassword)
$NEXTCLOUD_PASSWORD = $credential.GetNetworkCredential().Password
```

## Debugging Configuration

### Enable Debug Mode
```powershell
$DEBUG = $true
```

### Custom Debug Output
```powershell
# Add custom debug function
function Write-Custom-Debug {
    param([string]$Message)
    if ($DEBUG) {
        $timestamp = Get-Date -Format "HH:mm:ss"
        Write-Host "[$timestamp] DEBUG: $Message" -ForegroundColor DarkCyan
    }
}
```

### Debug File Output
```powershell
# Log debug info to file
function Write-Debug-Info {
    param([string]$Message)
    if ($DEBUG) {
        $logFile = "$env:TEMP\nextcloud-debug.log"
        $timestamp = Get-Date -Format "yyyy-MM-dd HH:mm:ss"
        Add-Content -Path $logFile -Value "[$timestamp] $Message"
        Write-Host $Message -ForegroundColor DarkGray
    }
}
```

## Performance Optimization

### Reduce Retry Count for Fast Networks
```powershell
$maxRetries = 1  # Default is 3
```

### Adjust Wait Times
```powershell
Start-Sleep -Seconds 0.5  # Reduce from 1-2 seconds
```

### Skip Directory Refresh for Known Paths
```powershell
# Add condition in Refresh-NextcloudPath function
if ($path -match "known_existing_path") {
    Write-Debug-Info "Skipping refresh for known path"
    return
}
```

## Multiple Server Support

```powershell
# Server selection based on path
function Get-NextcloudServer {
    param([string]$LocalPath)
    
    if ($LocalPath -match "^C:\\Work") {
        return @{
            Server = "https://work-nextcloud.company.com"
            Username = "work-user"
            Password = "work-password"
        }
    } else {
        return @{
            Server = "https://personal-nextcloud.com"
            Username = "personal-user"  
            Password = "personal-password"
        }
    }
}

# Use in main script
$serverConfig = Get-NextcloudServer -LocalPath $FilePath
$NEXTCLOUD_SERVER = $serverConfig.Server
$NEXTCLOUD_USERNAME = $serverConfig.Username
$NEXTCLOUD_PASSWORD = $serverConfig.Password
```

## Testing Your Configuration

### Test Path Mappings
```powershell
# Add this test function to your script
function Test-PathMappings {
    $testPaths = @(
        "C:\Users\Test\file.txt",
        "D:\Projects\app\main.js",
        "\\server\share\doc.pdf"
    )
    
    foreach ($testPath in $testPaths) {
        $mapped = $null
        foreach ($mapping in $PATH_MAPPINGS) {
            if ($testPath -match $mapping.Pattern) {
                $remainingPath = $testPath -replace $mapping.Pattern, ""
                $mapped = $mapping.Replacement + "/" + $remainingPath
                $mapped = $mapped.Replace("\", "/") -replace "//+", "/"
                break
            }
        }
        Write-Host "Input: $testPath"
        Write-Host "Output: $mapped"
        Write-Host "---"
    }
}

# Run the test
Test-PathMappings
```

### Test Server Connection
```powershell
# Add this test function
function Test-NextcloudConnection {
    try {
        $testUrl = "$NEXTCLOUD_SERVER/ocs/v2.php/apps/files_sharing/api/v1/shares"
        $testCommand = "curl.exe -s -u `"$($NEXTCLOUD_USERNAME):$($NEXTCLOUD_PASSWORD)`" -X GET `"$testUrl`""
        $result = Invoke-Expression $testCommand
        
        if ($result -match "<?xml") {
            Write-Host "✓ Connection successful" -ForegroundColor Green
        } else {
            Write-Host "✗ Connection failed" -ForegroundColor Red
        }
    } catch {
        Write-Host "✗ Connection error: $($_.Exception.Message)" -ForegroundColor Red
    }
}

# Test connection
Test-NextcloudConnection
```