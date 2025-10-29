# Hướng Dẫn Gửi Dữ Liệu Telemetry

## Cách 1: Sử dụng HTML Test Page

1. Mở file `test-telemetry-data.html` trong trình duyệt
2. Điền thông tin:
   - **Base URL**: Thay đổi nếu context path khác (mặc định: `/aqi-dashboard-1.0.0`)
   - **Device ID**: `ESP32_01` (hoặc device ID khác)
   - **Timestamp**: (Tùy chọn) Để trống sẽ dùng thời gian server
   - **Các metric**: Temperature, Humidity, PM2.5, AQI
3. Click **"Gửi Dữ Liệu"** hoặc **"Tự Động Điền Dữ Liệu Mẫu"** hoặc **"Gửi Dữ Liệu Ngẫu Nhiên"**

## Cách 2: Sử dụng cURL (Command Line)

### Gửi dữ liệu đầy đủ:
```bash
curl -X POST http://localhost:8080/aqi-dashboard-1.0.0/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "ESP32_01",
    "timestamp": "2025-10-29T15:30:00Z",
    "temperature": 27.8,
    "humidity": 62.3,
    "pm25": 11.5,
    "aqi": 42
  }'
```

### Gửi chỉ một vài metric:
```bash
curl -X POST http://localhost:8080/aqi-dashboard-1.0.0/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "ESP32_01",
    "temperature": 28.5,
    "humidity": 60.0
  }'
```

### Gửi không có timestamp (sẽ dùng thời gian server):
```bash
curl -X POST http://localhost:8080/aqi-dashboard-1.0.0/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "ESP32_01",
    "pm25": 12.3,
    "aqi": 45
  }'
```

## Cách 3: Sử dụng PowerShell (Windows)

### Gửi dữ liệu đầy đủ:
```powershell
$body = @{
    deviceId = "ESP32_01"
    timestamp = "2025-10-29T15:30:00Z"
    temperature = 27.8
    humidity = 62.3
    pm25 = 11.5
    aqi = 42
} | ConvertTo-Json

Invoke-RestMethod -Uri "http://localhost:8080/aqi-dashboard-1.0.0/api/telemetry" `
    -Method Post `
    -ContentType "application/json" `
    -Body $body
```

### Gửi dữ liệu ngẫu nhiên tự động:
```powershell
# Script để gửi nhiều lần với dữ liệu ngẫu nhiên
for ($i = 1; $i -le 10; $i++) {
    $temp = [math]::Round((25 + Get-Random -Maximum 5), 1)
    $humidity = [math]::Round((50 + Get-Random -Maximum 20), 1)
    $pm25 = [math]::Round((8 + Get-Random -Maximum 10), 1)
    $aqi = Get-Random -Minimum 30 -Maximum 60
    
    $body = @{
        deviceId = "ESP32_01"
        temperature = $temp
        humidity = $humidity
        pm25 = $pm25
        aqi = $aqi
    } | ConvertTo-Json
    
    Invoke-RestMethod -Uri "http://localhost:8080/aqi-dashboard-1.0.0/api/telemetry" `
        -Method Post `
        -ContentType "application/json" `
        -Body $body
    
    Write-Host "Sent data $i: Temp=$temp, Humidity=$humidity, PM2.5=$pm25, AQI=$aqi"
    Start-Sleep -Seconds 2
}
```

## Cách 4: Sử dụng JavaScript Fetch (Browser Console)

Mở Developer Console (F12) và chạy:

```javascript
fetch('/aqi-dashboard-1.0.0/api/telemetry', {
    method: 'POST',
    headers: {
        'Content-Type': 'application/json'
    },
    body: JSON.stringify({
        deviceId: 'ESP32_01',
        temperature: 27.8,
        humidity: 62.3,
        pm25: 11.5,
        aqi: 42
    })
})
.then(response => {
    if (response.status === 204) {
        console.log('✅ Dữ liệu đã được gửi thành công!');
    } else {
        console.error('❌ Lỗi:', response.status);
    }
})
.catch(error => console.error('❌ Lỗi:', error));
```

## Cách 5: Sử dụng Postman

1. Tạo request mới:
   - **Method**: POST
   - **URL**: `http://localhost:8080/aqi-dashboard-1.0.0/api/telemetry`
2. Headers:
   - Key: `Content-Type`
   - Value: `application/json`
3. Body (chọn **raw** và **JSON**):
```json
{
    "deviceId": "ESP32_01",
    "timestamp": "2025-10-29T15:30:00Z",
    "temperature": 27.8,
    "humidity": 62.3,
    "pm25": 11.5,
    "aqi": 42
}
```
4. Click **Send**

## Lưu ý quan trọng:

1. **Context Path**: Thay đổi `/aqi-dashboard-1.0.0` thành context path thực tế của bạn nếu khác
2. **Port**: Thay đổi `8080` nếu server chạy trên port khác
3. **Device ID**: Phải khớp với device ID trong database (`ESP32_01`)
4. **Response**: Server trả về `204 No Content` khi thành công
5. **Timestamp**: Nếu không gửi, server sẽ tự động dùng thời gian UTC hiện tại từ database
6. **Metrics**: Cần ít nhất một metric (temperature, humidity, pm25, hoặc aqi)

## Kiểm tra kết quả:

Sau khi gửi dữ liệu:
1. Mở Dashboard để xem dữ liệu mới xuất hiện
2. Kiểm tra database bằng SQL:
```sql
SELECT TOP 10 * FROM SensorData ORDER BY CreatedAt DESC;
SELECT TOP 10 * FROM AQI_Calculator ORDER BY CreatedAt DESC;
```

