BEGIN;
INSERT INTO public.cau_hinh_trang_chu(id,ban_nhap,da_xuat_ban,xuat_ban_luc)
VALUES(1,'{"hero": {"hien": true, "tieu_de": "Đổi không gian. Chạm cảm hứng.", "noi_dung": "Một buổi hẹn, một đêm nghỉ, một chuyến đi. Chọn thời gian của bạn, tìm căn phòng vừa ý.", "anh": ""}, "gioi_thieu": {"hien": false, "tieu_de": "Một khoảng riêng dành cho bạn", "noi_dung": "", "anh": ""}, "the": [], "hien_phong": true, "chan_trang": {"hien": true, "tieu_de": "HomeStay", "noi_dung": "Đặt phòng theo giờ, theo ngày hoặc qua đêm.", "anh": ""}}'::jsonb,'{"hero": {"hien": true, "tieu_de": "Đổi không gian. Chạm cảm hứng.", "noi_dung": "Một buổi hẹn, một đêm nghỉ, một chuyến đi. Chọn thời gian của bạn, tìm căn phòng vừa ý.", "anh": ""}, "gioi_thieu": {"hien": false, "tieu_de": "Một khoảng riêng dành cho bạn", "noi_dung": "", "anh": ""}, "the": [], "hien_phong": true, "chan_trang": {"hien": true, "tieu_de": "HomeStay", "noi_dung": "Đặt phòng theo giờ, theo ngày hoặc qua đêm.", "anh": ""}}'::jsonb,now()) ON CONFLICT(id) DO NOTHING;
INSERT INTO public.cau_hinh_gio_dat_phong (id, khung_gio) VALUES
  (1, '{"ngay_tu":"14:00","ngay_den":"12:00","gio_tu":"08:00","gio_den":"22:00","dem_tu":"20:00","dem_den":"08:00"}')
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.cau_hinh_hien_thi_lich (id) VALUES (1) ON CONFLICT (id) DO NOTHING;
INSERT INTO public.chatbot_cau_hinh (id) VALUES (true) ON CONFLICT (id) DO NOTHING;
INSERT INTO public.vai_tro (ma_vai_tro) VALUES ('Quản trị hệ thống') ON CONFLICT (ma_vai_tro) DO NOTHING;

INSERT INTO public.homestay (id, ten_homestay, dia_chi, tinh_thanh, trang_thai)
VALUES ('10000000-0000-4000-8000-000000000001', 'Charmy Demo', 'Địa chỉ minh họa', 'TP. Hồ Chí Minh', 'Đang hoạt động')
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.loai_phong (id, homestay_id, ten_loai, suc_chua)
VALUES ('10000000-0000-4000-8000-000000000002', '10000000-0000-4000-8000-000000000001', 'Tiêu chuẩn', 2)
ON CONFLICT (id) DO NOTHING;
INSERT INTO public.phong (id, homestay_id, loai_phong_id, ma_phong, ten_phong)
VALUES
  ('10000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002', 'P01', 'Phòng Demo 01'),
  ('10000000-0000-4000-8000-000000000004', '10000000-0000-4000-8000-000000000001', '10000000-0000-4000-8000-000000000002', 'P02', 'Phòng Demo 02')
ON CONFLICT (id) DO NOTHING;
UPDATE public.cau_hinh_dat_phong
SET gia_moi_gio=150000, gia_moi_ngay=550000, gia_moi_dem=400000, so_gio_toi_thieu=2
WHERE phong_id IN ('10000000-0000-4000-8000-000000000003', '10000000-0000-4000-8000-000000000004')
  AND gia_moi_gio=0 AND gia_moi_ngay=0 AND gia_moi_dem=0;
COMMIT;
