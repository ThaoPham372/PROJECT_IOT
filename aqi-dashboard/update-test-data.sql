-- Script cập nhật dữ liệu test với timestamp hiện tại
-- Chạy script này để tạo dữ liệu mới trong 6 giờ gần đây

USE AQ_Management;
GO

-- Xóa dữ liệu cũ (tùy chọn)
-- DELETE FROM SensorData WHERE DeviceID = 1;
-- DELETE FROM AQI_Calculator WHERE DeviceID = 1;

-- Thêm dữ liệu mới với timestamp hiện tại (6 giờ gần nhất)
-- Dữ liệu mỗi 5 phút trong 30 phút gần nhất

DECLARE @Now DATETIME = GETDATE();
DECLARE @BaseTime DATETIME;

-- Dữ liệu từ 30 phút trước đến hiện tại (mỗi 5 phút)
SET @BaseTime = DATEADD(MINUTE, -30, @Now);

-- -30 phút
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 27.3, @BaseTime),
(1, 2, 61.5, @BaseTime),
(1, 6, 9.8, @BaseTime);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 38, 'Good', @BaseTime);

-- -25 phút
SET @BaseTime = DATEADD(MINUTE, -25, @Now);
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 27.5, @BaseTime),
(1, 2, 60.9, @BaseTime),
(1, 6, 10.4, @BaseTime);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 40, 'Good', @BaseTime);

-- -20 phút
SET @BaseTime = DATEADD(MINUTE, -20, @Now);
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 27.8, @BaseTime),
(1, 2, 60.2, @BaseTime),
(1, 6, 11.3, @BaseTime);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 42, 'Good', @BaseTime);

-- -15 phút
SET @BaseTime = DATEADD(MINUTE, -15, @Now);
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 28.0, @BaseTime),
(1, 2, 59.8, @BaseTime),
(1, 6, 12.1, @BaseTime);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 45, 'Good', @BaseTime);

-- -10 phút
SET @BaseTime = DATEADD(MINUTE, -10, @Now);
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 28.2, @BaseTime),
(1, 2, 59.0, @BaseTime),
(1, 6, 13.0, @BaseTime);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 48, 'Good', @BaseTime);

-- -5 phút
SET @BaseTime = DATEADD(MINUTE, -5, @Now);
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 28.3, @BaseTime),
(1, 2, 58.4, @BaseTime),
(1, 6, 13.5, @BaseTime);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 50, 'Good', @BaseTime);

-- Hiện tại
INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt)
VALUES
(1, 1, 28.5, @Now),
(1, 2, 58.0, @Now),
(1, 6, 14.2, @Now);

INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt)
VALUES (1, 52, 'Moderate', @Now);

-- Update Device LastUpdate
UPDATE Device SET LastUpdate = @Now WHERE DeviceID = 1;

-- Kiểm tra dữ liệu vừa insert
SELECT TOP 10 
    sd.DataID,
    d.DeviceName,
    st.SensorName,
    sd.Value,
    sd.CreatedAt
FROM SensorData sd
JOIN Device d ON sd.DeviceID = d.DeviceID
JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
WHERE sd.DeviceID = 1
ORDER BY sd.CreatedAt DESC;

SELECT TOP 10 
    ac.ID,
    d.DeviceName,
    ac.AQI,
    ac.AQI_Level,
    ac.CreatedAt
FROM AQI_Calculator ac
JOIN Device d ON ac.DeviceID = d.DeviceID
WHERE ac.DeviceID = 1
ORDER BY ac.CreatedAt DESC;

PRINT 'Dữ liệu test đã được thêm thành công!';
PRINT 'Refresh Dashboard để xem biểu đồ.';

