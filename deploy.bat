@echo off
REM ############################################################################
REM Flood Heroes - Windows Deployment Script
REM Run this from your LOCAL Windows machine to deploy to EC2
REM ############################################################################

setlocal enabledelayedexpansion

echo.
echo ================================================================
echo        Flood Heroes AWS Deployment Script (Windows)
echo ================================================================
echo.

REM ############################################################################
REM CONFIGURATION
REM ############################################################################

REM Check if configuration exists
if not exist "deploy-config.bat" (
    echo [WARNING] Configuration file not found. Creating template...
    (
        echo @echo off
        echo REM Deployment Configuration
        echo REM Fill in your values and save this file
        echo.
        echo REM EC2 Instance Details
        echo set EC2_USER=ec2-user
        echo set EC2_HOST=YOUR_EC2_PUBLIC_IP_OR_DNS
        echo set KEY_FILE=path\to\your-key.pem
        echo.
        echo REM Application Directory on EC2
        echo set REMOTE_APP_DIR=/var/www/flood-heroes
        echo.
        echo REM Local Project Directory ^(use . for current directory^)
        echo set LOCAL_PROJECT_DIR=.
    ) > deploy-config.bat
    
    echo [SUCCESS] Created deploy-config.bat
    echo [INFO] Please edit deploy-config.bat with your EC2 details and re-run this script
    pause
    exit /b 1
)

REM Load configuration
call deploy-config.bat

REM Validate configuration
if "%EC2_HOST%"=="YOUR_EC2_PUBLIC_IP_OR_DNS" (
    echo [ERROR] Please configure deploy-config.bat with your EC2 details
    pause
    exit /b 1
)

REM ############################################################################
REM PRE-FLIGHT CHECKS
REM ############################################################################

echo [INFO] Running pre-flight checks...
echo.

REM Check if key file exists
if not exist "%KEY_FILE%" (
    echo [ERROR] SSH key file not found: %KEY_FILE%
    pause
    exit /b 1
)
echo [OK] SSH key file found

REM Check if ssh command is available
where ssh >nul 2>nul
if errorlevel 1 (
    echo [ERROR] SSH command not found. Please install OpenSSH or use WSL.
    echo        Windows 10/11: Settings ^> Apps ^> Optional Features ^> OpenSSH Client
    pause
    exit /b 1
)
echo [OK] SSH command available

REM Check if scp command is available
where scp >nul 2>nul
if errorlevel 1 (
    echo [ERROR] SCP command not found. Please install OpenSSH.
    pause
    exit /b 1
)
echo [OK] SCP command available

REM Test SSH connection
echo [INFO] Testing SSH connection...
ssh -i "%KEY_FILE%" -o ConnectTimeout=5 -o StrictHostKeyChecking=no %EC2_USER%@%EC2_HOST% "echo Connection successful" >nul 2>nul
if errorlevel 1 (
    echo [ERROR] Cannot connect to EC2 instance
    echo        Check: 1^) EC2 is running
    echo               2^) Security group allows SSH from your IP
    echo               3^) Correct hostname/IP
    pause
    exit /b 1
)
echo [OK] SSH connection successful

REM Check required files
echo [INFO] Checking required files...
if not exist "%LOCAL_PROJECT_DIR%\server.js" (
    echo [ERROR] Required file not found: server.js
    pause
    exit /b 1
)
echo [OK] Found server.js

if not exist "%LOCAL_PROJECT_DIR%\package.json" (
    echo [ERROR] Required file not found: package.json
    pause
    exit /b 1
)
echo [OK] Found package.json

REM ############################################################################
REM BACKUP CURRENT DEPLOYMENT
REM ############################################################################

echo.
echo [INFO] Creating backup of current deployment...

ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "BACKUP_DIR='/home/ec2-user/backups' && TIMESTAMP=$(date +%%Y%%m%%d_%%H%%M%%S) && mkdir -p $BACKUP_DIR && if [ -d '/var/www/flood-heroes' ]; then tar -czf $BACKUP_DIR/flood-heroes-backup-$TIMESTAMP.tar.gz -C /var/www flood-heroes --exclude='node_modules' --exclude='*.log' 2>/dev/null || true && cd $BACKUP_DIR && ls -t flood-heroes-backup-*.tar.gz 2>/dev/null | tail -n +6 | xargs rm -f 2>/dev/null || true && echo '[OK] Backup created'; else echo '[INFO] No existing deployment to backup'; fi"

REM ############################################################################
REM STOP APPLICATION
REM ############################################################################

echo.
echo [INFO] Stopping application...

ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "if systemctl is-active --quiet flood-heroes; then sudo systemctl stop flood-heroes && echo '[OK] Application stopped'; else echo '[INFO] Application was not running'; fi"

REM ############################################################################
REM UPLOAD FILES
REM ############################################################################

echo.
echo [INFO] Uploading application files...
echo [INFO] This may take a few minutes depending on file size and connection speed...
echo.

REM Create temporary directory for files to upload
set TEMP_DIR=%TEMP%\flood-heroes-deploy-%RANDOM%
mkdir "%TEMP_DIR%"

REM Copy files excluding node_modules, .git, etc.
echo [INFO] Preparing files...
xcopy "%LOCAL_PROJECT_DIR%\*" "%TEMP_DIR%\" /E /I /Y /EXCLUDE:deploy-exclude.txt >nul 2>nul
if errorlevel 1 (
    REM If exclude file doesn't exist, copy manually
    for /d %%D in ("%LOCAL_PROJECT_DIR%\*") do (
        set dirname=%%~nxD
        if not "!dirname!"=="node_modules" (
            if not "!dirname!"==".git" (
                if not "!dirname!"==".vscode" (
                    xcopy "%%D" "%TEMP_DIR%\%%~nxD\" /E /I /Y >nul
                )
            )
        )
    )
    for %%F in ("%LOCAL_PROJECT_DIR%\*") do (
        if not "%%~nxF"==".env" (
            copy "%%F" "%TEMP_DIR%\" >nul
        )
    )
)

REM Upload using SCP
echo [INFO] Uploading to EC2...
scp -i "%KEY_FILE%" -o StrictHostKeyChecking=no -r "%TEMP_DIR%\*" %EC2_USER%@%EC2_HOST%:%REMOTE_APP_DIR%/

if errorlevel 1 (
    echo [ERROR] File upload failed
    rmdir /s /q "%TEMP_DIR%"
    pause
    exit /b 1
)

REM Cleanup temp directory
rmdir /s /q "%TEMP_DIR%"

echo [OK] Files uploaded successfully

REM ############################################################################
REM INSTALL DEPENDENCIES
REM ############################################################################

echo.
echo [INFO] Installing npm dependencies...

ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "cd /var/www/flood-heroes && if [ -f 'package.json' ]; then echo '[INFO] Installing dependencies...' && npm install --production && if [ $? -eq 0 ]; then echo '[OK] Dependencies installed'; else echo '[ERROR] npm install failed' && exit 1; fi; else echo '[WARNING] package.json not found'; fi"

REM ############################################################################
REM VERIFY ENVIRONMENT FILE
REM ############################################################################

echo.
echo [INFO] Checking environment configuration...

ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "if [ ! -f '/var/www/flood-heroes/.env' ]; then echo '[WARNING] .env file not found!' && echo '    Creating from template...' && if [ -f '/var/www/flood-heroes/.env.template' ]; then cp /var/www/flood-heroes/.env.template /var/www/flood-heroes/.env && chmod 600 /var/www/flood-heroes/.env && echo '[WARNING] Created .env from template - YOU MUST EDIT IT WITH CORRECT VALUES!' && echo '    Edit: nano /var/www/flood-heroes/.env'; else echo '[ERROR] .env.template not found either!'; fi; else echo '[OK] Environment file exists' && chmod 600 /var/www/flood-heroes/.env; fi"

REM ############################################################################
REM START APPLICATION
REM ############################################################################

echo.
echo [INFO] Starting application...

ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "sudo systemctl enable flood-heroes 2>/dev/null || true && sudo systemctl start flood-heroes && sleep 3 && if systemctl is-active --quiet flood-heroes; then echo '[OK] Application started successfully'; else echo '[ERROR] Application failed to start' && echo '' && echo 'Last 20 lines of logs:' && sudo journalctl -u flood-heroes -n 20 --no-pager && exit 1; fi"

if errorlevel 1 (
    echo [ERROR] Application startup failed
    pause
    exit /b 1
)

REM ############################################################################
REM HEALTH CHECK
REM ############################################################################

echo.
echo [INFO] Running health check...
timeout /t 5 /nobreak >nul

ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "MAX_ATTEMPTS=10 && ATTEMPT=1 && while [ $ATTEMPT -le $MAX_ATTEMPTS ]; do echo 'Attempt '$ATTEMPT'/'$MAX_ATTEMPTS'...' && RESPONSE=$(curl -s -o /dev/null -w '%%{http_code}' http://localhost:3000/api/health 2>/dev/null) && if [ \"$RESPONSE\" = \"200\" ]; then echo '[OK] Health check passed!' && curl -s http://localhost:3000/api/health && exit 0; fi && ATTEMPT=$((ATTEMPT + 1)) && sleep 2; done && echo '[ERROR] Health check failed after '$MAX_ATTEMPTS' attempts' && echo '' && echo 'Checking application logs:' && sudo journalctl -u flood-heroes -n 30 --no-pager && exit 1"

if errorlevel 1 (
    echo.
    echo [ERROR] Deployment failed - application is not healthy
    echo [INFO] Check logs on EC2: sudo journalctl -u flood-heroes -f
    pause
    exit /b 1
)

REM ############################################################################
REM DEPLOYMENT INFO
REM ############################################################################

echo.
echo ================================================================
echo          DEPLOYMENT COMPLETED SUCCESSFULLY!
echo ================================================================
echo.
echo Deployment Summary:
echo   - EC2 Host: %EC2_HOST%
echo   - Application Directory: %REMOTE_APP_DIR%
echo   - Deployment Time: %date% %time%
echo.
echo Access URLs:
echo   - Direct EC2: http://%EC2_HOST%:3000
echo   - Health Check: http://%EC2_HOST%:3000/api/health
echo   - ALB: (Check AWS Console for ALB DNS name)
echo.
echo Useful Commands:
echo   - View logs:
echo     ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "sudo journalctl -u flood-heroes -f"
echo.
echo   - Restart app:
echo     ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "sudo systemctl restart flood-heroes"
echo.
echo   - Check status:
echo     ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST% "sudo systemctl status flood-heroes"
echo.
echo   - SSH to EC2:
echo     ssh -i "%KEY_FILE%" %EC2_USER%@%EC2_HOST%
echo.
echo ================================================================
echo.

pause
