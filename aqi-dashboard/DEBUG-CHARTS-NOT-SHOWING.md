# Debug: Biểu Đồ Không Hiển Thị Mặc Dù Có Dữ Liệu

## Đã Thêm Debug Logging

### Frontend (Browser Console)
Đã thêm logging vào `dashboard.jsp`:
- URL API đang gọi
- Data nhận được từ API
- Số lượng data points
- Sample data points
- Quá trình update charts

### Backend (Tomcat Console)
Đã thêm logging vào `TelemetryServlet.java`:
- Parameters nhận được (deviceId, from, to, bucket)
- Số lượng data points trả về
- First/last data point
- Warning nếu không có dữ liệu

## Hướng Dẫn Debug

### BƯỚC 1: Deploy Phiên Bản Mới

```powershell
# Stop Tomcat
cd C:\apache-tomcat-10.1.37\bin
.\shutdown.bat

# Đợi 5 giây

# Delete old deployment
Remove-Item "C:\apache-tomcat-10.1.37\webapps\aqi-dashboard-1.0.0" -Recurse -Force -ErrorAction SilentlyContinue
Remove-Item "C:\apache-tomcat-10.1.37\webapps\aqi-dashboard-1.0.0.war" -Force -ErrorAction SilentlyContinue

# Copy new WAR
Copy-Item "F:\CODE\aqi-dashboard\target\aqi-dashboard-1.0.0.war" "C:\apache-tomcat-10.1.37\webapps\" -Force

# Start Tomcat
.\startup.bat
# GIỮ cửa sổ console mở!
```

### BƯỚC 2: Mở Dashboard Với Browser Console

1. Mở Chrome/Edge
2. Nhấn **F12** để mở Developer Tools
3. Chuyển sang tab **Console**
4. Truy cập: `http://localhost:8080/aqi-dashboard-1.0.0/dashboard`

### BƯỚC 3: Xem Browser Console Logs

Tìm các dòng log sau:

**A. Check API URL:**
```
Loading data for range: 6h from: 2025-10-29T10:00:00.000Z to: 2025-10-29T16:00:00.000Z
Fetching: http://localhost:8080/aqi-dashboard-1.0.0/api/series?deviceId=ESP32_01&bucket=5m&from=...&to=...
```

**B. Check Response Data:**
```
Received data: {deviceId: "ESP32_01", from: "...", to: "...", bucket: "5m", series: Array(20)}
Series length: 20
First point: {ts: "2025-10-29T10:05:00Z", aqi: 45, pm25: 12.3, temperature: 27.5, humidity: 65}
Last point: {ts: "2025-10-29T15:55:00Z", aqi: 48, pm25: 13.1, temperature: 28.2, humidity: 62}
```

**C. Check Chart Update:**
```
updateCharts called with series length: 20
AQI data points: 20
PM2.5 data points: 20
Sample AQI point: {x: Date, y: 45}
Sample PM2.5 point: {x: Date, y: 12.3}
Charts updated
```

### BƯỚC 4: Xem Tomcat Console Logs

Quay lại cửa sổ Tomcat console, tìm:

**Thành công:**
```
INFO  [TelemetryServlet] - API request - deviceId: ESP32_01, from: 2025-10-29T10:00:00Z, to: 2025-10-29T16:00:00Z, bucket: 5m
INFO  [TelemetryServlet] - Retrieved 20 data points for device ESP32_01
INFO  [TelemetryServlet] - First point: TelemetryDataPoint{ts=2025-10-29T10:05:00Z, aqi=45, ...}
INFO  [TelemetryServlet] - Last point: TelemetryDataPoint{ts=2025-10-29T15:55:00Z, aqi=48, ...}
```

**Lỗi - Không có dữ liệu:**
```
WARN  [TelemetryServlet] - No data found for device ESP32_01 in range 2025-10-29T10:00:00Z to 2025-10-29T16:00:00Z
```

## Các Vấn Đề Thường Gặp

### Vấn Đề 1: API trả về `series: []` (empty array)

**Nguyên nhân:** Dữ liệu trong DB nằm ngoài time range đang query.

**Kiểm tra:**
```sql
-- Xem dữ liệu gần nhất
SELECT TOP 10 
    d.DeviceName,
    sd.CreatedAt,
    st.SensorName,
    sd.Value,
    DATEDIFF(HOUR, sd.CreatedAt, GETDATE()) AS HoursAgo
FROM SensorData sd
JOIN Device d ON sd.DeviceID = d.DeviceID
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
WHERE d.DeviceName = 'ESP32_01'
ORDER BY sd.CreatedAt DESC;
```

**Giải pháp:**
- Nếu `HoursAgo > 6`, dữ liệu nằm ngoài range 6h mặc định
- Click nút **"24h"** hoặc **"7d"** để xem range rộng hơn
- Hoặc insert dữ liệu mới:
```sql
-- File: update-test-data.sql (đã có sẵn)
-- Chạy script này để insert dữ liệu với timestamp hiện tại
```

### Vấn Đề 2: Browser Console hiện "Failed to load data"

**Nguyên nhân:** Backend API lỗi hoặc URL sai.

**Kiểm tra:**
- Xem browser console error message chi tiết
- Check Network tab để xem HTTP response (status code, response body)
- Xem Tomcat console có ERROR không

**Giải pháp:**
- Đảm bảo Tomcat đang chạy
- Check database connection
- Xem log chi tiết trong Tomcat console

### Vấn Đề 3: Series có data nhưng charts vẫn trống

**Nguyên nhân:** 
- Dữ liệu có `aqi: null` hoặc `pm25: null`
- Chart.js initialization lỗi
- Canvas element không được render

**Kiểm tra Browser Console:**
```
AQI data points: 0   ← Lọc bỏ hết vì null
PM2.5 data points: 0
```

**Giải pháp:**
- Kiểm tra data quality trong DB:
```sql
SELECT 
    COUNT(*) AS TotalRecords,
    COUNT(CASE WHEN sd.Value IS NOT NULL THEN 1 END) AS NonNullRecords
FROM SensorData sd
JOIN Device d ON sd.DeviceID = d.DeviceID
WHERE d.DeviceName = 'ESP32_01';
```

### Vấn Đề 4: Chart chỉ hiện trục X/Y, không có đường line

**Nguyên nhân:** Có thể do:
- Data points quá ít (< 2 points)
- Scale của chart không phù hợp
- Data format sai (x phải là Date object, y phải là number)

**Kiểm tra Browser Console:**
```
Sample AQI point: {x: "2025-10-29T10:00:00Z", y: 45}  ← SAI! x phải là Date object
```

**Should be:**
```
Sample AQI point: {x: Tue Oct 29 2025 10:00:00 GMT+0700, y: 45}  ← ĐÚNG!
```

## Test Nhanh

### 1. Test API Trực Tiếp
Mở browser, vào:
```
http://localhost:8080/aqi-dashboard-1.0.0/api/series?deviceId=ESP32_01&bucket=5m
```

**Kỳ vọng:** Thấy JSON response với `series: [...]` có ít nhất 1 data point.

### 2. Test Chart Rendering
Mở browser console và chạy:
```javascript
// Kiểm tra Chart objects có tồn tại
console.log('AQI Chart:', window.aqiChart);
console.log('PM2.5 Chart:', window.pm25Chart);

// Check data trong charts
console.log('AQI data:', window.aqiChart.data.datasets[0].data);
console.log('PM2.5 data:', window.pm25Chart.data.datasets[0].data);
```

**Kỳ vọng:** Thấy array với data points.

## Nếu Vẫn Không Hiển Thị...

Cung cấp thông tin sau:

1. **Browser Console Output** (toàn bộ tab Console)
   - Screenshot hoặc copy/paste text

2. **Tomcat Console Output** khi load dashboard
   - Từ dòng "API request..." đến "Retrieved ... data points"

3. **Database Query Results:**
```sql
-- Thời gian dữ liệu gần nhất
SELECT TOP 5 
    CreatedAt,
    DATEDIFF(HOUR, CreatedAt, GETDATE()) AS HoursAgo
FROM SensorData
WHERE DeviceID = (SELECT DeviceID FROM Device WHERE DeviceName = 'ESP32_01')
ORDER BY CreatedAt DESC;

-- Tổng số records
SELECT COUNT(*) FROM SensorData 
WHERE DeviceID = (SELECT DeviceID FROM Device WHERE DeviceName = 'ESP32_01');
```

4. **Browser Network Tab:**
   - Click vào request `/api/series`
   - Screenshot Response tab (JSON data)

---

## Quick Fix Script

Nếu nghi ngờ dữ liệu cũ, chạy script này để insert dữ liệu mới:

```powershell
# Test gửi dữ liệu mới ngay bây giờ
cd F:\CODE\aqi-dashboard
.\test-post-simple.ps1
```

Sau đó refresh dashboard (Ctrl+F5) và xem có hiển thị không.

