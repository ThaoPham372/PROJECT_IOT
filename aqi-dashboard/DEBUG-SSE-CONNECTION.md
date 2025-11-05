# 🔍 Debug: Dashboard Hiển Thị "Disconnected"

## ❌ Vấn Đề

Dashboard hiển thị "🔴 Disconnected" mặc dù POST request thành công (204).

## 🔑 Nguyên Nhân Có Thể

### 1. SSE Endpoint Không Kết Nối Được

**Triệu chứng:**
- Status luôn là "Disconnected"
- Console có lỗi SSE

**Nguyên nhân:**
- SSE endpoint URL sai
- Server không chạy hoặc SSE servlet chưa khởi tạo
- CORS issue
- Context path không đúng

### 2. SSE Connection Bị Đóng Ngay Sau Khi Mở

**Triệu chứng:**
- Status chuyển từ "Connecting" → "Connected" → "Disconnected" nhanh chóng
- Console có log SSE error

**Nguyên nhân:**
- Server timeout
- Network issue
- SSE servlet bị lỗi

### 3. Device ID Không Khớp

**Triệu chứng:**
- SSE kết nối thành công (Connected)
- Nhưng không nhận được data khi POST
- Console không có log "SSE data received"

**Nguyên nhân:**
- Device ID trong POST khác với device ID trong SSE connection
- Server broadcast nhưng không match được connection

## 🔍 Cách Debug

### Bước 1: Kiểm Tra Console Logs

**Mở Dashboard → F12 → Console Tab**

Bạn sẽ thấy các log sau khi trang load:

```
Dashboard initializing...
Base path: /aqi-dashboard
Current device ID: ESP32_01
Connecting to SSE: /aqi-dashboard/sse/stream?deviceId=ESP32_01
✅ SSE connection opened
✅ SSE connected event received: ...
Connection status updated: connected
```

**Nếu thấy:**
- ❌ `❌ SSE error` → SSE không kết nối được
- ❌ `❌ Failed to create EventSource` → Lỗi tạo EventSource
- ❌ `SSE connection closed` → SSE bị đóng

### Bước 2: Kiểm Tra Network Tab

**F12 → Network Tab → Filter: "sse" hoặc "stream"**

1. Tìm request: `/sse/stream?deviceId=...`
2. Kiểm tra:
   - **Type:** `eventsource`
   - **Status:** `200 OK` hoặc `(pending)`
   - **Headers:** `Content-Type: text/event-stream`

**Nếu thấy:**
- ❌ `404 Not Found` → SSE endpoint không tồn tại (context path sai)
- ❌ `500 Internal Server Error` → Server lỗi
- ❌ `Connection refused` → Server không chạy

### Bước 3: Kiểm Tra SSE URL

**Trong Console:**
```javascript
// Kiểm tra SSE URL
console.log('Base path:', basePath);
console.log('Device ID:', currentDeviceId);
console.log('SSE URL:', basePath + '/sse/stream?deviceId=' + currentDeviceId);
```

**Kiểm tra:**
- Base path có đúng không? (thường là `/aqi-dashboard`)
- Device ID có đúng không? (thường là `ESP32_01`)
- URL có hợp lệ không?

### Bước 4: Kiểm Tra Server Logs

**Xem server console/logs:**

Tìm các log:
- `SseStreamServlet initialized`
- `New SSE connection for device: ...`
- `SSE connection established`
- `Broadcasting telemetry to SSE clients for device: ...`

**Nếu không thấy:**
- SSE servlet chưa khởi tạo → Server restart
- Không có connection → SSE không kết nối được

### Bước 5: Test SSE Endpoint Trực Tiếp

**Mở browser và truy cập:**
```
http://localhost:8080/aqi-dashboard/sse/stream?deviceId=ESP32_01
```

**Kết quả mong đợi:**
- Trang hiển thị text stream (không phải HTML)
- Có event: `event: connected`
- Có data: `event: data`

**Nếu thấy:**
- ❌ `404 Not Found` → Context path sai
- ❌ `500 Error` → Server lỗi
- ❌ HTML page → Endpoint không đúng

## 🛠️ Giải Pháp

### Giải Pháp 1: Sửa Context Path

**Nếu SSE endpoint trả về 404:**

1. Kiểm tra context path trong URL dashboard:
   ```
   http://localhost:8080/aqi-dashboard/...
   ```
   Context path là: `/aqi-dashboard`

2. Đảm bảo SSE URL đúng:
   ```
   /aqi-dashboard/sse/stream?deviceId=ESP32_01
   ```

### Giải Pháp 2: Kiểm Tra Server

**Nếu SSE không kết nối được:**

1. Kiểm tra server đang chạy:
   ```bash
   # Kiểm tra process
   # Windows: Task Manager
   # Linux: ps aux | grep java
   ```

2. Kiểm tra server logs xem có lỗi không

3. Restart server nếu cần

### Giải Pháp 3: Kiểm Tra Device ID

**Nếu SSE connected nhưng không nhận data:**

1. **Trong Dashboard Console:**
   ```javascript
   console.log('Dashboard device ID:', currentDeviceId);
   ```

2. **Trong test file:**
   - Đảm bảo `deviceId` khớp CHÍNH XÁC

3. **Test:**
   - Gửi POST với device ID đúng
   - Kiểm tra Console có log "📊 SSE data received" không

### Giải Pháp 4: Kiểm Tra CORS (Nếu Dùng Cross-Origin)

**Nếu SSE bị chặn bởi CORS:**

1. Kiểm tra server có set CORS headers cho SSE không
2. SSE servlet đã có `Access-Control-Allow-Origin: *` trong code

### Giải Pháp 5: Fallback Polling

**Nếu SSE không hoạt động, hệ thống sẽ tự động chuyển sang polling:**

- Polling sẽ chạy mỗi 8 giây
- Dashboard vẫn cập nhật, nhưng không real-time như SSE
- Status sẽ hiển thị "🔴 Disconnected - Using polling fallback"

## 📋 Checklist Debug

Khi dashboard hiển thị "Disconnected", kiểm tra:

- [ ] Server đang chạy
- [ ] Console có log SSE connection attempt
- [ ] Network tab có SSE request `/sse/stream`
- [ ] SSE request status là 200 hoặc pending
- [ ] Server logs có "SSE connection established"
- [ ] Context path đúng (`/aqi-dashboard`)
- [ ] Device ID khớp giữa dashboard và POST request
- [ ] Không có CORS errors
- [ ] Không có firewall/proxy chặn SSE

## 🎯 Test Nhanh

**1. Mở Dashboard Console (F12)**
```javascript
// Kiểm tra SSE connection
console.log('EventSource:', eventSource);
console.log('ReadyState:', eventSource?.readyState);
// 0 = CONNECTING, 1 = OPEN, 2 = CLOSED
```

**2. Test SSE Endpoint Trực Tiếp**
```
http://localhost:8080/aqi-dashboard/sse/stream?deviceId=ESP32_01
```

**3. Kiểm Tra Server Logs**
- Tìm log "SSE connection established"
- Tìm log "Broadcasting telemetry"

**4. Gửi Test Data**
- Dùng test-telemetry-data.html
- Gửi với device ID đúng
- Kiểm tra Console có log "📊 SSE data received"

## 💡 Tips

1. **Luôn kiểm tra Console trước** - Có nhiều thông tin debug
2. **Kiểm tra Network tab** - Xem SSE request có tồn tại không
3. **Kiểm tra server logs** - Xem server có nhận và broadcast không
4. **Test SSE endpoint trực tiếp** - Để isolate vấn đề

## 🔄 Auto-Reconnect

Hệ thống đã được cấu hình để:
- Tự động reconnect SSE sau 5 giây nếu mất kết nối
- Tự động chuyển sang polling nếu SSE không hoạt động
- Tự động thử lại SSE khi polling detect data mới

Nếu vẫn "Disconnected", có thể:
- SSE endpoint không accessible
- Server chưa khởi tạo SSE servlet
- Context path không đúng

---

**Nhớ:** Kiểm tra Console logs trước! Đó là nơi có nhiều thông tin debug nhất! 🔍

