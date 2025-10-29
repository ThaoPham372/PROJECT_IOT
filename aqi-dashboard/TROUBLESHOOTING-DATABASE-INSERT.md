# Khắc Phục Lỗi: Dữ Liệu Hiển Thị Trên Web Nhưng Không Ghi Vào DB

## Tóm Tắt Vấn Đề
- Dashboard nhận JSON và hiển thị data trên web (SSE broadcasting hoạt động)
- Nhưng dữ liệu KHÔNG được ghi vào database SQL Server
- Có thể do: transaction bị rollback, sensor types không tồn tại, hoặc lỗi khác

## Giải Pháp - Làm Theo Từng Bước

### BƯỚC 1: Deploy phiên bản mới (đã thêm debug logging)

```powershell
# 1. Stop Tomcat
cd C:\apache-tomcat-10.1.37\bin
.\shutdown.bat

# Đợi 5 giây

# 2. Delete old deployment
Remove-Item "C:\apache-tomcat-10.1.37\webapps\aqi-dashboard-1.0.0" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "C:\apache-tomcat-10.1.37\webapps\aqi-dashboard-1.0.0.war" -Force -ErrorAction SilentlyContinue

# 3. Copy new WAR
Copy-Item "F:\CODE\aqi-dashboard\target\aqi-dashboard-1.0.0.war" "C:\apache-tomcat-10.1.37\webapps\" -Force

# 4. Start Tomcat (và giữ console window mở để xem logs)
.\startup.bat
```

**LƯU Ý QUAN TRỌNG:** Sau khi chạy `startup.bat`, một cửa sổ console sẽ mở. **ĐỪNG ĐÓNG** cửa sổ này! Đó là nơi bạn sẽ thấy logs real-time.

### BƯỚC 2: Kiểm tra database có đầy đủ dữ liệu cần thiết

Mở **SQL Server Management Studio** và chạy:

```sql
-- A. Kiểm tra SensorType (phải có ít nhất 3 loại)
SELECT * FROM SensorType;
```

**Kết quả mong đợi:**
```
SensorTypeID | SensorName           | Unit   | Description
-------------|----------------------|--------|---------------------------
1            | DHT11 – Nhiệt độ    | °C     | Đo nhiệt độ môi trường
2            | DHT11 – Độ ẩm       | %      | Độ ẩm không khí
6            | GP2Y10              | µg/m3  | Đo bụi mịn PM2.5
```

**Nếu KHÔNG CÓ hoặc thiếu**, chạy:
```sql
INSERT INTO SensorType (SensorName, Unit, Description)
VALUES
(N'DHT11 – Nhiệt độ', N'°C', N'Đo nhiệt độ môi trường'),
(N'DHT11 – Độ ẩm', N'%', N'Độ ẩm không khí'),
(N'GP2Y10', N'µg/m3', N'Đo bụi mịn PM2.5');
```

```sql
-- B. Kiểm tra Device ESP32_01 có tồn tại
SELECT * FROM Device WHERE DeviceName = 'ESP32_01';
```

**Nếu KHÔNG CÓ**, chạy:
```sql
INSERT INTO Device (DeviceName, LastUpdate) 
VALUES ('ESP32_01', GETDATE());
```

### BƯỚC 3: Test gửi dữ liệu

#### Option A: Dùng PowerShell Script (Nhanh nhất)
```powershell
cd F:\CODE\aqi-dashboard
.\test-post-simple.ps1
```

Xem output:
- **Success!** (status 204) → Dữ liệu đã gửi thành công
- **Error!** → Xem thông báo lỗi chi tiết

#### Option B: Dùng HTML Form
1. Mở `test-telemetry-data.html` trong browser
2. Click **"Tự Động Điền Dữ Liệu Mẫu"**
3. Click **"Gửi Dữ Liệu"**
4. Xem Response trong form

### BƯỚC 4: Xem Tomcat Logs (QUAN TRỌNG!)

Quay lại **cửa sổ console Tomcat** (đã mở từ BƯỚC 1).

**Nếu thành công, bạn sẽ thấy:**
```
INFO  [TelemetryPostServlet] - Attempting to insert telemetry for device: ESP32_01 with timestamp: 2025-10-29T16:45:30+07:00, temp: 27.5, hum: 65.0, pm25: 12.3, aqi: 45
INFO  [TelemetryDAO] - insertTelemetry called for device: ESP32_01
INFO  [TelemetryDAO] - Device resolved: ESP32_01 -> deviceId: 1
INFO  [TelemetryDAO] - Temperature sensor type ID: 1
INFO  [TelemetryDAO] - Inserted temperature: 27.5
INFO  [TelemetryDAO] - Humidity sensor type ID: 2
INFO  [TelemetryDAO] - Inserted humidity: 65.0
INFO  [TelemetryDAO] - PM2.5 sensor type ID: 6
INFO  [TelemetryDAO] - Inserted PM2.5: 12.3
INFO  [TelemetryDAO] - Inserted AQI: 45
INFO  [TelemetryDAO] - Updated Device.LastUpdate for deviceId: 1, rows affected: 1
INFO  [TelemetryDAO] - Transaction committed successfully for device: 1
INFO  [TelemetryPostServlet] - Successfully inserted telemetry for device: ESP32_01, returned deviceId: 1
INFO  [TelemetryPostServlet] - Telemetry inserted and broadcast successfully for device: ESP32_01
```

**Nếu có lỗi, bạn sẽ thấy:**
```
ERROR [TelemetryDAO] - Error during insertTelemetry, rolling back transaction
ERROR [TelemetryPostServlet] - Database error inserting telemetry for device: ESP32_01
```

hoặc:

```
WARN  [TelemetryDAO] - Sensor type 'DHT11 – Nhiệt độ' not found in database
```
→ Quay lại BƯỚC 2 để insert SensorType

### BƯỚC 5: Kiểm tra Database có nhận dữ liệu

Chạy SQL trong **SQL Server Management Studio**:

```sql
-- Xem dữ liệu mới nhất trong SensorData
SELECT TOP 10 
    sd.DataID,
    d.DeviceName,
    st.SensorName,
    sd.Value,
    sd.CreatedAt,
    DATEDIFF(SECOND, sd.CreatedAt, GETDATE()) AS SecondsAgo
FROM SensorData sd
JOIN Device d ON sd.DeviceID = d.DeviceID
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
WHERE d.DeviceName = 'ESP32_01'
ORDER BY sd.CreatedAt DESC;

-- Xem AQI mới nhất
SELECT TOP 10 
    ac.ID,
    d.DeviceName,
    ac.AQI,
    ac.AQI_Level,
    ac.CreatedAt,
    DATEDIFF(SECOND, ac.CreatedAt, GETDATE()) AS SecondsAgo
FROM AQI_Calculator ac
JOIN Device d ON ac.DeviceID = d.DeviceID
WHERE d.DeviceName = 'ESP32_01'
ORDER BY ac.CreatedAt DESC;
```

**Nếu thấy dữ liệu với `SecondsAgo` < 60 giây → THÀNH CÔNG!**

### BƯỚC 6: Refresh Dashboard

1. Mở browser: `http://localhost:8080/aqi-dashboard-1.0.0/dashboard`
2. **Ctrl+Shift+R** (hard refresh)
3. Biểu đồ sẽ hiển thị dữ liệu từ DB

---

## Các Lỗi Thường Gặp & Cách Fix

### Lỗi 1: "Sensor type 'DHT11 – Nhiệt độ' not found"

**Nguyên nhân:** Bảng `SensorType` thiếu dữ liệu hoặc tên không khớp.

**Giải pháp:**
```sql
-- Kiểm tra tên sensor chính xác
SELECT SensorTypeID, SensorName FROM SensorType;

-- Nếu tên khác, update trong code hoặc DB
-- Hoặc insert lại:
DELETE FROM SensorType;
INSERT INTO SensorType (SensorName, Unit, Description)
VALUES
(N'DHT11 – Nhiệt độ', N'°C', N'Đo nhiệt độ môi trường'),
(N'DHT11 – Độ ẩm', N'%', N'Độ ẩm không khí'),
(N'GP2Y10', N'µg/m3', N'Đo bụi mịn PM2.5');
```

### Lỗi 2: "Failed to create or find device: ESP32_01"

**Nguyên nhân:** Device không tồn tại và code không thể tạo mới.

**Giải pháp:**
```sql
-- Insert device thủ công
INSERT INTO Device (DeviceName, LastUpdate) 
VALUES ('ESP32_01', GETDATE());
```

### Lỗi 3: Transaction bị rollback (ERROR log nhưng không rõ lý do)

**Nguyên nhân:** Có thể do foreign key constraint, data type mismatch, hoặc permission issue.

**Giải pháp:**
1. Xem chi tiết stack trace trong Tomcat console
2. Kiểm tra relationships trong DB:
```sql
-- Kiểm tra foreign keys
SELECT 
    fk.name AS ForeignKeyName,
    OBJECT_NAME(fk.parent_object_id) AS TableName,
    COL_NAME(fc.parent_object_id, fc.parent_column_id) AS ColumnName,
    OBJECT_NAME(fk.referenced_object_id) AS ReferencedTable
FROM sys.foreign_keys fk
INNER JOIN sys.foreign_key_columns fc ON fk.object_id = fc.constraint_object_id
WHERE OBJECT_NAME(fk.parent_object_id) IN ('SensorData', 'AQI_Calculator');
```

### Lỗi 4: Dashboard hiển thị data nhưng không có trong DB

**Nguyên nhân:** SSE broadcasting hoạt động từ memory, nhưng DB insert bị fail âm thầm.

**Giải pháp:** Xem logs trong Tomcat console để tìm lỗi chính xác.

---

## Checklist Tổng Hợp

- [ ] Build project mới: `mvn clean package -DskipTests`
- [ ] Deploy WAR file vào Tomcat webapps
- [ ] Start Tomcat và GIỮ console window mở
- [ ] Kiểm tra `SensorType` có đủ 3 loại sensor
- [ ] Kiểm tra `Device` có `ESP32_01`
- [ ] Gửi test data (PowerShell hoặc HTML)
- [ ] Xem Tomcat console logs - tìm "Transaction committed successfully"
- [ ] Query database - xem có dữ liệu mới (< 60 giây)
- [ ] Refresh dashboard - xem biểu đồ cập nhật

---

## File Hỗ Trợ

- `check-inserted-data.sql` - Script SQL để kiểm tra dữ liệu đã insert
- `test-post-simple.ps1` - PowerShell script để test POST request nhanh
- `test-telemetry-data.html` - HTML form để test gửi JSON
- `DEBUG-INSTRUCTIONS.md` - Hướng dẫn debug chi tiết

---

## Nếu Vẫn Không Được...

Cung cấp thông tin sau để debug sâu hơn:

1. **Toàn bộ Tomcat console log** từ lúc gửi data (copy từ "Attempting to insert..." đến "committed" hoặc "ERROR")

2. **Kết quả queries:**
```sql
SELECT COUNT(*) FROM SensorType;
SELECT COUNT(*) FROM Device WHERE DeviceName = 'ESP32_01';
SELECT COUNT(*) FROM SensorData WHERE DeviceID = 1 AND CreatedAt > DATEADD(MINUTE, -10, GETDATE());
```

3. **Browser Network tab:** Screenshot của request/response khi gửi JSON

4. **Database version:** 
```sql
SELECT @@VERSION;
```

