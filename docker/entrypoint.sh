#!/bin/bash
# =============================================================================
#  TLBB Server - entrypoint (hỗ trợ cả OFFLINE và SERVER PUBLIC qua biến môi trường)
#
#  Biến môi trường (đều có giá trị mặc định = chế độ offline):
#    ADVERTISE_IP   IP mà client kết nối tới (mặc định 127.0.0.1).
#                   Đặt = IP public của VPS hoặc IP LAN để mở server công khai.
#    EXP_RATE       Tỉ lệ kinh nghiệm (ConfigInfo [Exp] ExpParam). Vd 50.0
#    DROP_RATE      Tỉ lệ rơi đồ      (ConfigInfo [Global] DropParam). Vd 2.0
#    PC_MAX         Số acc tối đa / 1 máy (billing pc_max_client_count). Vd 3
#    DB_ROOT_PASSWORD  Mật khẩu root MySQL (mặc định qwerty - ĐỔI khi chạy public!)
# =============================================================================
set -u

MYSQL_BASE=/usr/local/mysql5.0.45
MYSQL=$MYSQL_BASE/bin/mysql
MYSQLADMIN=$MYSQL_BASE/bin/mysqladmin
SEED=$MYSQL_BASE/var
DATADIR=/data/mysql
ROOT_PW="${DB_ROOT_PASSWORD:-qwerty}"
CFG=/home/tlbb/Server/Config

ADVERTISE_IP="${ADVERTISE_IP:-127.0.0.1}"

log(){ echo "[entrypoint] $*"; }

# --- 0. Áp cấu hình từ biến môi trường --------------------------------------
log "Cấu hình: ADVERTISE_IP=$ADVERTISE_IP EXP_RATE=${EXP_RATE:-mặc định} DROP_RATE=${DROP_RATE:-mặc định}"

# Địa chỉ server báo cho client (chỉ Server0=game, Server1=login; nội bộ giữ 127.0.0.1)
if [ "$ADVERTISE_IP" != "127.0.0.1" ]; then
  sed -i "/^\[Server0\]/,/^\[Server1\]/{ s/^IP0=.*/IP0=$ADVERTISE_IP/ }" "$CFG/ServerInfo.ini"
  sed -i "/^\[Server1\]/,/^\[Server2\]/{ s/^IP0=.*/IP0=$ADVERTISE_IP/ }" "$CFG/ServerInfo.ini"
  log "Đã đặt địa chỉ game/login server = $ADVERTISE_IP cho client."
fi

# Rate kinh nghiệm / rơi đồ
[ -n "${EXP_RATE:-}" ]  && sed -i "s/^ExpParam=.*/ExpParam=$EXP_RATE/"   "$CFG/ConfigInfo.ini" && log "ExpParam=$EXP_RATE"
[ -n "${DROP_RATE:-}" ] && sed -i "s/^DropParam=.*/DropParam=$DROP_RATE/" "$CFG/ConfigInfo.ini" && log "DropParam=$DROP_RATE"

# Giới hạn số acc / 1 máy (billing)
[ -n "${PC_MAX:-}" ] && sed -i "s/^pc_max_client_count:.*/pc_max_client_count: $PC_MAX/" /home/tlbb/config.yaml && log "pc_max_client_count=$PC_MAX"

# Danh sách GM (GM_GUIDS = các charguid cách nhau dấu phẩy, vd "1010000003,1010000050")
if [ -n "${GM_GUIDS:-}" ]; then
  IFS=',' read -ra _G <<< "$GM_GUIDS"
  { echo "[gm]"; echo "count=${#_G[@]}";
    for i in "${!_G[@]}"; do echo "guid$i=${_G[$i]}"; done; } > "$CFG/GMList.ini"
  log "GM list: ${#_G[@]} tài khoản (${GM_GUIDS})"
fi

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
  if $MYSQLADMIN -uroot -p"$ROOT_PW" ping >/dev/null 2>&1; then log "MySQL OK."; break; fi
  sleep 1
  [ "$i" = "60" ] && log "CẢNH BÁO: MySQL chưa phản hồi sau 60s"
done

# --- 3. Cấp quyền cho kết nối localhost (idempotent) -------------------------
$MYSQL -uroot -p"$ROOT_PW" < /opt/tlbb/init.sql >/dev/null 2>&1 \
  && log "Đã cấp quyền DB cho localhost." || log "CẢNH BÁO: không áp được init.sql"

# --- 4. Khởi động billing ----------------------------------------------------
log "Khởi động billing server (cổng 12680) ..."
cd /home/tlbb && ./billing >/var/log/billing.log 2>&1 &
sleep 2

# --- 5. Khởi động game stack -------------------------------------------------
log "Khởi động game server (ShareMemory -> World -> Login -> Server) ... (~90s)"
cd /home/tlbb && bash run.sh
log "================================================================"
log " GAME SERVER ĐÃ SẴN SÀNG!  (client kết nối tới: $ADVERTISE_IP)"
log "================================================================"

# --- 6. Tắt sạch khi nhận tín hiệu dừng -------------------------------------
shutdown_all(){
  log "Đang dừng game server ..."
  cd /home/tlbb && bash stop.sh >/dev/null 2>&1 || true
  $MYSQLADMIN -uroot -p"$ROOT_PW" shutdown >/dev/null 2>&1 || true
  log "Đã dừng."
  exit 0
}
trap shutdown_all TERM INT

# --- 7. Giữ container sống + đổ log -----------------------------------------
tail -F /var/log/billing.log /home/tlbb/Server/Log/Login*.log 2>/dev/null &
while true; do sleep 3600 & wait $!; done
