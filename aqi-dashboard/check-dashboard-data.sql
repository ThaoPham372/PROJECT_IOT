-- Script kiểm tra dữ liệu dashboard có sẵn không

USE AQ_Management;
GO

PRINT '========================================';
PRINT 'KIỂM TRA DỮ LIỆU DASHBOARD';
PRINT '========================================';
PRINT '';

-- 1. Kiểm tra Device
PRINT '1. Kiểm tra Device:';
SELECT DeviceID, DeviceName, Location, LastUpdate 
FROM Device;
PRINT '';

-- 2. Kiểm tra SensorType
PRINT '2. Kiểm tra SensorType:';
SELECT SensorTypeID, SensorName, Unit 
FROM SensorType;
PRINT '';

-- 3. Kiểm tra dữ liệu SensorData (10 records gần nhất)
PRINT '3. Dữ liệu SensorData gần nhất:';
SELECT TOP 10 
    sd.DataID,
    d.DeviceName,
    st.SensorName,
    sd.Value,
    sd.CreatedAt,
    DATEDIFF(HOUR, sd.CreatedAt, GETDATE()) AS HoursAgo
FROM SensorData sd
JOIN Device d ON sd.DeviceID = d.DeviceID
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
ORDER BY sd.CreatedAt DESC;
PRINT '';

-- 4. Kiểm tra AQI_Calculator (10 records gần nhất)
PRINT '4. Dữ liệu AQI_Calculator gần nhất:';
SELECT TOP 10 
    ac.ID,
    d.DeviceName,
    ac.AQI,
    ac.AQI_Level,
    ac.CreatedAt,
    DATEDIFF(HOUR, ac.CreatedAt, GETDATE()) AS HoursAgo
FROM AQI_Calculator ac
JOIN Device d ON ac.DeviceID = d.DeviceID
ORDER BY ac.CreatedAt DESC;
PRINT '';

-- 5. Kiểm tra dữ liệu trong 6 giờ gần nhất (Dashboard query)
PRINT '5. Dữ liệu trong 6 giờ gần nhất (Dashboard range):';
DECLARE @Now DATETIME = GETDATE();
DECLARE @From DATETIME = DATEADD(HOUR, -6, @Now);

SELECT 
    'SensorData' AS TableName,
    COUNT(*) AS RecordCount
FROM SensorData
WHERE DeviceID = 1 
  AND CreatedAt >= @From 
  AND CreatedAt <= @Now;

SELECT 
    'AQI_Calculator' AS TableName,
    COUNT(*) AS RecordCount
FROM AQI_Calculator
WHERE DeviceID = 1 
  AND CreatedAt >= @From 
  AND CreatedAt <= @Now;

PRINT '';
PRINT '========================================';
PRINT 'KẾT LUẬN:';
PRINT '========================================';

-- Đếm records trong 6h
DECLARE @SensorCount INT;
DECLARE @AQICount INT;

SELECT @SensorCount = COUNT(*) 
FROM SensorData 
WHERE DeviceID = 1 AND CreatedAt >= @From AND CreatedAt <= @Now;

SELECT @AQICount = COUNT(*) 
FROM AQI_Calculator 
WHERE DeviceID = 1 AND CreatedAt >= @From AND CreatedAt <= @Now;

IF @SensorCount = 0 AND @AQICount = 0
BEGIN
    PRINT '❌ KHÔNG có dữ liệu trong 6 giờ gần nhất!';
    PRINT '   → Chạy script update-test-data.sql để thêm dữ liệu mới.';
END
ELSE
BEGIN
    PRINT '✅ CÓ dữ liệu trong 6 giờ gần nhất:';
    PRINT '   - SensorData: ' + CAST(@SensorCount AS VARCHAR) + ' records';
    PRINT '   - AQI_Calculator: ' + CAST(@AQICount AS VARCHAR) + ' records';
    PRINT '   → Dashboard nên hiển thị biểu đồ.';
    PRINT '';
    PRINT '   Nếu vẫn không thấy:';
    PRINT '   1. Kiểm tra Console trình duyệt (F12)';
    PRINT '   2. Kiểm tra URL: http://localhost:8080/aqi-dashboard-1.0.0/api/series?deviceId=ESP32_01';
    PRINT '   3. Xóa cache và refresh (Ctrl+F5)';
END

