@echo off
REM Windows Update Orchestrator Installation Script
REM Installs the service and configures the environment

echo Windows Update Orchestrator Installation
echo =======================================

REM Check for administrator privileges
net session >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: This script must be run as Administrator
    echo Please right-click and select "Run as Administrator"
    pause
    exit /b 1
)

REM Set installation paths
set INSTALL_DIR=%PROGRAMFILES%\WindowsUpdateOrchestrator
set SERVICE_NAME=WUOrchestrator
set SERVICE_DISPLAY_NAME="Windows Update Orchestrator"
set SERVICE_DESCRIPTION="Manages Windows Update orchestration, downloads, and installations"

echo.
echo Installation Directory: %INSTALL_DIR%
echo Service Name: %SERVICE_NAME%

REM Create installation directory
echo.
echo Creating installation directory...
if exist "%INSTALL_DIR%" (
    echo Directory already exists, removing old files...
    rmdir /s /q "%INSTALL_DIR%"
)
mkdir "%INSTALL_DIR%"

REM Copy files
echo.
echo Copying files...
copy build\x64\WUOrchestrator.exe "%INSTALL_DIR%\" >nul
copy build\x64\UpdateAgent.exe "%INSTALL_DIR%\" >nul
copy build\x64\*.dll "%INSTALL_DIR%\" >nul 2>&1
copy config\*.json "%INSTALL_DIR%\" >nul 2>&1

REM Install the service
echo.
echo Installing Windows service...
sc query %SERVICE_NAME% >nul 2>&1
if %ERRORLEVEL% EQU 0 (
    echo Service already exists, stopping and removing...
    net stop %SERVICE_NAME% >nul 2>&1
    sc delete %SERVICE_NAME% >nul
    timeout /t 2 >nul
)

sc create %SERVICE_NAME% binPath= "%INSTALL_DIR%\WUOrchestrator.exe" start= auto DisplayName= %SERVICE_DISPLAY_NAME%
sc description %SERVICE_NAME% %SERVICE_DESCRIPTION%

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to create service
    pause
    exit /b 1
)

REM Set service recovery options
echo.
echo Configuring service recovery...
sc failure %SERVICE_NAME% reset= 86400 actions= restart/60000/restart/60000/restart/60000

REM Grant necessary permissions
echo.
echo Setting permissions...
icacls "%INSTALL_DIR%" /grant "NT SERVICE\%SERVICE_NAME%":(OI)(CI)F >nul
icacls "%INSTALL_DIR%" /grant "SYSTEM":(OI)(CI)F >nul
icacls "%INSTALL_DIR%" /grant "Administrators":(OI)(CI)F >nul

REM Create event log source
echo.
echo Creating event log source...
reg query "HKLM\SYSTEM\CurrentControlSet\Services\EventLog\Application\WUOrchestrator" >nul 2>&1
if %ERRORLEVEL% NEQ 0 (
    eventcreate /ID 1 /L APPLICATION /T INFORMATION /SO WUOrchestrator /D "Windows Update Orchestrator Event Source" >nul 2>&1
)

REM Create registry entries
echo.
echo Creating registry configuration...
reg add "HKLM\SOFTWARE\WindowsUpdateOrchestrator" /v InstallPath /t REG_SZ /d "%INSTALL_DIR%" /f >nul
reg add "HKLM\SOFTWARE\WindowsUpdateOrchestrator" /v ServiceName /t REG_SZ /d "%SERVICE_NAME%" /f >nul
reg add "HKLM\SOFTWARE\WindowsUpdateOrchestrator" /v Version /t REG_SZ /d "1.0.0" /f >nul

REM Start the service
echo.
echo Starting Windows service...
net start %SERVICE_NAME%

if %ERRORLEVEL% NEQ 0 (
    echo WARNING: Service failed to start
    echo Please check Event Viewer for details
) else (
    echo Service started successfully
)

REM Install PowerShell module
echo.
echo Installing PowerShell module...
set PS_MODULE_PATH=%PROGRAMFILES%\WindowsPowerShell\Modules\WUOrchestrator
if not exist "%PS_MODULE_PATH%" mkdir "%PS_MODULE_PATH%"
copy scripts\WUOrchestrator.psm1 "%PS_MODULE_PATH%\" >nul
copy scripts\WUOrchestrator.psd1 "%PS_MODULE_PATH%\" >nul

echo.
echo Installation completed successfully!
echo.
echo Next steps:
echo 1. Verify service status: Get-Service %SERVICE_NAME%
echo 2. Check orchestrator status: Get-WUOrchStatus
echo 3. Test ring switching: Set-WUOrchRing -Ring Beta
echo.
echo Logs are available in Event Viewer under Application -> WUOrchestrator

pause