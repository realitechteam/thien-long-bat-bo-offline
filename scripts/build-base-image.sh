#!/usr/bin/env bash
# =============================================================================
#  build-base-image.sh  (MAINTAINER)
#  Tạo image `tlbb:base` từ ổ đĩa máy ảo gốc (Ubuntu.vmdk).
#
#  Cách dùng:
#     ./scripts/build-base-image.sh /duong/dan/toi/thu-muc-chua-Ubuntu.vmdk
#
#  Yêu cầu: Docker. Không cần cài VMware/qemu trên máy (chạy trong container).
# =============================================================================
set -euo pipefail

VMDIR="${1:?Cung cap thu muc chua Ubuntu.vmdk}"
VMDIR="$(cd "$VMDIR" && pwd)"
VMDK="$VMDIR/Ubuntu.vmdk"
[ -f "$VMDK" ] || { echo "Khong thay $VMDK"; exit 1; }

echo "[*] Trich xuat rootfs tu $VMDK -> image tlbb:base"

CID=$(docker run -d --rm --privileged -v "$VMDIR:/vm:ro" ubuntu:22.04 sleep infinity)
trap 'docker rm -f "$CID" >/dev/null 2>&1 || true' EXIT

docker exec "$CID" bash -c '
  set -e
  apt-get update -qq
  DEBIAN_FRONTEND=noninteractive apt-get install -y -qq qemu-utils fdisk >/dev/null
  echo "[*] Convert vmdk -> raw"
  qemu-img convert -O raw /vm/Ubuntu.vmdk /tmp/ubuntu.raw
  mkdir -p /mnt/vm
  # phan vung dau tien bat dau o sector 2048 (offset 1MiB)
  mount -o ro,loop,offset=1048576 /tmp/ubuntu.raw /mnt/vm
  echo "[*] Rootfs mounted:"; ls /mnt/vm | head
'

echo "[*] Dong goi rootfs -> docker import tlbb:base (vai phut)..."
docker exec "$CID" bash -c '
  cd /mnt/vm && tar -c --numeric-owner -p \
    --exclude=./proc/* --exclude=./sys/* --exclude=./dev/* \
    --exclude=./mnt/* --exclude=./media/* --exclude=./tmp/* \
    --exclude=./lost+found \
    --exclude=./usr/local/mysql5.0.45/mysql-test \
    --exclude=./usr/local/mysql5.0.45/sql-bench \
    --exclude=./usr/local/mysql5.0.45/man \
    --exclude=./var/cache/apt/archives/*.deb \
    --exclude=./var/log/* \
    . ' | docker import -c 'CMD ["/bin/bash"]' - tlbb:base

echo "[*] Xong. Image:"
docker images tlbb:base
echo "Tiep theo: docker compose -f docker-compose.build.yml build"
