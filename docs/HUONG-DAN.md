# Hướng dẫn chi tiết

## Cài đặt lần đầu
1. Cài [Docker Desktop](https://www.docker.com/products/docker-desktop/).
2. Mở Docker Desktop → **Settings → General** → bật **Use the WSL 2 based engine**
   (đừng dùng Hyper-V — nó đòi cấp RAM cố định lớn và hay lỗi).
3. Tải dự án:
   ```powershell
   git clone https://github.com/realitechteam/thien-long-bat-bo-offline
   cd thien-long-bat-bo-offline
   ```
4. Double-click **`TLBB-Choi.cmd`** (hoặc chạy trong terminal).

Lần đầu sẽ tải:
- Image server từ ghcr.io (~370 MB)
- Client game từ Releases (~1.2 GB) → giải nén vào `./client`

Sau đó server mất ~90 giây để khởi động đầy đủ rồi client tự bật.

## Tài khoản
- Gõ **tên + mật khẩu bất kỳ** ở màn đăng nhập → tài khoản tự được tạo (auto-register).
- Lần sau dùng đúng tên/mật khẩu đó để vào lại nhân vật cũ.
- Tài khoản mẫu: `makute` / `1`.

## Các lệnh hữu ích
```bash
docker compose up -d         # bật server
docker compose stop          # tắt server (giữ dữ liệu)
docker compose logs -f       # xem log realtime
docker compose down          # xóa container (giữ dữ liệu trong volume)
docker compose down -v       # XÓA SẠCH kể cả tài khoản/nhân vật (reset)
```

## Sao lưu / phục hồi dữ liệu
Dữ liệu nằm trong Docker volume `tlbb-mysql`.
```bash
# Sao lưu
docker run --rm -v tlbb-mysql:/data -v "$PWD:/backup" alpine \
  tar czf /backup/tlbb-mysql-backup.tar.gz -C /data .
# Phục hồi
docker run --rm -v tlbb-mysql:/data -v "$PWD:/backup" alpine \
  sh -c "rm -rf /data/* && tar xzf /backup/tlbb-mysql-backup.tar.gz -C /data"
```

## Chỉnh tỉ lệ game (rate)
Sửa trong container đang chạy rồi khởi động lại, hoặc build lại image với config sửa sẵn.
File `Server/Config/ConfigInfo.ini`:
- `[Exp] ExpParam` — tỉ lệ kinh nghiệm (gốc 10.0)
- `[Global] DropParam` — tỉ lệ rơi đồ
```bash
docker exec -it tlbb-server bash
# sửa /home/tlbb/Server/Config/ConfigInfo.ini rồi:
docker compose restart
```

## Sự cố thường gặp
| Lỗi | Nguyên nhân / xử lý |
|---|---|
| `not enough memory ... DockerDesktopVM` | Đang dùng Hyper-V — chuyển sang WSL2 engine |
| Client mở rồi tắt ngay | Thiếu DirectX9 — cài [DirectX End-User Runtime](https://www.microsoft.com/download/details.aspx?id=35) |
| "Không kết nối được máy chủ" | Server chưa khởi động xong (đợi ~90s) hoặc cổng bị chặn; xem `docker compose logs` |
| Quên mật khẩu tài khoản | Tạo tài khoản mới (tên khác) — auto-register |
| Muốn làm GM | Sửa `Server/Config/GMList.ini` thêm GUID nhân vật của bạn |

## Gỡ cài đặt
```bash
docker compose down -v                 # xóa container + dữ liệu
docker rmi ghcr.io/realitechteam/tlbb-server:0.26
```
Rồi xóa thư mục dự án và `./client`.
