package com.iotweb.servlet;

import com.iotweb.model.Telemetry;
import com.iotweb.model.TelemetrySeriesResponse;
import com.iotweb.service.TelemetryService;
import jakarta.servlet.RequestDispatcher;
import jakarta.servlet.ServletException;
import jakarta.servlet.annotation.WebServlet;
import jakarta.servlet.http.HttpServlet;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import java.io.IOException;
import java.time.Instant;
import java.time.temporal.ChronoUnit;

/**
 * Dashboard servlet that serves the main JSP page with data
 */
@WebServlet(name = "DashboardServlet", urlPatterns = "/dashboard")
public class DashboardServlet extends HttpServlet {
    
    private TelemetryService telemetryService;
    
    @Override
    public void init() throws ServletException {
        super.init();
        try {
            // Ensure driver is loaded
            Class.forName("com.microsoft.sqlserver.jdbc.SQLServerDriver");
            this.telemetryService = new TelemetryService();
            System.out.println("✅ Dashboard servlet initialized successfully");
        } catch (Exception e) {
            System.err.println("❌ Dashboard servlet initialization failed: " + e.getMessage());
            throw new ServletException("Initialization failed", e);
        }
    }
    
    @Override
    protected void doGet(HttpServletRequest request, HttpServletResponse response) 
            throws ServletException, IOException {
        
        try {
            // Single-device mode: use configured default device ID
            String deviceId = com.iotweb.config.DatabaseConfig.getDefaultDeviceId();
            
            // Get time range (last 6 hours) using DB time
            Instant now = telemetryService.getDatabaseNow();
            Instant from = now.minus(6, ChronoUnit.HOURS);
            
            // Initialize default values
            Telemetry latestReading = null;
            TelemetrySeriesResponse seriesData = null;
            int totalPoints = 0;
            
            try {
                // Fetch latest reading
                latestReading = telemetryService.getLatestReading(deviceId);
                System.out.println("Latest reading: " + (latestReading != null ? "Found" : "Not found"));
                
                // Fetch time series data
                seriesData = telemetryService.getTimeSeries(deviceId, from, now, "5m");
                totalPoints = seriesData != null ? seriesData.getSeries().size() : 0;
                System.out.println("Series data points: " + totalPoints);
                
            } catch (Exception e) {
                System.err.println("❌ Error fetching data: " + e.getMessage());
                e.printStackTrace();
                // Continue with null values - don't fail completely
            }
            
            // Set attributes for JSP
            request.setAttribute("deviceId", deviceId);
            request.setAttribute("latestReading", latestReading);
            request.setAttribute("seriesData", seriesData);
            request.setAttribute("from", from);
            request.setAttribute("to", now);
            request.setAttribute("totalPoints", totalPoints);
            
            // Forward to dashboard JSP
            RequestDispatcher dispatcher = request.getRequestDispatcher("/WEB-INF/views/dashboard.jsp");
            dispatcher.forward(request, response);
            
        } catch (Exception e) {
            System.err.println("❌ Error in dashboard servlet: " + e.getMessage());
            e.printStackTrace();
            
            // Set error attributes
            request.setAttribute("error", e.getMessage());
            RequestDispatcher dispatcher = request.getRequestDispatcher("/WEB-INF/views/error.jsp");
            dispatcher.forward(request, response);
        }
    }
}
