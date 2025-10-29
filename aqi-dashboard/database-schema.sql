-- IoT Telemetry Database Schema
-- Compatible with Azure SQL Database and SQL Server

-- Create database (uncomment if creating new database)
-- CREATE DATABASE telemetry_db;
-- GO
-- USE telemetry_db;
-- GO

-- Create Telemetry table
CREATE TABLE Telemetry (
    id BIGINT IDENTITY(1,1) PRIMARY KEY,
    device_id VARCHAR(64) NOT NULL,
    ts DATETIME2 NOT NULL,
    humidity FLOAT NULL,
    temperature FLOAT NULL,
    aqi INT NULL,
    pm25 FLOAT NULL,
    
    -- Constraints
    CONSTRAINT CK_Telemetry_device_id CHECK (LEN(device_id) > 0),
    CONSTRAINT CK_Telemetry_ts CHECK (ts <= GETUTCDATE()),
    CONSTRAINT CK_Telemetry_humidity CHECK (humidity IS NULL OR (humidity >= 0 AND humidity <= 100)),
    CONSTRAINT CK_Telemetry_temperature CHECK (temperature IS NULL OR (temperature >= -50 AND temperature <= 100)),
    CONSTRAINT CK_Telemetry_aqi CHECK (aqi IS NULL OR (aqi >= 0 AND aqi <= 500)),
    CONSTRAINT CK_Telemetry_pm25 CHECK (pm25 IS NULL OR pm25 >= 0)
);

-- Create indexes for performance
CREATE INDEX IX_Telemetry_device_ts ON Telemetry(device_id, ts);
CREATE INDEX IX_Telemetry_ts ON Telemetry(ts);

-- Insert sample data for testing
INSERT INTO Telemetry (device_id, ts, humidity, temperature, aqi, pm25) VALUES
('esp32-01', DATEADD(MINUTE, -60, GETUTCDATE()), 58.2, 27.4, 42, 8.1),
('esp32-01', DATEADD(MINUTE, -55, GETUTCDATE()), 59.1, 27.2, 45, 8.5),
('esp32-01', DATEADD(MINUTE, -50, GETUTCDATE()), 60.0, 27.0, 48, 9.2),
('esp32-01', DATEADD(MINUTE, -45, GETUTCDATE()), 58.8, 26.8, 52, 10.1),
('esp32-01', DATEADD(MINUTE, -40, GETUTCDATE()), 57.5, 26.5, 55, 11.3),
('esp32-01', DATEADD(MINUTE, -35, GETUTCDATE()), 56.2, 26.2, 58, 12.1),
('esp32-01', DATEADD(MINUTE, -30, GETUTCDATE()), 55.8, 25.9, 62, 13.5),
('esp32-01', DATEADD(MINUTE, -25, GETUTCDATE()), 54.5, 25.6, 65, 14.2),
('esp32-01', DATEADD(MINUTE, -20, GETUTCDATE()), 53.2, 25.3, 68, 15.1),
('esp32-01', DATEADD(MINUTE, -15, GETUTCDATE()), 52.8, 25.0, 72, 16.3),
('esp32-01', DATEADD(MINUTE, -10, GETUTCDATE()), 51.5, 24.7, 75, 17.2),
('esp32-01', DATEADD(MINUTE, -5, GETUTCDATE()), 50.2, 24.4, 78, 18.1),
('esp32-01', GETUTCDATE(), 49.8, 24.1, 82, 19.3);

-- Create additional sample devices for testing
INSERT INTO Telemetry (device_id, ts, humidity, temperature, aqi, pm25) VALUES
('esp32-02', DATEADD(MINUTE, -30, GETUTCDATE()), 62.1, 28.2, 38, 7.2),
('esp32-02', DATEADD(MINUTE, -25, GETUTCDATE()), 63.4, 28.5, 41, 7.8),
('esp32-02', DATEADD(MINUTE, -20, GETUTCDATE()), 64.2, 28.8, 44, 8.4),
('esp32-02', DATEADD(MINUTE, -15, GETUTCDATE()), 65.1, 29.1, 47, 9.1),
('esp32-02', DATEADD(MINUTE, -10, GETUTCDATE()), 66.3, 29.4, 50, 9.8),
('esp32-02', DATEADD(MINUTE, -5, GETUTCDATE()), 67.2, 29.7, 53, 10.5),
('esp32-02', GETUTCDATE(), 68.1, 30.0, 56, 11.2);

-- Verify data
SELECT 
    device_id,
    COUNT(*) as record_count,
    MIN(ts) as earliest_record,
    MAX(ts) as latest_record,
    AVG(CAST(aqi AS FLOAT)) as avg_aqi,
    AVG(pm25) as avg_pm25,
    AVG(temperature) as avg_temperature,
    AVG(humidity) as avg_humidity
FROM Telemetry 
GROUP BY device_id
ORDER BY device_id;

-- Show recent records
SELECT TOP 10 
    device_id, 
    ts, 
    aqi, 
    pm25, 
    temperature, 
    humidity
FROM Telemetry 
ORDER BY ts DESC;

PRINT 'Database schema created successfully!';
PRINT 'Sample data inserted for testing.';
PRINT 'Ready for IoT Telemetry Dashboard application.';

