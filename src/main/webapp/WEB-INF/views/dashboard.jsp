<%@ page contentType="text/html;charset=UTF-8" language="java" %>
<%@ page import="com.iotweb.model.SensorReading" %>
<%
    SensorReading latest = (SensorReading) request.getAttribute("latest");
%>
<!DOCTYPE html>
<html>
<head>
    <meta charset="UTF-8">
    <meta name="viewport" content="width=device-width, initial-scale=1">
    <title>AQI Dashboard</title>
    <style>
        body { font-family: Arial, sans-serif; margin: 20px; }
        .cards { display: grid; grid-template-columns: repeat(auto-fit, minmax(220px, 1fr)); gap: 12px; }
        .card { border: 1px solid #ddd; border-radius: 8px; padding: 12px; }
        .ok { color: #0a7f2e; }
        .warn { color: #b32121; font-weight: bold; }
        .chart { margin-top: 20px; }
    </style>
    <script src="https://cdn.jsdelivr.net/npm/chart.js"></script>
</head>
<body>
<h2>AQI Dashboard (Java Servlet)</h2>

<div class="cards">
    <div class="card">
        <h3>AQI hiện tại</h3>
        <p style="font-size: 28px; margin: 0;"> <%= (latest != null) ? String.format("%.0f", latest.getAqi()) : "--" %> </p>
        <p class="<%= (latest != null && latest.isAlert()) ? "warn" : "ok" %>">
            <%= (latest != null && latest.isAlert()) ? "Cảnh báo: AQI vượt ngưỡng" : "An toàn" %>
        </p>
    </div>
    <div class="card">
        <h3>Nhiệt độ</h3>
        <p><%= (latest != null) ? String.format("%.1f °C", latest.getTemperatureC()) : "--" %></p>
        <h3>Độ ẩm</h3>
        <p><%= (latest != null) ? String.format("%.0f %%", latest.getHumidityPercent()) : "--" %></p>
    </div>
    <div class="card">
        <h3>Trạng thái quạt</h3>
        <p><%= (latest != null && latest.isFanOn()) ? "Bật" : "Tắt" %></p>
    </div>
</div>

<div class="chart">
    <h3>Biểu đồ AQI theo thời gian</h3>
    <canvas id="aqiChart" height="120"></canvas>
</div>

<script>
async function fetchRecent() {
    const res = await fetch('<%= request.getContextPath() %>/api/recent');
    if (!res.ok) { throw new Error('Failed to load data'); }
    return await res.json();
}

function toLabel(tsIso) {
    try { return new Date(tsIso).toLocaleTimeString(); } catch (e) { return tsIso; }
}

async function renderChart() {
    const data = await fetchRecent();
    const labels = data.map(r => toLabel(r.timestamp));
    const aqi = data.map(r => r.aqi);
    const ctx = document.getElementById('aqiChart').getContext('2d');
    new Chart(ctx, {
        type: 'line',
        data: {
            labels,
            datasets: [{
                label: 'AQI',
                data: aqi,
                borderColor: '#0d6efd',
                backgroundColor: 'rgba(13,110,253,0.15)',
                fill: true,
                tension: 0.25,
                pointRadius: 2
            }]
        },
        options: {
            scales: {
                y: { beginAtZero: true }
            }
        }
    });
}

renderChart().catch(err => console.error(err));
setInterval(() => location.reload(), 15000);
</script>

</body>
</html>



