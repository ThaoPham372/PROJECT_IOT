-- Check if data is being inserted into the database
-- Run this AFTER sending JSON via test-telemetry-data.html

-- 1. Check recent SensorData entries (last 10)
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

-- 2. Check recent AQI_Calculator entries (last 10)
SELECT TOP 10 
    ac.ID,
    d.DeviceName,
    ac.AQI,
    ac.AQI_Level,
    ac.CreatedAt
FROM AQI_Calculator ac
JOIN Device d ON ac.DeviceID = d.DeviceID
ORDER BY ac.CreatedAt DESC;

-- 3. Check Device last update
SELECT 
    DeviceID,
    DeviceName,
    LastUpdate,
    DATEDIFF(SECOND, LastUpdate, GETDATE()) AS SecondsAgo
FROM Device
WHERE DeviceName = 'ESP32_01';

-- 4. Count total records
SELECT 
    'SensorData' AS TableName,
    COUNT(*) AS RecordCount,
    MAX(CreatedAt) AS LatestEntry
FROM SensorData
WHERE DeviceID = (SELECT DeviceID FROM Device WHERE DeviceName = 'ESP32_01')
UNION ALL
SELECT 
    'AQI_Calculator' AS TableName,
    COUNT(*) AS RecordCount,
    MAX(CreatedAt) AS LatestEntry
FROM AQI_Calculator
WHERE DeviceID = (SELECT DeviceID FROM Device WHERE DeviceName = 'ESP32_01');

