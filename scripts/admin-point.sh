#!/usr/bin/env bash
# =============================================================================
#  admin-point.sh - Quản lý điểm ĐMP (point) của tài khoản
#  Chạy trên máy chủ đang chạy container tlbb-server.
#
#    ./admin-point.sh get <account>
#    ./admin-point.sh add <account> <amount>     # cộng thêm
#    ./admin-point.sh set <account> <amount>     # đặt giá trị
#    ./admin-point.sh top [N]                     # top N tài khoản nhiều điểm
# =============================================================================
set -euo pipefail
C="${TLBB_CONTAINER:-tlbb-server}"
PW="${DB_ROOT_PASSWORD:-qwerty}"
q(){ docker exec "$C" /usr/local/mysql5.0.45/bin/mysql -uroot -p"$PW" -N -e "$1" 2>/dev/null; }

act="${1:-}"; acc="${2:-}"; amt="${3:-}"
case "$act" in
  get) [ -n "$acc" ] || { echo "Dùng: $0 get <account>"; exit 1; }
       echo "$acc point = $(q "SELECT point FROM web.account WHERE name='$acc';")" ;;
  add) [ -n "$acc" ] && [ -n "$amt" ] || { echo "Dùng: $0 add <account> <amount>"; exit 1; }
       q "UPDATE web.account SET point=point+$amt WHERE name='$acc';"
       echo "$acc point = $(q "SELECT point FROM web.account WHERE name='$acc';")" ;;
  set) [ -n "$acc" ] && [ -n "$amt" ] || { echo "Dùng: $0 set <account> <amount>"; exit 1; }
       q "UPDATE web.account SET point=$amt WHERE name='$acc';"
       echo "$acc point = $(q "SELECT point FROM web.account WHERE name='$acc';")" ;;
  top) n="${2:-10}"; echo "TOP $n point:"; q "SELECT name, point FROM web.account ORDER BY point DESC LIMIT $n;" ;;
  *)   echo "Dùng: $0 {get|add|set|top} <account> [amount]"; exit 1 ;;
esac
