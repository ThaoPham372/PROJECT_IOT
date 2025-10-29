CREATE DATABASE AQ_Management COLLATE Vietnamese_CI_AS;
USE AQ_Management;
GO

CREATE TABLE Device (
    DeviceID INT IDENTITY(1,1) PRIMARY KEY,
    DeviceName NVARCHAR(50),
    Location NVARCHAR(100),
    BatteryLevel FLOAT,
    LastUpdate DATETIME DEFAULT GETDATE()
);


CREATE TABLE SensorType (
    SensorTypeID INT IDENTITY(1,1) PRIMARY KEY,
    SensorName NVARCHAR(50),
    Unit NVARCHAR(20),
    Description NVARCHAR(200)
);
INSERT INTO SensorType (SensorName, Unit, Description)
VALUES
(N'DHT11 – Nhiệt độ', N'°C', N'Đo nhiệt độ môi trường'),
(N'DHT11 – Độ ẩm', N'%', N'Độ ẩm không khí'),
(N'MQ2', N'ppm', N'Phát hiện khí gas, LPG'),
(N'MQ7', N'ppm', N'Phát hiện khí CO'),
(N'MQ135', N'ppm', N'Phát hiện khí độc hại, ô nhiễm không khí'),
(N'GP2Y10', N'µg/m3', N'Đo bụi mịn PM2.5');


drop table SensorType;
select* from SensorType;

CREATE TABLE SensorData (
    DataID INT IDENTITY(1,1) PRIMARY KEY,
    DeviceID INT FOREIGN KEY REFERENCES Device(DeviceID),
    SensorTypeID INT FOREIGN KEY REFERENCES SensorType(SensorTypeID),
    Value FLOAT,
    CreatedAt DATETIME DEFAULT GETDATE()
);


CREATE TABLE AQI_Calculator (
    ID INT IDENTITY PRIMARY KEY,
    DeviceID INT,
    AQI FLOAT,
    AQI_Level NVARCHAR(20),
    CreatedAt DATETIME DEFAULT GETDATE()
);

INSERT INTO Device (DeviceName, Location, BatteryLevel, LastUpdate)
VALUES
(N'ESP32_01', N'Phòng thí nghiệm A1', 97.3, GETDATE());

-- 8:00 → 8:30 (mỗi 5 phút)
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 27.3, '2025-10-29T08:00:00'),
(1, 2, 61.5, '2025-10-29T08:00:00'),
(1, 6, 9.8,  '2025-10-29T08:00:00'),

(1, 1, 27.5, '2025-10-29T08:05:00'),
(1, 2, 60.9, '2025-10-29T08:05:00'),
(1, 6, 10.4, '2025-10-29T08:05:00'),

(1, 1, 27.8, '2025-10-29T08:10:00'),
(1, 2, 60.2, '2025-10-29T08:10:00'),
(1, 6, 11.3, '2025-10-29T08:10:00'),

(1, 1, 28.0, '2025-10-29T08:15:00'),
(1, 2, 59.8, '2025-10-29T08:15:00'),
(1, 6, 12.1, '2025-10-29T08:15:00'),

(1, 1, 28.2, '2025-10-29T08:20:00'),
(1, 2, 59.0, '2025-10-29T08:20:00'),
(1, 6, 13.0, '2025-10-29T08:20:00'),

(1, 1, 28.3, '2025-10-29T08:25:00'),
(1, 2, 58.4, '2025-10-29T08:25:00'),
(1, 6, 13.5, '2025-10-29T08:25:00'),

(1, 1, 28.5, '2025-10-29T08:30:00'),
(1, 2, 58.0, '2025-10-29T08:30:00'),
(1, 6, 14.2, '2025-10-29T08:30:00');

