package com.iotweb.model;

import java.time.Instant;
import java.util.List;

/**
 * Response DTO for telemetry series API
 */
public class TelemetrySeriesResponse {
    private String deviceId;
    private Instant from;
    private Instant to;
    private String bucket;
    private List<TelemetryDataPoint> series;

    public TelemetrySeriesResponse() {}

    public TelemetrySeriesResponse(String deviceId, Instant from, Instant to, 
                                  String bucket, List<TelemetryDataPoint> series) {
        this.deviceId = deviceId;
        this.from = from;
        this.to = to;
        this.bucket = bucket;
        this.series = series;
    }

    // Getters and Setters
    public String getDeviceId() {
        return deviceId;
    }

    public void setDeviceId(String deviceId) {
        this.deviceId = deviceId;
    }

    public Instant getFrom() {
        return from;
    }

    public void setFrom(Instant from) {
        this.from = from;
    }

    public Instant getTo() {
        return to;
    }

    public void setTo(Instant to) {
        this.to = to;
    }

    public String getBucket() {
        return bucket;
    }

    public void setBucket(String bucket) {
        this.bucket = bucket;
    }

    public List<TelemetryDataPoint> getSeries() {
        return series;
    }

    public void setSeries(List<TelemetryDataPoint> series) {
        this.series = series;
    }

    /**
     * Individual data point in the time series
     */
    public static class TelemetryDataPoint {
        private Instant ts;
        private Integer aqi;
        private Double pm25;
        private Double temperature;
        private Double humidity;

        public TelemetryDataPoint() {}

        public TelemetryDataPoint(Instant ts, Integer aqi, Double pm25, 
                                 Double temperature, Double humidity) {
            this.ts = ts;
            this.aqi = aqi;
            this.pm25 = pm25;
            this.temperature = temperature;
            this.humidity = humidity;
        }

        // Getters and Setters
        public Instant getTs() {
            return ts;
        }

        public void setTs(Instant ts) {
            this.ts = ts;
        }

        public Integer getAqi() {
            return aqi;
        }

        public void setAqi(Integer aqi) {
            this.aqi = aqi;
        }

        public Double getPm25() {
            return pm25;
        }

        public void setPm25(Double pm25) {
            this.pm25 = pm25;
        }

        public Double getTemperature() {
            return temperature;
        }

        public void setTemperature(Double temperature) {
            this.temperature = temperature;
        }

        public Double getHumidity() {
            return humidity;
        }

        public void setHumidity(Double humidity) {
            this.humidity = humidity;
        }
    }
}


