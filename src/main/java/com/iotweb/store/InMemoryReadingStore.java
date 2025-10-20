package com.iotweb.store;

import java.time.Instant;
import java.util.ArrayDeque;
import java.util.ArrayList;
import java.util.Deque;
import java.util.List;

import com.iotweb.model.SensorReading;

public class InMemoryReadingStore {
  private final Deque<SensorReading> buffer;
  private final int capacity;

  public InMemoryReadingStore(int capacity) {
    this.capacity = capacity;
    this.buffer = new ArrayDeque<>(capacity);
  }

  public synchronized void add(SensorReading reading) {
    if (buffer.size() == capacity) {
      buffer.removeFirst();
    }
    buffer.addLast(reading);
  }

  public synchronized List<SensorReading> getAll() {
    return new ArrayList<>(buffer);
  }

  public synchronized SensorReading getLatest() {
    return buffer.peekLast();
  }

  public static SensorReading of(double aqi, double tempC, double humidity, boolean fanOn, boolean alert) {
    return new SensorReading(Instant.now(), aqi, tempC, humidity, fanOn, alert);
  }
}


