# Hướng Dẫn Kết Nối Real-Time cho Thiết Bị IoT

## 📋 Tổng Quan

Để kết nối real-time với hệ thống dashboard, thiết bị IoT của bạn cần **gửi dữ liệu JSON** đến server. Khi server nhận được dữ liệu, nó sẽ tự động broadcast đến dashboard qua **Server-Sent Events (SSE)**, giúp dashboard cập nhật ngay lập tức mà không cần refresh.

## 🔑 Điều Kiện Kết Nối Real-Time

### 1. Yêu Cầu Bắt Buộc

✅ **Thiết bị IoT phải có:**
- Kết nối Internet (WiFi hoặc Ethernet)
- Khả năng gửi HTTP POST request
- Thư viện JSON (hoặc có thể format JSON thủ công)

### 2. Điều Kiện Server

✅ **Server phải:**
- Đang chạy và accessible từ thiết bị IoT
- Database đã được cấu hình và kết nối thành công
- SSE servlet đã được khởi tạo

### 3. Điều Kiện Dashboard

✅ **Dashboard phải:**
- Đang mở trong trình duyệt
- Kết nối SSE đã được thiết lập (tự động khi trang load)
- Device ID phải khớp với device ID mà thiết bị gửi

## 📡 Cách Thiết Bị IoT Gửi Dữ Liệu

### Endpoint

```
POST http://[SERVER_ADDRESS]/aqi-dashboard/api/telemetry
```

**Ví dụ:**
- Local: `http://localhost:8080/aqi-dashboard/api/telemetry`
- Remote: `http://your-server.com:8080/aqi-dashboard/api/telemetry`

### Headers Bắt Buộc

```
Content-Type: application/json
```

### Format JSON

```json
{
  "deviceId": "esp32-01",
  "temperature": 25.5,
  "humidity": 60.2,
  "aqi": 45,
  "pm25": 8.5,
  "timestamp": "2025-10-29T10:30:00Z"
}
```

### Các Trường Dữ Liệu

| Trường | Bắt Buộc | Kiểu | Mô Tả | Ví Dụ |
|--------|----------|------|-------|-------|
| `deviceId` | ✅ **YES** | String | ID duy nhất của thiết bị | `"esp32-01"` |
| `temperature` | ⚠️ Optional* | Number | Nhiệt độ (°C) | `25.5` |
| `humidity` | ⚠️ Optional* | Number | Độ ẩm (%) | `60.2` |
| `aqi` | ⚠️ Optional* | Integer | Chỉ số chất lượng không khí | `45` |
| `pm25` | ⚠️ Optional* | Number | PM2.5 (μg/m³) | `8.5` |
| `timestamp` | ❌ Optional | String | ISO 8601 format | `"2025-10-29T10:30:00Z"` |

**Lưu ý:** ⚠️ Phải có **ít nhất 1 trong 4 metrics** (temperature, humidity, aqi, pm25)

### Response Codes

| Code | Ý Nghĩa | Xử Lý |
|------|---------|-------|
| `204 No Content` | ✅ Thành công | Dữ liệu đã được lưu và broadcast |
| `400 Bad Request` | ❌ Lỗi format | Kiểm tra lại JSON format |
| `415 Unsupported Media Type` | ❌ Thiếu header | Thêm `Content-Type: application/json` |
| `500 Internal Server Error` | ❌ Lỗi server | Kiểm tra logs server |

## 💻 Code Mẫu cho Thiết Bị IoT

### 1. ESP32 (Arduino/PlatformIO)

```cpp
#include <WiFi.h>
#include <HTTPClient.h>
#include <ArduinoJson.h>

// WiFi credentials
const char* ssid = "YOUR_WIFI_SSID";
const char* password = "YOUR_WIFI_PASSWORD";

// Server URL
const char* serverUrl = "http://your-server.com:8080/aqi-dashboard/api/telemetry";
const char* deviceId = "esp32-01";

void setup() {
  Serial.begin(115200);
  
  // Connect to WiFi
  WiFi.begin(ssid, password);
  while (WiFi.status() != WL_CONNECTED) {
    delay(500);
    Serial.print(".");
  }
  Serial.println("WiFi connected!");
}

void loop() {
  // Read sensor data
  float temperature = readTemperature();  // Your sensor function
  float humidity = readHumidity();        // Your sensor function
  int aqi = readAQI();                   // Your sensor function
  float pm25 = readPM25();                // Your sensor function
  
  // Send data to server
  sendTelemetry(temperature, humidity, aqi, pm25);
  
  delay(5000); // Send every 5 seconds
}

void sendTelemetry(float temp, float hum, int aqi, float pm25) {
  HTTPClient http;
  http.begin(serverUrl);
  http.addHeader("Content-Type", "application/json");
  
  // Create JSON
  DynamicJsonDocument doc(1024);
  doc["deviceId"] = deviceId;
  doc["temperature"] = temp;
  doc["humidity"] = hum;
  doc["aqi"] = aqi;
  doc["pm25"] = pm25;
  // timestamp is optional - server will use current time if not provided
  
  String jsonString;
  serializeJson(doc, jsonString);
  
  // Send POST request
  int httpResponseCode = http.POST(jsonString);
  
  if (httpResponseCode == 204) {
    Serial.println("Data sent successfully!");
  } else {
    Serial.printf("Error: %d\n", httpResponseCode);
    String response = http.getString();
    Serial.println(response);
  }
  
  http.end();
}
```

### 2. Python (Raspberry Pi, PC)

```python
import requests
import json
from datetime import datetime

SERVER_URL = "http://your-server.com:8080/aqi-dashboard/api/telemetry"
DEVICE_ID = "raspberry-pi-01"

def read_sensors():
    """Read sensor data - implement your sensor reading logic"""
    # Example sensor readings
    temperature = 25.5
    humidity = 60.2
    aqi = 45
    pm25 = 8.5
    return temperature, humidity, aqi, pm25

def send_telemetry(temperature, humidity, aqi, pm25):
    """Send telemetry data to server"""
    
    # Prepare JSON data
    data = {
        "deviceId": DEVICE_ID,
        "temperature": temperature,
        "humidity": humidity,
        "aqi": aqi,
        "pm25": pm25
        # Optional: "timestamp": datetime.utcnow().isoformat() + "Z"
    }
    
    # Send POST request
    headers = {
        "Content-Type": "application/json"
    }
    
    try:
        response = requests.post(SERVER_URL, json=data, headers=headers, timeout=5)
        
        if response.status_code == 204:
            print("✅ Data sent successfully!")
            return True
        else:
            print(f"❌ Error: {response.status_code}")
            print(f"Response: {response.text}")
            return False
            
    except requests.exceptions.RequestException as e:
        print(f"❌ Connection error: {e}")
        return False

# Main loop
if __name__ == "__main__":
    import time
    
    while True:
        temp, hum, aqi, pm25 = read_sensors()
        send_telemetry(temp, hum, aqi, pm25)
        time.sleep(5)  # Send every 5 seconds
```

### 3. Node.js (NodeMCU, ESP8266)

```javascript
const http = require('http');

const SERVER_HOST = 'your-server.com';
const SERVER_PORT = 8080;
const DEVICE_ID = 'esp8266-01';

function sendTelemetry(temperature, humidity, aqi, pm25) {
    const data = JSON.stringify({
        deviceId: DEVICE_ID,
        temperature: temperature,
        humidity: humidity,
        aqi: aqi,
        pm25: pm25
    });
    
    const options = {
        hostname: SERVER_HOST,
        port: SERVER_PORT,
        path: '/aqi-dashboard/api/telemetry',
        method: 'POST',
        headers: {
            'Content-Type': 'application/json',
            'Content-Length': data.length
        }
    };
    
    const req = http.request(options, (res) => {
        if (res.statusCode === 204) {
            console.log('✅ Data sent successfully!');
        } else {
            console.log(`❌ Error: ${res.statusCode}`);
        }
    });
    
    req.on('error', (e) => {
        console.error(`❌ Connection error: ${e.message}`);
    });
    
    req.write(data);
    req.end();
}

// Example usage
setInterval(() => {
    const temp = 25.5;  // Read from sensor
    const hum = 60.2;   // Read from sensor
    const aqi = 45;     // Read from sensor
    const pm25 = 8.5;   // Read from sensor
    
    sendTelemetry(temp, hum, aqi, pm25);
}, 5000); // Send every 5 seconds
```

## 🔍 Cách Kiểm Tra Kết Nối

### 1. Test với curl (Command Line)

```bash
curl -X POST http://localhost:8080/aqi-dashboard/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "esp32-01",
    "temperature": 25.5,
    "humidity": 60.2,
    "aqi": 45,
    "pm25": 8.5
  }'
```

**Kết quả mong đợi:**
- Status code: `204 No Content` (không có body)
- Dashboard tự động cập nhật trong vài giây

### 2. Test với Postman

1. Method: `POST`
2. URL: `http://your-server:8080/aqi-dashboard/api/telemetry`
3. Headers: `Content-Type: application/json`
4. Body (raw JSON):
```json
{
  "deviceId": "esp32-01",
  "temperature": 25.5,
  "humidity": 60.2,
  "aqi": 45,
  "pm25": 8.5
}
```

### 3. Kiểm Tra Dashboard

1. Mở dashboard trong trình duyệt
2. Xem Developer Tools (F12) → Console tab
3. Gửi dữ liệu từ thiết bị
4. Kiểm tra:
   - Console log: `SSE connected` hoặc `SSE data received`
   - Dashboard tự động cập nhật số liệu
   - Status indicator: 🟢 Connected

## ⚠️ Lưu Ý Quan Trọng

### 1. Device ID Phải Khớp

✅ **Quan trọng:** `deviceId` trong JSON POST phải khớp với device ID mà dashboard đang theo dõi.

- Dashboard mặc định theo dõi: `ESP32_01` (hoặc device ID được cấu hình)
- Nếu thiết bị gửi với `deviceId` khác, dashboard sẽ không nhận được real-time updates
- Giải pháp: Đảm bảo `deviceId` trong code thiết bị khớp với dashboard

### 2. Format JSON Đúng

✅ **Phải đúng format:**
- Tất cả số phải là số (không phải string)
- `deviceId` phải là string
- `timestamp` (nếu có) phải là ISO 8601 format: `"2025-10-29T10:30:00Z"`

❌ **Sai:**
```json
{
  "deviceId": 123,  // ❌ Phải là string
  "temperature": "25.5",  // ❌ Phải là number
  "aqi": "45"  // ❌ Phải là number
}
```

✅ **Đúng:**
```json
{
  "deviceId": "esp32-01",  // ✅ String
  "temperature": 25.5,     // ✅ Number
  "aqi": 45                 // ✅ Number
}
```

### 3. Tần Suất Gửi Dữ Liệu

⚠️ **Khuyến nghị:**
- Gửi mỗi 5-10 giây cho real-time monitoring
- Không nên gửi quá thường xuyên (< 1 giây) để tránh overload server
- Có thể gửi theo sự kiện (khi giá trị thay đổi đáng kể)

### 4. Xử Lý Lỗi

✅ **Nên implement:**
- Retry logic khi gửi thất bại
- Logging để debug
- Timeout handling
- Error handling cho network issues

**Ví dụ retry logic:**
```python
def send_telemetry_with_retry(data, max_retries=3):
    for attempt in range(max_retries):
        if send_telemetry(data):
            return True
        time.sleep(2 ** attempt)  # Exponential backoff
    return False
```

## 🔧 Troubleshooting

### Vấn đề: Dashboard không cập nhật

**Nguyên nhân có thể:**
1. Device ID không khớp
2. JSON format sai
3. Server không nhận được request
4. SSE connection bị mất

**Giải pháp:**
1. Kiểm tra `deviceId` trong JSON và dashboard
2. Test với curl để xác nhận server nhận được data
3. Kiểm tra Console trong browser (F12)
4. Kiểm tra server logs

### Vấn đề: Lỗi 400 Bad Request

**Nguyên nhân:**
- JSON format sai
- Thiếu `deviceId`
- Không có metric nào (cần ít nhất 1 trong 4)

**Giải pháp:**
- Kiểm tra JSON format bằng JSON validator
- Đảm bảo có `deviceId` và ít nhất 1 metric

### Vấn đề: Lỗi 415 Unsupported Media Type

**Nguyên nhân:**
- Thiếu header `Content-Type: application/json`

**Giải pháp:**
- Thêm header vào HTTP request

### Vấn đề: Timeout hoặc Connection Refused

**Nguyên nhân:**
- Server không chạy
- Firewall chặn
- Sai URL/port

**Giải pháp:**
- Kiểm tra server đang chạy
- Kiểm tra firewall settings
- Verify URL và port

## 📊 Quy Trình Hoạt Động

```
1. Thiết bị IoT đọc sensor data
   ↓
2. Format thành JSON với deviceId
   ↓
3. POST đến /api/telemetry
   ↓
4. Server lưu vào database
   ↓
5. Server broadcast qua SSE
   ↓
6. Dashboard nhận và cập nhật real-time
```

## ✅ Checklist Kết Nối

Trước khi deploy thiết bị IoT, đảm bảo:

- [ ] Server đang chạy và accessible
- [ ] Database đã được cấu hình
- [ ] `deviceId` trong code khớp với dashboard
- [ ] JSON format đúng (số là number, không phải string)
- [ ] Header `Content-Type: application/json` được thêm
- [ ] Có ít nhất 1 trong 4 metrics (temperature, humidity, aqi, pm25)
- [ ] Test với curl/Postman trước khi deploy
- [ ] Dashboard đang mở và kết nối SSE

## 🎯 Kết Luận

Để kết nối real-time thành công, thiết bị IoT chỉ cần:
1. ✅ Gửi HTTP POST với JSON đúng format
2. ✅ Có `deviceId` khớp với dashboard
3. ✅ Có ít nhất 1 metric (temperature, humidity, aqi, pm25)
4. ✅ Server đang chạy và accessible

Hệ thống sẽ tự động:
- Lưu dữ liệu vào database
- Broadcast đến dashboard qua SSE
- Cập nhật real-time mà không cần refresh

**Không cần cấu hình phức tạp, chỉ cần gửi JSON là xong!** 🚀

