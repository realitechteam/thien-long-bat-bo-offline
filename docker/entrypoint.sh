#!/bin/bash
# =============================================================================
#  TLBB Server - entrypoint
#  Khởi động đầy đủ: MySQL 5.0.45 -> billing -> ShareMemory -> World -> Login -> Server
# =============================================================================
set -u

MYSQL_BASE=/usr/local/mysql5.0.45
MYSQL=$MYSQL_BASE/bin/mysql
MYSQLADMIN=$MYSQL_BASE/bin/mysqladmin
SEED=$MYSQL_BASE/var          # dữ liệu MySQL gốc (đi kèm image)
DATADIR=/data/mysql           # dữ liệu MySQL chạy thực tế (volume - lưu tài khoản/nhân vật)
ROOT_PW=qwerty

log(){ echo "[entrypoint] $*"; }

# --- 1. Seed dữ liệu MySQL vào volume ở lần chạy đầu tiên ---------------------
if [ ! -d "$DATADIR/mysql" ]; then
  log "Lần chạy đầu: copy dữ liệu MySQL gốc vào volume $DATADIR ..."
  mkdir -p "$DATADIR"
  cp -a "$SEED/." "$DATADIR/"
fi

# --- 2. Khởi động MySQL ------------------------------------------------------
log "Khởi động MySQL ..."
$MYSQL_BASE/bin/mysqld_safe --user=root --datadir="$DATADIR" >/var/log/mysql.log 2>&1 &

log "Chờ MySQL sẵn sàng ..."
for i in $(seq 1 60); do
  if $MYSQLADMIN -uroot -p"$ROOT_PW" ping >/dev/null 2>&1; then
    log "MySQL OK."; break
  fi
  sleep 1
  if [ "$i" = "60" ]; then log "CẢNH BÁO: MySQL chưa phản hồi sau 60s"; fi
done

# --- 3. Cấp quyền cho kết nối localhost (idempotent) -------------------------
$MYSQL -uroot -p"$ROOT_PW" < /opt/tlbb/init.sql >/dev/null 2>&1 \
  && log "Đã cấp quyền DB cho localhost." \
  || log "CẢNH BÁO: không áp được init.sql"

# --- 4. Khởi động billing (account/auth server) -----------------------------
log "Khởi động billing server (cổng 12680) ..."
cd /home/tlbb && ./billing >/var/log/billing.log 2>&1 &

sleep 2

# --- 5. Khởi động game stack: ShareMemory -> World -> Login -> Server --------
#   (dùng run.sh gốc của server: tự clear shm, xóa cmd cũ, start lần lượt)
log "Khởi động game server (ShareMemory -> World -> Login -> Server) ..."
log "Quá trình này mất khoảng 90 giây, vui lòng chờ ..."
cd /home/tlbb && bash run.sh
log "================================================================"
log " GAME SERVER ĐÃ SẴN SÀNG! Bật client và đăng nhập để chơi."
log " (tài khoản mẫu: makute / 1   hoặc gõ tài khoản mới bất kỳ)"
log "================================================================"

# --- 6. Tắt sạch khi nhận tín hiệu dừng -------------------------------------
shutdown_all(){
  log "Đang dừng game server ..."
  cd /home/tlbb && bash stop.sh >/dev/null 2>&1 || true
  log "Đang tắt MySQL ..."
  $MYSQLADMIN -uroot -p"$ROOT_PW" shutdown >/dev/null 2>&1 || true
  log "Đã dừng. Tạm biệt."
  exit 0
}
trap shutdown_all TERM INT

# --- 7. Giữ container sống + đổ log ra stdout -------------------------------
tail -F /var/log/billing.log /home/tlbb/Server/Log/Login*.log 2>/dev/null &
# chờ vô hạn cho tới khi nhận SIGTERM
while true; do sleep 3600 & wait $!; done
