# Hướng Dẫn Cập Nhật Dữ Liệu Real-Time

## Tổng Quan

Hệ thống IoT Telemetry Dashboard của bạn đã được cấu hình để **tự động cập nhật dữ liệu real-time** mà không cần làm mới trang web. Hệ thống sử dụng **Server-Sent Events (SSE)** để push dữ liệu mới từ server đến trình duyệt.

## Cách Hoạt Động

### 1. Khi Nhận Dữ Liệu JSON Mới

Khi thiết bị IoT gửi dữ liệu JSON đến endpoint `/api/telemetry`:

```
POST /api/telemetry
Content-Type: application/json

{
  "deviceId": "esp32-01",
  "temperature": 25.5,
  "humidity": 60.2,
  "aqi": 45,
  "pm25": 8.5,
  "timestamp": "2025-10-29T10:30:00Z"  // Optional
}
```

**Quy trình xử lý:**
1. ✅ Dữ liệu được lưu vào database
2. ✅ Server tự động broadcast dữ liệu mới đến tất cả clients đang kết nối SSE
3. ✅ Trang web **tự động cập nhật** mà không cần refresh:
   - Các KPI cards (AQI, PM2.5, Temperature, Humidity)
   - Charts (biểu đồ AQI và PM2.5)
   - Status indicator

### 2. Cơ Chế Real-Time

Hệ thống sử dụng **2 cơ chế song song**:

#### A. Server-Sent Events (SSE) - Ưu tiên
- Kết nối persistent giữa browser và server
- Server push dữ liệu mới ngay khi có
- **Không cần refresh trang**
- Tự động reconnect khi mất kết nối

#### B. Polling Fallback - Dự phòng
- Nếu SSE bị mất kết nối, hệ thống tự động chuyển sang polling
- Polling mỗi 8 giây để lấy dữ liệu mới
- Tự động thử reconnect SSE sau 5 giây

### 3. Luồng Dữ Liệu

```
Thiết bị IoT → POST /api/telemetry
                ↓
           Database (lưu trữ)
                ↓
     SseStreamServlet.broadcastToDevice()
                ↓
        SSE Clients (trình duyệt)
                ↓
    Cập nhật Dashboard tự động
```

## Kiểm Tra Hệ Thống

### 1. Kiểm Tra Kết Nối SSE

Mở **Developer Tools** (F12) trong trình duyệt:
- Tab **Console**: Xem log kết nối SSE
- Tab **Network**: Tìm request `/sse/stream` với type `eventsource`

**Trạng thái kết nối:**
- 🟢 **Connected**: Đang kết nối SSE, dữ liệu real-time
- 🟡 **Connecting**: Đang kết nối...
- 🔴 **Disconnected**: Mất kết nối, đang dùng polling

### 2. Test Gửi Dữ Liệu

#### Cách 1: Dùng curl (Command Line)
```bash
curl -X POST http://localhost:8080/aqi-dashboard/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "esp32-01",
    "temperature": 26.0,
    "humidity": 58.5,
    "aqi": 50,
    "pm25": 9.2
  }'
```

#### Cách 2: Dùng JavaScript (Browser Console)
```javascript
fetch('http://localhost:8080/aqi-dashboard/api/telemetry', {
  method: 'POST',
  headers: {
    'Content-Type': 'application/json'
  },
  body: JSON.stringify({
    deviceId: 'esp32-01',
    temperature: 27.5,
    humidity: 62.0,
    aqi: 55,
    pm25: 10.5
  })
});
```

#### Cách 3: Dùng Postman hoặc Insomnia
- Method: `POST`
- URL: `http://localhost:8080/aqi-dashboard/api/telemetry`
- Headers: `Content-Type: application/json`
- Body (JSON):
```json
{
  "deviceId": "esp32-01",
  "temperature": 25.0,
  "humidity": 60.0,
  "aqi": 45,
  "pm25": 8.0
}
```

### 3. Kiểm Tra Logs

Xem logs server để debug:
- SSE connection logs
- Broadcast logs
- Error logs

## Các Vấn Đề Thường Gặp

### Vấn đề: Dữ liệu không cập nhật tự động

**Nguyên nhân có thể:**
1. SSE không kết nối được
2. Format JSON không đúng
3. Device ID không khớp

**Giải pháp:**
1. Kiểm tra Console trong browser (F12)
2. Kiểm tra status indicator ở góc phải màn hình
3. Kiểm tra Network tab xem SSE request có lỗi không
4. Đảm bảo `deviceId` trong JSON POST khớp với device đang theo dõi

### Vấn đề: SSE bị mất kết nối liên tục

**Nguyên nhân:**
- Server timeout
- Network issues
- Firewall/Proxy chặn SSE

**Giải pháp:**
- Hệ thống tự động fallback sang polling
- Tự động reconnect sau 5 giây
- Kiểm tra network/firewall settings

### Vấn đề: Dữ liệu cũ không hiển thị

**Giải pháp:**
- Khi mở trang, hệ thống tự động load dữ liệu lịch sử (6 giờ gần nhất)
- Nếu cần xem dữ liệu cũ hơn, có thể thêm time range filters

## Cấu Hình

### Thay Đổi Polling Interval

Trong `DatabaseConfig.java`:
```java
public static int getSsePollSeconds() {
    return 5; // Thay đổi giá trị này (giây)
}
```

### Thay Đổi Timeout SSE

Trong `SseStreamServlet.java`:
```java
asyncContext.setTimeout(300000); // 5 phút (milliseconds)
```

## Tóm Tắt

✅ **Hệ thống đã được cấu hình để:**
- Tự động cập nhật khi nhận JSON mới
- Không cần refresh trang
- Tự động reconnect khi mất kết nối
- Fallback sang polling nếu SSE lỗi

✅ **Để test:**
- Gửi POST request với JSON data
- Quan sát dashboard tự động cập nhật
- Kiểm tra Console và Network tabs

✅ **Format JSON cần thiết:**
```json
{
  "deviceId": "esp32-01",  // Required
  "temperature": 25.0,      // Optional
  "humidity": 60.0,         // Optional
  "aqi": 45,                // Optional
  "pm25": 8.0,              // Optional
  "timestamp": "2025-10-29T10:30:00Z"  // Optional (dùng DB time nếu không có)
}
```

**Lưu ý:** Ít nhất một trong các metrics (temperature, humidity, aqi, pm25) phải có giá trị.

