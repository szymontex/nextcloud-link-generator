# Troubleshooting Guide

Common issues and solutions for the Nextcloud Link Generator.

## Installation Issues

### ❌ Context Menu Not Appearing

**Problem**: Right-click menu doesn't show "Generate Nextcloud Link" option

**Solutions**:
1. **Check Administrator Rights**
   ```cmd
   # Run Command Prompt as Administrator
   regedit /s install/context_menu.reg
   ```

2. **Verify Registry Entries**
   - Open Registry Editor (`regedit`)
   - Navigate to `HKEY_CLASSES_ROOT\*\shell\`
   - Look for `ExportNextcloudLink` key
   - Check that the command path is correct

3. **Restart Windows Explorer**
   ```cmd
   taskkill /f /im explorer.exe
   start explorer.exe
   ```

4. **Log Out and Back In**
   - Sometimes registry changes require a fresh login session

### ❌ PowerShell Execution Policy Error

**Problem**: Script won't run due to execution policy

**Solutions**:
1. **Temporary Fix** (run as Administrator):
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy Bypass -Scope Process
   ```

2. **Permanent Fix** (run as Administrator):
   ```powershell
   Set-ExecutionPolicy -ExecutionPolicy RemoteSigned -Scope CurrentUser
   ```

3. **Registry Fix**: Update the registry command to include bypass:
   ```
   @="pwsh -NoProfile -ExecutionPolicy Bypass -File \"C:\\path\\to\\script.ps1\" -FilePath \"%1\""
   ```

## Display Issues

### ❌ Display Characters Show as Strange Symbols (â–ˆâ–ˆâ–ˆâ•—)

**Problem**: Header displays as scrambled characters instead of proper symbols

**Solutions**:
1. **Use PowerShell 7** (recommended):
   - Download from [GitHub releases](https://github.com/PowerShell/PowerShell/releases)
   - Better UTF-8 character support
   - Enhanced terminal display

2. **Alternative for Windows PowerShell 5.1**:
   ```powershell
   # Set UTF-8 encoding before running
   [Console]::OutputEncoding = [System.Text.Encoding]::UTF8
   chcp 65001
   ```

3. **Note**: The script functionality works perfectly regardless of display issues.

## Configuration Issues

### ❌ "Please configure NEXTCLOUD_SERVER"

**Problem**: Script shows configuration error

**Solutions**:
1. **Edit Configuration Section**:
   ```powershell
   $NEXTCLOUD_SERVER = "https://your-nextcloud.example.com"  # Your actual server
   $NEXTCLOUD_USERNAME = "john.doe"                          # Your username  
   $NEXTCLOUD_PASSWORD = "your-actual-password"              # Your password
   ```

2. **Common Server URL Formats**:
   - `https://cloud.example.com`
   - `https://nextcloud.example.com` 
   - `https://example.com/nextcloud`
   - `https://example.com:8080/nextcloud`

### ❌ "No path mapping found"

**Problem**: Script can't map your local path to Nextcloud

**Solutions**:
1. **Enable Debug Mode** to see what path is being processed:
   ```powershell
   $DEBUG = $true
   ```

2. **Add Path Mapping** for your specific path:
   ```powershell
   $PATH_MAPPINGS = @(
       @{ Pattern = "^C:\\Users\\YourName"; Replacement = "/YourFolder" },
       @{ Pattern = "^D:\\"; Replacement = "/ExternalDrive" },
       # Add your paths here
   )
   ```

3. **Common Path Mapping Examples**:
   ```powershell
   # For C:\Users\John\Documents → /Documents
   @{ Pattern = "^C:\\Users\\John\\Documents"; Replacement = "/Documents" }
   
   # For D:\ anything → /DriveD
   @{ Pattern = "^D:\\"; Replacement = "/DriveD" }
   
   # For network shares \\server\share → /NetworkShare
   @{ Pattern = "^\\\\server\\share"; Replacement = "/NetworkShare" }
   ```

## Connection Issues

### ❌ "Failed to generate public URL"

**Problem**: Script can't connect to Nextcloud or create share

**Solutions**:
1. **Test Connection Manually**:
   ```cmd
   curl -u "username:password" "https://your-nextcloud.com/ocs/v2.php/apps/files_sharing/api/v1/shares"
   ```

2. **Check Credentials**:
   - Login to Nextcloud web interface with same credentials
   - Try creating a public share manually
   - Consider using app-specific password

3. **Verify Server URL**:
   - Ensure URL is accessible from your computer
   - Check for typos in server address
   - Try opening the URL in web browser

4. **Check Nextcloud Version**:
   - Ensure your Nextcloud supports the sharing API
   - Minimum version: Nextcloud 13+

### ❌ SSL/HTTPS Certificate Errors

**Problem**: SSL certificate issues prevent connection

**Solutions**:
1. **Test with curl**:
   ```cmd
   curl -k -u "username:password" "https://your-nextcloud.com/status.php"
   ```

2. **Add certificate to Windows certificate store**
3. **Use HTTP if available** (not recommended for production):
   ```powershell
   $NEXTCLOUD_SERVER = "http://your-nextcloud.com"
   ```

## File/Path Issues

### ❌ "Directory may not exist in Nextcloud"

**Problem**: Warning about directory not existing

**Solutions**:
1. **Check File Exists**: Verify the file actually exists in Nextcloud
2. **Upload File First**: Ensure the file is uploaded to Nextcloud
3. **Check Path Structure**: Verify your path mapping creates correct Nextcloud path
4. **Enable Debug Mode**: See exactly what path is being used

### ❌ Special Characters in File Names

**Problem**: Files with special characters fail to share

**Solutions**:
1. **Enable Debug Mode** to see URL encoding
2. **Check File Name**: Avoid special characters like `&`, `%`, `?`
3. **Manual Test**: Try sharing the file manually in Nextcloud web interface

## Permission Issues

### ❌ "Permission denied" or "Access denied"

**Problem**: Script can't access files or Nextcloud

**Solutions**:
1. **Check File Permissions**: Ensure you can access the local file
2. **Check Nextcloud Permissions**: Verify you can create shares in Nextcloud
3. **Run as Administrator**: Try running PowerShell as Administrator
4. **Check Sharing Settings**: Ensure public sharing is enabled in Nextcloud

## Performance Issues

### ❌ Script Takes Too Long

**Problem**: Script is slow to generate links

**Solutions**:
1. **Reduce Retry Count**:
   ```powershell
   $maxRetries = 1  # Default is 3
   ```

2. **Skip Directory Refresh** (if files are always there):
   ```powershell
   # Comment out the refresh line
   # Refresh-NextcloudPath -path $mappedPath -username $NEXTCLOUD_USERNAME -password $NEXTCLOUD_PASSWORD -server $NEXTCLOUD_SERVER
   ```

3. **Check Network Connection**: Slow network can cause delays

## Debugging Steps

### Enable Full Debug Mode

1. **Set Debug Flag**:
   ```powershell
   $DEBUG = $true
   ```

2. **Check Output Files**:
   - `curl_output.txt` - Contains curl command responses
   - Console output shows detailed progress

3. **Test Each Component**:
   ```powershell
   # Test path mapping
   Write-Host "Original path: $FilePath"
   Write-Host "Mapped path: $mappedPath"
   
   # Test server connection
   curl -u "username:password" "https://your-nextcloud.com/status.php"
   
   # Test file existence
   curl -u "username:password" "https://your-nextcloud.com/remote.php/dav/files/username/your/file/path"
   ```

### Common Debug Output

**Successful Run**:
```
Received FilePath parameter: C:\Users\John\file.txt
Original path: C:\Users\John\file.txt
Mapped path: /JohnHome/file.txt
Refreshing directory: /JohnHome
Link generated successfully on attempt 1
```

**Failed Path Mapping**:
```
Received FilePath parameter: C:\SomeFolder\file.txt
ERROR: No path mapping found for: C:\SomeFolder\file.txt
Available path mappings:
 - Pattern: ^C:\Users\John, Replacement: /JohnHome
```

**Connection Issues**:
```
Executing curl command (password hidden): curl.exe -s -u "username:********" ...
Error code: 401, Message: Unauthorized
```

## Getting Additional Help

### Collect Debug Information

Before asking for help, collect this information:

1. **System Info**:
   ```powershell
   $PSVersionTable.PSVersion
   [Environment]::OSVersion
   ```

2. **Error Details**: Full error message and stack trace

3. **Configuration**: Your path mappings and server settings (hide passwords!)

4. **Debug Output**: Content of `curl_output.txt` file

### Test Manually

Try these manual tests to isolate the issue:

1. **Test Nextcloud Login**:
   - Open Nextcloud in web browser
   - Login with your credentials

2. **Test Manual Share**:
   - Create a public share manually
   - Note the resulting URL format

3. **Test curl Command**:
   ```cmd
   curl -u "username:password" -X POST "https://your-nextcloud.com/ocs/v2.php/apps/files_sharing/api/v1/shares" -H "OCS-APIREQUEST: true" -d "path=/your/file/path" -d "shareType=3"
   ```

### Contact Information

If you're still having issues:

1. **Check existing issues** on the GitHub repository
2. **Create a new issue** with:
   - Your Windows version
   - PowerShell version
   - Nextcloud version
   - Complete error message
   - Debug output
   - Steps to reproduce

Remember to **never include real passwords** in issue reports!