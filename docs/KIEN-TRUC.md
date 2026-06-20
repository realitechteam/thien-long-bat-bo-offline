# Kiến trúc & quá trình dựng lại

Tài liệu này ghi lại cách server TLBB 0.26 được mổ xẻ từ máy ảo gốc và đóng gói thành Docker.

## 1. Điểm xuất phát
- **Server gốc**: máy ảo VMware `Ubuntu.vmdk` (Ubuntu 10.04 LTS **i386**, kernel 2.6.32).
- **Client**: thư mục game Windows (engine Ogre3D + CEGUI + FMOD + DirectX9).
- Server là server lậu đời ~2009 (FPT), binary biên dịch tháng 12/2007.

## 2. Trích xuất rootfs từ .vmdk
Không cài VMware. Dùng một container privileged:
```
qemu-img convert -O raw Ubuntu.vmdk ubuntu.raw
mount -o ro,loop,offset=1048576 ubuntu.raw /mnt/vm    # phân vùng 1 ở sector 2048
tar -C /mnt/vm -c . | docker import - tlbb:base
```
→ image `tlbb:base` = nguyên userland Ubuntu 10.04 i386. Kernel WSL2 chạy được ELF 32-bit
(IA32 emulation), nên `mysqld`, `Server`... chạy native, không cần qemu khi chơi.

## 3. Thành phần server (trong /home/tlbb)
| Tiến trình | Mô tả |
|---|---|
| `ShareMemory` | Bộ nhớ chia sẻ System V, đệm dữ liệu giữa các tiến trình |
| `World` (777) | Server thế giới |
| `Login` (7384) | Cổng đăng nhập client kết nối tới |
| `Server` (3731) | Server game chính |
| `mysqld` 5.0.45 | Database (kết nối qua **unixODBC + MyODBC 3.51**) |

Khởi động tuần tự bởi `run.sh`: `shm → World → Login → Server` (~90s).

## 4. Database
- `web.account` — tài khoản đăng nhập (mật khẩu **MD5**). Vd: `makute` = md5("1").
- `tlbbdb.t_char`, `t_pet`, `t_guild`... — nhân vật, thú, bang hội, vật phẩm.
- User DB: `root`/`qwerty`, game dùng `tlbb`/`tlbb1234`.
- ⚠️ Grant gốc chỉ cho host `192.168.1.%`. Khi chạy 1 máy (localhost) phải thêm grant
  cho `127.0.0.1`/`localhost` — xem `docker/init.sql`.

## 5. Mắt xích bị thiếu: Billing server
Login **không** tự kiểm tra mật khẩu — nó gửi gói `LBAskAuth` tới một **Billing/Account
server** riêng (cổng 12680) rồi nhận `BLRetAuth`. Bản dump máy ảo **không kèm** binary
billing (ServerInfo trỏ sang máy khác `192.168.1.33`).

→ Giải pháp: dùng [`billing_go`](https://github.com/liuguangw/billing_go) (Go, MIT) xác
thực thẳng vào `web.account`. Bản 0.26 gửi gói keep-alive ngắn hơn giả định của billing_go
nên cần **vá đọc gói an toàn biên** (xem `billing-src/PATCHES.md`), nếu không sẽ panic.

## 6. Mạng: vì sao 127.0.0.1 hoạt động
- Mọi IP `192.168.1.3` trong config đổi thành `127.0.0.1`.
- Quan trọng: các binary **bind `0.0.0.0`** bất kể giá trị IP trong config — IP đó chỉ dùng
  để **báo cho client** biết địa chỉ game server. Nhờ vậy:
  - Docker publish cổng `7384`/`3731` ra `localhost` Windows → client kết nối được.
  - Login báo "game server ở `127.0.0.1`" → client (cùng máy) kết nối đúng chỗ Docker forward.
- ShareMemory cần `kernel.shmmax` → set qua `sysctls` trong compose.

## 7. Đóng gói
- `Dockerfile` multi-stage: build `billing` từ source → image cuối `FROM tlbb:base` + sửa config + entrypoint.
- `entrypoint.sh`: seed DB vào volume (lần đầu) → mysqld → grants → billing → run.sh → giữ container sống, tắt sạch khi nhận SIGTERM.
- `init: true` (tini) dọn process zombie.
- Volume `tlbb-mysql` giữ tài khoản/nhân vật.

## 8. Luồng đăng nhập (đã kiểm chứng qua log)
```
Client ─CLAskLogin→ Login ─LBAskAuth→ Billing ─(check web.account)→ BLRetAuth OK
Login ─LWNotifyUser→ World ;  Client ─CLAskCharList/CreateChar→ Login (tlbbdb)
Client ─CLAskCharLogin→ Login ─SendQueuePlayerToWorld→ World  ✅ vào game
```
