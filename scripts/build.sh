#!/bin/bash
# Windows Update Orchestrator Build Script for Unix-like systems
# Cross-compilation setup for Windows targets

echo "Windows Update Orchestrator Build Script"
echo "========================================"

# Check for required tools
check_tool() {
    if ! command -v $1 &> /dev/null; then
        echo "ERROR: $1 is not installed or not in PATH"
        return 1
    fi
    return 0
}

echo "Checking for required tools..."
check_tool dotnet || exit 1

# Create build directories
mkdir -p build/x64
mkdir -p build/x86

# Set build configuration
BUILD_CONFIG="Release"
PLATFORM="x64"

echo ""
echo "Building C# Update Agent..."
echo "---------------------------"

# Build C# agent
dotnet build src/agent/Agent.csproj -c $BUILD_CONFIG -r win-$PLATFORM

if [ $? -ne 0 ]; then
    echo "ERROR: C# agent build failed"
    exit 1
fi

# Copy agent to build directory
cp -r src/agent/bin/$BUILD_CONFIG/net6.0/win-$PLATFORM/* build/$PLATFORM/

echo "C# agent build completed successfully"

echo ""
echo "Note: C++ service requires Visual Studio on Windows for compilation"
echo "C# agent cross-compilation completed successfully!"
echo "Output directory: build/$PLATFORM"

# Display build artifacts
echo ""
echo "Build artifacts:"
ls -la build/$PLATFORM/*.exe build/$PLATFORM/*.dll 2>/dev/null || echo "No executable files found"

exit 0