# Hướng Dẫn Debug - Vấn Đề Không Ghi Dữ Liệu Vào DB

## Vấn Đề
Dashboard nhận JSON và hiển thị trên web, nhưng dữ liệu không được ghi vào database.

## Các Bước Debug

### 1. Deploy phiên bản mới (đã thêm logging)
```powershell
# Stop Tomcat
cd C:\apache-tomcat-10.1.37\bin
.\shutdown.bat

# Copy WAR file mới
Copy-Item "F:\CODE\aqi-dashboard\target\aqi-dashboard-1.0.0.war" "C:\apache-tomcat-10.1.37\webapps\" -Force

# Start Tomcat
.\startup.bat
```

### 2. Mở Tomcat Console để xem logs real-time
Khi start Tomcat, một cửa sổ console sẽ xuất hiện. Giữ cửa sổ này mở để xem logs.

Hoặc mở file log:
```
C:\apache-tomcat-10.1.37\logs\catalina.2025-10-29.log
```

### 3. Gửi dữ liệu test
1. Mở `test-telemetry-data.html` trong browser
2. Click **"Tự Động Điền Dữ Liệu Mẫu"**
3. Click **"Gửi Dữ Liệu"**
4. Quan sát response và console logs

### 4. Kiểm tra Logs trong Tomcat Console
Tìm các dòng log như sau:

**Thành công:**
```
INFO  - Attempting to insert telemetry for device: ESP32_01 with timestamp: ...
INFO  - Device resolved: ESP32_01 -> deviceId: 1
INFO  - Temperature sensor type ID: 1
INFO  - Inserted temperature: 27.5
INFO  - Humidity sensor type ID: 2
INFO  - Inserted humidity: 65.0
INFO  - PM2.5 sensor type ID: 6
INFO  - Inserted PM2.5: 12.3
INFO  - Inserted AQI: 45
INFO  - Transaction committed successfully for device: 1
INFO  - Successfully inserted telemetry for device: ESP32_01
```

**Lỗi sẽ có dạng:**
```
ERROR - Database error inserting telemetry for device: ESP32_01
ERROR - Error during insertTelemetry, rolling back transaction
```

### 5. Kiểm tra Database
Chạy script SQL để xem dữ liệu:
```sql
-- File: check-inserted-data.sql
-- Chạy trong SQL Server Management Studio

-- Kiểm tra dữ liệu gần nhất
SELECT TOP 10 
    sd.DataID,
    d.DeviceName,
    st.SensorName,
    sd.Value,
    sd.CreatedAt
FROM SensorData sd
JOIN Device d ON sd.DeviceID = d.DeviceID
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
ORDER BY sd.CreatedAt DESC;

SELECT TOP 10 
    ac.ID,
    d.DeviceName,
    ac.AQI,
    ac.AQI_Level,
    ac.CreatedAt
FROM AQI_Calculator ac
JOIN Device d ON ac.DeviceID = d.DeviceID
ORDER BY ac.CreatedAt DESC;
```

## Các Vấn Đề Thường Gặp

### A. Sensor Type không tìm thấy
**Log:**
```
WARN - Sensor type 'DHT11 – Nhiệt độ' not found in database
```

**Nguyên nhân:** Bảng `SensorType` chưa có dữ liệu hoặc tên sensor không khớp.

**Giải pháp:** Chạy lại phần INSERT của `setup-local-database.sql`:
```sql
INSERT INTO SensorType (SensorName, Unit, Description)
VALUES
(N'DHT11 – Nhiệt độ', N'°C', N'Đo nhiệt độ môi trường'),
(N'DHT11 – Độ ẩm', N'%', N'Độ ẩm không khí'),
(N'GP2Y10', N'µg/m3', N'Đo bụi mịn PM2.5');
```

### B. Device không tồn tại
**Log:**
```
ERROR - Failed to create or find device: ESP32_01
```

**Nguyên nhân:** Device không tồn tại và không thể tạo mới.

**Giải pháp:** Kiểm tra bảng Device:
```sql
SELECT * FROM Device WHERE DeviceName = 'ESP32_01';
```

Nếu không có, insert thủ công:
```sql
INSERT INTO Device (DeviceName, LastUpdate) VALUES ('ESP32_01', GETDATE());
```

### C. Transaction bị rollback
**Log:**
```
ERROR - Error during insertTelemetry, rolling back transaction
```

**Nguyên nhân:** Có lỗi SQL trong quá trình insert.

**Giải pháp:** Xem chi tiết stack trace trong log để biết lỗi cụ thể (foreign key constraint, data type mismatch, etc.)

### D. CORS Error (từ HTML test page)
**Browser Console:**
```
Access to fetch at '...' from origin 'null' has been blocked by CORS policy
```

**Giải pháp:** Đảm bảo Base URL trong `test-telemetry-data.html` là:
```
http://localhost:8080/aqi-dashboard-1.0.0
```

## Kiểm Tra Nhanh
```sql
-- 1. Có bao nhiêu SensorType?
SELECT COUNT(*) AS TotalSensorTypes FROM SensorType;
-- Kết quả mong đợi: >= 3 (nhiệt độ, độ ẩm, PM2.5)

-- 2. Device ESP32_01 có tồn tại?
SELECT * FROM Device WHERE DeviceName = 'ESP32_01';
-- Phải có 1 record

-- 3. Có dữ liệu mới trong 5 phút gần nhất?
SELECT COUNT(*) FROM SensorData WHERE CreatedAt > DATEADD(MINUTE, -5, GETDATE());
SELECT COUNT(*) FROM AQI_Calculator WHERE CreatedAt > DATEADD(MINUTE, -5, GETDATE());
```

## Liên Hệ hoặc Báo Lỗi
Nếu vẫn gặp vấn đề, cung cấp:
1. Tomcat console log (từ dòng "Attempting to insert..." đến "committed" hoặc "ERROR")
2. Kết quả của các câu SQL kiểm tra nhanh ở trên
3. Response từ browser khi gửi JSON (Network tab, status code)

