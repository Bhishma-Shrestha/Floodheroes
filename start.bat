@echo off
echo ========================================
echo   Flood Heroes - MS SQL Setup
echo ========================================
echo.

echo Step 1: Check if Node.js is installed...
node --version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Node.js is not installed!
    echo Please download and install Node.js from: https://nodejs.org/
    pause
    exit /b 1
)
echo [OK] Node.js is installed

echo.
echo Step 2: Check dependencies...
if not exist "node_modules\" (
    echo [INFO] Installing dependencies...
    call npm install
) else (
    echo [OK] Dependencies already installed
)

echo.
echo Step 3: Check configuration...
if not exist ".env" (
    echo [INFO] Creating .env file...
    copy .env.example .env
    echo.
    echo [IMPORTANT] Please edit .env file with your database credentials!
    echo Open .env file and update:
    echo   - DB_SERVER (your SQL Server address)
    echo   - DB_PASSWORD (your SA password)
    echo.
    pause
)

echo.
echo Step 4: Database setup instructions...
echo.
echo Before starting the server, you need to:
echo 1. Install MS SQL Server if not already installed
echo 2. Open SQL Server Management Studio (SSMS)
echo 3. Run the script: database\schema.sql
echo 4. This will create the FloodHeroesDB database and tables
echo.
echo OR run this command:
echo sqlcmd -S localhost -U sa -P YourPassword -i database\schema.sql
echo.
set /p dbready="Have you created the database? (y/n): "
if /i not "%dbready%"=="y" (
    echo.
    echo Please create the database first, then run this script again.
    pause
    exit /b 0
)

echo.
echo Step 5: Starting the server...
echo.
echo Server will start on http://localhost:3000
echo Press Ctrl+C to stop the server
echo.
pause

npm start
