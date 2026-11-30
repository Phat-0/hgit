# Charmy Homestay

Hệ thống quản lý và đặt phòng homestay trên web và Android. Khách có thể xem phòng, đặt theo giờ, ngày hoặc đêm, theo dõi đơn và chat hỗ trợ. Quản trị viên quản lý phòng, lịch, đơn, vệ sinh và trợ lý Gemini.

## 1. Chuẩn bị

- Node.js 24 LTS, npm, Git và một dự án Supabase dành riêng cho phát triển.
- Flutter stable từ 3.35, Dart từ 3.9, Android Studio và Android SDK nếu chạy app.
- Khóa Gemini nếu cần thử trả lời tự động. Không cần khóa này cho luồng đặt phòng.

```sh
git clone https://github.com/Phat-0/hgit.git
cd hgit
```

## 2. Cơ sở dữ liệu và dữ liệu mẫu


1. Tạo dự án Supabase trống. Trong SQL Editor, chạy [schema.sql](co-so-du-lieu/schema.sql) một lần. Tệp chứa cấu trúc bảng, khóa ngoại, ràng buộc, trigger và quyền. Supabase cung cấp sẵn schema `auth` và các vai trò hệ thống.
2. Chạy [khoi-tao-demo.sql](co-so-du-lieu/du-lieu-mau/khoi-tao-demo.sql) để tạo chi nhánh Charmy Demo, hai phòng P01/P02, giá và cấu hình cơ bản.
3. Các [migration](co-so-du-lieu/migrations) lưu lịch sử nâng cấp. Với dự án đã có dữ liệu, dùng migration phù hợp với phiên bản hiện tại sau khi sao lưu.
4. Để thử tải ảnh và tệp, chạy [khoi-tao-storage.sql](co-so-du-lieu/du-lieu-mau/khoi-tao-storage.sql). Chỉ bucket `anh-trang-chu` công khai.

### Tài khoản kiểm thử
tài khoản quản trị kiểm thử onthinhphat@gmail.com  mk 123451234

tài khoản khách vs@gmail.com  mk 123456789123

Tạo tài khoản khách bằng chức năng **Tạo tài khoản** trên web. Dùng hai email kiểm thử khác nhau nếu kiểm tra đặt trùng. Hoàn tất xác nhận email theo thiết lập Supabase.

Để tạo quản trị viên đầu tiên, tạo một người dùng email đã xác nhận trong **Supabase → Authentication → Users**, sao chép UUID rồi thay giá trị mẫu trong SQL dưới đây. Mật khẩu do người cài đặt tự đặt.

```sql
INSERT INTO public.nguoi_dung (id, ho_ten)
VALUES ('00000000-0000-0000-0000-000000000000', 'Quản trị Demo')
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.nguoi_dung_vai_tro (nguoi_dung_id, vai_tro_id)
SELECT '00000000-0000-0000-0000-000000000000', v.id
FROM public.vai_tro v
WHERE v.ma_vai_tro = 'Quản trị hệ thống'
  AND NOT EXISTS (
    SELECT 1 FROM public.nguoi_dung_vai_tro r
    WHERE r.nguoi_dung_id = '00000000-0000-0000-0000-000000000000'
      AND r.vai_tro_id = v.id AND r.homestay_id IS NULL AND r.ngay_thu_hoi IS NULL
  );
```

## 3. Cấu hình và chạy máy chủ

Sao chép [may-chu/.env.example](may-chu/.env.example) thành `may-chu/.env` rồi điền:

| Biến | Giá trị cần cung cấp |
|---|---|
| `DATABASE_URL` | URI PostgreSQL của dự án Supabase, lấy ở mục Connect. |
| `SUPABASE_URL`, `SUPABASE_ANON_KEY` | URL dự án và khóa publishable hoặc anon. |
| `SUPABASE_SERVICE_ROLE_KEY` | Khóa backend cho tác vụ quản trị Auth và Storage. |
| `RATE_LIMIT_SECRET` | Chuỗi bí mật ngẫu nhiên riêng cho môi trường chạy. |
| `PORT` | Mặc định 3000. |
| `GEMINI_API_KEY`, `GEMINI_MODEL` | Tùy chọn. Đặt `gemini-3.5-flash-lite` để dùng cấu hình đánh giá của đồ án, nếu dự án Gemini hỗ trợ. |

Giữ `.env` trên máy chủ. Sau khi cấu hình Gemini, đăng nhập trang quản trị, mở **Chatbot AI** và bật trả lời tự động.

```sh
cd may-chu
npm ci
npm run start:dev
```

## 4. Chạy web

Mở terminal khác tại thư mục gốc. Vite chuyển tiếp API và WebSocket sang máy chủ cổng 3000.

```sh
cd trang-web
npm ci
npm run dev
```

- Khách: <http://localhost:5173>
- Quản trị: <http://localhost:5173/quan-tri>
- Kiểm tra build: `npm run build` ở từng thư mục web và máy chủ.
- Trên PowerShell, dùng `npm.cmd` nếu chính sách máy chặn `npm.ps1`.

## 5. Chạy Android

Trong PowerShell tại thư mục gốc, mở emulator rồi chạy:

```powershell
cd ung-dung-di-dong
powershell -ExecutionPolicy Bypass -File .\cong-cu\chuan-bi.ps1
flutter pub get
flutter run --dart-define=API_URL=http://10.0.2.2:3000/api
```

`10.0.2.2` là địa chỉ máy chủ nhìn từ Android Emulator. Dùng URL HTTPS truy cập được từ điện thoại khi đóng gói bản phát hành. Xem [hướng dẫn ứng dụng](ung-dung-di-dong/README.md).

## 6. Kiểm thử

Từ thư mục gốc, cài phụ thuộc và build máy chủ trước khi chạy bộ kiểm thử với PostgreSQL nhúng:

```sh
npm --prefix may-chu run build
npm --prefix kiem-thu ci
npm --prefix kiem-thu run test:all
```

Dùng `npm --prefix kiem-thu run test:logic` hoặc `npm --prefix kiem-thu run test:db` để chạy từng nhóm. Các ca Playwright nằm trong `kiem-thu/kiem-thu-trinh-duyet.mjs` và cần phiên trình duyệt riêng.

Chatbot dùng Gemini qua API. Kho mã có mã tích hợp và [kịch bản kiểm thử tư vấn](kiem-thu/gemini-khach-dat-trung.md). Đồ án không tự huấn luyện mô hình.

## 7. Cấu trúc mã nguồn

| Thư mục | Nội dung |
|---|---|
| `may-chu/` | Máy chủ NestJS, nghiệp vụ đặt phòng, xác thực, phân quyền, chat và Gemini. |
| `trang-web/` | React và TypeScript, giao diện khách và quản trị. |
| `ung-dung-di-dong/` | Ứng dụng Flutter dùng chung API với web. |
| `co-so-du-lieu/` | Schema PostgreSQL, migration và dữ liệu mẫu. |
| `kiem-thu/` | Kiểm thử nghiệp vụ và [100 tình huống chatbot](kiem-thu/chatbot-100-tinh-huong.json). |

Thanh toán trong bản này là chuyển khoản qua QR và đối chiếu thủ công. Hệ thống chưa tích hợp API ngân hàng, tự xác nhận đơn sau thanh toán hoặc đăng nhập bằng số điện thoại.
