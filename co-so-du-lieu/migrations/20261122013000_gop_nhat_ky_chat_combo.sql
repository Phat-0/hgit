BEGIN;

LOCK TABLE public.nhat_ky_thu_chi, public.nhat_ky_he_thong,
  public.dat_phong, public.hoi_thoai_don_dat_phong, public.combo,
  public.combo_chi_nhanh, public.combo_phong IN ACCESS EXCLUSIVE MODE;

INSERT INTO public.nhat_ky_he_thong
  (nguoi_thuc_hien_id, hanh_dong, ten_bang, ban_ghi_id, du_lieu_thay_doi, ngay_tao)
SELECT nguoi_thuc_hien_id, hanh_dong, 'so_thu_chi', thu_chi_id,
       jsonb_build_object('truoc',du_lieu_cu,'sau',du_lieu_moi,'nhat_ky_thu_chi_id',id),
       ngay_tao
FROM public.nhat_ky_thu_chi;

ALTER TABLE public.dat_phong
  ADD COLUMN cuoc_tro_chuyen_id uuid REFERENCES public.cuoc_tro_chuyen(id),
  ADD COLUMN hoi_thoai_cap_nhat_luc timestamptz,
  ADD CHECK ((cuoc_tro_chuyen_id IS NULL) = (hoi_thoai_cap_nhat_luc IS NULL));

UPDATE public.dat_phong d SET cuoc_tro_chuyen_id=h.cuoc_tro_chuyen_id,
       hoi_thoai_cap_nhat_luc=h.ngay_cap_nhat
FROM public.hoi_thoai_don_dat_phong h WHERE d.id=h.dat_phong_id;

CREATE INDEX dat_phong_cuoc_tro_chuyen_idx ON public.dat_phong(cuoc_tro_chuyen_id)
  WHERE cuoc_tro_chuyen_id IS NOT NULL;

CREATE TABLE public.pham_vi_combo (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  combo_id uuid NOT NULL REFERENCES public.combo(id) ON DELETE CASCADE,
  homestay_id uuid REFERENCES public.homestay(id) ON DELETE RESTRICT,
  phong_id uuid REFERENCES public.phong(id) ON DELETE RESTRICT,
  CHECK (num_nonnulls(homestay_id,phong_id)=1),
  UNIQUE (combo_id,homestay_id),
  UNIQUE (combo_id,phong_id)
);
CREATE INDEX pham_vi_combo_homestay_idx ON public.pham_vi_combo(homestay_id);
CREATE INDEX pham_vi_combo_phong_idx ON public.pham_vi_combo(phong_id);
ALTER TABLE public.pham_vi_combo ENABLE ROW LEVEL SECURITY;
REVOKE ALL ON public.pham_vi_combo FROM PUBLIC, anon, authenticated;

INSERT INTO public.pham_vi_combo (combo_id,homestay_id)
SELECT combo_id,homestay_id FROM public.combo_chi_nhanh;
INSERT INTO public.pham_vi_combo (combo_id,phong_id)
SELECT combo_id,phong_id FROM public.combo_phong;

DROP TABLE public.nhat_ky_thu_chi, public.hoi_thoai_don_dat_phong,
  public.combo_chi_nhanh, public.combo_phong;

COMMIT;
