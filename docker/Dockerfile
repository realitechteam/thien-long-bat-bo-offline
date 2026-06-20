# =============================================================================
#  Thiên Long Bát Bộ 0.26 (FPT 2009) — Docker image
#
#  Build context = thư mục gốc của repo.
#  Image cuối FROM tlbb:base — rootfs Ubuntu 10.04 i386 trích từ máy ảo gốc.
#  Xem scripts/build-base-image.sh để tạo tlbb:base từ file .vmdk.
# =============================================================================

# --- Stage 1: build billing server (Go) từ source đã vá -----------------------
FROM golang:1.23 AS billing-build
WORKDIR /src
COPY billing-src/ ./
RUN CGO_ENABLED=0 GOOS=linux GOARCH=amd64 \
    go build -trimpath -ldflags "-s -w" -o /billing .

# --- Stage 2: image server hoàn chỉnh ----------------------------------------
FROM tlbb:base

# Sửa cấu hình: mọi IP 192.168.1.x -> 127.0.0.1, billing -> local:12680
RUN cd /home/tlbb/Server/Config && \
    sed -i 's/192\.168\.1\.33/127.0.0.1/g' ServerInfo.ini && \
    sed -i 's/192\.168\.1\.3/127.0.0.1/g' ServerInfo.ini ShareMemInfo.ini LoginInfo.ini && \
    sed -i '/^\[Billing\]/,/^\[Proxy\]/{ s/^IP0=.*/IP0=127.0.0.1/; s/^Port0=.*/Port0=12680/ }' ServerInfo.ini && \
    sed -i 's|^SERVER[[:space:]]*=.*|SERVER          = 127.0.0.1|' /etc/odbc.ini

COPY --from=billing-build /billing /home/tlbb/billing
COPY docker/config.yaml /home/tlbb/config.yaml
COPY docker/init.sql /opt/tlbb/init.sql
COPY docker/sanitize.sql /opt/tlbb/sanitize.sql
COPY docker/entrypoint.sh /opt/tlbb/entrypoint.sh
RUN chmod +x /home/tlbb/billing /opt/tlbb/entrypoint.sh && \
    sed -i 's/\r$//' /opt/tlbb/entrypoint.sh && \
    mkdir -p /data /var/log

# --- Làm sạch dữ liệu seed (xóa thông tin cá nhân khỏi DB) -------------------
RUN /usr/local/mysql5.0.45/bin/mysqld_safe --user=root \
        --datadir=/usr/local/mysql5.0.45/var >/tmp/m.log 2>&1 & \
    for i in $(seq 1 30); do \
      /usr/local/mysql5.0.45/bin/mysqladmin -uroot -pqwerty ping >/dev/null 2>&1 && break; sleep 1; done; \
    /usr/local/mysql5.0.45/bin/mysql -uroot -pqwerty < /opt/tlbb/sanitize.sql; \
    /usr/local/mysql5.0.45/bin/mysqladmin -uroot -pqwerty shutdown; sleep 3

# --- Xóa dữ liệu cá nhân của chủ máy ảo gốc (history, ssh key, log) ----------
RUN rm -f  /root/.bash_history /root/.mysql_history /root/.viminfo \
           /etc/ssh/ssh_host_* \
           /usr/local/mysql5.0.45/var/ubuntu.err \
           /usr/local/mysql5.0.45/var/*.err \
           /home/tlbb/billing.log && \
    rm -rf /root/.aptitude /root/.cache /root/.debtags \
           /var/log/* /home/tlbb/Server/Log/* /tmp/* && \
    sed -i 's#^root:[^:]*:#root:*:#' /etc/shadow 2>/dev/null || true

EXPOSE 7384 3731
ENTRYPOINT ["/opt/tlbb/entrypoint.sh"]
