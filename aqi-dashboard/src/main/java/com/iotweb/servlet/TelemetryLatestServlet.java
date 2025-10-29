package com.iotweb.servlet;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.iotweb.config.DatabaseConfig;
import com.iotweb.model.Telemetry;
import com.iotweb.service.TelemetryService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Instant;
import com.google.gson.JsonObject;

/**
 * REST API servlet for latest telemetry reading
 * Endpoint: GET /api/latest?deviceId=...
 */
@WebServlet(name = "TelemetryLatestServlet", urlPatterns = "/api/latest")
public class TelemetryLatestServlet extends HttpServlet {
    private static final Logger logger = LoggerFactory.getLogger(TelemetryLatestServlet.class);
    
    private TelemetryService telemetryService;
    private Gson gson;
    
    @Override
    public void init() throws ServletException {
        super.init();
        
        try {
            this.telemetryService = new TelemetryService();
            this.gson = new GsonBuilder()
                    .setDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'")
                    .create();
            
            logger.info("TelemetryLatestServlet initialized successfully");
        } catch (Exception e) {
            logger.error("Failed to initialize TelemetryLatestServlet", e);
            throw new ServletException("Initialization failed", e);
        }
    }
    
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        // Set response headers
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        
        // Enable CORS
        response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
        response.setHeader("Pragma", "no-cache");
        response.setHeader("Expires", "0");
        
        try {
            // Get device ID
            String deviceId = getDeviceIdParameter(request);
            
            logger.debug("API request - deviceId: {}", deviceId);
            
            // Get latest reading
            Telemetry latest = telemetryService.getLatestReading(deviceId);
            
            if (latest == null) {
                sendErrorResponse(response, HttpServletResponse.SC_NOT_FOUND, 
                                "No data found for device: " + deviceId);
                return;
            }
            
            // Build response JSON in required format: {ts, aqi, pm25, temperature, humidity}
            JsonObject json = new JsonObject();
            json.addProperty("ts", latest.getTimestamp() != null ? latest.getTimestamp().toString() : null);
            json.addProperty("aqi", latest.getAqi());
            json.addProperty("pm25", latest.getPm25());
            json.addProperty("temperature", latest.getTemperature());
            json.addProperty("humidity", latest.getHumidity());
            
            // Write JSON response
            response.setStatus(HttpServletResponse.SC_OK);
            response.getWriter().write(gson.toJson(json));
            
        } catch (IllegalArgumentException e) {
            logger.warn("Bad request: {}", e.getMessage());
            sendErrorResponse(response, HttpServletResponse.SC_BAD_REQUEST, 
                            "Invalid request: " + e.getMessage());
            
        } catch (Exception e) {
            logger.error("Internal server error in TelemetryLatestServlet", e);
            sendErrorResponse(response, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, 
                            "Internal server error");
        }
    }
    
    /**
     * Get device ID from request parameters with fallback to default
     */
    private String getDeviceIdParameter(HttpServletRequest request) {
        String deviceId = request.getParameter("deviceId");
        
        if (deviceId == null || deviceId.trim().isEmpty()) {
            deviceId = DatabaseConfig.getDefaultDeviceId();
            logger.debug("Using default device ID: {}", deviceId);
        }
        
        return deviceId.trim();
    }
    
    /**
     * Send JSON error response
     */
    private void sendErrorResponse(HttpServletResponse response, int statusCode, String message) 
            throws IOException {
        response.setStatus(statusCode);
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        
        Instant ts = (telemetryService != null) ? telemetryService.getDatabaseNow() : Instant.now();
        String errorJson = String.format(
                "{\"error\":\"%s\",\"timestamp\":\"%s\"}", 
                escapeJson(message),
                ts.toString()
        );
        
        response.getWriter().write(errorJson);
    }
    
    /**
     * Escape JSON string
     */
    private String escapeJson(String str) {
        if (str == null) return "";
        return str.replace("\\", "\\\\")
                  .replace("\"", "\\\"")
                  .replace("\n", "\\n")
                  .replace("\r", "\\r")
                  .replace("\t", "\\t");
    }
}

