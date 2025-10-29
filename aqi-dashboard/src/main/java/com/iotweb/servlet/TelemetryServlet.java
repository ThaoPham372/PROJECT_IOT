package com.iotweb.servlet;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.iotweb.config.DatabaseConfig;
import com.iotweb.model.TelemetrySeriesResponse;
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

/**
 * REST API servlet for telemetry time series data
 * Endpoint: GET /api/series?deviceId=...&from=ISO8601&to=ISO8601&bucket=5m
 */
@WebServlet(name = "TelemetryServlet", urlPatterns = "/api/series")
public class TelemetryServlet extends HttpServlet {
    private static final Logger logger = LoggerFactory.getLogger(TelemetryServlet.class);
    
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
            
            logger.info("TelemetryServlet initialized successfully");
        } catch (Exception e) {
            logger.error("Failed to initialize TelemetryServlet", e);
            throw new ServletException("Initialization failed", e);
        }
    }
    
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        // Set response headers
        response.setContentType("application/json");
        response.setCharacterEncoding("UTF-8");
        
        // Enable CORS for same-origin requests
        response.setHeader("Cache-Control", "no-cache, no-store, must-revalidate");
        response.setHeader("Pragma", "no-cache");
        response.setHeader("Expires", "0");
        
        try {
            // Parse request parameters
            String deviceId = getDeviceIdParameter(request);
            Instant from = parseTimestampParameter(request, "from");
            Instant to = parseTimestampParameter(request, "to");
            String bucket = request.getParameter("bucket");
            
            logger.info("API request - deviceId: {}, from: {}, to: {}, bucket: {}", 
                        deviceId, from, to, bucket);
            
            // Get time series data
            TelemetrySeriesResponse seriesResponse = telemetryService.getTimeSeries(
                    deviceId, from, to, bucket);
            
            logger.info("Retrieved {} data points for device {}", 
                        seriesResponse.getSeries() != null ? seriesResponse.getSeries().size() : 0, 
                        deviceId);
            
            if (seriesResponse.getSeries() != null && !seriesResponse.getSeries().isEmpty()) {
                logger.info("First point: {}", seriesResponse.getSeries().get(0));
                logger.info("Last point: {}", seriesResponse.getSeries().get(seriesResponse.getSeries().size() - 1));
            } else {
                logger.warn("No data found for device {} in range {} to {}", deviceId, from, to);
            }
            
            // Write JSON response
            response.setStatus(HttpServletResponse.SC_OK);
            String jsonResponse = gson.toJson(seriesResponse);
            logger.debug("JSON response length: {} characters", jsonResponse.length());
            response.getWriter().write(jsonResponse);
            
        } catch (IllegalArgumentException e) {
            logger.warn("Bad request: {}", e.getMessage());
            sendErrorResponse(response, HttpServletResponse.SC_BAD_REQUEST, 
                            "Invalid request: " + e.getMessage());
            
        } catch (Exception e) {
            logger.error("Internal server error in TelemetryServlet", e);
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
     * Parse timestamp parameter from request
     */
    private Instant parseTimestampParameter(HttpServletRequest request, String paramName) {
        String timestampStr = request.getParameter(paramName);
        
        if (timestampStr == null || timestampStr.trim().isEmpty()) {
            return null;
        }
        
        try {
            return TelemetryService.parseTimestamp(timestampStr);
        } catch (IllegalArgumentException e) {
            throw new IllegalArgumentException("Invalid " + paramName + " parameter: " + e.getMessage());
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
        return str.replace("\"", "\\\"")
                  .replace("\n", "\\n")
                  .replace("\r", "\\r")
                  .replace("\t", "\\t");
    }
    
    @Override
    public void destroy() {
        logger.info("TelemetryServlet destroyed");
        super.destroy();
    }
}
