package com.iotweb.model;

import java.time.Instant;

public class SensorReading {
  private final Instant timestamp;
  private final double aqi;
  private final double temperatureC;
  private final double humidityPercent;
  private final boolean fanOn;
  private final boolean alert;

  public SensorReading(Instant timestamp, double aqi, double temperatureC, double humidityPercent, boolean fanOn,
      boolean alert) {
    this.timestamp = timestamp;
    this.aqi = aqi;
    this.temperatureC = temperatureC;
    this.humidityPercent = humidityPercent;
    this.fanOn = fanOn;
    this.alert = alert;
  }

  public Instant getTimestamp() {
    return timestamp;
  }

  public double getAqi() {
    return aqi;
  }

  public double getTemperatureC() {
    return temperatureC;
  }

  public double getHumidityPercent() {
    return humidityPercent;
  }

  public boolean isFanOn() {
    return fanOn;
  }

  public boolean isAlert() {
    return alert;
  }
}

