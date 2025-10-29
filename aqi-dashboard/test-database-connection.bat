@echo off
echo =============================================
echo IoT Telemetry Dashboard - Database Test
echo =============================================
echo.

echo Testing database connection...
echo.

cd /d "%~dp0"

echo Compiling DBConnection test...
javac -cp "target/classes;target/WEB-INF/lib/*" src/main/java/com/iotweb/dao/DBConnection.java

if %errorlevel% neq 0 (
    echo ❌ Compilation failed!
    echo Please run 'mvn compile' first to build the project.
    pause
    exit /b 1
)

echo Running connection test...
java -cp "src/main/java;target/classes;target/WEB-INF/lib/*" com.iotweb.dao.DBConnection

echo.
echo =============================================
echo Test completed!
echo =============================================
pause


