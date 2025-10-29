@echo off
REM Script tự động build và redeploy aqi-dashboard-1.0.0
REM Chạy script này KHI TOMCAT ĐÃ DỪNG

echo ========================================
echo Build và Deploy aqi-dashboard-1.0.0
echo ========================================
echo.

REM Tìm thư mục Tomcat (THAY ĐỔI đường dẫn này!)
set TOMCAT_HOME=C:\apache-tomcat-10.1.28
REM Hoặc nếu dùng NetBeans bundled Tomcat, thay bằng đường dẫn thực tế:
REM set TOMCAT_HOME=%APPDATA%\NetBeans\17\apache-tomcat-10.1.28

echo Tomcat Home: %TOMCAT_HOME%
echo.
echo QUAN TRỌNG: Đảm bảo Tomcat đã DỪNG!
echo.
pause

REM Bước 1: Xóa deployment cũ
echo.
echo [1/4] Xóa deployment cũ...
if exist "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0" (
    rmdir /S /Q "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0"
)
if exist "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0.war" (
    del /F /Q "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0.war"
)
if exist "%TOMCAT_HOME%\work\Catalina\localhost\aqi-dashboard-1.0.0" (
    rmdir /S /Q "%TOMCAT_HOME%\work\Catalina\localhost\aqi-dashboard-1.0.0"
)
if exist "%TOMCAT_HOME%\webapps\ROOT" (
    echo Xóa ROOT cũ...
    rmdir /S /Q "%TOMCAT_HOME%\webapps\ROOT"
    if exist "%TOMCAT_HOME%\webapps\ROOT.war" (
        del /F /Q "%TOMCAT_HOME%\webapps\ROOT.war"
    )
)
echo Done.

REM Bước 2: Clean project
echo.
echo [2/4] Clean project...
call mvn clean
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Maven clean failed!
    pause
    exit /b 1
)
echo Done.

REM Bước 3: Build WAR
echo.
echo [3/4] Build WAR file...
call mvn package -DskipTests
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Maven build failed!
    pause
    exit /b 1
)
echo Done.

REM Bước 4: Copy WAR
echo.
echo [4/4] Deploy WAR to Tomcat...
if not exist "target\aqi-dashboard-1.0.0.war" (
    echo ERROR: WAR file not found at target\aqi-dashboard-1.0.0.war
    pause
    exit /b 1
)

copy /Y "target\aqi-dashboard-1.0.0.war" "%TOMCAT_HOME%\webapps\"
if %ERRORLEVEL% NEQ 0 (
    echo ERROR: Failed to copy WAR to Tomcat!
    pause
    exit /b 1
)
echo Done.

echo.
echo ========================================
echo Thành công!
echo ========================================
echo WAR đã được copy vào: %TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0.war
echo.
echo Bước tiếp theo:
echo 1. Khởi động Tomcat
echo 2. Đợi Tomcat deploy (khoảng 10-20 giây)
echo 3. Truy cập: http://localhost:8080/aqi-dashboard-1.0.0
echo 4. Nhấn Ctrl+F5 để refresh cứng trình duyệt
echo.
pause

