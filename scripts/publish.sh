#!/usr/bin/env bash
# =============================================================================
#  publish.sh  (MAINTAINER)
#  Build image -> push len ghcr.io, va tao GitHub Release kem client.zip
#
#  Yeu cau: da co tlbb:base (scripts/build-base-image.sh),
#           da `docker login ghcr.io`, da `gh auth login`.
# =============================================================================
set -euo pipefail
cd "$(dirname "$0")/.."

IMAGE=ghcr.io/realitechteam/tlbb-server
VERSION=0.26
REPO=realitechteam/thien-long-bat-bo-offline

echo "[*] Build image $IMAGE:$VERSION"
docker compose -f docker-compose.build.yml build

docker tag "$IMAGE:$VERSION" "$IMAGE:latest"

echo "[*] Push image len ghcr.io"
docker push "$IMAGE:$VERSION"
docker push "$IMAGE:latest"

# Tao release + upload client.zip neu co
if [ -f client.zip ]; then
  echo "[*] Tao release $VERSION va upload client.zip (~1.2GB)"
  gh release create "v$VERSION" client.zip \
    --repo "$REPO" \
    --title "Thien Long Bat Bo 0.26 (FPT 2009)" \
    --notes "Client game cho ban 0.26. Server tu dong pull tu ghcr.io/$IMAGE." \
    || gh release upload "v$VERSION" client.zip --repo "$REPO" --clobber
else
  echo "[!] Khong thay client.zip - bo qua buoc tao release."
  echo "    Tao bang: (cd 'duong/dan/Client 0.26' && zip -r client.zip .)"
fi

echo "[*] Hoan tat."
