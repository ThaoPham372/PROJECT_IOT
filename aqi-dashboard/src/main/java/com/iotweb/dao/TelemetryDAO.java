package com.iotweb.dao;

import com.iotweb.config.DatabaseConfig;
import com.iotweb.model.Telemetry;
import com.iotweb.model.TelemetrySeriesResponse.TelemetryDataPoint;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import javax.sql.DataSource;
import java.sql.*;
import java.time.Instant;
import java.util.ArrayList;
import java.util.List;

/**
 * Data Access Object for Telemetry operations
 */
public class TelemetryDAO {
    private static final Logger logger = LoggerFactory.getLogger(TelemetryDAO.class);
    
    private final DataSource dataSource;
    
    public TelemetryDAO() {
        this.dataSource = DatabaseConfig.getDataSource();
    }
    
    public TelemetryDAO(DataSource dataSource) {
        this.dataSource = dataSource;
    }
    
    /**
     * Fetch latest telemetry reading for a device (AQ_Management schema)
     */
    public Telemetry fetchLatest(String deviceIdOrName) {
        try (Connection conn = dataSource.getConnection()) {
            Integer deviceId = resolveDeviceId(conn, deviceIdOrName);
            if (deviceId == null) {
                return null;
            }

            Telemetry telemetry = new Telemetry();
            telemetry.setDeviceId(String.valueOf(deviceId));

            // Latest temperature
            Object[] temp = fetchLatestValue(conn, deviceId,
                    "SELECT TOP 1 Value, CreatedAt FROM SensorData sd\n" +
                    "JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID\n" +
                    "WHERE sd.DeviceID = ? AND st.SensorName = N'DHT11 – Nhiệt độ'\n" +
                    "ORDER BY sd.CreatedAt DESC");
            if (temp != null) telemetry.setTemperature(((Double) temp[0]));

            // Latest humidity
            Object[] hum = fetchLatestValue(conn, deviceId,
                    "SELECT TOP 1 Value, CreatedAt FROM SensorData sd\n" +
                    "JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID\n" +
                    "WHERE sd.DeviceID = ? AND st.SensorName = N'DHT11 – Độ ẩm'\n" +
                    "ORDER BY sd.CreatedAt DESC");
            if (hum != null) telemetry.setHumidity(((Double) hum[0]));

            // Latest PM2.5
            Object[] pm = fetchLatestValue(conn, deviceId,
                    "SELECT TOP 1 Value, CreatedAt FROM SensorData sd\n" +
                    "JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID\n" +
                    "WHERE sd.DeviceID = ? AND st.SensorName = N'GP2Y10'\n" +
                    "ORDER BY sd.CreatedAt DESC");
            if (pm != null) telemetry.setPm25(((Double) pm[0]));

            // Latest AQI
            Object[] aqi = fetchLatestValue(conn, deviceId,
                    "SELECT TOP 1 CAST(AQI AS FLOAT) AS Val, CreatedAt FROM AQI_Calculator\n" +
                    "WHERE DeviceID = ? ORDER BY CreatedAt DESC");
            if (aqi != null) telemetry.setAqi(((Double) aqi[0]).intValue());

            // Determine the latest timestamp among available metrics
            java.sql.Timestamp latestTs = null;
            latestTs = maxTimestamp(latestTs, (temp != null) ? (Timestamp) temp[1] : null);
            latestTs = maxTimestamp(latestTs, (hum != null) ? (Timestamp) hum[1] : null);
            latestTs = maxTimestamp(latestTs, (pm != null) ? (Timestamp) pm[1] : null);
            latestTs = maxTimestamp(latestTs, (aqi != null) ? (Timestamp) aqi[1] : null);
            if (latestTs != null) {
                telemetry.setTimestamp(latestTs.toInstant());
            }

            return telemetry;
        } catch (SQLException e) {
            logger.error("Error fetching latest telemetry for device: {}", deviceIdOrName, e);
            throw new RuntimeException("Database error", e);
        }
    }
    
    /**
     * Fetch time series data with aggregation by time bucket
     */
    public List<TelemetryDataPoint> listSeries(String deviceIdOrName, Instant from, Instant to, String bucket) {
        try (Connection conn = dataSource.getConnection()) {
            Integer deviceId = resolveDeviceId(conn, deviceIdOrName);
            if (deviceId == null) return new ArrayList<>();

            String bucketExpr = switch (bucket.toLowerCase()) {
                case "1m" -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts), 0)";
                case "5m" -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts) / 5 * 5, 0)";
                case "15m" -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts) / 15 * 15, 0)";
                case "1h" -> "DATEADD(HOUR, DATEDIFF(HOUR, 0, ts), 0)";
                default -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts) / 5 * 5, 0)";
            };

            String bucketSD = bucketExpr.replace("ts", "sd.CreatedAt");
            String bucketAQI = bucketExpr.replace("ts", "ac.CreatedAt");

            String sql = """
                WITH sensor AS (
                  SELECT %s AS bucket_ts,
                         AVG(CASE WHEN st.SensorName = N'DHT11 – Nhiệt độ' THEN sd.Value END) AS avg_temperature,
                         AVG(CASE WHEN st.SensorName = N'DHT11 – Độ ẩm' THEN sd.Value END) AS avg_humidity,
                         AVG(CASE WHEN st.SensorName = N'GP2Y10' THEN sd.Value END) AS avg_pm25
                  FROM SensorData sd
                  JOIN SensorType st ON sd.SensorTypeID = st.SensorTypeID
                  WHERE sd.DeviceID = ? AND sd.CreatedAt >= ? AND sd.CreatedAt < ?
                  GROUP BY %s
                ), aqi AS (
                  SELECT %s AS bucket_ts,
                         AVG(CAST(ac.AQI AS FLOAT)) AS avg_aqi
                  FROM AQI_Calculator ac
                  WHERE ac.DeviceID = ? AND ac.CreatedAt >= ? AND ac.CreatedAt < ?
                  GROUP BY %s
                )
                SELECT s.bucket_ts AS bucket_time,
                       CAST(a.avg_aqi AS INT) AS avg_aqi,
                       s.avg_pm25, s.avg_temperature, s.avg_humidity
                FROM sensor s
                LEFT JOIN aqi a ON a.bucket_ts = s.bucket_ts
                ORDER BY bucket_time
                """.formatted(bucketSD, bucketSD, bucketAQI, bucketAQI);

            try (PreparedStatement stmt = conn.prepareStatement(sql)) {
                stmt.setInt(1, deviceId);
                stmt.setTimestamp(2, Timestamp.from(from));
                stmt.setTimestamp(3, Timestamp.from(to));
                stmt.setInt(4, deviceId);
                stmt.setTimestamp(5, Timestamp.from(from));
                stmt.setTimestamp(6, Timestamp.from(to));

                List<TelemetryDataPoint> results = new ArrayList<>();
                try (ResultSet rs = stmt.executeQuery()) {
                    while (rs.next()) {
                        TelemetryDataPoint point = new TelemetryDataPoint();
                        Timestamp ts = rs.getTimestamp("bucket_time");
                        if (ts != null) point.setTs(ts.toInstant());
                        point.setAqi(rs.getObject("avg_aqi", Integer.class));
                        point.setPm25(rs.getObject("avg_pm25", Double.class));
                        point.setTemperature(rs.getObject("avg_temperature", Double.class));
                        point.setHumidity(rs.getObject("avg_humidity", Double.class));
                        results.add(point);
                    }
                }
                return results;
            }
        } catch (SQLException e) {
            logger.error("Error fetching time series for device: {} from {} to {} (bucket: {})", 
                        deviceIdOrName, from, to, bucket, e);
            throw new RuntimeException("Database error", e);
        }
    }
    
    /**
     * Build SQL query for time series aggregation based on bucket size
     */
    private String buildTimeSeriesQuery(String bucket) {
        String datetruncExpression = switch (bucket.toLowerCase()) {
            case "1m" -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts), 0)";
            case "5m" -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts) / 5 * 5, 0)";
            case "15m" -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts) / 15 * 15, 0)";
            case "1h" -> "DATEADD(HOUR, DATEDIFF(HOUR, 0, ts), 0)";
            default -> "DATEADD(MINUTE, DATEDIFF(MINUTE, 0, ts) / 5 * 5, 0)"; // Default to 5m
        };
        
        return String.format("""
            SELECT 
                %s as bucket_time,
                CAST(AVG(CAST(aqi AS FLOAT)) AS INT) as avg_aqi,
                AVG(pm25) as avg_pm25,
                AVG(temperature) as avg_temperature,
                AVG(humidity) as avg_humidity
            FROM Telemetry
            WHERE device_id = ? AND ts >= ? AND ts <= ?
            GROUP BY %s
            ORDER BY bucket_time
            """, datetruncExpression, datetruncExpression);
    }
    
    /**
     * Get telemetry readings newer than a specific timestamp (for SSE)
     */
    public List<Telemetry> fetchNewerThan(String deviceId, Instant since) {
        String sql = """
            SELECT id, device_id, ts, humidity, temperature, aqi, pm25
            FROM Telemetry 
            WHERE device_id = ? AND ts > ?
            ORDER BY ts ASC
            """;
        
        try (Connection conn = dataSource.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            
            stmt.setString(1, deviceId);
            stmt.setTimestamp(2, Timestamp.from(since));
            
            List<Telemetry> results = new ArrayList<>();
            
            try (ResultSet rs = stmt.executeQuery()) {
                    while (rs.next()) {
                        results.add(mapRowToTelemetry(rs));
                    }
            }
            
            return results;
            
        } catch (SQLException e) {
            logger.error("Error fetching newer telemetry for device: {} since {}", deviceId, since, e);
            throw new RuntimeException("Database error", e);
        }
    }
    
    /**
     * Test database connectivity
     */
    public boolean testConnection() {
        try (Connection conn = dataSource.getConnection()) {
            return conn.isValid(5); // 5 second timeout
        } catch (SQLException e) {
            logger.error("Database connection test failed", e);
            return false;
        }
    }

    /**
     * Get current UTC time from the database server
     */
    public Instant getCurrentDbInstant() {
        String sql = "SELECT GETUTCDATE()";
        try (Connection conn = dataSource.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql);
             ResultSet rs = stmt.executeQuery()) {
            if (rs.next()) {
                Timestamp ts = rs.getTimestamp(1);
                return ts != null ? ts.toInstant() : Instant.now();
            }
        } catch (SQLException e) {
            logger.error("Error fetching current DB time", e);
        }
        // Fallback to application time if DB call fails
        return Instant.now();
    }
    
    /**
     * Get count of records in the last hour (for smoke test)
     */
    public long countRecentRecords(String deviceId) {
        String sql = """
            SELECT COUNT(*) 
            FROM Telemetry 
            WHERE device_id = ? AND ts >= DATEADD(HOUR, -1, GETUTCDATE())
            """;
        
        try (Connection conn = dataSource.getConnection();
             PreparedStatement stmt = conn.prepareStatement(sql)) {
            
            stmt.setString(1, deviceId);
            
            try (ResultSet rs = stmt.executeQuery()) {
                if (rs.next()) {
                    return rs.getLong(1);
                }
            }
        } catch (SQLException e) {
            logger.error("Error counting recent records for device: {}", deviceId, e);
            throw new RuntimeException("Database error", e);
        }
        
        return 0;
    }
    
    /**
     * Map ResultSet row to Telemetry object
     */
    // Helpers
    private Integer resolveDeviceId(Connection conn, String deviceIdOrName) throws SQLException {
        // Try numeric DeviceID first
        try {
            int id = Integer.parseInt(deviceIdOrName);
            try (PreparedStatement ps = conn.prepareStatement("SELECT DeviceID FROM Device WHERE DeviceID = ?")) {
                ps.setInt(1, id);
                try (ResultSet rs = ps.executeQuery()) { if (rs.next()) return id; }
            }
        } catch (NumberFormatException ignore) { }

        // Fallback to DeviceName
        try (PreparedStatement ps = conn.prepareStatement("SELECT DeviceID FROM Device WHERE DeviceName = ?")) {
            ps.setString(1, deviceIdOrName);
            try (ResultSet rs = ps.executeQuery()) { if (rs.next()) return rs.getInt(1); }
        }
        return null;
    }

    private Object[] fetchLatestValue(Connection conn, int deviceId, String sql) throws SQLException {
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, deviceId);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return new Object[]{rs.getObject(1, Double.class), rs.getTimestamp(2)};
                }
            }
        }
        return null;
    }

    private Timestamp maxTimestamp(Timestamp a, Timestamp b) {
        if (a == null) return b;
        if (b == null) return a;
        return a.after(b) ? a : b;
    }

    private Telemetry mapRowToTelemetry(ResultSet rs) throws SQLException {
        Telemetry telemetry = new Telemetry();
        telemetry.setId(rs.getLong("id"));
        telemetry.setDeviceId(rs.getString("device_id"));
        Timestamp ts = rs.getTimestamp("ts");
        if (ts != null) telemetry.setTimestamp(ts.toInstant());
        telemetry.setHumidity(rs.getObject("humidity", Double.class));
        telemetry.setTemperature(rs.getObject("temperature", Double.class));
        telemetry.setAqi(rs.getObject("aqi", Integer.class));
        telemetry.setPm25(rs.getObject("pm25", Double.class));
        return telemetry;
    }
    
    /**
     * Ensure device exists, insert if not exists, return DeviceID
     */
    public Integer ensureDeviceExists(String deviceIdOrName) throws SQLException {
        try (Connection conn = dataSource.getConnection()) {
            Integer deviceId = resolveDeviceId(conn, deviceIdOrName);
            if (deviceId != null) {
                return deviceId;
            }
            
            // Insert new device
            String insertSql = "INSERT INTO Device (DeviceName, LastUpdate) VALUES (?, GETUTCDATE()); SELECT SCOPE_IDENTITY();";
            try (PreparedStatement ps = conn.prepareStatement(insertSql)) {
                ps.setString(1, deviceIdOrName);
                try (ResultSet rs = ps.executeQuery()) {
                    if (rs.next()) {
                        deviceId = rs.getInt(1);
                        logger.info("Created new device: {} with ID: {}", deviceIdOrName, deviceId);
                        return deviceId;
                    }
                }
            }
            return null;
        }
    }
    
    /**
     * Get SensorTypeID by sensor name
     */
    private Integer getSensorTypeId(Connection conn, String sensorName) throws SQLException {
        String sql = "SELECT SensorTypeID FROM SensorType WHERE SensorName = ?";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setString(1, sensorName);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    return rs.getInt(1);
                }
            }
        }
        return null;
    }
    
    /**
     * Insert sensor data
     */
    private void insertSensorData(Connection conn, int deviceId, int sensorTypeId, Double value, Instant timestamp) throws SQLException {
        String sql = "INSERT INTO SensorData (DeviceID, SensorTypeID, Value, CreatedAt) VALUES (?, ?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, deviceId);
            ps.setInt(2, sensorTypeId);
            ps.setDouble(3, value);
            ps.setTimestamp(4, Timestamp.from(timestamp));
            ps.executeUpdate();
        }
    }
    
    /**
     * Insert AQI data
     */
    private void insertAQI(Connection conn, int deviceId, Integer aqi, Instant timestamp) throws SQLException {
        String sql = "INSERT INTO AQI_Calculator (DeviceID, AQI, AQI_Level, CreatedAt) VALUES (?, ?, ?, ?)";
        try (PreparedStatement ps = conn.prepareStatement(sql)) {
            ps.setInt(1, deviceId);
            ps.setInt(2, aqi);
            // Determine AQI level
            String level = aqi <= 50 ? "Good" : aqi <= 100 ? "Moderate" : aqi <= 150 ? "Unhealthy for Sensitive" : 
                          aqi <= 200 ? "Unhealthy" : aqi <= 300 ? "Very Unhealthy" : "Hazardous";
            ps.setString(3, level);
            ps.setTimestamp(4, Timestamp.from(timestamp));
            ps.executeUpdate();
        }
    }
    
    /**
     * Insert telemetry data with transaction support
     * Returns merged Telemetry object with all inserted values
     */
    public Telemetry insertTelemetry(String deviceIdOrName, Instant timestamp, Double temperature, 
                                     Double humidity, Double pm25, Integer aqi) throws SQLException {
        logger.info("insertTelemetry called for device: {}", deviceIdOrName);
        
        try (Connection conn = dataSource.getConnection()) {
            conn.setAutoCommit(false);
            try {
                // Ensure device exists
                Integer deviceId = ensureDeviceExists(conn, deviceIdOrName);
                if (deviceId == null) {
                    throw new SQLException("Failed to create or find device: " + deviceIdOrName);
                }
                logger.info("Device resolved: {} -> deviceId: {}", deviceIdOrName, deviceId);
                
                // Insert sensor data
                if (temperature != null) {
                    Integer sensorTypeId = getSensorTypeId(conn, "DHT11 – Nhiệt độ");
                    logger.info("Temperature sensor type ID: {}", sensorTypeId);
                    if (sensorTypeId != null) {
                        insertSensorData(conn, deviceId, sensorTypeId, temperature, timestamp);
                        logger.info("Inserted temperature: {}", temperature);
                    } else {
                        logger.warn("Sensor type 'DHT11 – Nhiệt độ' not found in database");
                    }
                }
                
                if (humidity != null) {
                    Integer sensorTypeId = getSensorTypeId(conn, "DHT11 – Độ ẩm");
                    logger.info("Humidity sensor type ID: {}", sensorTypeId);
                    if (sensorTypeId != null) {
                        insertSensorData(conn, deviceId, sensorTypeId, humidity, timestamp);
                        logger.info("Inserted humidity: {}", humidity);
                    } else {
                        logger.warn("Sensor type 'DHT11 – Độ ẩm' not found in database");
                    }
                }
                
                if (pm25 != null) {
                    Integer sensorTypeId = getSensorTypeId(conn, "GP2Y10");
                    logger.info("PM2.5 sensor type ID: {}", sensorTypeId);
                    if (sensorTypeId != null) {
                        insertSensorData(conn, deviceId, sensorTypeId, pm25, timestamp);
                        logger.info("Inserted PM2.5: {}", pm25);
                    } else {
                        logger.warn("Sensor type 'GP2Y10' not found in database");
                    }
                }
                
                if (aqi != null) {
                    insertAQI(conn, deviceId, aqi, timestamp);
                    logger.info("Inserted AQI: {}", aqi);
                }
                
                // Update Device.LastUpdate
                String updateSql = "UPDATE Device SET LastUpdate = GETUTCDATE() WHERE DeviceID = ?";
                try (PreparedStatement ps = conn.prepareStatement(updateSql)) {
                    ps.setInt(1, deviceId);
                    int updated = ps.executeUpdate();
                    logger.info("Updated Device.LastUpdate for deviceId: {}, rows affected: {}", deviceId, updated);
                }
                
                conn.commit();
                logger.info("Transaction committed successfully for device: {}", deviceId);
                
                // Build merged response
                Telemetry telemetry = new Telemetry();
                telemetry.setDeviceId(String.valueOf(deviceId));
                telemetry.setTimestamp(timestamp);
                telemetry.setTemperature(temperature);
                telemetry.setHumidity(humidity);
                telemetry.setPm25(pm25);
                telemetry.setAqi(aqi);
                
                return telemetry;
                
            } catch (SQLException e) {
                logger.error("Error during insertTelemetry, rolling back transaction", e);
                conn.rollback();
                throw e;
            } finally {
                conn.setAutoCommit(true);
            }
        }
    }
    
    /**
     * Ensure device exists helper with Connection parameter
     */
    private Integer ensureDeviceExists(Connection conn, String deviceIdOrName) throws SQLException {
        Integer deviceId = resolveDeviceId(conn, deviceIdOrName);
        if (deviceId != null) {
            return deviceId;
        }
        
        // Insert new device
        String insertSql = "INSERT INTO Device (DeviceName, LastUpdate) VALUES (?, GETUTCDATE()); SELECT SCOPE_IDENTITY();";
        try (PreparedStatement ps = conn.prepareStatement(insertSql)) {
            ps.setString(1, deviceIdOrName);
            try (ResultSet rs = ps.executeQuery()) {
                if (rs.next()) {
                    deviceId = rs.getInt(1);
                    logger.info("Created new device: {} with ID: {}", deviceIdOrName, deviceId);
                    return deviceId;
                }
            }
        }
        return null;
    }
}
