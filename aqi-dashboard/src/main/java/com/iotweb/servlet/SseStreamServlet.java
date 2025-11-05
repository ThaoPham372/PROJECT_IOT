package com.iotweb.servlet;

import com.google.gson.Gson;
import com.google.gson.GsonBuilder;
import com.iotweb.config.DatabaseConfig;
import com.iotweb.model.Telemetry;
import com.iotweb.service.TelemetryService;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

import jakarta.servlet.AsyncContext;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.io.PrintWriter;
import java.time.Instant;
import java.util.List;
import java.util.concurrent.ConcurrentHashMap;
import java.util.concurrent.Executors;
import java.util.concurrent.ScheduledExecutorService;
import java.util.concurrent.TimeUnit;
import com.google.gson.JsonObject;

/**
 * Server-Sent Events servlet for real-time telemetry updates
 * Endpoint: GET /sse/stream?deviceId=...
 */
@WebServlet(name = "SseStreamServlet", urlPatterns = "/sse/stream", asyncSupported = true)
public class SseStreamServlet extends HttpServlet {
    private static final Logger logger = LoggerFactory.getLogger(SseStreamServlet.class);
    
    private TelemetryService telemetryService;
    private Gson gson;
    private ScheduledExecutorService scheduler;
    
    // Track active SSE connections
    private final ConcurrentHashMap<String, SseConnection> activeConnections = new ConcurrentHashMap<>();
    
    // Static reference for broadcasting from other servlets
    private static SseStreamServlet instance;
    
    @Override
    public void init() throws ServletException {
        super.init();
        
        try {
            this.telemetryService = new TelemetryService();
            this.gson = new GsonBuilder()
                    .setDateFormat("yyyy-MM-dd'T'HH:mm:ss'Z'")
                    .create();
            
            // Initialize scheduler for polling database
            int pollSeconds = DatabaseConfig.getSsePollSeconds();
            this.scheduler = Executors.newScheduledThreadPool(2);
            
            // Start polling task
            scheduler.scheduleAtFixedRate(this::pollAndBroadcast, 
                    pollSeconds, pollSeconds, TimeUnit.SECONDS);
            
            logger.info("SseStreamServlet initialized with {}s polling interval", pollSeconds);
            
            // Set static instance for broadcasting
            instance = this;
            
        } catch (Exception e) {
            logger.error("Failed to initialize SseStreamServlet", e);
            throw new ServletException("Initialization failed", e);
        }
    }
    
    /**
     * Broadcast telemetry data to all SSE clients for a specific device
     * Called from TelemetryPostServlet when new data is inserted
     */
    public static void broadcastToDevice(String deviceId, Telemetry telemetry) {
        if (instance == null) {
            logger.warn("SseStreamServlet not initialized, cannot broadcast");
            return;
        }
        
        instance.broadcastToDeviceInternal(deviceId, telemetry);
    }
    
    /**
     * Internal broadcast method
     */
    private void broadcastToDeviceInternal(String deviceId, Telemetry telemetry) {
        if (activeConnections.isEmpty()) {
            return;
        }
        
        // Build JSON matching required format: {ts, aqi, pm25, temperature, humidity}
        JsonObject json = new JsonObject();
        json.addProperty("ts", telemetry.getTimestamp() != null ? telemetry.getTimestamp().toString() : null);
        json.addProperty("aqi", telemetry.getAqi() != null ? telemetry.getAqi() : null);
        json.addProperty("pm25", telemetry.getPm25() != null ? telemetry.getPm25() : null);
        json.addProperty("temperature", telemetry.getTemperature() != null ? telemetry.getTemperature() : null);
        json.addProperty("humidity", telemetry.getHumidity() != null ? telemetry.getHumidity() : null);
        
        String jsonStr = gson.toJson(json);
        
        // Find all connections for this device
        // Match by exact string or by resolving both to the same DeviceID
        List<SseConnection> deviceConnections = activeConnections.values().stream()
                .filter(conn -> {
                    // Exact match
                    if (conn.deviceId.equals(deviceId)) {
                        return true;
                    }
                    // Try numeric comparison if both are numeric
                    try {
                        int connId = Integer.parseInt(conn.deviceId);
                        int broadcastId = Integer.parseInt(deviceId);
                        return connId == broadcastId;
                    } catch (NumberFormatException e) {
                        // Not numeric, only exact match works
                        return false;
                    }
                })
                .collect(java.util.stream.Collectors.toList());
        
        if (deviceConnections.isEmpty()) {
            logger.debug("No active SSE connections for device: {}", deviceId);
            return;
        }
        
        logger.debug("Broadcasting to {} connections for device: {}", deviceConnections.size(), deviceId);
        
        // Broadcast to all connections
        deviceConnections.removeIf(conn -> {
            try {
                sendSseEvent(conn.writer, "data", jsonStr);
                conn.lastTimestamp = telemetry.getTimestamp();
                return false; // Keep connection
            } catch (Exception e) {
                logger.debug("Failed to send to connection {}: {}", conn.id, e.getMessage());
                try {
                    conn.asyncContext.complete();
                } catch (Exception ex) {
                    // Ignore
                }
                return true; // Remove connection
            }
        });
    }
    
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        // Parse device ID
        String deviceId = getDeviceIdParameter(request);
        String connectionId = generateConnectionId(request, deviceId);
        
        logger.debug("New SSE connection for device: {} (connectionId: {})", deviceId, connectionId);
        
        // Set SSE headers
        response.setContentType("text/event-stream");
        response.setCharacterEncoding("UTF-8");
        response.setHeader("Cache-Control", "no-cache");
        response.setHeader("Connection", "keep-alive");
        response.setHeader("Access-Control-Allow-Origin", "*");
        response.setHeader("Access-Control-Allow-Headers", "Cache-Control");
        
        // Start async processing
        AsyncContext asyncContext = request.startAsync();
        asyncContext.setTimeout(300000); // 5 minutes timeout
        
        try {
            PrintWriter writer = response.getWriter();
            
            // Send initial connection message
            sendSseEvent(writer, "connected", 
                    "{\"message\":\"Connected to telemetry stream\",\"deviceId\":\"" + deviceId + "\"}");
            
            // Create and register connection
            SseConnection connection = new SseConnection(connectionId, deviceId, asyncContext, writer);
            activeConnections.put(connectionId, connection);
            
            // Set timeout listener
            asyncContext.addListener(new jakarta.servlet.AsyncListener() {
                @Override
                public void onComplete(jakarta.servlet.AsyncEvent event) {
                    logger.debug("SSE connection completed: {}", connectionId);
                    activeConnections.remove(connectionId);
                }
                
                @Override
                public void onTimeout(jakarta.servlet.AsyncEvent event) {
                    logger.debug("SSE connection timeout: {}", connectionId);
                    activeConnections.remove(connectionId);
                    asyncContext.complete();
                }
                
                @Override
                public void onError(jakarta.servlet.AsyncEvent event) {
                    logger.debug("SSE connection error: {}", connectionId);
                    activeConnections.remove(connectionId);
                }
                
                @Override
                public void onStartAsync(jakarta.servlet.AsyncEvent event) {
                    // No action needed
                }
            });
            
            logger.info("SSE connection established: {} (total connections: {})", 
                       connectionId, activeConnections.size());
            
        } catch (Exception e) {
            logger.error("Error setting up SSE connection for device: {}", deviceId, e);
            asyncContext.complete();
        }
    }
    
    /**
     * Poll database and broadcast new data to connected clients
     */
    private void pollAndBroadcast() {
        if (activeConnections.isEmpty()) {
            return; // No active connections
        }
        
        logger.debug("Polling for new telemetry data ({} active connections)", 
                    activeConnections.size());
        
        // Group connections by device ID for efficient querying
        activeConnections.values().stream()
                .collect(java.util.stream.Collectors.groupingBy(conn -> conn.deviceId))
                .forEach(this::pollAndBroadcastForDevice);
    }
    
    /**
     * Poll and broadcast for a specific device
     */
    private void pollAndBroadcastForDevice(String deviceId, List<SseConnection> connections) {
        try {
            // Find the latest timestamp we've seen for this device
            Instant since = connections.stream()
                    .map(conn -> conn.lastTimestamp)
                    .filter(ts -> ts != null)
                    .max(Instant::compareTo)
                    .orElse(telemetryService.getDatabaseNow().minusSeconds(60)); // Default to 1 minute ago (DB time)
            
            // Fetch new readings
            List<Telemetry> newReadings = telemetryService.getNewReadings(deviceId, since);
            
            if (!newReadings.isEmpty()) {
                logger.debug("Found {} new readings for device: {}", newReadings.size(), deviceId);
                
                // Broadcast to all connections for this device
                for (Telemetry reading : newReadings) {
                    // Build JSON matching required format: {ts, aqi, pm25, temperature, humidity}
                    // Same format as broadcastToDeviceInternal() for consistency
                    JsonObject json = new JsonObject();
                    json.addProperty("ts", reading.getTimestamp() != null ? reading.getTimestamp().toString() : null);
                    json.addProperty("aqi", reading.getAqi() != null ? reading.getAqi() : null);
                    json.addProperty("pm25", reading.getPm25() != null ? reading.getPm25() : null);
                    json.addProperty("temperature", reading.getTemperature() != null ? reading.getTemperature() : null);
                    json.addProperty("humidity", reading.getHumidity() != null ? reading.getHumidity() : null);
                    
                    String data = gson.toJson(json);
                    
                    connections.removeIf(conn -> {
                        try {
                            sendSseEvent(conn.writer, "data", data);
                            conn.lastTimestamp = reading.getTimestamp();
                            return false; // Keep connection
                        } catch (Exception e) {
                            logger.debug("Failed to send to connection {}: {}", conn.id, e.getMessage());
                            try {
                                conn.asyncContext.complete();
                            } catch (Exception ex) {
                                // Ignore
                            }
                            return true; // Remove connection
                        }
                    });
                }
            }
            
        } catch (Exception e) {
            logger.error("Error polling telemetry for device: {}", deviceId, e);
        }
    }
    
    /**
     * Send SSE event to client
     */
    private void sendSseEvent(PrintWriter writer, String event, String data) throws IOException {
        writer.printf("event: %s%n", event);
        writer.printf("data: %s%n%n", data);
        writer.flush();
    }
    
    /**
     * Get device ID from request parameters
     */
    private String getDeviceIdParameter(HttpServletRequest request) {
        String deviceId = request.getParameter("deviceId");
        
        if (deviceId == null || deviceId.trim().isEmpty()) {
            deviceId = DatabaseConfig.getDefaultDeviceId();
        }
        
        return deviceId.trim();
    }
    
    /**
     * Generate unique connection ID
     */
    private String generateConnectionId(HttpServletRequest request, String deviceId) {
        return String.format("%s_%s_%d", 
                deviceId, 
                request.getRemoteAddr(), 
                System.currentTimeMillis());
    }
    
    @Override
    public void destroy() {
        logger.info("Shutting down SseStreamServlet");
        
        // Close all active connections
        activeConnections.values().forEach(conn -> {
            try {
                conn.asyncContext.complete();
            } catch (Exception e) {
                // Ignore
            }
        });
        activeConnections.clear();
        
        // Shutdown scheduler
        if (scheduler != null && !scheduler.isShutdown()) {
            scheduler.shutdown();
            try {
                if (!scheduler.awaitTermination(5, TimeUnit.SECONDS)) {
                    scheduler.shutdownNow();
                }
            } catch (InterruptedException e) {
                scheduler.shutdownNow();
                Thread.currentThread().interrupt();
            }
        }
        
        logger.info("SseStreamServlet destroyed");
        super.destroy();
    }
    
    /**
     * Represents an active SSE connection
     */
    private static class SseConnection {
        final String id;
        final String deviceId;
        final AsyncContext asyncContext;
        final PrintWriter writer;
        volatile Instant lastTimestamp;
        
        SseConnection(String id, String deviceId, AsyncContext asyncContext, PrintWriter writer) {
            this.id = id;
            this.deviceId = deviceId;
            this.asyncContext = asyncContext;
            this.writer = writer;
            this.lastTimestamp = new com.iotweb.dao.TelemetryDAO().getCurrentDbInstant();
        }
    }
}
