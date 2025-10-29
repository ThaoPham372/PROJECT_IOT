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
            transition: transform 0.3s;
        }
        
        .kpi-card:hover {
            transform: translateY(-5px);
        }
        
        .kpi-icon {
            font-size: 3rem;
            margin-bottom: 15px;
        }
        
        .kpi-value {
            font-size: 2.5rem;
            font-weight: bold;
            margin-bottom: 10px;
        }
        
        .kpi-label {
            font-size: 1.1rem;
            color: #666;
            margin-bottom: 10px;
        }
        
        .kpi-status {
            padding: 5px 15px;
            border-radius: 20px;
            font-size: 0.9rem;
            font-weight: 600;
        }
        
        .status-good { background: #d4edda; color: #155724; }
        .status-warning { background: #fff3cd; color: #856404; }
        .status-danger { background: #f8d7da; color: #721c24; }
        
        .aqi-good { color: #28a745; }
        .aqi-moderate { color: #ffc107; }
        .aqi-unhealthy { color: #dc3545; }
        
        .charts-container {
            display: grid;
            grid-template-columns: 1fr 1fr;
            gap: 20px;
            margin-bottom: 30px;
        }
        
        .chart-card {
            background: white;
            border-radius: 12px;
            padding: 25px;
            box-shadow: 0 4px 20px rgba(0,0,0,0.1);
        }
        
        .chart-title {
            font-size: 1.3rem;
            margin-bottom: 20px;
            color: #333;
            text-align: center;
        }
        
        .chart-container {
            position: relative;
            height: 300px;
        }
        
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
            .charts-container {
                grid-template-columns: 1fr;
            }
            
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
        
        <div class="status-indicator" id="connectionStatus">
            <span id="statusText">
                <% if (latestReading != null) { %>
                    Connected - Device: <%= deviceId %> | Last Update: <%= lastUpdateStr %>
                <% } else { %>
                    No Data Available
                <% } %>
            </span>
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
            <div class="kpi-card">
                <div class="kpi-icon">🏭</div>
                <div class="kpi-value" id="aqiValue">
                    <% if (latestReading != null && latestReading.getAqi() != null) { %>
                        <%= latestReading.getAqi() %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label">Air Quality Index</div>
                <div class="kpi-status" id="aqiStatus">
                    <% if (latestReading != null && latestReading.getAqi() != null) { %>
                        <% if (latestReading.getAqi() <= 50) { %>
                            Good
                        <% } else if (latestReading.getAqi() <= 100) { %>
                            Moderate
                        <% } else { %>
                            Unhealthy
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
            </div>
            
            <div class="kpi-card">
                <div class="kpi-icon">💨</div>
                <div class="kpi-value" id="pm25Value">
                    <% if (latestReading != null && latestReading.getPm25() != null) { %>
                        <%= latestReading.getPm25() %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label">PM2.5 (μg/m³)</div>
                <div class="kpi-status" id="pm25Status">
                    <% if (latestReading != null && latestReading.getPm25() != null) { %>
                        <% if (latestReading.getPm25() <= 12) { %>
                            Good
                        <% } else if (latestReading.getPm25() <= 35) { %>
                            Moderate
                        <% } else { %>
                            Unhealthy
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
            </div>
            
            <div class="kpi-card">
                <div class="kpi-icon">🌡️</div>
                <div class="kpi-value" id="tempValue">
                    <% if (latestReading != null && latestReading.getTemperature() != null) { %>
                        <%= latestReading.getTemperature() %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label">Temperature (°C)</div>
                <div class="kpi-status" id="tempStatus">
                    <% if (latestReading != null && latestReading.getTemperature() != null) { %>
                        <% if (latestReading.getTemperature() >= 18 && latestReading.getTemperature() <= 25) { %>
                            Comfortable
                        <% } else if (latestReading.getTemperature() < 18) { %>
                            Cool
                        <% } else { %>
                            Warm
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
            </div>
            
            <div class="kpi-card">
                <div class="kpi-icon">💧</div>
                <div class="kpi-value" id="humidityValue">
                    <% if (latestReading != null && latestReading.getHumidity() != null) { %>
                        <%= latestReading.getHumidity() %>
                    <% } else { %>
                        --
                    <% } %>
                </div>
                <div class="kpi-label">Humidity (%)</div>
                <div class="kpi-status" id="humidityStatus">
                    <% if (latestReading != null && latestReading.getHumidity() != null) { %>
                        <% if (latestReading.getHumidity() >= 30 && latestReading.getHumidity() <= 60) { %>
                            Comfortable
                        <% } else if (latestReading.getHumidity() < 30) { %>
                            Dry
                        <% } else { %>
                            Humid
                        <% } %>
                    <% } else { %>
                        No Data
                    <% } %>
                </div>
            </div>
        </div>
        
        <div class="charts-container">
            <div class="chart-card">
                <div class="chart-title">AQI Over Time</div>
                <div class="chart-container">
                    <canvas id="aqiChart"></canvas>
                </div>
            </div>
            
            <div class="chart-card">
                <div class="chart-title">PM2.5 Over Time</div>
                <div class="chart-container">
                    <canvas id="pm25Chart"></canvas>
                </div>
            </div>
        </div>
    </div>
    
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
    <script>
        // Global variables
        let aqiChart, pm25Chart;
        let eventSource = null;
        const basePath = '${pageContext.request.contextPath}';
        // Single device mode: use server default device ID throughout
        const currentDeviceId = '<%= request.getAttribute("deviceId") != null ? request.getAttribute("deviceId") : com.iotweb.config.DatabaseConfig.getDefaultDeviceId() %>';
        let currentRange = '6h';
        let lastTs = null; // Last timestamp seen
        let pollingInterval = null; // Polling fallback interval
        const MAX_CHART_POINTS = 500; // Maximum points in chart
        
        // Initialize dashboard
        document.addEventListener('DOMContentLoaded', function() {
            initializeCharts();
            setupTimeFilters();
            loadInitialData();
            connectSSE();
        });
        
        // Initialize Chart.js charts
        function initializeCharts() {
            const commonOptions = {
                responsive: true,
                maintainAspectRatio: false,
                scales: {
                    x: {
                        type: 'time',
                        time: {
                            displayFormats: {
                                minute: 'HH:mm',
                                hour: 'HH:mm',
                                day: 'MM/DD'
                            }
                        }
                    },
                    y: {
                        beginAtZero: true
                    }
                },
                plugins: {
                    legend: {
                        display: false
                    }
                }
            };
            
            // AQI Chart
            const aqiCtx = document.getElementById('aqiChart').getContext('2d');
            aqiChart = new Chart(aqiCtx, {
                type: 'line',
                data: {
                    datasets: [{
                        label: 'AQI',
                        data: [],
                        borderColor: '#dc3545',
                        backgroundColor: 'rgba(220, 53, 69, 0.1)',
                        fill: true,
                        tension: 0.4
                    }]
                },
                options: commonOptions
            });
            
            // PM2.5 Chart
            const pm25Ctx = document.getElementById('pm25Chart').getContext('2d');
            pm25Chart = new Chart(pm25Ctx, {
                type: 'line',
                data: {
                    datasets: [{
                        label: 'PM2.5',
                        data: [],
                        borderColor: '#fd7e14',
                        backgroundColor: 'rgba(253, 126, 20, 0.1)',
                        fill: true,
                        tension: 0.4
                    }]
                },
                options: commonOptions
            });
        }
        
        // Setup time filter buttons
        function setupTimeFilters() {
            document.querySelectorAll('.time-filter-btn').forEach(btn => {
                btn.addEventListener('click', function() {
                    document.querySelectorAll('.time-filter-btn').forEach(b => b.classList.remove('active'));
                    this.classList.add('active');
                    currentRange = this.dataset.range;
                    loadTimeSeriesData();
                });
            });
        }
        
        // Load initial data
        function loadInitialData() {
            loadTimeSeriesData();
        }
        
        // Load time series data from API
        async function loadTimeSeriesData() {
            try {
                const params = new URLSearchParams({
                    deviceId: currentDeviceId,
                    bucket: getBucketForRange(currentRange)
                });
                
                // Add time range if not using quick filters
                if (currentRange === 'custom') {
                    const fromTime = document.getElementById('fromTime').value;
                    const toTime = document.getElementById('toTime').value;
                    if (fromTime) params.append('from', new Date(fromTime).toISOString());
                    if (toTime) params.append('to', new Date(toTime).toISOString());
                } else {
                    const range = getTimeRange(currentRange);
                    params.append('from', range.from.toISOString());
                    params.append('to', range.to.toISOString());
                    console.log('Loading data for range:', currentRange, 'from:', range.from.toISOString(), 'to:', range.to.toISOString());
                }
                
                const url = `${basePath}/api/series?${params}`;
                console.log('Fetching:', url);
                
                const response = await fetch(url);
                if (!response.ok) {
                    throw new Error(`HTTP ${response.status}: ${response.statusText}`);
                }
                
                const data = await response.json();
                console.log('Received data:', data);
                console.log('Series length:', data.series ? data.series.length : 0);
                
                if (data.series && data.series.length > 0) {
                    console.log('First point:', data.series[0]);
                    console.log('Last point:', data.series[data.series.length - 1]);
                }
                
                updateCharts(data.series);
                updateKPIs(data.series);
                
                // Set lastTs from the last point in series
                if (data.series && data.series.length > 0) {
                    const lastPoint = data.series[data.series.length - 1];
                    if (lastPoint.ts) {
                        lastTs = lastPoint.ts;
                        console.log('Initial lastTs set to:', lastTs);
                    }
                }
                
            } catch (error) {
                console.error('Error loading time series data:', error);
                showError('Failed to load data: ' + error.message);
            }
        }
        
        // Update charts with new data
        function updateCharts(series) {
            console.log('updateCharts called with series length:', series ? series.length : 0);
            
            if (!series || series.length === 0) {
                console.warn('No data to display in charts');
                return;
            }
            
            const aqiData = series.map(point => ({
                x: new Date(point.ts),
                y: point.aqi
            })).filter(point => point.y !== null && point.y !== undefined);
            
            const pm25Data = series.map(point => ({
                x: new Date(point.ts),
                y: point.pm25
            })).filter(point => point.y !== null && point.y !== undefined);
            
            console.log('AQI data points:', aqiData.length);
            console.log('PM2.5 data points:', pm25Data.length);
            
            if (aqiData.length > 0) {
                console.log('Sample AQI point:', aqiData[0]);
            }
            if (pm25Data.length > 0) {
                console.log('Sample PM2.5 point:', pm25Data[0]);
            }
            
            aqiChart.data.datasets[0].data = aqiData;
            pm25Chart.data.datasets[0].data = pm25Data;
            
            aqiChart.update('active');
            pm25Chart.update('active');
            
            console.log('Charts updated');
        }
        
        // Update KPI cards
        function updateKPIs(series) {
            if (series.length === 0) {
                document.getElementById('aqiValue').textContent = '--';
                document.getElementById('pm25Value').textContent = '--';
                document.getElementById('tempValue').textContent = '--';
                document.getElementById('humidityValue').textContent = '--';
                return;
            }
            
            // Get latest values
            const latest = series[series.length - 1];
            
            // Update AQI
            if (latest.aqi !== null) {
                document.getElementById('aqiValue').textContent = latest.aqi;
                document.getElementById('aqiStatus').textContent = getAQIStatus(latest.aqi);
                document.getElementById('aqiStatus').className = 'kpi-status ' + getAQIStatusClass(latest.aqi);
            }
            
            // Update PM2.5
            if (latest.pm25 !== null) {
                document.getElementById('pm25Value').textContent = latest.pm25.toFixed(1);
                document.getElementById('pm25Status').textContent = getPM25Status(latest.pm25);
                document.getElementById('pm25Status').className = 'kpi-status ' + getPM25StatusClass(latest.pm25);
            }
            
            // Update Temperature
            if (latest.temperature !== null) {
                document.getElementById('tempValue').textContent = latest.temperature.toFixed(1) + '°';
                document.getElementById('tempStatus').textContent = getTempStatus(latest.temperature);
                document.getElementById('tempStatus').className = 'kpi-status ' + getTempStatusClass(latest.temperature);
            }
            
            // Update Humidity
            if (latest.humidity !== null) {
                document.getElementById('humidityValue').textContent = latest.humidity.toFixed(0) + '%';
                document.getElementById('humidityStatus').textContent = getHumidityStatus(latest.humidity);
                document.getElementById('humidityStatus').className = 'kpi-status ' + getHumidityStatusClass(latest.humidity);
            }
        }
        
        // Connect to SSE stream
        function connectSSE() {
            if (eventSource) {
                eventSource.close();
            }
            
            updateConnectionStatus('connecting');
            
            eventSource = new EventSource(`${basePath}/sse/stream?deviceId=${currentDeviceId}`);
            
            eventSource.onopen = function() {
                updateConnectionStatus('connected');
                stopPollingFallback(); // Stop polling when SSE reconnects
            };
            
            eventSource.addEventListener('connected', function(event) {
                console.log('SSE connected:', event.data);
                stopPollingFallback(); // Ensure polling is stopped
            });
            
            eventSource.addEventListener('data', function(event) {
                try {
                    const telemetry = JSON.parse(event.data);
                    updateChartsWithNewPoint(telemetry);
                    updateKPIsWithNewData(telemetry);
                } catch (error) {
                    console.error('Error parsing SSE data:', error);
                }
            });
            
            eventSource.onerror = function(event) {
                console.error('SSE error:', event);
                updateConnectionStatus('disconnected');
                
                // Close SSE connection
                if (eventSource) {
                    eventSource.close();
                    eventSource = null;
                }
                
                // Show toast message
                showToast('Mất kết nối realtime – chuyển sang polling…');
                
                // Fallback to polling
                startPollingFallback();
            };
        }
        
        // Update connection status indicator
        function updateConnectionStatus(status) {
            const indicator = document.getElementById('connectionStatus');
            const statusText = document.getElementById('statusText');
            
            indicator.className = 'status-indicator status-' + status;
            
            switch (status) {
                case 'connected':
                    statusText.textContent = 'Connected';
                    break;
                case 'connecting':
                    statusText.textContent = 'Connecting...';
                    break;
                case 'disconnected':
                    statusText.textContent = 'Disconnected';
                    break;
            }
        }
        
        // Update charts with new real-time data point
        function updateChartsWithNewPoint(telemetry) {
            const timestamp = new Date(telemetry.ts || telemetry.timestamp);
            
            // Add to AQI chart
            if (telemetry.aqi !== null && telemetry.aqi !== undefined) {
                aqiChart.data.datasets[0].data.push({
                    x: timestamp,
                    y: telemetry.aqi
                });
                
                // Keep only last MAX_CHART_POINTS for performance
                if (aqiChart.data.datasets[0].data.length > MAX_CHART_POINTS) {
                    aqiChart.data.datasets[0].data.shift();
                }
                
                aqiChart.update('none');
            }
            
            // Add to PM2.5 chart
            if (telemetry.pm25 !== null && telemetry.pm25 !== undefined) {
                pm25Chart.data.datasets[0].data.push({
                    x: timestamp,
                    y: telemetry.pm25
                });
                
                if (pm25Chart.data.datasets[0].data.length > MAX_CHART_POINTS) {
                    pm25Chart.data.datasets[0].data.shift();
                }
                
                pm25Chart.update('none');
            }
        }
        
        // Update KPIs with new real-time data
        function updateKPIsWithNewData(telemetry) {
            if (telemetry.aqi !== null) {
                document.getElementById('aqiValue').textContent = telemetry.aqi;
                document.getElementById('aqiStatus').textContent = getAQIStatus(telemetry.aqi);
                document.getElementById('aqiStatus').className = 'kpi-status ' + getAQIStatusClass(telemetry.aqi);
            }
            
            if (telemetry.pm25 !== null) {
                document.getElementById('pm25Value').textContent = telemetry.pm25.toFixed(1);
                document.getElementById('pm25Status').textContent = getPM25Status(telemetry.pm25);
                document.getElementById('pm25Status').className = 'kpi-status ' + getPM25StatusClass(telemetry.pm25);
            }
            
            if (telemetry.temperature !== null) {
                document.getElementById('tempValue').textContent = telemetry.temperature.toFixed(1) + '°';
                document.getElementById('tempStatus').textContent = getTempStatus(telemetry.temperature);
                document.getElementById('tempStatus').className = 'kpi-status ' + getTempStatusClass(telemetry.temperature);
            }
            
            if (telemetry.humidity !== null) {
                document.getElementById('humidityValue').textContent = telemetry.humidity.toFixed(0) + '%';
                document.getElementById('humidityStatus').textContent = getHumidityStatus(telemetry.humidity);
                document.getElementById('humidityStatus').className = 'kpi-status ' + getHumidityStatusClass(telemetry.humidity);
            }
        }
        
        // Apply custom time range
        function applyCustomRange() {
            const fromTime = document.getElementById('fromTime').value;
            const toTime = document.getElementById('toTime').value;
            
            if (!fromTime || !toTime) {
                alert('Please select both start and end times');
                return;
            }
            
            if (new Date(fromTime) >= new Date(toTime)) {
                alert('Start time must be before end time');
                return;
            }
            
            document.querySelectorAll('.time-filter-btn').forEach(b => b.classList.remove('active'));
            currentRange = 'custom';
            loadTimeSeriesData();
        }
        
        // Utility functions
        function getTimeRange(range) {
            const now = new Date();
            const from = new Date();
            
            switch (range) {
                case '1h':
                    from.setHours(now.getHours() - 1);
                    break;
                case '6h':
                    from.setHours(now.getHours() - 6);
                    break;
                case '24h':
                    from.setDate(now.getDate() - 1);
                    break;
                case '7d':
                    from.setDate(now.getDate() - 7);
                    break;
            }
            
            return { from, to: now };
        }
        
        function getBucketForRange(range) {
            switch (range) {
                case '1h': return '1m';
                case '6h': return '5m';
                case '24h': return '15m';
                case '7d': return '1h';
                default: return '5m';
            }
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
            if (aqi <= 100) return 'status-good';
            if (aqi <= 200) return 'status-warning';
            return 'status-danger';
        }
        
        function getPM25Status(pm25) {
            if (pm25 <= 12) return 'Good';
            if (pm25 <= 35.4) return 'Moderate';
            if (pm25 <= 55.4) return 'Unhealthy for Sensitive';
            if (pm25 <= 150.4) return 'Unhealthy';
            return 'Very Unhealthy';
        }
        
        function getPM25StatusClass(pm25) {
            if (pm25 <= 35.4) return 'status-good';
            if (pm25 <= 150.4) return 'status-warning';
            return 'status-danger';
        }
        
        function getTempStatus(temp) {
            if (temp >= 18 && temp <= 24) return 'Comfortable';
            if (temp >= 15 && temp <= 30) return 'Acceptable';
            return 'Extreme';
        }
        
        function getTempStatusClass(temp) {
            if (temp >= 18 && temp <= 24) return 'status-good';
            if (temp >= 15 && temp <= 30) return 'status-warning';
            return 'status-danger';
        }
        
        function getHumidityStatus(humidity) {
            if (humidity >= 40 && humidity <= 60) return 'Optimal';
            if (humidity >= 30 && humidity <= 70) return 'Acceptable';
            return 'Poor';
        }
        
        function getHumidityStatusClass(humidity) {
            if (humidity >= 40 && humidity <= 60) return 'status-good';
            if (humidity >= 30 && humidity <= 70) return 'status-warning';
            return 'status-danger';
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
                        updateChartsWithNewPoint(data);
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





