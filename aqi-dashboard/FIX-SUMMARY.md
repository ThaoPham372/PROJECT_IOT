# Tóm Tắt: Đã Thêm Debug Logging Để Tìm Lỗi Database Insert

## Vấn Đề
Dữ liệu JSON hiển thị trên web nhưng **không được ghi vào database**.

## Giải Pháp Đã Áp Dụng

### 1. Thêm Logging Chi Tiết
Đã thêm logging vào:
- `TelemetryPostServlet.java`: Log mỗi bước xử lý POST request
- `TelemetryDAO.java`: Log chi tiết quá trình insert vào DB
  - Resolve device ID
  - Lấy sensor type IDs
  - Insert từng metric
  - Commit transaction

### 2. Build Project Mới
```bash
mvn clean package -DskipTests
```
✅ Đã build thành công!

### 3. Deploy và Test
File WAR mới: `target\aqi-dashboard-1.0.0.war`

## Hướng Dẫn Nhanh

### Bước 1: Deploy
```powershell
cd C:\apache-tomcat-10.1.37\bin
.\shutdown.bat

# Đợi 5 giây

Remove-Item "C:\apache-tomcat-10.1.37\webapps\aqi-dashboard-1.0.0*" -Recurse -Force
Copy-Item "F:\CODE\aqi-dashboard\target\aqi-dashboard-1.0.0.war" "C:\apache-tomcat-10.1.37\webapps\" -Force

.\startup.bat
# GIỮ cửa sổ console mở!
```

### Bước 2: Kiểm tra Database (Quan Trọng!)
```sql
-- Trong SQL Server Management Studio
SELECT * FROM SensorType;
-- Phải có 3 loại: DHT11 – Nhiệt độ, DHT11 – Độ ẩm, GP2Y10

SELECT * FROM Device WHERE DeviceName = 'ESP32_01';
-- Phải có 1 record
```

**Nếu thiếu, chạy:**
```sql
INSERT INTO SensorType (SensorName, Unit, Description)
VALUES
(N'DHT11 – Nhiệt độ', N'°C', N'Đo nhiệt độ môi trường'),
(N'DHT11 – Độ ẩm', N'%', N'Độ ẩm không khí'),
(N'GP2Y10', N'µg/m3', N'Đo bụi mịn PM2.5');

INSERT INTO Device (DeviceName, LastUpdate) VALUES ('ESP32_01', GETDATE());
```

### Bước 3: Test Gửi Dữ Liệu
```powershell
# Trong PowerShell
cd F:\CODE\aqi-dashboard
.\test-post-simple.ps1
```

### Bước 4: Xem Logs Trong Tomcat Console
Tìm dòng:
- ✅ **"Transaction committed successfully"** → Thành công!
- ❌ **"ERROR"** hoặc **"WARN Sensor type '...' not found"** → Có lỗi!

### Bước 5: Kiểm tra DB
```sql
SELECT TOP 5 
    st.SensorName, sd.Value, sd.CreatedAt
FROM SensorData sd
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
ORDER BY sd.CreatedAt DESC;
```

Nếu thấy dữ liệu mới (< 1 phút) → **THÀNH CÔNG!**

## Files Hỗ Trợ
- ✅ `test-post-simple.ps1` - Test POST nhanh
- ✅ `check-inserted-data.sql` - Kiểm tra dữ liệu
- ✅ `TROUBLESHOOTING-DATABASE-INSERT.md` - Hướng dẫn chi tiết
- ✅ `DEBUG-INSTRUCTIONS.md` - Debug instructions

## Nguyên Nhân Có Thể
1. **SensorType không tồn tại** trong DB
2. **Device ESP32_01 chưa được tạo**
3. **Transaction bị rollback** do constraint violation
4. **Database connection issue**

Logs mới sẽ cho biết chính xác nguyên nhân!

## Liên Hệ
Nếu vẫn không hoạt động, cung cấp:
1. Screenshot Tomcat console logs
2. Kết quả `SELECT * FROM SensorType;`
3. Kết quả `SELECT * FROM Device;`

