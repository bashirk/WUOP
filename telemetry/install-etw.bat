@echo off
setlocal enabledelayedexpansion

echo Installing ETW manifest for Windows Update Orchestrator...

set "MANIFEST_FILE=%~dp0WUOrchestrator.man"
set "RESOURCE_FILE=%ProgramFiles%\WUOrchestrator\WUOrchestratorService.exe"

if not exist "%MANIFEST_FILE%" (
    echo ERROR: ETW manifest file not found: %MANIFEST_FILE%
    exit /b 1
)

if not exist "%RESOURCE_FILE%" (
    echo ERROR: Resource file not found: %RESOURCE_FILE%
    echo Please install the Windows Update Orchestrator service first.
    exit /b 1
)

echo Stopping Windows Update Orchestrator service...
net stop "Windows Update Orchestrator" 2>nul

echo Installing ETW manifest...
wevtutil im "%MANIFEST_FILE%" /rf:"%RESOURCE_FILE%" /mf:"%RESOURCE_FILE%"

if %ERRORLEVEL% neq 0 (
    echo ERROR: Failed to install ETW manifest
    exit /b 1
)

echo Creating custom event log...
eventcreate /T INFORMATION /ID 1001 /L APPLICATION /SO "WUOrchestrator" /D "ETW manifest installed successfully"

echo ETW manifest installation completed successfully.
echo.
echo Available event channels:
echo - WUOrchestrator/Operational
echo - WUOrchestrator/Admin
echo - WUOrchestrator/Debug
echo - WUOrchestrator/Analytic
echo.
echo Starting Windows Update Orchestrator service...
net start "Windows Update Orchestrator" 2>nul

echo.
echo Installation complete. You can now use Event Viewer to monitor WUOrchestrator events.
echo Run 'eventvwr.msc' and navigate to: Applications and Services Logs\WUOrchestrator

endlocal
exit /b 0