#!/usr/bin/env bash
# =============================================================================
#  backup.sh / restore - Sao lưu & phục hồi toàn bộ dữ liệu (tài khoản + nhân vật)
#
#    ./backup.sh backup            # tạo file backups/tlbb-YYYYmmdd-HHMM.tar.gz
#    ./backup.sh restore <file>    # phục hồi từ file backup (sẽ tắt server)
#
#  Dữ liệu nằm trong Docker volume tlbb-mysql. Nên cron chạy backup hằng ngày.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."
VOL="${TLBB_VOLUME:-$(basename "$PWD")_tlbb-mysql}"
mkdir -p backups

case "${1:-}" in
  backup)
    ts=$(date +%Y%m%d-%H%M)
    out="backups/tlbb-$ts.tar.gz"
    docker run --rm -v "$VOL":/data -v "$PWD/backups":/b alpine \
      tar czf "/b/tlbb-$ts.tar.gz" -C /data .
    echo "Đã sao lưu: $out ($(du -h "$out" | cut -f1))"
    ;;
  restore)
    f="${2:?Dùng: $0 restore <file.tar.gz>}"
    [ -f "$f" ] || { echo "Không thấy file $f"; exit 1; }
    echo "Tắt server trước khi phục hồi ..."
    docker compose -f docker-compose.commercial.yml stop 2>/dev/null || docker stop tlbb-server 2>/dev/null || true
    docker run --rm -v "$VOL":/data -v "$PWD":/b alpine \
      sh -c "rm -rf /data/* && tar xzf /b/$f -C /data"
    echo "Đã phục hồi từ $f. Khởi động lại: docker compose -f docker-compose.commercial.yml up -d"
    ;;
  *) echo "Dùng: $0 {backup|restore <file>}"; exit 1 ;;
esac
