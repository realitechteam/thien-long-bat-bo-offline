-- Làm sạch dữ liệu seed trước khi publish image công khai.
-- Xóa mọi thông tin cá nhân phát sinh khi test, giữ lại tài khoản mẫu gốc của game.

-- Xóa tài khoản có email thật (tài khoản test do người dùng tự đăng ký)
DELETE FROM web.account WHERE email IS NOT NULL AND email <> '';

-- Về thế giới sạch: xóa nhân vật/thú đã tạo trong lúc test
DELETE FROM tlbbdb.t_char;
DELETE FROM tlbbdb.t_charextra;
DELETE FROM tlbbdb.t_pet;
DELETE FROM tlbbdb.t_petcreate;
DELETE FROM tlbbdb.t_ability;
DELETE FROM tlbbdb.t_skill;
DELETE FROM tlbbdb.t_xinfa;
DELETE FROM tlbbdb.t_mission;
DELETE FROM tlbbdb.t_impact;
DELETE FROM tlbbdb.t_iteminfo;
DELETE FROM tlbbdb.t_itemkey;

FLUSH PRIVILEGES;
