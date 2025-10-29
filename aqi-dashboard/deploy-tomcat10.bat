@echo off
echo =============================================
echo IoT Telemetry Dashboard - Tomcat 10 Deployment
echo =============================================
echo.

cd /d "%~dp0"

echo Looking for Tomcat 10 installation...

REM Try common Tomcat 10 installation paths
set TOMCAT_PATH=""
if exist "C:\Program Files\Apache Software Foundation\Tomcat 10.0\webapps\" (
    set TOMCAT_PATH="C:\Program Files\Apache Software Foundation\Tomcat 10.0\webapps\"
    echo Found Tomcat 10.0 at: C:\Program Files\Apache Software Foundation\Tomcat 10.0\
) else if exist "C:\apache-tomcat-10.0\webapps\" (
    set TOMCAT_PATH="C:\apache-tomcat-10.0\webapps\"
    echo Found Tomcat 10 at: C:\apache-tomcat-10.0\
) else if exist "C:\tomcat\webapps\" (
    set TOMCAT_PATH="C:\tomcat\webapps\"
    echo Found Tomcat at: C:\tomcat\
) else (
    echo ❌ Tomcat 10 not found in common locations!
    echo Please specify Tomcat path manually or install Tomcat 10.
    echo.
    echo Common installation paths:
    echo   - C:\Program Files\Apache Software Foundation\Tomcat 10.0\
    echo   - C:\apache-tomcat-10.0\
    echo   - C:\tomcat\
    pause
    exit /b 1
)

echo.
echo Deploying WAR file to Tomcat...
copy "target\aqi-dashboard-1.0.0.war" %TOMCAT_PATH%

if %errorlevel% neq 0 (
    echo ❌ Deployment failed!
    echo Please check Tomcat permissions and try again.
    pause
    exit /b 1
)

echo ✅ WAR file deployed successfully!
echo.

echo Checking if Tomcat is running...
netstat -an | findstr :8080 >nul
if %errorlevel% equ 0 (
    echo ✅ Tomcat is running on port 8080
    echo.
    echo 🌐 Application URLs:
    echo   Dashboard: http://localhost:8080/aqi-dashboard/
    echo   API:       http://localhost:8080/aqi-dashboard/api/series
    echo   SSE:       http://localhost:8080/aqi-dashboard/sse/stream
    echo.
    echo 📋 Next steps:
    echo   1. Open browser and go to: http://localhost:8080/aqi-dashboard/
    echo   2. Check Tomcat logs if there are any errors
    echo   3. Verify database connection is working
) else (
    echo ⚠️  Tomcat is not running on port 8080
    echo.
    echo To start Tomcat:
    echo   1. Go to Tomcat bin directory
    echo   2. Run startup.bat (Windows) or startup.sh (Linux/Mac)
    echo   3. Wait for startup to complete
    echo   4. Then access: http://localhost:8080/aqi-dashboard/
)

echo.
echo =============================================
echo Deployment completed!
echo =============================================
pause


