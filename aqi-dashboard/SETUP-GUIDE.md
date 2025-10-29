# 🚀 IoT Telemetry Dashboard - Setup Guide cho Tomcat 10

## ✅ Đã hoàn thành

### 1. **Database Connection** 
- ✅ Cập nhật `DBConnection.java` cho localhost SQL Server
- ✅ Cấu hình mặc định: `localhost:1433`, database: `IoTTelemetryDB`, user: `sa`, pass: `123456`
- ✅ Test kết nối thành công với 45 records

### 2. **Jakarta EE Migration**
- ✅ Cập nhật `pom.xml` từ `javax.servlet` sang `jakarta.servlet` 
- ✅ Cập nhật tất cả servlet classes
- ✅ Cập nhật `web.xml` cho Jakarta EE 6.0
- ✅ Build thành công WAR file

### 3. **Files đã tạo**
- ✅ `setup-local-database.sql` - Script tạo database và sample data
- ✅ `deploy-tomcat10.bat` - Script deploy tự động
- ✅ `env.example` - Cấu hình môi trường
- ✅ `test-database-connection.bat` - Test kết nối database

## 🎯 Các bước tiếp theo

### **Bước 1: Setup Database (Nếu chưa làm)**
```sql
-- Chạy file setup-local-database.sql trong SQL Server Management Studio
-- Hoặc sử dụng sqlcmd:
sqlcmd -S localhost -U sa -P 123456 -i setup-local-database.sql
```

### **Bước 2: Deploy ứng dụng**
```bash
# Chạy script deploy tự động
deploy-tomcat10.bat

# Hoặc copy thủ công:
copy target\aqi-dashboard-1.0.0.war "C:\Program Files\Apache Software Foundation\Tomcat 10.0\webapps\"
```

### **Bước 3: Start Tomcat 10**
```bash
# Vào thư mục Tomcat bin
cd "C:\Program Files\Apache Software Foundation\Tomcat 10.0\bin"

# Start Tomcat
startup.bat
```

### **Bước 4: Test ứng dụng**
- **Dashboard**: http://localhost:8080/aqi-dashboard/
- **API Test**: http://localhost:8080/aqi-dashboard/api/series?deviceId=esp32-01
- **SSE Stream**: http://localhost:8080/aqi-dashboard/sse/stream?deviceId=esp32-01

## 🔧 Troubleshooting

### **Lỗi Database Connection**
```bash
# Test kết nối database
java -cp "target/classes;target/aqi-dashboard-1.0.0/WEB-INF/lib/*" com.iotweb.dao.DBConnection
```

### **Lỗi Tomcat Deployment**
1. Kiểm tra Tomcat có đang chạy: `netstat -an | findstr :8080`
2. Kiểm tra logs: `C:\Program Files\Apache Software Foundation\Tomcat 10.0\logs\catalina.out`
3. Kiểm tra permissions trên thư mục webapps

### **Lỗi Jakarta EE**
- Đảm bảo sử dụng Tomcat 10 (không phải Tomcat 9)
- Kiểm tra `web.xml` có namespace Jakarta EE đúng
- Kiểm tra servlet imports sử dụng `jakarta.servlet.*`

## 📊 Sample Data

Database đã có sẵn 45 records với 3 devices:
- **esp32-01**: 25 records (last 2 hours) - Urban area
- **esp32-02**: 13 records (last 1 hour) - Suburban area  
- **esp32-03**: 7 records (last 30 minutes) - Industrial area

## 🌐 API Endpoints

### **Time Series API**
```bash
GET /api/series?deviceId=esp32-01&from=2025-10-29T00:00:00Z&to=2025-10-29T06:00:00Z&bucket=5m
```

### **Real-time SSE Stream**
```bash
GET /sse/stream?deviceId=esp32-01
```

## 🎉 Kết quả mong đợi

Sau khi deploy thành công, bạn sẽ thấy:
- **Dashboard** với 4 KPI cards hiển thị AQI, PM2.5, Temperature, Humidity
- **2 Charts** real-time với Chart.js
- **Time filters** (1h, 6h, 24h, 7d)
- **Live updates** qua Server-Sent Events
- **Responsive design** hoạt động trên mobile

## 📞 Hỗ trợ

Nếu gặp lỗi, hãy:
1. Kiểm tra Tomcat logs
2. Test database connection
3. Kiểm tra browser console (F12)
4. Verify WAR file được deploy đúng

**Chúc bạn thành công! 🚀**


