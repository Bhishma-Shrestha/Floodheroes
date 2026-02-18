@echo off
echo ========================================
echo   Fixing SQL Server Connection
echo ========================================
echo.

:: Check for admin privileges
net session >nul 2>&1
if %errorlevel% neq 0 (
    echo [ERROR] This script needs Administrator privileges!
    echo.
    echo Please right-click this file and select "Run as administrator"
    echo.
    pause
    exit /b 1
)

echo [OK] Running with Administrator privileges
echo.

echo Step 1: Enabling SQL Server Browser...
sc config SQLBrowser start= auto
if %errorlevel% equ 0 (
    echo [OK] SQL Browser set to automatic startup
) else (
    echo [WARNING] Could not configure SQL Browser
)

echo.
echo Step 2: Starting SQL Server Browser...
net start SQLBrowser
if %errorlevel% equ 0 (
    echo [OK] SQL Browser started successfully
) else (
    echo [INFO] SQL Browser may already be running
)

echo.
echo Step 3: Testing database connection...
cd /d "%~dp0"
node test-db.js

echo.
echo ========================================
echo   Done!
echo ========================================
echo.
echo If the test passed, you can now:
echo 1. Start your server: npm start
echo 2. Try the sign-up page again
echo.
pause
