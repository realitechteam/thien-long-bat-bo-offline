# Các bản vá so với billing_go gốc

Nguồn gốc: https://github.com/liuguangw/billing_go (MIT, Copyright 2018 流光).

Bản 0.26 (FPT 2009) gửi gói tin keep-alive / một số gói ngắn hơn so với giả định
của billing_go gốc, khiến server **panic** (`index out of range`) ngay khi Login
kết nối. Hai thay đổi nhỏ dưới đây giúp billing chịu được sai lệch độ dài gói:

### 1. `services/packet_data_reader.go`
Đọc dữ liệu gói **an toàn biên**: khi đọc vượt quá độ dài buffer thì trả về `0`
(thay vì panic). Giữ nguyên hành vi với mọi gói tin đúng kích thước.
- Thêm hàm `at(i)` đọc byte có kiểm tra biên.
- `ReadByteValue/ReadUint16/ReadLeUint16/ReadInt/ReadLeInt/ReadBytes` dùng `at()`.
- `ReadBytes` trả về bản sao, phần thiếu đệm `0`.

### 2. `services/handle/handle_connection.go`
Bọc `handler.GetResponse(packet)` trong `recover()` — nếu một gói tin lỗi gây panic
thì chỉ bỏ qua gói đó, **không làm sập cả tiến trình billing**.

Cả hai thay đổi đều mang tính phòng thủ, không thay đổi logic xác thực.
