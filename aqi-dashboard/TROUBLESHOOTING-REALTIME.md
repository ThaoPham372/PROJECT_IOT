# 🔧 Troubleshooting: Dashboard Không Cập Nhật Real-Time

## ❌ Vấn Đề: Dashboard Không Cập Nhật Khi Gửi JSON

Khi bạn gửi JSON từ `test-telemetry-data.html` nhưng dashboard không cập nhật real-time, đây là các điều kiện và cách kiểm tra:

## 🔑 Điều Kiện QUAN TRỌNG

### 1. ✅ **Device ID PHẢI KHỚP CHÍNH XÁC**

**Đây là nguyên nhân chính trong 90% trường hợp!**

- Dashboard mặc định theo dõi: `ESP32_01` (case-sensitive)
- Nếu bạn gửi với `deviceId` khác → Dashboard KHÔNG nhận được real-time updates
- SSE matching là **exact string match** (không phân biệt hoa thường nhưng phải khớp chính xác)

**Ví dụ:**
- ✅ Dashboard theo dõi: `ESP32_01`
- ✅ Gửi với: `ESP32_01` → **Hoạt động**
- ❌ Gửi với: `esp32-01` → **KHÔNG hoạt động**
- ❌ Gửi với: `ESP32_02` → **KHÔNG hoạt động**
- ❌ Gửi với: `esp32_01` → **KHÔNG hoạt động**

### 2. ✅ **Dashboard Phải Đang Mở**

- Dashboard phải đang mở trong trình duyệt
- SSE connection phải đã được thiết lập (tự động khi trang load)
- Kiểm tra status indicator ở góc phải màn hình:
  - 🟢 **Connected** = SSE đang hoạt động
  - 🟡 **Connecting** = Đang kết nối
  - 🔴 **Disconnected** = Mất kết nối, đang dùng polling

### 3. ✅ **Server Phải Đang Chạy**

- Server phải accessible từ thiết bị test
- Database phải được cấu hình và kết nối thành công
- SSE servlet phải đã được khởi tạo

### 4. ✅ **JSON Format Đúng**

- Header: `Content-Type: application/json`
- Có `deviceId` (bắt buộc)
- Có ít nhất 1 trong 4 metrics (temperature, humidity, aqi, pm25)
- Số phải là number (không phải string)

## 🔍 Cách Kiểm Tra và Debug

### Bước 1: Kiểm Tra Device ID

**Trong Dashboard:**
1. Mở Developer Tools (F12)
2. Console tab
3. Tìm log: `SSE connected` hoặc `currentDeviceId`
4. Copy device ID đó

**Trong test-telemetry-data.html:**
1. Đảm bảo `deviceId` input khớp CHÍNH XÁC với dashboard
2. Sử dụng nút "🔍 Kiểm Tra SSE Connection" để verify

### Bước 2: Kiểm Tra SSE Connection

**Trong Dashboard (F12 → Console):**
```javascript
// Kiểm tra SSE connection
console.log('Current Device ID:', currentDeviceId);
console.log('SSE Status:', eventSource?.readyState);
// 0 = CONNECTING, 1 = OPEN, 2 = CLOSED
```

**Trong Network Tab:**
1. Tìm request: `/sse/stream?deviceId=...`
2. Type phải là: `eventsource`
3. Status phải là: `200 OK` hoặc `(pending)`

### Bước 3: Kiểm Tra JSON POST

**Trong test-telemetry-data.html:**
1. Gửi dữ liệu
2. Kiểm tra response:
   - `204 No Content` = ✅ Thành công
   - `400 Bad Request` = ❌ Format sai
   - `415 Unsupported Media Type` = ❌ Thiếu header

**Trong Dashboard Console:**
- Sau khi gửi, kiểm tra có log: `SSE data received` không
- Nếu không có → Device ID không khớp hoặc SSE bị lỗi

### Bước 4: Kiểm Tra Server Logs

**Xem server console/logs:**
- Tìm log: `Broadcasting telemetry to SSE clients for device: ...`
- Nếu có log nhưng dashboard không cập nhật → Device ID không khớp
- Nếu không có log → JSON POST có vấn đề

## 🛠️ Giải Pháp

### Giải Pháp 1: Đảm Bảo Device ID Khớp

**Cách 1: Sửa test file để khớp với dashboard**
```javascript
// Trong test-telemetry-data.html
document.getElementById('deviceId').value = 'ESP32_01'; // Khớp với dashboard
```

**Cách 2: Kiểm tra dashboard đang theo dõi device nào**
```javascript
// Trong dashboard Console (F12)
console.log(currentDeviceId);
// Copy device ID đó và dùng trong test file
```

### Giải Pháp 2: Kiểm Tra Base URL

**Context path thường là:**
- ✅ `http://localhost:8080/aqi-dashboard`
- ❌ `http://localhost:8080/aqi-dashboard-1.0.0` (sai)

**Cách kiểm tra:**
- Mở dashboard trong browser
- Xem URL: `http://localhost:8080/aqi-dashboard/...`
- Copy context path đó

### Giải Pháp 3: Kiểm Tra SSE Connection

**Nếu SSE bị mất kết nối:**
1. Refresh dashboard
2. Kiểm tra Console xem có lỗi SSE không
3. Kiểm tra Network tab xem SSE request có bị lỗi không

**Nếu SSE không kết nối được:**
- Kiểm tra server đang chạy
- Kiểm tra firewall/proxy
- Kiểm tra context path

### Giải Pháp 4: Test với curl

**Test trực tiếp bằng command line:**
```bash
curl -X POST http://localhost:8080/aqi-dashboard/api/telemetry \
  -H "Content-Type: application/json" \
  -d '{
    "deviceId": "ESP32_01",
    "temperature": 25.5,
    "humidity": 60.2,
    "aqi": 45,
    "pm25": 8.5
  }'
```

**Nếu nhận `204 No Content` → Server nhận được data**
- Kiểm tra dashboard có cập nhật không
- Nếu không → Device ID không khớp

## 📋 Checklist Debug

Trước khi báo lỗi, hãy kiểm tra:

- [ ] Dashboard đang mở và SSE đang connected (🟢)
- [ ] Device ID trong test file khớp CHÍNH XÁC với dashboard
- [ ] Base URL đúng (context path chính xác)
- [ ] JSON POST thành công (204 response)
- [ ] Server logs có ghi "Broadcasting telemetry"
- [ ] Console trong dashboard có log SSE events
- [ ] Network tab có SSE request `/sse/stream`

## 🎯 Các Lỗi Thường Gặp

### Lỗi 1: Device ID Không Khớp

**Triệu chứng:**
- JSON POST thành công (204)
- Dashboard không cập nhật
- Server logs: "No active SSE connections for device: ..."

**Giải pháp:**
- Đảm bảo deviceId khớp chính xác (case-sensitive)

### Lỗi 2: SSE Không Kết Nối

**Triệu chứng:**
- Dashboard hiển thị 🔴 Disconnected
- Console có lỗi SSE

**Giải pháp:**
- Refresh dashboard
- Kiểm tra server đang chạy
- Kiểm tra context path

### Lỗi 3: JSON Format Sai

**Triệu chứng:**
- Response 400 Bad Request
- Error message về format

**Giải pháp:**
- Kiểm tra JSON format
- Đảm bảo số là number, không phải string
- Đảm bảo có deviceId và ít nhất 1 metric

### Lỗi 4: Context Path Sai

**Triệu chứng:**
- 404 Not Found
- Connection refused

**Giải pháp:**
- Kiểm tra context path trong URL dashboard
- Copy chính xác vào test file

## 💡 Tips

1. **Luôn kiểm tra Device ID trước** - Đây là nguyên nhân chính 90% trường hợp
2. **Sử dụng nút "Kiểm Tra SSE Connection"** trong test file để debug
3. **Mở Console trong dashboard** để xem real-time logs
4. **Kiểm tra server logs** để xem server có nhận và broadcast data không

## 📞 Nếu Vẫn Không Hoạt Động

1. Kiểm tra lại tất cả các điều kiện trên
2. Xem server logs để tìm lỗi
3. Test với curl để isolate vấn đề
4. Kiểm tra database có lưu data không (query trực tiếp)

---

**Nhớ:** Device ID phải khớp CHÍNH XÁC! Đây là điều kiện quan trọng nhất! 🔑

