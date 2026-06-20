#!/usr/bin/env bash
# =============================================================================
#  set-gm.sh - Trợ giúp thiết lập GM
#  Chạy trên máy chủ đang chạy container tlbb-server.
#
#    ./set-gm.sh list                 # liệt kê nhân vật + charguid (để lấy GUID)
#    ./set-gm.sh add <charname>       # gắn GM ngay cho 1 nhân vật (hiệu lực sau khi restart)
#
#  GM bền vững (khuyến nghị): thêm charguid vào GM_GUIDS trong file .env rồi:
#    docker compose -f docker-compose.commercial.yml up -d
# =============================================================================
set -euo pipefail
C="${TLBB_CONTAINER:-tlbb-server}"
PW="${DB_ROOT_PASSWORD:-qwerty}"
GMFILE=/home/tlbb/Server/Config/GMList.ini
q(){ docker exec "$C" /usr/local/mysql5.0.45/bin/mysql -uroot -p"$PW" -N -e "$1" 2>/dev/null; }

case "${1:-}" in
  list)
    echo "charguid     | account              | charname"
    echo "-------------+----------------------+------------------"
    q "SELECT charguid, accname, charname FROM tlbbdb.t_char ORDER BY level DESC;" \
      | awk -F'\t' '{printf "%-12s | %-20s | %s\n", $1,$2,$3}'
    echo
    echo "=> Lấy charguid ở trên, thêm vào GM_GUIDS trong .env để GM bền vững."
    ;;
  add)
    name="${2:?Dùng: $0 add <charname>}"
    guid=$(q "SELECT charguid FROM tlbbdb.t_char WHERE charname='$name' LIMIT 1;")
    [ -n "$guid" ] || { echo "Không tìm thấy nhân vật '$name'"; exit 1; }
    # đọc danh sách guid hiện có + thêm guid mới
    cur=$(docker exec "$C" bash -c "grep -oE '^guid[0-9]+=[0-9]+' $GMFILE 2>/dev/null | cut -d= -f2" | tr '\n' ',' )
    list="${cur}${guid}"
    list=$(echo "$list" | tr ',' '\n' | grep -E '^[0-9]+$' | sort -u | tr '\n' ',' | sed 's/,$//')
    # ghi lại GMList.ini
    docker exec "$C" bash -c '
      IFS="," read -ra G <<< "'"$list"'"
      { echo "[gm]"; echo "count=${#G[@]}"; for i in "${!G[@]}"; do echo "guid$i=${G[$i]}"; done; } > '"$GMFILE"
    echo "Đã thêm GM: $name (charguid=$guid). Danh sách GM hiện tại: $list"
    echo "Khởi động lại để áp dụng: docker compose -f docker-compose.commercial.yml restart"
    echo "LƯU Ý: thêm '$list' vào GM_GUIDS trong .env để không mất khi tạo lại container."
    ;;
  *) echo "Dùng: $0 {list|add <charname>}"; exit 1 ;;
esac
