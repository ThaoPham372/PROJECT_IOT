@echo off
REM Script để xóa deployment cũ của aqi-dashboard-1.0.0
REM Chạy script này KHI TOMCAT ĐÃ DỪNG

echo ========================================
echo Xóa deployment cũ aqi-dashboard-1.0.0
echo ========================================
echo.
echo QUAN TRỌNG: Đảm bảo Tomcat đã DỪNG trước khi chạy!
echo.
pause

REM Tìm thư mục Tomcat (thay đổi nếu cần)
set TOMCAT_HOME=C:\apache-tomcat-10.1.28
REM Hoặc nếu dùng NetBeans bundled Tomcat:
REM set TOMCAT_HOME=%APPDATA%\NetBeans\<version>\apache-tomcat-<version>

echo.
echo Đang xóa các file trong %TOMCAT_HOME%...
echo.

REM Xóa thư mục webapps
if exist "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0" (
    echo Xóa webapps\aqi-dashboard-1.0.0\
    rmdir /S /Q "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0"
)

REM Xóa WAR file
if exist "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0.war" (
    echo Xóa webapps\aqi-dashboard-1.0.0.war
    del /F /Q "%TOMCAT_HOME%\webapps\aqi-dashboard-1.0.0.war"
)

REM Xóa cache JSP/servlet
if exist "%TOMCAT_HOME%\work\Catalina\localhost\aqi-dashboard-1.0.0" (
    echo Xóa work\Catalina\localhost\aqi-dashboard-1.0.0\
    rmdir /S /Q "%TOMCAT_HOME%\work\Catalina\localhost\aqi-dashboard-1.0.0"
)

REM Xóa context config
if exist "%TOMCAT_HOME%\conf\Catalina\localhost\aqi-dashboard-1.0.0.xml" (
    echo Xóa conf\Catalina\localhost\aqi-dashboard-1.0.0.xml
    del /F /Q "%TOMCAT_HOME%\conf\Catalina\localhost\aqi-dashboard-1.0.0.xml"
)

REM Xóa ROOT nếu có (deployment hiện tại đang ở /)
if exist "%TOMCAT_HOME%\webapps\ROOT" (
    echo.
    echo Phát hiện webapps\ROOT (deployment hiện tại ở /)
    set /p DELETE_ROOT="Xóa ROOT để thay bằng aqi-dashboard-1.0.0? (Y/N): "
    if /i "%DELETE_ROOT%"=="Y" (
        echo Xóa webapps\ROOT\
        rmdir /S /Q "%TOMCAT_HOME%\webapps\ROOT"
        if exist "%TOMCAT_HOME%\webapps\ROOT.war" (
            del /F /Q "%TOMCAT_HOME%\webapps\ROOT.war"
        )
        if exist "%TOMCAT_HOME%\work\Catalina\localhost\ROOT" (
            rmdir /S /Q "%TOMCAT_HOME%\work\Catalina\localhost\ROOT"
        )
    )
)

echo.
echo ========================================
echo Hoàn tất! Các bước tiếp theo:
echo ========================================
echo 1. Chạy: mvn clean package
echo 2. Copy target\aqi-dashboard-1.0.0.war vào %TOMCAT_HOME%\webapps\
echo 3. Khởi động Tomcat
echo 4. Truy cập: http://localhost:8080/aqi-dashboard-1.0.0
echo.
pause

