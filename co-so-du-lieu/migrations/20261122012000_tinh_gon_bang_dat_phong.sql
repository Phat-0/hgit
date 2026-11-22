-- Áp dụng cùng phiên bản máy chủ sử dụng cấu hình đặt và nhật ký mới.
BEGIN;

LOCK TABLE public.combo_dich_vu, public.phong_tien_nghi, public.hinh_anh_homestay,
  public.bao_cao_ve_sinh, public.thiet_bi_thong_bao, public.dich_vu,
  public.phong, public.dat_phong, public.lich_su_dat_phong,
  public.nhat_ky_don_dat_phong, public.chi_tiet_dat_phong IN ACCESS EXCLUSIVE MODE;

DO $$
DECLARE
  bang regclass;
  co_du_lieu boolean;
BEGIN
  FOREACH bang IN ARRAY ARRAY[
    'public.combo_dich_vu'::regclass, 'public.phong_tien_nghi'::regclass,
    'public.hinh_anh_homestay'::regclass, 'public.bao_cao_ve_sinh'::regclass,
    'public.thiet_bi_thong_bao'::regclass, 'public.dich_vu'::regclass
  ] LOOP
    EXECUTE format('SELECT EXISTS (SELECT 1 FROM %s)', bang) INTO co_du_lieu;
    IF co_du_lieu THEN
      RAISE EXCEPTION 'Bảng % có dữ liệu mới, cần kiểm tra trước khi xóa', bang;
    END IF;
  END LOOP;
  IF EXISTS (SELECT 1 FROM public.dat_phong WHERE to_jsonb(dat_phong)->>'ten_combo' IS NOT NULL) THEN
    RAISE EXCEPTION 'Có tên combo cũ cần giữ lại trước khi bỏ cột';
  END IF;
END $$;

ALTER TABLE public.nhat_ky_don_dat_phong
  ADD COLUMN loai_su_kien text NOT NULL DEFAULT 'thao_tac'
    CHECK (loai_su_kien IN ('thao_tac','doi_trang_thai')),
  ADD COLUMN ghi_chu text;

INSERT INTO public.nhat_ky_don_dat_phong
  (id, dat_phong_id, nguoi_thuc_hien_id, hanh_dong, du_lieu_cu,
   du_lieu_moi, ngay_tao, loai_su_kien, ghi_chu)
SELECT id, dat_phong_id, nguoi_thay_doi_id, trang_thai_moi,
       to_jsonb(trang_thai_cu), to_jsonb(trang_thai_moi), ngay_thay_doi,
       'doi_trang_thai', ghi_chu
FROM public.lich_su_dat_phong;

CREATE OR REPLACE FUNCTION public.ghi_lich_su_dat_phong()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $$
BEGIN
  IF tg_op='INSERT' OR old.trang_thai IS DISTINCT FROM new.trang_thai THEN
    INSERT INTO public.nhat_ky_don_dat_phong
      (dat_phong_id, hanh_dong, du_lieu_cu, du_lieu_moi, loai_su_kien)
    VALUES (new.id, new.trang_thai,
      CASE WHEN tg_op='INSERT' THEN NULL ELSE to_jsonb(old.trang_thai) END,
      to_jsonb(new.trang_thai), 'doi_trang_thai');
  END IF;
  RETURN new;
END $$;

CREATE TABLE public.xac_nhan_dat_phong (
  dat_phong_id uuid PRIMARY KEY REFERENCES public.dat_phong(id) ON DELETE CASCADE,
  nguoi_xac_nhan_id uuid REFERENCES public.nguoi_dung(id),
  xac_nhan_luc timestamptz,
  can_xac_nhan_lai boolean NOT NULL DEFAULT false
);
CREATE INDEX xac_nhan_dat_phong_nguoi_idx ON public.xac_nhan_dat_phong (nguoi_xac_nhan_id);
ALTER TABLE public.xac_nhan_dat_phong ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.xac_nhan_dat_phong FROM PUBLIC, anon, authenticated;

INSERT INTO public.xac_nhan_dat_phong
  (dat_phong_id, nguoi_xac_nhan_id, xac_nhan_luc, can_xac_nhan_lai)
SELECT id, nguoi_xac_nhan_id, xac_nhan_luc, can_xac_nhan_lai
FROM public.dat_phong
WHERE nguoi_xac_nhan_id IS NOT NULL OR xac_nhan_luc IS NOT NULL OR can_xac_nhan_lai;

CREATE TABLE public.cau_hinh_dat_phong (
  phong_id uuid PRIMARY KEY REFERENCES public.phong(id) ON DELETE CASCADE,
  gia_moi_dem numeric(14,0) NOT NULL DEFAULT 0 CHECK (gia_moi_dem >= 0),
  gia_moi_gio numeric(14,0) NOT NULL DEFAULT 0 CHECK (gia_moi_gio >= 0),
  gia_moi_ngay numeric(14,0) NOT NULL DEFAULT 0 CHECK (gia_moi_ngay >= 0),
  gia_phu_thu_gio numeric(14,0) NOT NULL DEFAULT 0 CHECK (gia_phu_thu_gio >= 0),
  so_gio_toi_thieu integer NOT NULL DEFAULT 1 CHECK (so_gio_toi_thieu BETWEEN 1 AND 744),
  cho_dat_theo_gio boolean NOT NULL DEFAULT true,
  cho_dat_theo_ngay boolean NOT NULL DEFAULT true,
  cho_dat_theo_dem boolean NOT NULL DEFAULT true
);
ALTER TABLE public.cau_hinh_dat_phong ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.cau_hinh_dat_phong FROM PUBLIC, anon, authenticated;

INSERT INTO public.cau_hinh_dat_phong
  (phong_id, gia_moi_dem, gia_moi_gio, gia_moi_ngay, gia_phu_thu_gio,
   so_gio_toi_thieu, cho_dat_theo_gio, cho_dat_theo_ngay, cho_dat_theo_dem)
SELECT id, gia_moi_dem, gia_moi_gio, gia_moi_ngay, gia_phu_thu_gio,
       so_gio_toi_thieu, cho_dat_theo_gio, cho_dat_theo_ngay, cho_dat_theo_dem
FROM public.phong;

-- Tạo cấu hình mặc định cả khi phòng được tạo trực tiếp bằng SQL.
CREATE FUNCTION public.tao_cau_hinh_dat_phong()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO ''
AS $$
BEGIN
  INSERT INTO public.cau_hinh_dat_phong (phong_id) VALUES (new.id);
  RETURN new;
END $$;
REVOKE ALL ON FUNCTION public.tao_cau_hinh_dat_phong() FROM PUBLIC, anon, authenticated;
CREATE TRIGGER trg_tao_cau_hinh_dat_phong
AFTER INSERT ON public.phong FOR EACH ROW EXECUTE FUNCTION public.tao_cau_hinh_dat_phong();

ALTER TABLE public.phong
  DROP COLUMN gia_moi_dem, DROP COLUMN gia_moi_gio, DROP COLUMN gia_moi_ngay,
  DROP COLUMN gia_phu_thu_gio, DROP COLUMN so_gio_toi_thieu,
  DROP COLUMN cho_dat_theo_gio, DROP COLUMN cho_dat_theo_ngay, DROP COLUMN cho_dat_theo_dem;

CREATE VIEW public.phong_co_cau_hinh WITH (security_invoker=true) AS
SELECT p.*, c.gia_moi_dem, c.gia_moi_gio, c.gia_moi_ngay, c.gia_phu_thu_gio,
       c.so_gio_toi_thieu, c.cho_dat_theo_gio, c.cho_dat_theo_ngay, c.cho_dat_theo_dem
FROM public.phong p JOIN public.cau_hinh_dat_phong c ON c.phong_id=p.id;
REVOKE ALL ON public.phong_co_cau_hinh FROM PUBLIC, anon, authenticated;

ALTER TABLE public.dat_phong
  DROP COLUMN IF EXISTS ten_combo, DROP COLUMN nguoi_xac_nhan_id,
  DROP COLUMN xac_nhan_luc, DROP COLUMN can_xac_nhan_lai;

ALTER TABLE public.chi_tiet_dat_phong
  DROP CONSTRAINT chi_tiet_nguon_hop_le,
  DROP COLUMN dich_vu_id,
  ADD CONSTRAINT chi_tiet_nguon_hop_le CHECK (
    (loai_muc='combo' AND combo_id IS NOT NULL AND phong_id IS NULL)
    OR (loai_muc='dich_vu' AND combo_id IS NULL AND phong_id IS NULL)
    OR (loai_muc IN ('phong','phu_thu','dieu_chinh') AND phong_id IS NOT NULL AND combo_id IS NULL)
  );

DROP TABLE public.lich_su_dat_phong;
DROP TABLE public.combo_dich_vu, public.phong_tien_nghi, public.hinh_anh_homestay,
  public.bao_cao_ve_sinh, public.thiet_bi_thong_bao, public.dich_vu;

COMMIT;
