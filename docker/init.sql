-- Cấp quyền cho các user mà game server / billing kết nối từ localhost.
-- Bản gốc chỉ cấp quyền cho host '192.168.1.%', nên khi chạy chung 1 máy
-- (kết nối từ 127.0.0.1 / localhost) sẽ bị "Access denied" nếu không có các dòng này.
-- Chạy mỗi lần khởi động đều an toàn (idempotent).
GRANT ALL PRIVILEGES ON *.* TO 'tlbb'@'127.0.0.1' IDENTIFIED BY 'tlbb1234';
GRANT ALL PRIVILEGES ON *.* TO 'tlbb'@'localhost' IDENTIFIED BY 'tlbb1234';
GRANT ALL PRIVILEGES ON *.* TO 'tlbbtools'@'127.0.0.1' IDENTIFIED BY 'tlbb1234';
GRANT ALL PRIVILEGES ON *.* TO 'tlbbtools'@'localhost' IDENTIFIED BY 'tlbb1234';
GRANT ALL PRIVILEGES ON *.* TO 'bill'@'127.0.0.1' IDENTIFIED BY 'qwerty';
GRANT ALL PRIVILEGES ON *.* TO 'bill'@'localhost' IDENTIFIED BY 'qwerty';
GRANT ALL PRIVILEGES ON *.* TO 'root'@'127.0.0.1' IDENTIFIED BY 'qwerty';
FLUSH PRIVILEGES;
