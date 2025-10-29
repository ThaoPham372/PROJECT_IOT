package com.iotweb.model;

import java.time.Instant;
import java.util.Objects;

/**
 * Telemetry data model representing IoT sensor readings
 */
public class Telemetry {
    private Long id;
    private String deviceId;
    private Instant timestamp;
    private Double humidity;
    private Double temperature;
    private Integer aqi;
    private Double pm25;

    // Default constructor
    public Telemetry() {}

    // Constructor for API responses (without ID)
    public Telemetry(String deviceId, Instant timestamp, Double humidity, 
                    Double temperature, Integer aqi, Double pm25) {
        this.deviceId = deviceId;
        this.timestamp = timestamp;
        this.humidity = humidity;
        this.temperature = temperature;
        this.aqi = aqi;
        this.pm25 = pm25;
    }

    // Full constructor
    public Telemetry(Long id, String deviceId, Instant timestamp, Double humidity, 
                    Double temperature, Integer aqi, Double pm25) {
        this.id = id;
        this.deviceId = deviceId;
        this.timestamp = timestamp;
        this.humidity = humidity;
        this.temperature = temperature;
        this.aqi = aqi;
        this.pm25 = pm25;
    }

    // Getters and Setters
    public Long getId() {
        return id;
    }

    public void setId(Long id) {
        this.id = id;
    }

    public String getDeviceId() {
        return deviceId;
    }

    public void setDeviceId(String deviceId) {
        this.deviceId = deviceId;
    }

    public Instant getTimestamp() {
        return timestamp;
    }

    public void setTimestamp(Instant timestamp) {
        this.timestamp = timestamp;
    }

    public Double getHumidity() {
        return humidity;
    }

    public void setHumidity(Double humidity) {
        this.humidity = humidity;
    }

    public Double getTemperature() {
        return temperature;
    }

    public void setTemperature(Double temperature) {
        this.temperature = temperature;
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

    @Override
    public boolean equals(Object o) {
        if (this == o) return true;
        if (o == null || getClass() != o.getClass()) return false;
        Telemetry telemetry = (Telemetry) o;
        return Objects.equals(id, telemetry.id) &&
               Objects.equals(deviceId, telemetry.deviceId) &&
               Objects.equals(timestamp, telemetry.timestamp);
    }

    @Override
    public int hashCode() {
        return Objects.hash(id, deviceId, timestamp);
    }

    @Override
    public String toString() {
        return "Telemetry{" +
                "id=" + id +
                ", deviceId='" + deviceId + '\'' +
                ", timestamp=" + timestamp +
                ", humidity=" + humidity +
                ", temperature=" + temperature +
                ", aqi=" + aqi +
                ", pm25=" + pm25 +
                '}';
    }
}


