# Windows Update Orchestrator PowerShell Module
# Provides administrative control over the Windows Update Orchestrator service

$script:OrchestratorPipeName = '\\.\pipe\WUOrchControl'
$script:DefaultTimeout = 5000

function Invoke-WUOrchCommand {
    <#
    .SYNOPSIS
    Sends a command to the Windows Update Orchestrator service
    
    .DESCRIPTION
    Establishes a named pipe connection to the orchestrator service and sends a JSON command
    
    .PARAMETER Command
    Hashtable containing the command to send
    
    .PARAMETER Timeout
    Timeout in milliseconds for the pipe connection
    
    .EXAMPLE
    Invoke-WUOrchCommand -Command @{ cmd='GetStatus' }
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)]
        [hashtable]$Command,
        
        [Parameter(Mandatory=$false)]
        [int]$Timeout = $script:DefaultTimeout
    )
    
    try {
        $json = $Command | ConvertTo-Json -Compress -Depth 10
        Write-Verbose "Sending command: $json"
        
        $pipe = New-Object System.IO.Pipes.NamedPipeClientStream(
            '.', 
            'WUOrchControl', 
            [System.IO.Pipes.PipeDirection]::InOut,
            [System.IO.Pipes.PipeOptions]::None,
            [System.Security.Principal.TokenImpersonationLevel]::Impersonation
        )
        
        $pipe.Connect($Timeout)
        Write-Verbose "Connected to orchestrator pipe"
        
        $writer = New-Object System.IO.StreamWriter($pipe)
        $reader = New-Object System.IO.StreamReader($pipe)
        
        $writer.WriteLine($json)
        $writer.Flush()
        $pipe.WaitForPipeDrain()
        
        $response = $reader.ReadLine()
        Write-Verbose "Received response: $response"
        
        $pipe.Dispose()
        
        return $response | ConvertFrom-Json
    }
    catch [System.TimeoutException] {
        Write-Error "Connection to orchestrator service timed out after $Timeout milliseconds"
        return $null
    }
    catch [System.IO.IOException] {
        Write-Error "Failed to communicate with orchestrator service: $_"
        return $null
    }
    catch {
        Write-Error "Unexpected error communicating with orchestrator: $_"
        return $null
    }
}

function Get-WUOrchStatus {
    <#
    .SYNOPSIS
    Gets the current status of the Windows Update Orchestrator service
    
    .DESCRIPTION
    Retrieves status information including current ring, last update check, and service health
    
    .EXAMPLE
    Get-WUOrchStatus
    #>
    [CmdletBinding()]
    param()
    
    $response = Invoke-WUOrchCommand -Command @{ cmd='GetStatus' }
    
    if ($response) {
        return [PSCustomObject]@{
            ServiceStatus = $response.serviceStatus
            CurrentRing = $response.currentRing
            LastUpdateCheck = if ($response.lastUpdateCheck) { [DateTime]::Parse($response.lastUpdateCheck) } else { $null }
            LastManifestFetch = if ($response.lastManifestFetch) { [DateTime]::Parse($response.lastManifestFetch) } else { $null }
            PendingUpdates = $response.pendingUpdates
            DeviceId = $response.deviceId
            IsHealthy = $response.isHealthy
            Uptime = [TimeSpan]::FromMilliseconds($response.uptimeMs)
        }
    }
    
    return $null
}

function Set-WUOrchRing {
    <#
    .SYNOPSIS
    Forces a ring switch for the specified device
    
    .DESCRIPTION
    Changes the update ring for the device, affecting which updates are received
    
    .PARAMETER DeviceId
    The device identifier (defaults to current device)
    
    .PARAMETER Ring
    The target ring (Stable, Beta, Dev, Canary)
    
    .PARAMETER Force
    Force the ring switch even if device policies restrict it
    
    .EXAMPLE
    Set-WUOrchRing -Ring "Beta"
    
    .EXAMPLE
    Set-WUOrchRing -DeviceId "DEVICE123" -Ring "Canary" -Force
    #>
    [CmdletBinding(SupportsShouldProcess=$true)]
    param(
        [Parameter(Mandatory=$false)]
        [string]$DeviceId = $env:COMPUTERNAME,
        
        [Parameter(Mandatory=$true)]
        [ValidateSet("Stable", "Beta", "Dev", "Canary")]
        [string]$Ring,
        
        [Parameter(Mandatory=$false)]
        [switch]$Force
    )
    
    if ($PSCmdlet.ShouldProcess("Device $DeviceId", "Switch to ring $Ring")) {
        $command = @{
            cmd = 'ForceRingSwitch'
            device = $DeviceId
            ring = $Ring
            force = $Force.IsPresent
        }
        
        $response = Invoke-WUOrchCommand -Command $command
        
        if ($response -and $response.status -eq 'success') {
            Write-Host "Successfully switched device $DeviceId to ring $Ring" -ForegroundColor Green
            return $true
        }
        else {
            Write-Error "Failed to switch ring: $($response.message)"
            return $false
        }
    }
    
    return $false
}

function Invoke-WUOrchFailureSimulation {
    <#
    .SYNOPSIS
    Simulates a failure in the update process for testing purposes
    
    .DESCRIPTION
    Triggers a simulated failure to test error handling and rollback mechanisms
    
    .PARAMETER PackageId
    The package identifier to simulate failure for
    
    .PARAMETER FailureCode
    The error code to simulate
    
    .PARAMETER FailureType
    The type of failure to simulate (Download, Validation, Installation)
    
    .EXAMPLE
    Invoke-WUOrchFailureSimulation -PackageId "KB123456" -FailureCode 1234 -FailureType "Installation"
    #>
    [CmdletBinding(SupportsShouldProcess=$true)]
    param(
        [Parameter(Mandatory=$true)]
        [string]$PackageId,
        
        [Parameter(Mandatory=$true)]
        [int]$FailureCode,
        
        [Parameter(Mandatory=$true)]
        [ValidateSet("Download", "Validation", "Installation")]
        [string]$FailureType
    )
    
    if ($PSCmdlet.ShouldProcess("Package $PackageId", "Simulate $FailureType failure")) {
        $command = @{
            cmd = 'SimulateFailure'
            package = $PackageId
            code = $FailureCode
            type = $FailureType
        }
        
        $response = Invoke-WUOrchCommand -Command $command
        
        if ($response -and $response.status -eq 'success') {
            Write-Host "Successfully simulated $FailureType failure for package $PackageId" -ForegroundColor Yellow
            return $true
        }
        else {
            Write-Error "Failed to simulate failure: $($response.message)"
            return $false
        }
    }
    
    return $false
}

function Test-WUOrchRollback {
    <#
    .SYNOPSIS
    Verifies that rollback functionality works correctly
    
    .DESCRIPTION
    Tests the rollback mechanism for a specific update
    
    .PARAMETER CorrelationId
    The correlation ID of the update to test rollback for
    
    .PARAMETER PackageId
    The package identifier to test rollback for
    
    .EXAMPLE
    Test-WUOrchRollback -CorrelationId "abcd-1234"
    
    .EXAMPLE
    Test-WUOrchRollback -PackageId "KB123456"
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$false, ParameterSetName='ByCorrelationId')]
        [string]$CorrelationId,
        
        [Parameter(Mandatory=$false, ParameterSetName='ByPackageId')]
        [string]$PackageId
    )
    
    $command = @{
        cmd = 'VerifyRollback'
    }
    
    if ($CorrelationId) {
        $command.correlationId = $CorrelationId
    }
    elseif ($PackageId) {
        $command.packageId = $PackageId
    }
    
    $response = Invoke-WUOrchCommand -Command $command
    
    if ($response) {
        return [PSCustomObject]@{
            RollbackAvailable = $response.rollbackAvailable
            RollbackSuccessful = $response.rollbackSuccessful
            RollbackReason = $response.rollbackReason
            RollbackTime = if ($response.rollbackTime) { [DateTime]::Parse($response.rollbackTime) } else { $null }
            PackageRestored = $response.packageRestored
            SystemState = $response.systemState
        }
    }
    
    return $null
}

function Get-WUOrchLogs {
    <#
    .SYNOPSIS
    Retrieves Windows Update Orchestrator logs
    
    .DESCRIPTION
    Gets recent log entries from the orchestrator service
    
    .PARAMETER MaxEntries
    Maximum number of log entries to retrieve
    
    .PARAMETER LogLevel
    Filter by log level (Information, Warning, Error, Critical)
    
    .PARAMETER StartTime
    Get logs from this start time
    
    .PARAMETER EndTime
    Get logs until this end time
    
    .EXAMPLE
    Get-WUOrchLogs -MaxEntries 100 -LogLevel Error
    
    .EXAMPLE
    Get-WUOrchLogs -StartTime (Get-Date).AddHours(-24)
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$false)]
        [int]$MaxEntries = 50,
        
        [Parameter(Mandatory=$false)]
        [ValidateSet("Information", "Warning", "Error", "Critical")]
        [string]$LogLevel,
        
        [Parameter(Mandatory=$false)]
        [DateTime]$StartTime,
        
        [Parameter(Mandatory=$false)]
        [DateTime]$EndTime
    )
    
    $command = @{
        cmd = 'GetLogs'
        maxEntries = $MaxEntries
    }
    
    if ($LogLevel) {
        $command.logLevel = $LogLevel
    }
    
    if ($StartTime) {
        $command.startTime = $StartTime.ToString("o")
    }
    
    if ($EndTime) {
        $command.endTime = $EndTime.ToString("o")
    }
    
    $response = Invoke-WUOrchCommand -Command $command
    
    if ($response -and $response.logs) {
        return $response.logs | ForEach-Object {
            [PSCustomObject]@{
                Timestamp = [DateTime]::Parse($_.timestamp)
                Level = $_.level
                Message = $_.message
                Category = $_.category
                CorrelationId = $_.correlationId
            }
        }
    }
    
    return @()
}

function Restart-WUOrchService {
    <#
    .SYNOPSIS
    Restarts the Windows Update Orchestrator service
    
    .DESCRIPTION
    Stops and restarts the orchestrator service
    
    .PARAMETER Force
    Force restart even if service is busy
    
    .PARAMETER Timeout
    Timeout in seconds for service restart
    
    .EXAMPLE
    Restart-WUOrchService
    
    .EXAMPLE
    Restart-WUOrchService -Force -Timeout 60
    #>
    [CmdletBinding(SupportsShouldProcess=$true)]
    param(
        [Parameter(Mandatory=$false)]
        [switch]$Force,
        
        [Parameter(Mandatory=$false)]
        [int]$Timeout = 30
    )
    
    $serviceName = "WUOrchestrator"
    
    if ($PSCmdlet.ShouldProcess("Service $serviceName", "Restart")) {
        try {
            $service = Get-Service -Name $serviceName -ErrorAction Stop
            
            Write-Host "Stopping service $serviceName..." -ForegroundColor Yellow
            Stop-Service -Name $serviceName -Force:$Force -ErrorAction Stop
            
            $startTime = Get-Date
            while ((Get-Service -Name $serviceName).Status -ne 'Stopped') {
                if (((Get-Date) - $startTime).TotalSeconds -gt $Timeout) {
                    throw "Timeout waiting for service to stop"
                }
                Start-Sleep -Seconds 1
            }
            
            Write-Host "Starting service $serviceName..." -ForegroundColor Green
            Start-Service -Name $serviceName -ErrorAction Stop
            
            $startTime = Get-Date
            while ((Get-Service -Name $serviceName).Status -ne 'Running') {
                if (((Get-Date) - $startTime).TotalSeconds -gt $Timeout) {
                    throw "Timeout waiting for service to start"
                }
                Start-Sleep -Seconds 1
            }
            
            Write-Host "Service $serviceName restarted successfully" -ForegroundColor Green
            return $true
        }
        catch {
            Write-Error "Failed to restart service: $_"
            return $false
        }
    }
    
    return $false
}

# Export module functions
Export-ModuleMember -Function @(
    'Get-WUOrchStatus',
    'Set-WUOrchRing',
    'Invoke-WUOrchFailureSimulation',
    'Test-WUOrchRollback',
    'Get-WUOrchLogs',
    'Restart-WUOrchService',
    'Invoke-WUOrchCommand'
)