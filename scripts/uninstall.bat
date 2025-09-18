@echo off
REM Windows Update Orchestrator Uninstallation Script
REM Removes the service and cleans up the installation

echo Windows Update Orchestrator Uninstallation
echo ==========================================

REM Check for administrator privileges
net session >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: This script must be run as Administrator
    echo Please right-click and select "Run as Administrator"
    pause
    exit /b 1
)

set SERVICE_NAME=WUOrchestrator
set INSTALL_DIR=%PROGRAMFILES%\WindowsUpdateOrchestrator

echo.
echo Stopping and removing Windows service...

REM Stop the service
net stop %SERVICE_NAME% >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo Service stopped successfully
) else (
    echo Service was not running or could not be stopped
)

timeout /t 3 >nul

REM Delete the service
sc delete %SERVICE_NAME% >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo Service deleted successfully
) else (
    echo Service was not found or could not be deleted
)

REM Remove installation directory
echo.
echo Removing installation files...
if exist "%INSTALL_DIR%" (
    rmdir /s /q "%INSTALL_DIR%"
    echo Installation directory removed
) else (
    echo Installation directory not found
)

REM Remove registry entries
echo.
echo Removing registry configuration...
reg delete "HKLM\SOFTWARE\WindowsUpdateOrchestrator" /f >nul 2>&1
reg delete "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\WUOrchestrator" /f >nul 2>&1

REM Remove PowerShell module
echo.
echo Removing PowerShell module...
set PS_MODULE_PATH=%PROGRAMFILES%\WindowsPowerShell\Modules\WUOrchestrator
if exist "%PS_MODULE_PATH%" (
    rmdir /s /q "%PS_MODULE_PATH%"
    echo PowerShell module removed
) else (
    echo PowerShell module not found
)

REM Remove event log entries (optional - requires additional tools)
echo.
echo Note: Event log entries will remain in Event Viewer
echo To clear them, use Event Viewer or wevtutil commands

echo.
echo Uninstallation completed!
echo.
echo Summary:
echo - Service: %SERVICE_NAME% (removed)
echo - Installation directory: %INSTALL_DIR% (removed)
echo - Registry entries: removed
echo - PowerShell module: removed
echo.
echo The system has been cleaned up successfully.

pause