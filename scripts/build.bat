@echo off
REM Windows Update Orchestrator Build Script
REM Builds both C++ service and C# agent

echo Windows Update Orchestrator Build Script
echo ========================================

REM Check for Visual Studio environment
if not defined VCINSTALLDIR (
    echo ERROR: Visual Studio environment not detected.
    echo Please run this script from a Visual Studio Developer Command Prompt.
    exit /b 1
)

REM Create build directories
if not exist "build" mkdir build
if not exist "build\x64" mkdir build\x64
if not exist "build\x86" mkdir build\x86

REM Set build configuration
set BUILD_CONFIG=Release
set PLATFORM=x64

echo.
echo Building C++ Orchestrator Service...
echo -----------------------------------

REM Build C++ service
pushd src\orchestrator
cl /EHsc /std:c++17 /O2 /MD /DNDEBUG /DWIN32 /D_WINDOWS ^
   WUOrchestratorService.cpp ^
   /link /SUBSYSTEM:WINDOWS /OUT:..\..\build\%PLATFORM%\WUOrchestrator.exe ^
   advapi32.lib winhttp.lib crypt32.lib ole32.lib oleaut32.lib

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: C++ service build failed
    popd
    exit /b 1
)

popd
echo C++ service build completed successfully

echo.
echo Building C# Update Agent...
echo ---------------------------

REM Build C# agent
dotnet build src\agent\Agent.csproj -c %BUILD_CONFIG% -r win-%PLATFORM%

if %ERRORLEVEL% NEQ 0 (
    echo ERROR: C# agent build failed
    exit /b 1
)

REM Copy agent to build directory
copy src\agent\bin\%BUILD_CONFIG%\net6.0\win-%PLATFORM%\*.* build\%PLATFORM%\

echo C# agent build completed successfully

echo.
echo Build completed successfully!
echo Output directory: build\%PLATFORM%

REM Display build artifacts
echo.
echo Build artifacts:
dir build\%PLATFORM%\*.exe
dir build\%PLATFORM%\*.dll

exit /b 0