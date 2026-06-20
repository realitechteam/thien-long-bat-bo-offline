<div align="center">

# 🐉 Thiên Long Bát Bộ 0.26 — Offline (FPT 2009)

**Dựng lại server Thiên Long Bát Bộ bản 0.26 chuẩn FPT năm 2009 để chơi offline — bằng Docker.**
Một dòng lệnh là vào game hoài niệm. Không cần VMware, không cần cấu hình mạng.

</div>

---

## ✨ Đây là gì

Server gốc của TLBB 0.26 vốn nằm trong một **máy ảo VMware Ubuntu** (server lậu đời 2009).
Dự án này đóng gói toàn bộ server đó vào **một container Docker** chạy được trên Windows hiện đại:

- ✅ MySQL 5.0.45 + ShareMemory + World + Login + Server (binary i386 gốc 2007)
- ✅ **Billing server** (phần bị thiếu của bản dump gốc) — bù lại bằng [`billing_go`](https://github.com/liuguangw/billing_go) đã vá để khớp protocol 0.26
- ✅ Tự lưu tài khoản & nhân vật qua các lần chơi
- ✅ Đăng nhập tự tạo tài khoản (gõ tên bất kỳ là vào)

> ⚠️ **Hoài niệm / bảo tồn phi lợi nhuận.** Game thuộc bản quyền Changyou/Sohu, phát hành bởi FPT Online. Xem [NOTICE.md](NOTICE.md).

---

## 🚀 Chơi ngay (cho người dùng)

**Yêu cầu:** Windows 10/11 + [Docker Desktop](https://www.docker.com/products/docker-desktop/) (bật **WSL2 engine**).

```powershell
git clone https://github.com/realitechteam/thien-long-bat-bo-offline
cd thien-long-bat-bo-offline
.\TLBB-Choi.cmd
```

`TLBB-Choi.cmd` sẽ tự động: bật Docker → tải image server (~370MB) → tải client (~1.2GB, chỉ lần đầu) → khởi động → mở game.

Khi vào màn đăng nhập:
1. Gõ **tên tài khoản + mật khẩu bất kỳ** (tự tạo lần đầu). Ví dụ có sẵn: `makute` / `1`
2. Chọn server **“Thiên Long ngày ấy”**
3. Bấm **Đăng nhập** → tạo nhân vật → chơi 🎉

**Tắt server:** `.\TLBB-Tat.cmd` (vẫn giữ tài khoản/nhân vật).

---

## 🧩 Kiến trúc

```
   Client (Windows)
        │  127.0.0.1:7384  (đăng nhập)
        ▼
 ┌─────────────────────── Docker container ───────────────────────┐
 │  Login ──► Billing (12680) ──► MySQL (web.account, MD5)         │
 │    │                                                            │
 │    ├──► World (777)                                             │
 │    └──► Server (3731) ◄── client kết nối vào game ──┐           │
 │         ShareMemory ──► MySQL 5.0.45 (tlbbdb: nhân vật/đồ)      │
 └────────────────────────────────────────────────────────────────┘
```

Chi tiết đầy đủ (cả quá trình mổ xẻ máy ảo): [docs/KIEN-TRUC.md](docs/KIEN-TRUC.md).

---

## 🛠️ Dành cho maintainer (build lại từ đầu)

Người chơi **không cần** mục này (image đã có sẵn trên ghcr.io).

```bash
# 1. Tạo base image từ máy ảo gốc (cần file Ubuntu.vmdk)
./scripts/build-base-image.sh "/duong/dan/Server 0.26"

# 2. Build image server hoàn chỉnh
docker compose -f docker-compose.build.yml build

# 3. (tùy chọn) Push image + tạo release kèm client
./scripts/publish.sh
```

- Image: `ghcr.io/realitechteam/tlbb-server:0.26`
- Client: GitHub Releases (`client.zip`)
- Bản vá billing: [billing-src/PATCHES.md](billing-src/PATCHES.md)

---

## ❓ Khắc phục sự cố nhanh

| Hiện tượng | Cách xử lý |
|---|---|
| Docker báo thiếu RAM / Hyper-V lỗi | Bật **WSL2 engine** trong Docker Desktop → Settings → General |
| Client báo không kết nối được | Đợi đủ ~90s lần đầu; kiểm tra `docker compose logs -f` |
| Reset toàn bộ (mất hết nhân vật) | `docker compose down -v` rồi chạy lại |

Thêm: [docs/HUONG-DAN.md](docs/HUONG-DAN.md).

---

## 💼 Mở server private (nhánh `commercial`)

Muốn mở server công khai/thu phí (rate cao, ĐMP, GM, 1PC, deploy VPS/LAN)? Xem nhánh `commercial`:
```bash
git checkout commercial
```
→ Hướng dẫn đầy đủ: [docs/COMMERCIAL.md](docs/COMMERCIAL.md). (Lưu ý pháp lý: thu phí trên game có bản quyền là vi phạm — tự chịu trách nhiệm.)

## 🙏 Credits

- Server/Client gốc: **Changyou / Sohu**, phát hành VN bởi **FPT Online** (2009)
- Billing: [liuguangw/billing_go](https://github.com/liuguangw/billing_go) (MIT)
- Đóng gói Docker & tài liệu: **realitechteam**

<details>
<summary>🇬🇧 English summary</summary>

**Thiên Long Bát Bộ (Dragon Oath / TLBB) 0.26** — a 2009-era Chinese MMORPG (Changyou/Sohu, published in Vietnam by FPT). This project packages the original server (which lived inside a VMware Ubuntu VM) into a single Docker container so you can play offline on modern Windows.

Quick start: install Docker Desktop (WSL2), then `git clone` this repo and run `TLBB-Choi.cmd`. It pulls the server image from ghcr.io, downloads the client from Releases, and launches the game. Type any account name to auto-register.

The original VM was missing its billing/account server; this is reconstructed using a patched [billing_go](https://github.com/liuguangw/billing_go). Non-profit preservation project — game assets belong to their respective owners (see NOTICE.md).
</details>
