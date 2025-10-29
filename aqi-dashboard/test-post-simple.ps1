# PowerShell script to test POST /api/telemetry
# Usage: .\test-post-simple.ps1

Write-Host "Testing POST /api/telemetry..." -ForegroundColor Cyan

$baseUrl = "http://localhost:8080/aqi-dashboard-1.0.0"
$endpoint = "$baseUrl/api/telemetry"

# Get Vietnam time (UTC+7)
$now = [DateTime]::Now
$vietnamTime = $now.ToString("yyyy-MM-ddTHH:mm:sszzz")

$body = @{
    deviceId = "ESP32_01"
    timestamp = $vietnamTime
    temperature = 27.5
    humidity = 65.0
    pm25 = 12.3
    aqi = 45
} | ConvertTo-Json

Write-Host "`nSending JSON:" -ForegroundColor Yellow
Write-Host $body

try {
    $response = Invoke-WebRequest -Uri $endpoint `
        -Method POST `
        -ContentType "application/json" `
        -Body $body `
        -UseBasicParsing
    
    Write-Host "`nSuccess!" -ForegroundColor Green
    Write-Host "Status Code: $($response.StatusCode)" -ForegroundColor Green
    Write-Host "Response: $($response.Content)"
    
    Write-Host "`nNow check database with:" -ForegroundColor Cyan
    Write-Host "  SELECT TOP 5 * FROM SensorData ORDER BY CreatedAt DESC;" -ForegroundColor Gray
    Write-Host "  SELECT TOP 5 * FROM AQI_Calculator ORDER BY CreatedAt DESC;" -ForegroundColor Gray
    
} catch {
    Write-Host "`nError!" -ForegroundColor Red
    Write-Host "Status Code: $($_.Exception.Response.StatusCode.value__)" -ForegroundColor Red
    Write-Host "Error: $($_.Exception.Message)" -ForegroundColor Red
    
    if ($_.Exception.Response) {
        $reader = New-Object System.IO.StreamReader($_.Exception.Response.GetResponseStream())
        $reader.BaseStream.Position = 0
        $reader.DiscardBufferedData()
        $responseBody = $reader.ReadToEnd()
        Write-Host "Response Body: $responseBody" -ForegroundColor Red
    }
}

