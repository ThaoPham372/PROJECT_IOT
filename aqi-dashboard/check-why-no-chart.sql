-- Kiểm tra tại sao biểu đồ không hiển thị
-- Chạy script này trong SQL Server Management Studio

PRINT '========================================';
PRINT '1. CHECK DEVICE EXISTS';
PRINT '========================================';
SELECT 
    DeviceID,
    DeviceName,
    LastUpdate,
    DATEDIFF(HOUR, LastUpdate, GETDATE()) AS HoursSinceLastUpdate
FROM Device 
WHERE DeviceName = 'ESP32_01';
-- Kỳ vọng: 1 row với DeviceName = 'ESP32_01'

PRINT '';
PRINT '========================================';
PRINT '2. CHECK SENSOR TYPES';
PRINT '========================================';
SELECT 
    SensorTypeID,
    SensorName,
    Unit
FROM SensorType
WHERE SensorName IN (N'DHT11 – Nhiệt độ', N'DHT11 – Độ ẩm', N'GP2Y10');
-- Kỳ vọng: 3 rows

PRINT '';
PRINT '========================================';
PRINT '3. CHECK DATA AGE (CRITICAL!)';
PRINT '========================================';
DECLARE @DeviceID INT = (SELECT DeviceID FROM Device WHERE DeviceName = 'ESP32_01');

-- Latest SensorData
SELECT TOP 1
    'SensorData' AS TableName,
    sd.CreatedAt AS LatestTimestamp,
    DATEDIFF(MINUTE, sd.CreatedAt, GETDATE()) AS MinutesAgo,
    DATEDIFF(HOUR, sd.CreatedAt, GETDATE()) AS HoursAgo,
    CASE 
        WHEN DATEDIFF(HOUR, sd.CreatedAt, GETDATE()) > 6 
        THEN '⚠️ DATA TOO OLD! Dashboard 6h filter will show EMPTY chart!'
        ELSE '✅ Data is fresh - should display'
    END AS Status
FROM SensorData sd
WHERE sd.DeviceID = @DeviceID
ORDER BY sd.CreatedAt DESC;

-- Latest AQI
SELECT TOP 1
    'AQI_Calculator' AS TableName,
    ac.CreatedAt AS LatestTimestamp,
    DATEDIFF(MINUTE, ac.CreatedAt, GETDATE()) AS MinutesAgo,
    DATEDIFF(HOUR, ac.CreatedAt, GETDATE()) AS HoursAgo,
    CASE 
        WHEN DATEDIFF(HOUR, ac.CreatedAt, GETDATE()) > 6 
        THEN '⚠️ DATA TOO OLD! Dashboard 6h filter will show EMPTY chart!'
        ELSE '✅ Data is fresh - should display'
    END AS Status
FROM AQI_Calculator ac
WHERE ac.DeviceID = @DeviceID
ORDER BY ac.CreatedAt DESC;

PRINT '';
PRINT '========================================';
PRINT '4. COUNT DATA IN LAST 6 HOURS';
PRINT '========================================';
SELECT 
    'SensorData in last 6h' AS Metric,
    COUNT(*) AS RecordCount
FROM SensorData
WHERE DeviceID = @DeviceID 
  AND CreatedAt >= DATEADD(HOUR, -6, GETDATE());

SELECT 
    'AQI in last 6h' AS Metric,
    COUNT(*) AS RecordCount
FROM AQI_Calculator
WHERE DeviceID = @DeviceID 
  AND CreatedAt >= DATEADD(HOUR, -6, GETDATE());
-- Kỳ vọng: RecordCount > 0 để chart hiển thị

PRINT '';
PRINT '========================================';
PRINT '5. SAMPLE RECENT DATA (Last 5)';
PRINT '========================================';
SELECT TOP 5
    st.SensorName,
    sd.Value,
    sd.CreatedAt,
    DATEDIFF(MINUTE, sd.CreatedAt, GETDATE()) AS MinutesAgo
FROM SensorData sd
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
WHERE sd.DeviceID = @DeviceID
ORDER BY sd.CreatedAt DESC;

SELECT TOP 5
    'AQI' AS DataType,
    AQI AS Value,
    AQI_Level,
    CreatedAt,
    DATEDIFF(MINUTE, CreatedAt, GETDATE()) AS MinutesAgo
FROM AQI_Calculator
WHERE DeviceID = @DeviceID
ORDER BY CreatedAt DESC;

PRINT '';
PRINT '========================================';
PRINT '6. SIMULATE QUERY THAT DASHBOARD USES';
PRINT '========================================';
-- This mimics the query from TelemetryDAO.listSeries()
DECLARE @From DATETIME = DATEADD(HOUR, -6, GETDATE());
DECLARE @To DATETIME = GETDATE();

WITH sensor AS (
  SELECT DATEADD(MINUTE, DATEDIFF(MINUTE, 0, sd.CreatedAt) / 5 * 5, 0) AS bucket_ts,
         AVG(CASE WHEN st.SensorName = N'DHT11 – Nhiệt độ' THEN sd.Value END) AS avg_temperature,
         AVG(CASE WHEN st.SensorName = N'DHT11 – Độ ẩm' THEN sd.Value END) AS avg_humidity,
         AVG(CASE WHEN st.SensorName = N'GP2Y10' THEN sd.Value END) AS avg_pm25
  FROM SensorData sd
  JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
  WHERE sd.DeviceID = @DeviceID AND sd.CreatedAt >= @From AND sd.CreatedAt < @To
  GROUP BY DATEADD(MINUTE, DATEDIFF(MINUTE, 0, sd.CreatedAt) / 5 * 5, 0)
), aqi AS (
  SELECT DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ac.CreatedAt) / 5 * 5, 0) AS bucket_ts,
         AVG(CAST(ac.AQI AS FLOAT)) AS avg_aqi
  FROM AQI_Calculator ac
  WHERE ac.DeviceID = @DeviceID AND ac.CreatedAt >= @From AND ac.CreatedAt < @To
  GROUP BY DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ac.CreatedAt) / 5 * 5, 0)
)
SELECT TOP 10
       s.bucket_ts AS bucket_time,
       CAST(a.avg_aqi AS INT) AS avg_aqi,
       s.avg_pm25, 
       s.avg_temperature, 
       s.avg_humidity
FROM sensor s
LEFT JOIN aqi a ON a.bucket_ts = s.bucket_ts
ORDER BY bucket_time DESC;
-- Kỳ vọng: Ít nhất 1 row với dữ liệu không null

PRINT '';
PRINT '========================================';
PRINT 'DIAGNOSIS SUMMARY';
PRINT '========================================';
PRINT '';
PRINT 'If you see:';
PRINT '- HoursAgo > 6 in section 3: Data is TOO OLD for 6h filter';
PRINT '  → Solution: Insert fresh data or use 24h/7d filter';
PRINT '';
PRINT '- RecordCount = 0 in section 4: No data in last 6 hours';
PRINT '  → Solution: Run update-test-data.sql or send test data';
PRINT '';
PRINT '- Section 6 returns 0 rows: Query issue or data format problem';
PRINT '  → Solution: Check sensor names match exactly (with Vietnamese characters)';
PRINT '';
PRINT 'If all checks pass but chart still empty:';
PRINT '- Check Tomcat console logs for errors';
PRINT '- Check browser console for JavaScript errors';
PRINT '- Use test-api-directly.html to test API responses';

