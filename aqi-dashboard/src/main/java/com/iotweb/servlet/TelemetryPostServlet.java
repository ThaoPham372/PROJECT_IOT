package com.iotweb.servlet;

import com.google.gson.JsonObject;
import com.google.gson.JsonParser;
import com.iotweb.dao.TelemetryDAO;
import com.iotweb.model.Telemetry;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.io.BufferedReader;
import java.time.Instant;
import java.sql.SQLException;

/**
 * REST API servlet for accepting telemetry data from devices
 * Endpoint: POST /api/telemetry
 */
@WebServlet(name = "TelemetryPostServlet", urlPatterns = "/api/telemetry")
public class TelemetryPostServlet extends HttpServlet {
    private static final Logger logger = LoggerFactory.getLogger(TelemetryPostServlet.class);
    
    @Override
    protected void doOptions(HttpServletRequest request, HttpServletResponse response) throws IOException {
        response.setHeader("Access-Control-Allow-Origin", "*");
        response.setHeader("Access-Control-Allow-Headers", "Content-Type");
        response.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");
        response.setStatus(HttpServletResponse.SC_NO_CONTENT);
    }

    private TelemetryDAO telemetryDAO;
    
    @Override
    public void init() throws ServletException {
        super.init();
        
        try {
            this.telemetryDAO = new TelemetryDAO();
            
            logger.info("TelemetryPostServlet initialized successfully");
        } catch (Exception e) {
            logger.error("Failed to initialize TelemetryPostServlet", e);
            throw new ServletException("Initialization failed", e);
        }
    }
    
    @Override
    protected void doPost(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        // CORS headers
        response.setHeader("Access-Control-Allow-Origin", "*");
        response.setHeader("Access-Control-Allow-Headers", "Content-Type");
        response.setHeader("Access-Control-Allow-Methods", "POST, OPTIONS");

        // Check Content-Type
        String contentType = request.getContentType();
        if (contentType == null || !contentType.contains("application/json")) {
            sendErrorResponse(response, HttpServletResponse.SC_UNSUPPORTED_MEDIA_TYPE, 
                            "Content-Type must be application/json");
            return;
        }
        
        response.setCharacterEncoding("UTF-8");
        
        try {
            // Read JSON body
            BufferedReader reader = request.getReader();
            StringBuilder jsonBody = new StringBuilder();
            String line;
            while ((line = reader.readLine()) != null) {
                jsonBody.append(line);
            }
            
            JsonObject json = JsonParser.parseString(jsonBody.toString()).getAsJsonObject();
            
            // Validate required fields
            if (!json.has("deviceId") || json.get("deviceId").isJsonNull()) {
                sendErrorResponse(response, HttpServletResponse.SC_BAD_REQUEST, 
                                "Missing required field: deviceId");
                return;
            }
            
            String deviceId = json.get("deviceId").getAsString().trim();
            if (deviceId.isEmpty()) {
                sendErrorResponse(response, HttpServletResponse.SC_BAD_REQUEST, 
                                "deviceId cannot be empty");
                return;
            }
            
            // Parse timestamp (optional, use DB time if not provided)
            Instant timestamp;
            if (json.has("timestamp") && !json.get("timestamp").isJsonNull()) {
                try {
                    timestamp = Instant.parse(json.get("timestamp").getAsString());
                } catch (Exception e) {
                    sendErrorResponse(response, HttpServletResponse.SC_BAD_REQUEST, 
                                    "Invalid timestamp format. Use ISO 8601 format (e.g., 2025-10-29T03:15:00Z)");
                    return;
                }
            } else {
                timestamp = telemetryDAO.getCurrentDbInstant();
            }
            
            // Parse metrics (all optional, but at least one must be present)
            Double temperature = json.has("temperature") && !json.get("temperature").isJsonNull() 
                    ? json.get("temperature").getAsDouble() : null;
            Double humidity = json.has("humidity") && !json.get("humidity").isJsonNull() 
                    ? json.get("humidity").getAsDouble() : null;
            Double pm25 = json.has("pm25") && !json.get("pm25").isJsonNull() 
                    ? json.get("pm25").getAsDouble() : null;
            Integer aqi = json.has("aqi") && !json.get("aqi").isJsonNull() 
                    ? json.get("aqi").getAsInt() : null;
            
            // Validate at least one metric is present
            if (temperature == null && humidity == null && pm25 == null && aqi == null) {
                sendErrorResponse(response, HttpServletResponse.SC_BAD_REQUEST, 
                                "At least one metric must be provided (temperature, humidity, pm25, or aqi)");
                return;
            }
            
            // Insert into database
            logger.info("Attempting to insert telemetry for device: {} with timestamp: {}, temp: {}, hum: {}, pm25: {}, aqi: {}", 
                       deviceId, timestamp, temperature, humidity, pm25, aqi);
            
            Telemetry insertedTelemetry;
            try {
                insertedTelemetry = telemetryDAO.insertTelemetry(
                    deviceId, timestamp, temperature, humidity, pm25, aqi);
                logger.info("Successfully inserted telemetry for device: {}, returned deviceId: {}", 
                           deviceId, insertedTelemetry.getDeviceId());
            } catch (SQLException e) {
                logger.error("Database error inserting telemetry for device: {}", deviceId, e);
                sendErrorResponse(response, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, 
                                "Database error: " + e.getMessage());
                return;
            }
            
            // Broadcast to SSE clients using original deviceId (for matching connections)
            // Note: insertedTelemetry.deviceId contains numeric ID, but we use original deviceId for matching
            logger.info("Broadcasting telemetry to SSE clients for device: {}", deviceId);
            SseStreamServlet.broadcastToDevice(deviceId, insertedTelemetry);
            
            // Return 204 No Content on success
            response.setStatus(HttpServletResponse.SC_NO_CONTENT);
            response.setContentLength(0);
            
            logger.info("Telemetry inserted and broadcast successfully for device: {}", deviceId);
            
        } catch (Exception e) {
            logger.error("Error processing telemetry POST request", e);
            sendErrorResponse(response, HttpServletResponse.SC_INTERNAL_SERVER_ERROR, 
                            "Internal server error");
        }
    }
    
    /**
     * Send JSON error response
     */
    private void sendErrorResponse(HttpServletResponse response, int statusCode, String message) 
            throws IOException {
        response.setStatus(statusCode);
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        
        String errorJson = String.format(
                "{\"error\":\"%s\"}", 
                escapeJson(message)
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

