<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="com.iotweb.model.Telemetry" %>
<%@ page import="com.iotweb.model.TelemetrySeriesResponse" %>
<%@ page import="java.text.SimpleDateFormat" %>
<%@ page import="java.util.Date" %>
<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <title>IoT Telemetry Dashboard</title>
    <style>
        * {
            margin: 0;
            padding: 0;
            box-sizing: border-box;
        }
        
        body {
            font-family: 'Segoe UI', Tahoma, Geneva, Verdana, sans-serif;
            background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
            min-height: 100vh;
            color: #333;
        }
        
        .container {
            max-width: 1400px;
            margin: 0 auto;
            padding: 20px;
        }
        
        .header {
            text-align: center;
            color: white;
            margin-bottom: 30px;
        }
        
        .header h1 {
            font-size: 2.5rem;
            margin-bottom: 10px;
        }
        
        .header p {
            font-size: 1.1rem;
            opacity: 0.9;
        }
        
        .controls {
            background: white;
            border-radius: 12px;
            padding: 20px;
            margin-bottom: 20px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.1);
        }
        
        .time-filters {
            display: flex;
            gap: 10px;
            margin-bottom: 15px;
            flex-wrap: wrap;
        }
        
        .time-filter-btn {
            padding: 8px 16px;
            border: 2px solid #667eea;
            background: white;
            color: #667eea;
            border-radius: 20px;
            cursor: pointer;
            transition: all 0.3s;
            font-size: 0.9rem;
        }
        
        .time-filter-btn:hover,
        .time-filter-btn.active {
            background: #667eea;
            color: white;
        }
        
        .custom-range {
            display: flex;
            gap: 10px;
            align-items: center;
            flex-wrap: wrap;
        }
        
        .custom-range input {
            padding: 8px 12px;
            border: 1px solid #ddd;
            border-radius: 6px;
            font-size: 0.9rem;
        }
        
        .apply-btn {
            padding: 8px 20px;
            background: #28a745;
            color: white;
            border: none;
            border-radius: 6px;
            cursor: pointer;
            transition: background 0.3s;
        }
        
        .apply-btn:hover {
            background: #218838;
        }
        
        .kpi-cards {
            display: grid;
            grid-template-columns: repeat(auto-fit, minmax(280px, 1fr));
            gap: 20px;
            margin-bottom: 30px;
        }
        
        .kpi-card {
            background: white;
            border-radius: 12px;
            padding: 25px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.1);
            text-align: center;
            transition: transform 0.3s, box-shadow 0.3s;
            position: relative;
            overflow: hidden;
        }
        
        .kpi-card:hover {
            transform: translateY(-5px);
            box-shadow: 0 8px 30px rgba(0,0,0,0.15);
        }
        
        .kpi-card.enhanced {
            border-left: 5px solid;
        }
        
        .kpi-card.aqi-good { border-left-color: #00e676; }
        .kpi-card.aqi-moderate { border-left-color: #ffc107; }
        .kpi-card.aqi-unhealthy-sensitive { border-left-color: #ff9800; }
        .kpi-card.aqi-unhealthy { border-left-color: #ff5722; }
        .kpi-card.aqi-very-unhealthy { border-left-color: #9c27b0; }
        .kpi-card.aqi-hazardous { border-left-color: #7b1fa2; }
        
        .kpi-card.pm25-good { border-left-color: #00e676; }
        .kpi-card.pm25-moderate { border-left-color: #ffc107; }
        .kpi-card.pm25-unhealthy-sensitive { border-left-color: #ff9800; }
        .kpi-card.pm25-unhealthy { border-left-color: #ff5722; }
        .kpi-card.pm25-very-unhealthy { border-left-color: #9c27b0; }
        
        .kpi-card.temp-comfortable { border-left-color: #2196f3; }
        .kpi-card.temp-cool { border-left-color: #00bcd4; }
        .kpi-card.temp-warm { border-left-color: #ff9800; }
        .kpi-card.temp-hot { border-left-color: #f44336; }
        .kpi-card.temp-cold { border-left-color: #03a9f4; }
        
        .kpi-card.humidity-optimal { border-left-color: #2196f3; }
        .kpi-card.humidity-comfortable { border-left-color: #4caf50; }
        .kpi-card.humidity-dry { border-left-color: #ff9800; }
        .kpi-card.humidity-humid { border-left-color: #00bcd4; }
        .kpi-card.humidity-very-humid { border-left-color: #03a9f4; }
        
        .kpi-icon {
            font-size: 3rem;
            margin-bottom: 15px;
        }
        
        .kpi-value {
            font-size: 3rem;
            font-weight: bold;
            margin-bottom: 10px;
            line-height: 1.2;
        }
        
        .kpi-value.enhanced {
            font-size: 3.5rem;
            margin-bottom: 15px;
        }
        
        .kpi-label {
            font-size: 1.1rem;
            color: #666;
            margin-bottom: 10px;
            font-weight: 500;
        }
        
        .kpi-label.enhanced {
            font-size: 1rem;
            color: #888;
            margin-bottom: 15px;
        }
        
        .kpi-status {
            padding: 8px 20px;
            border-radius: 25px;
            font-size: 0.9rem;
            font-weight: 600;
            display: inline-block;
            margin-bottom: 15px;
        }
        
        .status-good { background: #d4edda; color: #155724; }
        .status-warning { background: #fff3cd; color: #856404; }
        .status-danger { background: #f8d7da; color: #721c24; }
        
        /* Progress bar styles */
        .progress-container {
            width: 100%;
            height: 8px;
            background: #e0e0e0;
            border-radius: 10px;
            overflow: hidden;
            margin: 15px 0 10px 0;
            position: relative;
        }
        
        .progress-bar {
            height: 100%;
            border-radius: 10px;
            transition: width 0.5s ease, background-color 0.5s ease;
            position: relative;
        }
        
        .progress-bar::after {
            content: '';
            position: absolute;
            top: 0;
            left: 0;
            right: 0;
            bottom: 0;
            background: linear-gradient(90deg, transparent, rgba(255,255,255,0.3), transparent);
            animation: shimmer 2s infinite;
        }
        
        @keyframes shimmer {
            0% { transform: translateX(-100%); }
            100% { transform: translateX(100%); }
        }
        
        .progress-bar.aqi-good { background: linear-gradient(90deg, #00e676, #00c853); }
        .progress-bar.aqi-moderate { background: linear-gradient(90deg, #ffc107, #ffb300); }
        .progress-bar.aqi-unhealthy-sensitive { background: linear-gradient(90deg, #ff9800, #f57c00); }
        .progress-bar.aqi-unhealthy { background: linear-gradient(90deg, #ff5722, #e64a19); }
        .progress-bar.aqi-very-unhealthy { background: linear-gradient(90deg, #9c27b0, #7b1fa2); }
        .progress-bar.aqi-hazardous { background: linear-gradient(90deg, #7b1fa2, #6a1b9a); }
        
        .progress-bar.pm25-good { background: linear-gradient(90deg, #00e676, #00c853); }
        .progress-bar.pm25-moderate { background: linear-gradient(90deg, #ffc107, #ffb300); }
        .progress-bar.pm25-unhealthy-sensitive { background: linear-gradient(90deg, #ff9800, #f57c00); }
        .progress-bar.pm25-unhealthy { background: linear-gradient(90deg, #ff5722, #e64a19); }
        .progress-bar.pm25-very-unhealthy { background: linear-gradient(90deg, #9c27b0, #7b1fa2); }
        
        .progress-bar.temp-comfortable { background: linear-gradient(90deg, #2196f3, #1976d2); }
        .progress-bar.temp-cool { background: linear-gradient(90deg, #00bcd4, #0097a7); }
        .progress-bar.temp-warm { background: linear-gradient(90deg, #ff9800, #f57c00); }
        .progress-bar.temp-hot { background: linear-gradient(90deg, #f44336, #d32f2f); }
        .progress-bar.temp-cold { background: linear-gradient(90deg, #03a9f4, #0288d1); }
        
        .progress-bar.humidity-optimal { background: linear-gradient(90deg, #2196f3, #1976d2); }
        .progress-bar.humidity-comfortable { background: linear-gradient(90deg, #4caf50, #388e3c); }
        .progress-bar.humidity-dry { background: linear-gradient(90deg, #ff9800, #f57c00); }
        .progress-bar.humidity-humid { background: linear-gradient(90deg, #00bcd4, #0097a7); }
        .progress-bar.humidity-very-humid { background: linear-gradient(90deg, #03a9f4, #0288d1); }
        
        .range-info {
            font-size: 0.85rem;
            color: #999;
            margin-top: 8px;
            font-style: italic;
        }
        
        .aqi-good { color: #00e676; }
        .aqi-moderate { color: #ffc107; }
        .aqi-unhealthy-sensitive { color: #ff9800; }
        .aqi-unhealthy { color: #ff5722; }
        .aqi-very-unhealthy { color: #9c27b0; }
        .aqi-hazardous { color: #7b1fa2; }
        
        .pm25-good { color: #00e676; }
        .pm25-moderate { color: #ffc107; }
        .pm25-unhealthy-sensitive { color: #ff9800; }
        .pm25-unhealthy { color: #ff5722; }
        .pm25-very-unhealthy { color: #9c27b0; }
        
        .temp-comfortable { color: #2196f3; }
        .temp-cool { color: #00bcd4; }
        .temp-warm { color: #ff9800; }
        .temp-hot { color: #f44336; }
        .temp-cold { color: #03a9f4; }
        
        .humidity-optimal { color: #2196f3; }
        .humidity-comfortable { color: #4caf50; }
        .humidity-dry { color: #ff9800; }
        .humidity-humid { color: #00bcd4; }
        .humidity-very-humid { color: #03a9f4; }
        
        .status-indicator {
            position: fixed;
            top: 20px;
            right: 20px;
            padding: 10px 20px;
            border-radius: 25px;
            color: white;
            font-weight: 600;
            z-index: 1000;
            transition: all 0.3s;
        }
        
        .status-connected { background: #28a745; }
        .status-disconnected { background: #dc3545; }
        .status-connecting { background: #ffc107; color: #333; }
        
        .loading {
            text-align: center;
            padding: 40px;
            color: #666;
        }
        
        .spinner {
            border: 3px solid #f3f3f3;
            border-top: 3px solid #667eea;
            border-radius: 50%;
            width: 30px;
            height: 30px;
            animation: spin 1s linear infinite;
            margin: 0 auto 15px;
        }
        
        @keyframes spin {
            0% { transform: rotate(0deg); }
            100% { transform: rotate(360deg); }
        }
        
        @media (max-width: 768px) {
            .custom-range {
                flex-direction: column;
                align-items: stretch;
            }
            
            .time-filters {
                justify-content: center;
            }
        }
    </style>
</head>
<body>
        <%
            // Get data from servlet FIRST
            String deviceId = (String) request.getAttribute("deviceId");
            Telemetry latestReading = (Telemetry) request.getAttribute("latestReading");
            TelemetrySeriesResponse seriesData = (TelemetrySeriesResponse) request.getAttribute("seriesData");
            java.time.Instant from = (java.time.Instant) request.getAttribute("from");
            java.time.Instant to = (java.time.Instant) request.getAttribute("to");
            Integer totalPoints = (Integer) request.getAttribute("totalPoints");
            
            // Set defaults if null
            if (deviceId == null) deviceId = "esp32-01";
            if (totalPoints == null) totalPoints = 0;
            
            // Simple date formatting
            String lastUpdateStr = "No Data Available";
            if (latestReading != null && latestReading.getTimestamp() != null) {
                lastUpdateStr = latestReading.getTimestamp().toString();
            }
        %>
    
    <div class="container">
        <div class="header">
            <h1>🌡️ IoT Telemetry Dashboard</h1>
            <p>Real-time monitoring of air quality and environmental sensors</p>
        </div>
        
        <div class="status-indicator status-connecting" id="connectionStatus">
            <span id="statusText">Connecting...</span>
        </div>
        
<!--        <div class="controls">
          
            <div class="custom-range">
                <label>Custom Range:</label>
                <input type="datetime-local" id="fromTime" />
                <span>to</span>
                <input type="datetime-local" id="toTime" />
                <button class="apply-btn" onclick="applyCustomRange()">Apply</button>
            </div>
        </div>-->
        
        <div class="kpi-cards">
            <div class="kpi-card enhanced" id="aqiCard">
                <div class="kpi-icon">🏭</div>
                <div class="kpi-value enhanced" id="aqiValue">
                    <% if (latestReading != null && latestReading.getAqi() != null) { %>
                        <%= latestReading.getAqi() %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label enhanced">Air Quality Index</div>
                <div class="progress-container">
                    <div class="progress-bar" id="aqiProgressBar" style="width: 0%"></div>
                </div>
                <div class="kpi-status" id="aqiStatus">
                    <% if (latestReading != null && latestReading.getAqi() != null) { %>
                        <% if (latestReading.getAqi() <= 50) { %>
                            Good
                        <% } else if (latestReading.getAqi() <= 100) { %>
                            Moderate
                        <% } else if (latestReading.getAqi() <= 150) { %>
                            Unhealthy for Sensitive Groups
                        <% } else if (latestReading.getAqi() <= 200) { %>
                            Unhealthy
                        <% } else if (latestReading.getAqi() <= 300) { %>
                            Very Unhealthy
                        <% } else { %>
                            Hazardous
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
                <div class="range-info" id="aqiRangeInfo">Range: 0-500</div>
            </div>
            
            <div class="kpi-card enhanced" id="pm25Card">
                <div class="kpi-icon">💨</div>
                <div class="kpi-value enhanced" id="pm25Value">
                    <% if (latestReading != null && latestReading.getPm25() != null) { %>
                        <%= String.format("%.1f", latestReading.getPm25()) %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label enhanced">PM2.5 (μg/m³)</div>
                <div class="progress-container">
                    <div class="progress-bar" id="pm25ProgressBar" style="width: 0%"></div>
                </div>
                <div class="kpi-status" id="pm25Status">
                    <% if (latestReading != null && latestReading.getPm25() != null) { %>
                        <% if (latestReading.getPm25() <= 12) { %>
                            Good
                        <% } else if (latestReading.getPm25() <= 35.4) { %>
                            Moderate
                        <% } else if (latestReading.getPm25() <= 55.4) { %>
                            Unhealthy for Sensitive
                        <% } else if (latestReading.getPm25() <= 150.4) { %>
                            Unhealthy
                        <% } else { %>
                            Very Unhealthy
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
                <div class="range-info" id="pm25RangeInfo">Range: 0-250+ μg/m³</div>
            </div>
            
            <div class="kpi-card enhanced" id="tempCard">
                <div class="kpi-icon">🌡️</div>
                <div class="kpi-value enhanced" id="tempValue">
                    <% if (latestReading != null && latestReading.getTemperature() != null) { %>
                        <%= String.format("%.1f", latestReading.getTemperature()) %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label enhanced">Temperature (°C)</div>
                <div class="progress-container">
                    <div class="progress-bar" id="tempProgressBar" style="width: 0%"></div>
                </div>
                <div class="kpi-status" id="tempStatus">
                    <% if (latestReading != null && latestReading.getTemperature() != null) { %>
                        <% if (latestReading.getTemperature() >= 18 && latestReading.getTemperature() <= 25) { %>
                            Comfortable
                        <% } else if (latestReading.getTemperature() >= 15 && latestReading.getTemperature() < 18) { %>
                            Cool
                        <% } else if (latestReading.getTemperature() > 25 && latestReading.getTemperature() <= 30) { %>
                            Warm
                        <% } else if (latestReading.getTemperature() > 30) { %>
                            Hot
                        <% } else { %>
                            Cold
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
                <div class="range-info" id="tempRangeInfo">Range: -10°C to 40°C</div>
            </div>
            
            <div class="kpi-card enhanced" id="humidityCard">
                <div class="kpi-icon">💧</div>
                <div class="kpi-value enhanced" id="humidityValue">
                    <% if (latestReading != null && latestReading.getHumidity() != null) { %>
                        <%= latestReading.getHumidity().intValue() %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label enhanced">Humidity (%)</div>
                <div class="progress-container">
                    <div class="progress-bar" id="humidityProgressBar" style="width: 0%"></div>
                </div>
                <div class="kpi-status" id="humidityStatus">
                    <% if (latestReading != null && latestReading.getHumidity() != null) { %>
                        <% if (latestReading.getHumidity() >= 40 && latestReading.getHumidity() <= 60) { %>
                            Optimal
                        <% } else if (latestReading.getHumidity() >= 30 && latestReading.getHumidity() < 40 || latestReading.getHumidity() > 60 && latestReading.getHumidity() <= 70) { %>
                            Comfortable
                        <% } else if (latestReading.getHumidity() < 30) { %>
                            Dry
                        <% } else if (latestReading.getHumidity() > 70 && latestReading.getHumidity() <= 80) { %>
                            Humid
                        <% } else { %>
                            Very Humid
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
                <div class="range-info" id="humidityRangeInfo">Range: 0-100%</div>
            </div>
                </div>
            </div>
            
    <script>
        // Global variables
        let eventSource = null;
        const basePath = '${pageContext.request.contextPath}';
        // Single device mode: use server default device ID throughout
        const currentDeviceId = '<%= request.getAttribute("deviceId") != null ? request.getAttribute("deviceId") : com.iotweb.config.DatabaseConfig.getDefaultDeviceId() %>';
        let lastTs = null; // Last timestamp seen
        let pollingInterval = null; // Polling fallback interval
        
        // Initialize dashboard
        document.addEventListener('DOMContentLoaded', function() {
            console.log('Dashboard initializing...');
            console.log('Base path:', basePath);
            console.log('Current device ID:', currentDeviceId);
            
            // Initialize status indicator
            updateConnectionStatus('connecting');
            
            // Load initial data and connect SSE
            loadInitialData();
            connectSSE();
        });
        
        // Load initial data
        async function loadInitialData() {
            try {
                const response = await fetch(`${basePath}/api/latest?deviceId=${currentDeviceId}`);
                if (response.ok) {
                const data = await response.json();
                    if (data) {
                        updateKPIsWithNewData(data);
                        if (data.ts) {
                            lastTs = data.ts;
                        }
                    }
                }
            } catch (error) {
                console.error('Error loading initial data:', error);
            }
            
            // Initialize progress bars from server-side data if available
            <% if (latestReading != null) { %>
                <% if (latestReading.getAqi() != null) { %>
                    updateAQIDisplay(<%= latestReading.getAqi() %>);
                <% } %>
                <% if (latestReading.getPm25() != null) { %>
                    updatePM25Display(<%= latestReading.getPm25() %>);
                <% } %>
                <% if (latestReading.getTemperature() != null) { %>
                    updateTemperatureDisplay(<%= latestReading.getTemperature() %>);
                <% } %>
                <% if (latestReading.getHumidity() != null) { %>
                    updateHumidityDisplay(<%= latestReading.getHumidity() %>);
                <% } %>
            <% } %>
        }
        
        
        // Connect to SSE stream
        function connectSSE() {
            if (eventSource) {
                eventSource.close();
                eventSource = null;
            }
            
            updateConnectionStatus('connecting');
            
            const sseUrl = `${basePath}/sse/stream?deviceId=${currentDeviceId}`;
            console.log('Connecting to SSE:', sseUrl);
            
            try {
                eventSource = new EventSource(sseUrl);
                
                eventSource.onopen = function() {
                    console.log('✅ SSE connection opened');
                    updateConnectionStatus('connected');
                    stopPollingFallback(); // Stop polling when SSE reconnects
                };
                
                eventSource.addEventListener('connected', function(event) {
                    console.log('✅ SSE connected event received:', event.data);
                    updateConnectionStatus('connected');
                    stopPollingFallback(); // Ensure polling is stopped
                });
                
                eventSource.addEventListener('data', function(event) {
                    console.log('📊 SSE data received:', event.data);
                    try {
                        const telemetry = JSON.parse(event.data);
                        updateKPIsWithNewData(telemetry);
                        if (telemetry.ts) {
                            lastTs = telemetry.ts;
                        }
                    } catch (error) {
                        console.error('❌ Error parsing SSE data:', error);
                    }
                });
                
                eventSource.onerror = function(event) {
                    console.error('❌ SSE error:', event);
                    console.log('SSE readyState:', event.target.readyState);
                    console.log('SSE URL:', event.target.url);
                    
                    // Check if connection was closed or error
                    if (event.target.readyState === EventSource.CLOSED) {
                        console.log('SSE connection closed');
                        updateConnectionStatus('disconnected');
                        showToast('Mất kết nối realtime – chuyển sang polling…');
                        
                        // Close SSE connection
                        if (eventSource) {
                            eventSource.close();
                            eventSource = null;
                        }
                        
                        // Fallback to polling
                        startPollingFallback();
                        
                        // Try to reconnect after 5 seconds
                        setTimeout(function() {
                            if (!eventSource || eventSource.readyState === EventSource.CLOSED) {
                                console.log('🔄 Attempting to reconnect SSE...');
                                connectSSE();
                            }
                        }, 5000);
                    } else if (event.target.readyState === EventSource.CONNECTING) {
                        console.log('SSE connecting...');
                        updateConnectionStatus('connecting');
                    } else {
                        // EventSource.OPEN but error occurred - might be network issue
                        console.log('SSE open but error occurred, state:', event.target.readyState);
                    }
                };
                
            } catch (error) {
                console.error('❌ Failed to create EventSource:', error);
                updateConnectionStatus('disconnected');
                showToast('Không thể kết nối SSE: ' + error.message);
                
                // Fallback to polling
                startPollingFallback();
                
                // Try to reconnect after 5 seconds
                setTimeout(function() {
                    console.log('🔄 Retrying SSE connection...');
                    connectSSE();
                }, 5000);
            }
        }
        
        // Update connection status indicator
        function updateConnectionStatus(status) {
            const indicator = document.getElementById('connectionStatus');
            const statusText = document.getElementById('statusText');
            
            if (!indicator || !statusText) {
                console.error('Status indicator elements not found');
                return;
            }
            
            indicator.className = 'status-indicator status-' + status;
            console.log('Connection status updated:', status);
            
            switch (status) {
                case 'connected':
                    statusText.textContent = `🟢 Connected - Device: ${currentDeviceId}`;
                    break;
                case 'connecting':
                    statusText.textContent = '🟡 Connecting...';
                    break;
                case 'disconnected':
                    statusText.textContent = '🔴 Disconnected - Using polling fallback';
                    break;
            }
        }
        
        // Update KPIs with new real-time data
        function updateKPIsWithNewData(telemetry) {
            if (telemetry.aqi !== null && telemetry.aqi !== undefined) {
                updateAQIDisplay(telemetry.aqi);
            }
            
            if (telemetry.pm25 !== null && telemetry.pm25 !== undefined) {
                updatePM25Display(telemetry.pm25);
            }
            
            if (telemetry.temperature !== null && telemetry.temperature !== undefined) {
                updateTemperatureDisplay(telemetry.temperature);
            }
            
            if (telemetry.humidity !== null && telemetry.humidity !== undefined) {
                updateHumidityDisplay(telemetry.humidity);
            }
        }
        
        // Update AQI display with enhanced visuals
        function updateAQIDisplay(aqi) {
            const aqiValueEl = document.getElementById('aqiValue');
            const aqiStatusEl = document.getElementById('aqiStatus');
            const aqiCardEl = document.getElementById('aqiCard');
            const aqiProgressBar = document.getElementById('aqiProgressBar');
            
            // Update value
            aqiValueEl.textContent = aqi;
            
            // Update status
            const status = getAQIStatus(aqi);
            const statusClass = getAQIStatusClass(aqi);
            aqiStatusEl.textContent = status;
            aqiStatusEl.className = 'kpi-status ' + statusClass;
            
            // Update progress bar (AQI range: 0-500)
            const progressPercent = Math.min((aqi / 500) * 100, 100);
            aqiProgressBar.style.width = progressPercent + '%';
            
            // Update card and progress bar colors
            const cardClass = getAQICardClass(aqi);
            const progressClass = getAQIProgressClass(aqi);
            aqiCardEl.className = 'kpi-card enhanced ' + cardClass;
            aqiProgressBar.className = 'progress-bar ' + progressClass;
            
            // Update value color
            aqiValueEl.className = 'kpi-value enhanced ' + progressClass;
        }
        
        // Update PM2.5 display with enhanced visuals
        function updatePM25Display(pm25) {
            const pm25ValueEl = document.getElementById('pm25Value');
            const pm25StatusEl = document.getElementById('pm25Status');
            const pm25CardEl = document.getElementById('pm25Card');
            const pm25ProgressBar = document.getElementById('pm25ProgressBar');
            
            // Update value (format to 1 decimal)
            pm25ValueEl.textContent = pm25.toFixed(1);
            
            // Update status
            const status = getPM25Status(pm25);
            const statusClass = getPM25StatusClass(pm25);
            pm25StatusEl.textContent = status;
            pm25StatusEl.className = 'kpi-status ' + statusClass;
            
            // Update progress bar (PM2.5 range: 0-250, but cap at 200 for better visualization)
            const maxPM25 = 200;
            const progressPercent = Math.min((pm25 / maxPM25) * 100, 100);
            pm25ProgressBar.style.width = progressPercent + '%';
            
            // Update card and progress bar colors
            const cardClass = getPM25CardClass(pm25);
            const progressClass = getPM25ProgressClass(pm25);
            pm25CardEl.className = 'kpi-card enhanced ' + cardClass;
            pm25ProgressBar.className = 'progress-bar ' + progressClass;
            
            // Update value color
            pm25ValueEl.className = 'kpi-value enhanced ' + progressClass;
        }
        
        function getAQIStatus(aqi) {
            if (aqi <= 50) return 'Good';
            if (aqi <= 100) return 'Moderate';
            if (aqi <= 150) return 'Unhealthy for Sensitive Groups';
            if (aqi <= 200) return 'Unhealthy';
            if (aqi <= 300) return 'Very Unhealthy';
            return 'Hazardous';
        }
        
        function getAQIStatusClass(aqi) {
            if (aqi <= 50) return 'status-good';
            if (aqi <= 100) return 'status-warning';
            if (aqi <= 150) return 'status-warning';
            if (aqi <= 200) return 'status-danger';
            if (aqi <= 300) return 'status-danger';
            return 'status-danger';
        }
        
        function getAQICardClass(aqi) {
            if (aqi <= 50) return 'aqi-good';
            if (aqi <= 100) return 'aqi-moderate';
            if (aqi <= 150) return 'aqi-unhealthy-sensitive';
            if (aqi <= 200) return 'aqi-unhealthy';
            if (aqi <= 300) return 'aqi-very-unhealthy';
            return 'aqi-hazardous';
        }
        
        function getAQIProgressClass(aqi) {
            if (aqi <= 50) return 'aqi-good';
            if (aqi <= 100) return 'aqi-moderate';
            if (aqi <= 150) return 'aqi-unhealthy-sensitive';
            if (aqi <= 200) return 'aqi-unhealthy';
            if (aqi <= 300) return 'aqi-very-unhealthy';
            return 'aqi-hazardous';
        }
        
        function getPM25Status(pm25) {
            if (pm25 <= 12) return 'Good';
            if (pm25 <= 35.4) return 'Moderate';
            if (pm25 <= 55.4) return 'Unhealthy for Sensitive';
            if (pm25 <= 150.4) return 'Unhealthy';
            return 'Very Unhealthy';
        }
        
        function getPM25StatusClass(pm25) {
            if (pm25 <= 12) return 'status-good';
            if (pm25 <= 35.4) return 'status-warning';
            if (pm25 <= 55.4) return 'status-warning';
            if (pm25 <= 150.4) return 'status-danger';
            return 'status-danger';
        }
        
        function getPM25CardClass(pm25) {
            if (pm25 <= 12) return 'pm25-good';
            if (pm25 <= 35.4) return 'pm25-moderate';
            if (pm25 <= 55.4) return 'pm25-unhealthy-sensitive';
            if (pm25 <= 150.4) return 'pm25-unhealthy';
            return 'pm25-very-unhealthy';
        }
        
        function getPM25ProgressClass(pm25) {
            if (pm25 <= 12) return 'pm25-good';
            if (pm25 <= 35.4) return 'pm25-moderate';
            if (pm25 <= 55.4) return 'pm25-unhealthy-sensitive';
            if (pm25 <= 150.4) return 'pm25-unhealthy';
            return 'pm25-very-unhealthy';
        }
        
        // Update Temperature display with enhanced visuals
        function updateTemperatureDisplay(temp) {
            const tempValueEl = document.getElementById('tempValue');
            const tempStatusEl = document.getElementById('tempStatus');
            const tempCardEl = document.getElementById('tempCard');
            const tempProgressBar = document.getElementById('tempProgressBar');
            
            // Update value (format to 1 decimal)
            tempValueEl.textContent = temp.toFixed(1);
            
            // Update status
            const status = getTempStatus(temp);
            const statusClass = getTempStatusClass(temp);
            tempStatusEl.textContent = status;
            tempStatusEl.className = 'kpi-status ' + statusClass;
            
            // Update progress bar (Temperature range: -10°C to 40°C)
            const minTemp = -10;
            const maxTemp = 40;
            const progressPercent = Math.min(Math.max(((temp - minTemp) / (maxTemp - minTemp)) * 100, 0), 100);
            tempProgressBar.style.width = progressPercent + '%';
            
            // Update card and progress bar colors
            const cardClass = getTempCardClass(temp);
            const progressClass = getTempProgressClass(temp);
            tempCardEl.className = 'kpi-card enhanced ' + cardClass;
            tempProgressBar.className = 'progress-bar ' + progressClass;
            
            // Update value color
            tempValueEl.className = 'kpi-value enhanced ' + progressClass;
        }
        
        // Update Humidity display with enhanced visuals
        function updateHumidityDisplay(humidity) {
            const humidityValueEl = document.getElementById('humidityValue');
            const humidityStatusEl = document.getElementById('humidityStatus');
            const humidityCardEl = document.getElementById('humidityCard');
            const humidityProgressBar = document.getElementById('humidityProgressBar');
            
            // Update value (format to integer)
            humidityValueEl.textContent = Math.round(humidity);
            
            // Update status
            const status = getHumidityStatus(humidity);
            const statusClass = getHumidityStatusClass(humidity);
            humidityStatusEl.textContent = status;
            humidityStatusEl.className = 'kpi-status ' + statusClass;
            
            // Update progress bar (Humidity range: 0-100%)
            const progressPercent = Math.min(Math.max(humidity, 0), 100);
            humidityProgressBar.style.width = progressPercent + '%';
            
            // Update card and progress bar colors
            const cardClass = getHumidityCardClass(humidity);
            const progressClass = getHumidityProgressClass(humidity);
            humidityCardEl.className = 'kpi-card enhanced ' + cardClass;
            humidityProgressBar.className = 'progress-bar ' + progressClass;
            
            // Update value color
            humidityValueEl.className = 'kpi-value enhanced ' + progressClass;
        }
        
        function getTempStatus(temp) {
            if (temp >= 18 && temp <= 25) return 'Comfortable';
            if (temp >= 15 && temp < 18) return 'Cool';
            if (temp > 25 && temp <= 30) return 'Warm';
            if (temp > 30) return 'Hot';
            return 'Cold';
        }
        
        function getTempStatusClass(temp) {
            if (temp >= 18 && temp <= 25) return 'status-good';
            if (temp >= 15 && temp < 18 || temp > 25 && temp <= 30) return 'status-warning';
            return 'status-warning';
        }
        
        function getTempCardClass(temp) {
            if (temp >= 18 && temp <= 25) return 'temp-comfortable';
            if (temp >= 15 && temp < 18) return 'temp-cool';
            if (temp > 25 && temp <= 30) return 'temp-warm';
            if (temp > 30) return 'temp-hot';
            return 'temp-cold';
        }
        
        function getTempProgressClass(temp) {
            if (temp >= 18 && temp <= 25) return 'temp-comfortable';
            if (temp >= 15 && temp < 18) return 'temp-cool';
            if (temp > 25 && temp <= 30) return 'temp-warm';
            if (temp > 30) return 'temp-hot';
            return 'temp-cold';
        }
        
        function getHumidityStatus(humidity) {
            if (humidity >= 40 && humidity <= 60) return 'Optimal';
            if ((humidity >= 30 && humidity < 40) || (humidity > 60 && humidity <= 70)) return 'Comfortable';
            if (humidity < 30) return 'Dry';
            if (humidity > 70 && humidity <= 80) return 'Humid';
            return 'Very Humid';
        }
        
        function getHumidityStatusClass(humidity) {
            if (humidity >= 40 && humidity <= 60) return 'status-good';
            if ((humidity >= 30 && humidity < 40) || (humidity > 60 && humidity <= 70)) return 'status-warning';
            return 'status-warning';
        }
        
        function getHumidityCardClass(humidity) {
            if (humidity >= 40 && humidity <= 60) return 'humidity-optimal';
            if ((humidity >= 30 && humidity < 40) || (humidity > 60 && humidity <= 70)) return 'humidity-comfortable';
            if (humidity < 30) return 'humidity-dry';
            if (humidity > 70 && humidity <= 80) return 'humidity-humid';
            return 'humidity-very-humid';
        }
        
        function getHumidityProgressClass(humidity) {
            if (humidity >= 40 && humidity <= 60) return 'humidity-optimal';
            if ((humidity >= 30 && humidity < 40) || (humidity > 60 && humidity <= 70)) return 'humidity-comfortable';
            if (humidity < 30) return 'humidity-dry';
            if (humidity > 70 && humidity <= 80) return 'humidity-humid';
            return 'humidity-very-humid';
        }
        
        function showError(message) {
            console.error(message);
            showToast(message);
        }
        
        // Show toast notification
        function showToast(message) {
            // Create toast element if it doesn't exist
            let toast = document.getElementById('toast');
            if (!toast) {
                toast = document.createElement('div');
                toast.id = 'toast';
                toast.style.cssText = 'position:fixed;bottom:20px;right:20px;background:#333;color:white;padding:15px 20px;border-radius:8px;box-shadow:0 4px 12px rgba(0,0,0,0.3);z-index:10000;max-width:300px;';
                document.body.appendChild(toast);
            }
            
            toast.textContent = message;
            toast.style.display = 'block';
            
            // Auto-hide after 3 seconds
            setTimeout(() => {
                toast.style.display = 'none';
            }, 3000);
        }
        
        // Start polling fallback when SSE fails
        function startPollingFallback() {
            // Clear existing polling if any
            if (pollingInterval) {
                clearInterval(pollingInterval);
            }
            
            // Poll every 5-10 seconds (using 8 seconds)
            pollingInterval = setInterval(async () => {
                try {
                    const response = await fetch(`${basePath}/api/latest?deviceId=${currentDeviceId}`);
                    if (!response.ok) {
                        return;
                    }
                    const data = await response.json();
                    
                    // Only update if response.ts > lastTs
                    if (data.ts && (!lastTs || data.ts > lastTs)) {
                        console.log('Polling: New data, ts:', data.ts, 'lastTs:', lastTs);
                        updateKPIsWithNewData(data);
                        lastTs = data.ts;
                        
                        // Try to reconnect SSE
                        if (!eventSource || eventSource.readyState === EventSource.CLOSED) {
                            connectSSE();
                        }
                    }
                } catch (error) {
                    console.error('Polling error:', error);
                }
            }, 8000); // 8 seconds
        }
        
        // Stop polling fallback
        function stopPollingFallback() {
            if (pollingInterval) {
                clearInterval(pollingInterval);
                pollingInterval = null;
            }
        }
        
        // Cleanup on page unload
        window.addEventListener('beforeunload', function() {
            if (eventSource) {
                eventSource.close();
                eventSource = null;
            }
            stopPollingFallback();
        });
    </script>
</body>
</html>





