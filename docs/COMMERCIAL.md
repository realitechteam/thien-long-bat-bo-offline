# Hướng dẫn mở server private (nhánh `commercial`)

> ⚠️ **Pháp lý:** Mở server thu phí trên game có bản quyền (Changyou/Sohu, FPT) là **vi phạm bản quyền thương mại**, rủi ro pháp lý thật. Tài liệu này phục vụ mục đích kỹ thuật/giáo dục. Phần thanh toán bằng tiền thật là do bạn tự chịu trách nhiệm — repo này không cung cấp tích hợp cổng thanh toán.

> ℹ️ **Phạm vi:** Đây là bản **0.26 (FPT 2009) gốc**. Các tính năng "Chuyển Sinh 2.9", map/boss/đồ custom, đồ hoạ mới, web nạp thẻ... **không có sẵn** và cần content + lập trình riêng. Tài liệu này giúp biến 0.26 thành server public chạy thật với rate, ĐMP, GM, 1PC, bảo mật.

---

## 1. Chuẩn bị

- Một máy chủ Linux có Docker (VPS có IP tĩnh, hoặc máy ở nhà trong LAN).
- Mở cổng **7384** và **3731** (firewall + NAT nếu sau router).
- Image: `ghcr.io/realitechteam/tlbb-server:0.26-commercial`.

```bash
git clone https://github.com/realitechteam/thien-long-bat-bo-offline
cd thien-long-bat-bo-offline
git checkout commercial
cp .env.example .env
nano .env          # chỉnh ADVERTISE_IP, EXP_RATE, ...
docker compose -f docker-compose.commercial.yml up -d
```

## 2. Cấu hình (file `.env`)

| Biến | Ý nghĩa | Ví dụ |
|---|---|---|
| `ADVERTISE_IP` | IP người chơi kết nối tới (IP public VPS / IP LAN) | `103.124.95.10` |
| `BIND_IP` | Chỉ lắng nghe trên 1 IP của máy chủ (mặc định mọi IP) | `0.0.0.0` |
| `EXP_RATE` | Tỉ lệ kinh nghiệm (gốc 10.0) | `50.0` |
| `DROP_RATE` | Tỉ lệ rơi đồ (gốc 1.0) | `2.0` |
| `PC_MAX` | Số acc tối đa / 1 máy (chống multibox) | `3` |
| `GM_GUIDS` | charguid của GM, cách nhau dấu phẩy | `1010000003,1010000050` |

Đổi rate/IP xong, chạy lại `docker compose -f docker-compose.commercial.yml up -d`.

## 3. Trỏ client cho người chơi

Người chơi cần client có `loginserver.txt` trỏ về server bạn. Tải client gốc (Releases),
rồi cấu hình lại địa chỉ và phát cho người chơi:

```powershell
# trên Windows
powershell -File scripts\configure-client.ps1 -ServerIp 103.124.95.10 -ClientDir .\client
# rồi nén .\client thành zip, đăng lên web tải game của bạn
```

## 4. Hệ thống ĐMP (point / nạp game)

`point` trong bảng `web.account` là điểm cash-shop (ĐMP). Quản lý bằng `scripts/admin-point.sh`:

```bash
./scripts/admin-point.sh add  player1 250000   # cộng 250k ĐMP (vd sau khi người chơi nạp)
./scripts/admin-point.sh get  player1
./scripts/admin-point.sh set  player1 0
./scripts/admin-point.sh top  20
```

> "Nạp thẻ tự động" = một web nhận thanh toán rồi gọi `admin-point.sh add` (hoặc UPDATE `web.account.point`).
> Việc tích hợp cổng thanh toán/thẻ cào là phần bạn tự làm, không nằm trong repo này.

## 5. Thiết lập GM

```bash
./scripts/set-gm.sh list                 # xem charguid của các nhân vật
# Cách bền vững: thêm charguid vào GM_GUIDS trong .env rồi up -d lại
# Cách nhanh (tạm thời tới khi tạo lại container):
./scripts/set-gm.sh add TenNhanVat
```

Lệnh GM thông dụng (gõ trong khung chat khi đăng nhập bằng tài khoản GM — tuỳ phiên bản):
`@help`, triệu hồi vật phẩm, dịch chuyển, thông báo toàn server... (tham khảo cộng đồng TLBB cho bộ lệnh đúng của bản 0.26).

## 6. Bảo mật (BẮT BUỘC cho server public)

- **Firewall: chỉ mở 7384 và 3731.** Tuyệt đối KHÔNG mở 3306 (MySQL), 12680 (billing), 777 (World) ra Internet. Compose đã không publish các cổng này — đừng tự thêm.
  ```bash
  sudo ufw allow 7384/tcp && sudo ufw allow 3731/tcp && sudo ufw enable
  ```
- `PC_MAX=3` chống cày thuê/multibox.
- Đặt mật khẩu mạnh cho tài khoản GM (GM có toàn quyền trong game).
- **Backup hằng ngày** (cron):
  ```bash
  ./scripts/backup.sh backup
  # ví dụ cron 3h sáng:  0 3 * * *  cd /path/repo && ./scripts/backup.sh backup
  ```
- (Nâng cao) Đổi mật khẩu DB mặc định: vì DB không mở ra ngoài nên ưu tiên thấp; nếu cần, đặt `DB_ROOT_PASSWORD` trong `.env` và cập nhật đồng bộ các file config nội bộ.

## 7. Vận hành

```bash
docker compose -f docker-compose.commercial.yml logs -f      # xem log
docker compose -f docker-compose.commercial.yml restart      # khởi động lại
docker compose -f docker-compose.commercial.yml down         # dừng (giữ dữ liệu)
docker exec -it tlbb-server bash                              # vào trong container
```

## 8. Cái KHÔNG có sẵn (cần dev riêng)
Chuyển Sinh, map/boss/đồ/thời trang/thú cưỡi custom, đồ hoạ 2.9, web nạp thẻ tự động,
điểm danh nhận quà, BXH trong game, anti-cheat. Những thứ này cần chỉnh sửa script Lua
(`Public/Data/Script/`), thêm content và (đôi khi) vá binary — không nằm trong bản dump 0.26.
