package com.iotweb.servlet;

import java.io.BufferedReader;
import java.io.IOException;
import java.io.PrintWriter;

import com.google.gson.Gson;
import com.google.gson.JsonObject;
import com.iotweb.model.SensorReading;
import com.iotweb.store.InMemoryReadingStore;

import jakarta.servlet.ServletConfig;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;

@WebServlet(name = "ReceiveDataServlet", urlPatterns = "/api/data")
public class ReceiveDataServlet extends HttpServlet {
  private transient InMemoryReadingStore store;
  private final Gson gson = new Gson();

  @Override
  public void init(ServletConfig config) throws ServletException {
    super.init(config);
    Object shared = getServletContext().getAttribute("readingStore");
    if (shared instanceof InMemoryReadingStore) {
      store = (InMemoryReadingStore) shared;
    } else {
      store = new InMemoryReadingStore(500);
      getServletContext().setAttribute("readingStore", store);
    }
  }

  @Override
  protected void doPost(HttpServletRequest req, HttpServletResponse resp) throws IOException {
    resp.setContentType("application/json");
    try (BufferedReader reader = req.getReader(); PrintWriter out = resp.getWriter()) {
      JsonObject body = gson.fromJson(reader, JsonObject.class);
      if (body == null) {
        resp.setStatus(HttpServletResponse.SC_BAD_REQUEST);
        out.write("{\"error\":\"Invalid JSON\"}");
        return;
      }

      Double aqi = getAsDouble(body, "aqi");
      Double temp = getAsDouble(body, "temperature");
      Double humidity = getAsDouble(body, "humidity");
      Boolean fanOn = getAsBoolean(body, "fanOn");
      Double threshold = getAsDouble(body, "threshold");

      if (aqi == null || temp == null || humidity == null || fanOn == null) {
        resp.setStatus(HttpServletResponse.SC_BAD_REQUEST);
        out.write("{\"error\":\"Missing required fields: aqi, temperature, humidity, fanOn\"}");
        return;
      }

      boolean alert = threshold != null ? aqi > threshold : aqi > 100.0;
      SensorReading reading = InMemoryReadingStore.of(aqi, temp, humidity, fanOn, alert);
      store.add(reading);

      resp.setStatus(HttpServletResponse.SC_OK);
      out.write(gson.toJson(reading));
    } catch (Exception e) {
      resp.setStatus(HttpServletResponse.SC_BAD_REQUEST);
      resp.getWriter().write("{\"error\":\"" + e.getMessage() + "\"}");
    }
  }

  private static Double getAsDouble(JsonObject obj, String key) {
    if (!obj.has(key) || obj.get(key).isJsonNull())
      return null;
    try {
      return obj.get(key).getAsDouble();
    } catch (Exception e) {
      return null;
    }
  }

  private static Boolean getAsBoolean(JsonObject obj, String key) {
    if (!obj.has(key) || obj.get(key).isJsonNull())
      return null;
    try {
      return obj.get(key).getAsBoolean();
    } catch (Exception e) {
      return null;
    }
  }
}


