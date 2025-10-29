package com.iotweb.service;

import com.iotweb.dao.TelemetryDAO;
import com.iotweb.model.Telemetry;
import com.iotweb.model.TelemetrySeriesResponse;
import com.iotweb.model.TelemetrySeriesResponse.TelemetryDataPoint;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;
import java.util.Set;

/**
 * Service layer for telemetry operations and business logic
 */
public class TelemetryService {
    private static final Logger logger = LoggerFactory.getLogger(TelemetryService.class);
    
    private final TelemetryDAO telemetryDAO;
    
    // Valid bucket sizes
    private static final Set<String> VALID_BUCKETS = Set.of("1m", "5m", "15m", "1h");
    
    public TelemetryService() {
        this.telemetryDAO = new TelemetryDAO();
    }
    
    public TelemetryService(TelemetryDAO telemetryDAO) {
        this.telemetryDAO = telemetryDAO;
    }
    
    /**
     * Get latest telemetry reading for a device
     */
    public Telemetry getLatestReading(String deviceId) {
        validateDeviceId(deviceId);
        return telemetryDAO.fetchLatest(deviceId);
    }
    
    /**
     * Get time series data with validation and defaults
     */
    public TelemetrySeriesResponse getTimeSeries(String deviceId, Instant from, Instant to, String bucket) {
        // Validate inputs
        validateDeviceId(deviceId);
        validateTimeRange(from, to);
        bucket = validateAndNormalizeBucket(bucket);
        
        // Apply defaults if needed
        if (from == null || to == null) {
            Instant now = telemetryDAO.getCurrentDbInstant();
            if (to == null) {
                to = now;
            }
            if (from == null) {
                from = now.minus(6, ChronoUnit.HOURS); // Default to last 6 hours
            }
        }
        
        logger.debug("Fetching time series for device: {} from {} to {} (bucket: {})", 
                    deviceId, from, to, bucket);
        
        // Fetch data from DAO
        List<TelemetryDataPoint> series = telemetryDAO.listSeries(deviceId, from, to, bucket);
        
        // Build response
        return new TelemetrySeriesResponse(deviceId, from, to, bucket, series);
    }
    
    /**
     * Get new telemetry readings since a specific timestamp (for SSE)
     */
    public List<Telemetry> getNewReadings(String deviceId, Instant since) {
        validateDeviceId(deviceId);
        
        if (since == null) {
            since = telemetryDAO.getCurrentDbInstant().minus(1, ChronoUnit.MINUTES);
        }
        
        return telemetryDAO.fetchNewerThan(deviceId, since);
    }
    
    /**
     * Test database connectivity
     */
    public boolean isHealthy() {
        try {
            return telemetryDAO.testConnection();
        } catch (Exception e) {
            logger.error("Health check failed", e);
            return false;
        }
    }

    /**
     * Expose current DB UTC time for callers that need consistent time source
     */
    public Instant getDatabaseNow() {
        return telemetryDAO.getCurrentDbInstant();
    }
    
    /**
     * Get count of recent records for monitoring
     */
    public long getRecentRecordCount(String deviceId) {
        validateDeviceId(deviceId);
        return telemetryDAO.countRecentRecords(deviceId);
    }
    
    /**
     * Validate device ID
     */
    private void validateDeviceId(String deviceId) {
        if (deviceId == null || deviceId.trim().isEmpty()) {
            throw new IllegalArgumentException("Device ID cannot be null or empty");
        }
        
        // Basic validation - alphanumeric, hyphens, underscores only
        if (!deviceId.matches("^[a-zA-Z0-9_-]+$")) {
            throw new IllegalArgumentException("Invalid device ID format");
        }
        
        if (deviceId.length() > 64) {
            throw new IllegalArgumentException("Device ID too long (max 64 characters)");
        }
    }
    
    /**
     * Validate time range
     */
    private void validateTimeRange(Instant from, Instant to) {
        if (from != null && to != null) {
            if (from.isAfter(to)) {
                throw new IllegalArgumentException("Start time cannot be after end time");
            }
            
            // Prevent queries for too large time ranges (max 30 days)
            long daysBetween = ChronoUnit.DAYS.between(from, to);
            if (daysBetween > 30) {
                throw new IllegalArgumentException("Time range too large (max 30 days)");
            }
        }
        
        // Prevent queries too far in the future
        Instant now = telemetryDAO.getCurrentDbInstant();
        if (from != null && from.isAfter(now.plus(1, ChronoUnit.HOURS))) {
            throw new IllegalArgumentException("Start time cannot be more than 1 hour in the future");
        }
        if (to != null && to.isAfter(now.plus(1, ChronoUnit.HOURS))) {
            throw new IllegalArgumentException("End time cannot be more than 1 hour in the future");
        }
    }
    
    /**
     * Validate and normalize bucket size
     */
    private String validateAndNormalizeBucket(String bucket) {
        if (bucket == null || bucket.trim().isEmpty()) {
            return "5m"; // Default bucket
        }
        
        bucket = bucket.trim().toLowerCase();
        
        if (!VALID_BUCKETS.contains(bucket)) {
            logger.warn("Invalid bucket size: {}, using default: 5m", bucket);
            return "5m";
        }
        
        return bucket;
    }
    
    /**
     * Parse ISO 8601 timestamp string
     */
    public static Instant parseTimestamp(String timestampStr) {
        if (timestampStr == null || timestampStr.trim().isEmpty()) {
            return null;
        }
        
        try {
            return Instant.parse(timestampStr.trim());
        } catch (Exception e) {
            throw new IllegalArgumentException("Invalid timestamp format. Use ISO 8601 format (e.g., 2025-10-29T06:00:00Z)");
        }
    }
    
    /**
     * Get default time range for quick filters
     */
    public static class TimeRange {
        public final Instant from;
        public final Instant to;
        
        public TimeRange(Instant from, Instant to) {
            this.from = from;
            this.to = to;
        }
    }
    
    /**
     * Get predefined time ranges for quick filters
     */
    public static TimeRange getQuickTimeRange(String range) {
        // Using DB time for consistency
        Instant now = new TelemetryDAO().getCurrentDbInstant();
        
        return switch (range.toLowerCase()) {
            case "1h" -> new TimeRange(now.minus(1, ChronoUnit.HOURS), now);
            case "6h" -> new TimeRange(now.minus(6, ChronoUnit.HOURS), now);
            case "24h" -> new TimeRange(now.minus(24, ChronoUnit.HOURS), now);
            case "7d" -> new TimeRange(now.minus(7, ChronoUnit.DAYS), now);
            default -> new TimeRange(now.minus(6, ChronoUnit.HOURS), now); // Default to 6h
        };
    }
}


