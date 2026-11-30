# Cơ sở dữ liệu Homestay

- `schema.sql` là tệp cấu trúc hiện tại của schema `public`, dùng để tạo các đối tượng trên môi trường mới đã có Supabase Auth và các vai trò hệ thống.
- `du-lieu-mau/` chứa dữ liệu mẫu. Tệp schema chỉ chứa cấu trúc, quyền và trigger. Dữ liệu đang vận hành và đối tượng do Supabase quản lý trong `auth`, `storage` nằm ngoài bản xuất này.
- `migrations/` chứa SQL lịch sử mà các kiểm thử nâng cấp và lệnh đồng bộ cũ vẫn tham chiếu.
- `ra-soat/` chứa truy vấn chỉ đọc dùng để kiểm tra dữ liệu và phụ thuộc trước khi gộp gói giá.

Từ thư mục gốc, chạy `node kiem-thu/schema.integration.mjs` để kiểm tra khả năng phục hồi schema trên một PostgreSQL nhúng sạch.
