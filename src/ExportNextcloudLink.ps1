param (
    [string]$FilePath
)

# Set console encoding to UTF-8 for proper character display
try {
    [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
    $OutputEncoding = [console]::InputEncoding = [console]::OutputEncoding = New-Object System.Text.UTF8Encoding
    # Alternative: Set code page to UTF-8
    cmd /c "chcp 65001 > nul 2>&1"
} catch {
    # If encoding fails, continue anyway
}

#============================================================================
# CONFIGURATION SECTION - MODIFY THESE VALUES FOR YOUR SETUP
#============================================================================

# Nextcloud server configuration
$NEXTCLOUD_SERVER = "https://your-nextcloud-server.com"  # Your Nextcloud server URL
$NEXTCLOUD_USERNAME = "your-username"                    # Your Nextcloud username
$NEXTCLOUD_PASSWORD = "your-password"                    # Your Nextcloud password

# Path mappings - Add your local to Nextcloud path mappings here
# Pattern: Local path pattern -> Nextcloud path
# Examples:
$PATH_MAPPINGS = @(
    @{ Pattern = "^C:\\Users\\YourName\\Documents"; Replacement = "/Documents" },
    @{ Pattern = "^D:\\Projects"; Replacement = "/Projects" },
    @{ Pattern = "^E:\\"; Replacement = "/Storage" },
    @{ Pattern = "^\\\\server\\share"; Replacement = "/SharedFiles" },
    @{ Pattern = "^C:\\"; Replacement = "/LocalDrive" }
)

# Debug mode - Set to $true for detailed logging
$DEBUG = $false

#============================================================================
# END OF CONFIGURATION - DO NOT MODIFY BELOW THIS LINE
#============================================================================

# ASCII Art Header
Write-Host @"
███╗   ██╗███████╗██╗  ██╗████████╗ ██████╗██╗      ██████╗ ██╗   ██╗██████╗ 
████╗  ██║██╔════╝╚██╗██╔╝╚══██╔══╝██╔════╝██║     ██╔═══██╗██║   ██║██╔══██╗
██╔██╗ ██║█████╗   ╚███╔╝    ██║   ██║     ██║     ██║   ██║██║   ██║██║  ██║
██║╚██╗██║██╔══╝   ██╔██╗    ██║   ██║     ██║     ██║   ██║██║   ██║██║  ██║
██║ ╚████║███████╗██╔╝ ██╗   ██║   ╚██████╗███████╗╚██████╔╝╚██████╔╝██████╔╝
╚═╝  ╚═══╝╚══════╝╚═╝  ╚═╝   ╚═╝    ╚═════╝╚══════╝ ╚═════╝  ╚═════╝ ╚═════╝ 

LINK GENERATOR
github: szymontex
"@ -ForegroundColor Green

Write-Host "NEXTCLOUD LINK GENERATOR" -ForegroundColor Green
Write-Host "=========================" -ForegroundColor Green

# Debug logging function
function Write-Debug-Info {
    param (
        [string]$Message
    )
    
    if ($DEBUG) {
        Write-Host $Message -ForegroundColor DarkGray
    }
}

# Error logging function
function Write-Error-Info {
    param (
        [string]$Message
    )
    
    Write-Host $Message -ForegroundColor Red
}

# Success logging function
function Write-Success-Info {
    param (
        [string]$Message
    )
    
    Write-Host $Message -ForegroundColor Green
}

# Function to encode path for Nextcloud URL
function Encode-NextcloudPath {
    param (
        [string]$path
    )
    
    # URL encode the path for safe transmission
    $path = [System.Web.HttpUtility]::UrlEncode($path)
    
    # Nextcloud requires forward slashes to remain unencoded
    $path = $path.Replace("%2F", "/")
    
    Write-Debug-Info "Encoded path: $path"
    return $path
}

# Function to refresh Nextcloud directory listing
function Refresh-NextcloudPath {
    param (
        [string]$path,
        [string]$username,
        [string]$password,
        [string]$server
    )
    
    # Get parent directory for refresh
    $folderPath = Split-Path -Path $path -Parent
    if ([string]::IsNullOrEmpty($folderPath)) {
        $folderPath = $path
    }
    
    Write-Debug-Info "Refreshing directory: $folderPath"
    
    # Encode folder path
    $encodedFolderPath = Encode-NextcloudPath -path $folderPath
    
    # Use WebDAV PROPFIND to refresh file list
    $refreshCommand = "curl.exe -s -u `"$($username):$($password)`" -X PROPFIND `"$server/remote.php/dav/files/$username$encodedFolderPath`" -H `"Depth: 1`""
    Write-Debug-Info "Refreshing command: $($refreshCommand -replace "$password", "********")"
    
    try {
        # Execute refresh command silently
        $refreshOutput = Invoke-Expression $refreshCommand 2>&1 | Out-Null
        
        if (-not $?) {
            Write-Host "Warning: Directory may not exist in Nextcloud." -ForegroundColor Yellow
        } else {
            Write-Debug-Info "Directory refreshed successfully"
        }
        
        # Brief wait for server processing
        Start-Sleep -Seconds 1
    }
    catch {
        Write-Host "Warning: Could not refresh directory: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}

# Function to validate configuration
function Test-Configuration {
    # Check if configuration values are set
    if ([string]::IsNullOrEmpty($NEXTCLOUD_SERVER) -or $NEXTCLOUD_SERVER -eq "https://your-nextcloud-server.com") {
        throw "Please configure NEXTCLOUD_SERVER in the script configuration section"
    }
    
    if ([string]::IsNullOrEmpty($NEXTCLOUD_USERNAME) -or $NEXTCLOUD_USERNAME -eq "your-username") {
        throw "Please configure NEXTCLOUD_USERNAME in the script configuration section"
    }
    
    if ([string]::IsNullOrEmpty($NEXTCLOUD_PASSWORD) -or $NEXTCLOUD_PASSWORD -eq "your-password") {
        throw "Please configure NEXTCLOUD_PASSWORD in the script configuration section"
    }
    
    if (-not $PATH_MAPPINGS -or $PATH_MAPPINGS.Count -eq 0) {
        throw "Please configure PATH_MAPPINGS in the script configuration section"
    }
}

try {
    # Load required assemblies
    Add-Type -AssemblyName System.Web

    Write-Debug-Info "Received FilePath parameter: $FilePath"

    # Validate configuration
    Test-Configuration
    
    Write-Host "Processing file..." -ForegroundColor Green
    
    # Map local path to Nextcloud path
    $mappedPath = $null
    foreach ($mapping in $PATH_MAPPINGS) {
        if ($FilePath -match $mapping.Pattern) {
            # Extract the remaining path after the matched pattern
            $remainingPath = $FilePath -replace $mapping.Pattern, ""
            # Remove leading slash/backslash if present
            $remainingPath = $remainingPath -replace "^[\\\/]", ""
            
            # Construct full Nextcloud path
            $mappedPath = $mapping.Replacement + "/" + $remainingPath
            $mappedPath = $mappedPath.Replace("\", "/")
            # Clean up double slashes
            $mappedPath = $mappedPath -replace "//+", "/"
            
            Write-Debug-Info "Original path: $FilePath"
            Write-Debug-Info "Remaining path: $remainingPath"
            Write-Debug-Info "Mapped path: $mappedPath"
            break
        }
    }

    if (-not $mappedPath) {
        Write-Error-Info "ERROR: No path mapping found for: $FilePath"
        if ($DEBUG) {
            Write-Debug-Info "Available path mappings:"
            foreach ($mapping in $PATH_MAPPINGS) {
                Write-Debug-Info " - Pattern: $($mapping.Pattern), Replacement: $($mapping.Replacement)"
            }
        }
        throw "Could not map path. Original path: $FilePath"
    }

    # Refresh directory before sharing
    Refresh-NextcloudPath -path $mappedPath -username $NEXTCLOUD_USERNAME -password $NEXTCLOUD_PASSWORD -server $NEXTCLOUD_SERVER

    # Encode path for URL
    $encodedPathForUrl = Encode-NextcloudPath -path $mappedPath

    # Generate public link with retry mechanism
    Write-Host "Generating link..." -ForegroundColor Green
    
    $maxRetries = 3
    $retryCount = 0
    $success = $false
    $publicUrl = $null

    while (-not $success -and $retryCount -lt $maxRetries) {
        # Construct curl command for creating public share
        $curlCommand = "curl.exe -s -u `"$($NEXTCLOUD_USERNAME):$($NEXTCLOUD_PASSWORD)`" -X POST `"$NEXTCLOUD_SERVER/ocs/v2.php/apps/files_sharing/api/v1/shares`" -H `"OCS-APIREQUEST: true`" -H `"Content-Type: application/x-www-form-urlencoded; charset=UTF-8`" -d `"path=$encodedPathForUrl`" -d `"shareType=3`" -d `"permissions=1`""

        Write-Debug-Info "Executing curl command (password hidden): $($curlCommand -replace "$NEXTCLOUD_PASSWORD", "********")"

        # Execute curl command and capture output
        $curlOutput = Invoke-Expression "$curlCommand 2>&1"
        
        if ($DEBUG) {
            $curlOutput | Out-File -FilePath "curl_output.txt" -Encoding UTF8
            Write-Debug-Info "Full curl response saved to curl_output.txt"
        }

        # Extract public URL from XML response
        $publicUrl = $curlOutput | Select-String -Pattern '<url>(.*?)</url>' | ForEach-Object { $_.Matches.Groups[1].Value }

        if ($publicUrl) {
            $success = $true
            Write-Debug-Info "Link generated successfully on attempt $($retryCount + 1)"
        } else {
            $retryCount++
            if ($retryCount -lt $maxRetries) {
                $errorCode = $curlOutput | Select-String -Pattern '<statuscode>(\d+)</statuscode>' | ForEach-Object { $_.Matches.Groups[1].Value }
                $errorMessage = $curlOutput | Select-String -Pattern '<message>(.*?)</message>' | ForEach-Object { $_.Matches.Groups[1].Value }
                
                Write-Host "Attempt $retryCount failed. Retrying..." -ForegroundColor Yellow
                if ($DEBUG) {
                    Write-Debug-Info "Error code: $errorCode, Message: $errorMessage"
                    Write-Debug-Info "Waiting 2 seconds before retry..."
                }
                
                # Refresh directory again
                Refresh-NextcloudPath -path $mappedPath -username $NEXTCLOUD_USERNAME -password $NEXTCLOUD_PASSWORD -server $NEXTCLOUD_SERVER
                
                # Wait before retry
                Start-Sleep -Seconds 2
            }
        }
    }

    if (-not $publicUrl) {
        Write-Error-Info "Could not find URL in response after $maxRetries attempts."
        if ($DEBUG) {
            Write-Debug-Info "Response content:"
            Write-Debug-Info ($curlOutput | Out-String)
        }
        throw "Failed to generate public URL."
    }

    # Copy link to clipboard
    Set-Clipboard -Value $publicUrl

    # Display success message
    Write-Host ""
    Write-Host "-------------------------------------------------------------" -ForegroundColor Green
    Write-Success-Info "Link copied to clipboard:"
    Write-Host $publicUrl -ForegroundColor Green
    Write-Host "-------------------------------------------------------------" -ForegroundColor Green
}
catch {
    Write-Host ""
    Write-Host "-------------------------------------------------------------" -ForegroundColor Red
    Write-Error-Info "An error occurred: $($_.Exception.Message)"
    Write-Host "-------------------------------------------------------------" -ForegroundColor Red
    if ($DEBUG -and $_.Exception.StackTrace) {
        Write-Debug-Info "Stack trace: $($_.Exception.StackTrace)"
    }
}
finally {
    # Give user time to copy output if needed
    Write-Host ""
    Write-Host "Console will close in 30 seconds. You can copy content now (Ctrl+C)." -ForegroundColor Yellow
    Start-Sleep -Seconds 30
}