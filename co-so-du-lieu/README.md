# Cơ sở dữ liệu Homestay

- `schema.sql` là tệp cấu trúc hiện tại của schema `public`, dùng để tạo các đối tượng trên môi trường mới đã có Supabase Auth và các vai trò hệ thống.
- `du-lieu-mau/` chứa dữ liệu mẫu. Tệp schema chỉ chứa cấu trúc, quyền và trigger. Dữ liệu đang vận hành và đối tượng do Supabase quản lý trong `auth`, `storage` nằm ngoài bản xuất này.
- `ra-soat/` chứa truy vấn chỉ đọc dùng để kiểm tra dữ liệu và phụ thuộc trước khi gộp gói giá.
