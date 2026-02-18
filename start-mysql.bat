@echo off
echo ========================================
echo MySQL Service Manager - Admin Required
echo ========================================
echo.

:: Check for admin privileges
net session >nul 2>&1
if %errorLevel% neq 0 (
    echo ERROR: This script requires Administrator privileges!
    echo.
    echo Right-click this file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

echo [1/3] Checking MySQL service status...
sc query MySQL80 | find "RUNNING" >nul
if %errorLevel% equ 0 (
    echo MySQL80 service is already running!
) else (
    echo MySQL80 service is stopped. Starting...
    net start MySQL80
    if %errorLevel% equ 0 (
        echo SUCCESS: MySQL80 service started!
    ) else (
        echo ERROR: Failed to start MySQL80 service
        pause
        exit /b 1
    )
)

echo.
echo [2/3] Testing database connection...
cd /d "%~dp0"
node test-mysql.js
if %errorLevel% equ 0 (
    echo.
    echo ========================================
    echo SUCCESS! MySQL is running and connected!
    echo ========================================
    echo.
    echo You can now run: npm start
    echo.
) else (
    echo.
    echo ========================================
    echo Connection test failed!
    echo ========================================
    echo.
    echo Common issues:
    echo 1. Wrong password in .env file
    echo 2. Database not created yet
    echo.
    echo To reset MySQL password:
    echo 1. Stop MySQL: net stop MySQL80
    echo 2. Follow instructions in MYSQL_SETUP.md
    echo.
)

echo [3/3] Setting MySQL80 to start automatically...
sc config MySQL80 start=auto >nul
echo MySQL80 will now start automatically with Windows

echo.
pause
