BEGIN;

CREATE SCHEMA IF NOT EXISTS extensions;

CREATE EXTENSION IF NOT EXISTS pgcrypto WITH SCHEMA extensions;

CREATE EXTENSION IF NOT EXISTS btree_gist WITH SCHEMA public;

SET LOCAL search_path TO pg_catalog, public, extensions;

CREATE TABLE public.nguoi_dung (
  id uuid NOT NULL,
  ho_ten text NOT NULL,
  so_dien_thoai text,
  anh_dai_dien text,
  trang_thai text DEFAULT 'Đang hoạt động'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.vai_tro (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ma_vai_tro text NOT NULL,
  mo_ta text,
  he_thong boolean DEFAULT true NOT NULL,
  quyen_trang text[] DEFAULT '{}'::text[] NOT NULL
);

CREATE TABLE public.homestay (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ten_homestay text NOT NULL,
  mo_ta text,
  dia_chi text NOT NULL,
  tinh_thanh text NOT NULL,
  phuong_xa text,
  vi_do numeric(9,6),
  kinh_do numeric(9,6),
  so_dien_tho text,
  trang_thai text DEFAULT 'Chờ duyệt'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.nguoi_dung_vai_tro (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nguoi_dung_id uuid NOT NULL,
  vai_tro_id uuid NOT NULL,
  homestay_id uuid,
  ngay_gan timestamp with time zone DEFAULT now() NOT NULL,
  ngay_thu_hoi timestamp with time zone
);

CREATE TABLE public.loai_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  homestay_id uuid NOT NULL,
  ten_loai text NOT NULL,
  suc_chua integer NOT NULL,
  dien_tich_m2 numeric(8,2),
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  homestay_id uuid NOT NULL,
  loai_phong_id uuid NOT NULL,
  ma_phong text NOT NULL,
  ten_phong text NOT NULL,
  tang integer,
  trang_thai_van_hanh text DEFAULT 'Trống'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  trang_thai_cap_nhat_luc timestamp with time zone,
  mo_ta text
);

CREATE TABLE public.tien_nghi (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ten_tien_nghi text NOT NULL,
  mo_ta text
);

CREATE TABLE public.hinh_anh_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  phong_id uuid NOT NULL,
  duong_dan text NOT NULL,
  mo_ta text,
  la_anh_dai_dien boolean DEFAULT false NOT NULL,
  thu_tu integer DEFAULT 0 NOT NULL
);

CREATE TABLE public.combo (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  homestay_id uuid,
  ten_combo text NOT NULL,
  mo_ta text,
  gia_combo numeric(14,2) NOT NULL,
  trang_thai text DEFAULT 'Đang bán'::text NOT NULL,
  so_gio_bao_gom integer,
  anh_dai_dien text,
  bat_dau timestamp with time zone,
  ket_thuc timestamp with time zone,
  pham_vi text DEFAULT 'chi_nhanh'::text NOT NULL,
  anh_combo text[] DEFAULT '{}'::text[] NOT NULL
);

CREATE TABLE public.khuyen_mai (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  homestay_id uuid,
  ma_khuyen_mai text NOT NULL,
  ten_khuyen_mai text NOT NULL,
  loai_giam text NOT NULL,
  gia_tri numeric(14,2) NOT NULL,
  giam_toi_da numeric(14,2),
  don_toi_thieu numeric(14,2) DEFAULT 0 NOT NULL,
  gioi_han_su_dung integer,
  bat_dau timestamp with time zone NOT NULL,
  ket_thuc timestamp with time zone NOT NULL,
  trang_thai text DEFAULT 'Đang hoạt động'::text NOT NULL
);

CREATE TABLE public.dat_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ma_dat_phong text NOT NULL,
  nguoi_dung_id uuid,
  homestay_id uuid NOT NULL,
  phong_id uuid NOT NULL,
  hinh_thuc_dat text NOT NULL,
  nhan_phong_luc timestamp with time zone NOT NULL,
  tra_phong_luc timestamp with time zone NOT NULL,
  so_khach integer NOT NULL,
  trang_thai text DEFAULT 'Chờ thanh toán'::text NOT NULL,
  tien_phong numeric(14,2) NOT NULL,
  tien_giam numeric(14,2) DEFAULT 0 NOT NULL,
  het_han_giu_cho timestamp with time zone,
  ghi_chu text,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL,
  so_dien_thoai_dat text,
  nguon_dat text DEFAULT 'quan_tri'::text NOT NULL,
  trang_thai_thanh_toan text DEFAULT 'Chưa thanh toán'::text NOT NULL,
  tien_da_thanh_toan numeric(14,2) DEFAULT 0 NOT NULL,
  khach_xac_nhan_den_luc timestamp with time zone,
  da_nhan_phong_luc timestamp with time zone,
  da_tra_phong_luc timestamp with time zone,
  combo_id uuid,
  ten_don text NOT NULL,
  cau_hinh_gia_chot jsonb,
  khoa_yeu_cau uuid,
  tong_tien numeric(14,2) GENERATED ALWAYS AS ((tien_phong - tien_giam)) STORED,
  cuoc_tro_chuyen_id uuid,
  hoi_thoai_cap_nhat_luc timestamp with time zone
);

CREATE TABLE public.chan_lich_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  phong_id uuid NOT NULL,
  bat_dau timestamp with time zone NOT NULL,
  ket_thuc timestamp with time zone NOT NULL,
  ly_do text NOT NULL,
  nguoi_tao_id uuid,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  loai_khoa text DEFAULT 'gio'::text NOT NULL,
  co_dinh boolean DEFAULT false NOT NULL,
  ghi_chu text,
  ten_khach text,
  so_dien_thoai text,
  gia_ghi_nhan numeric(14,0),
  trang_thai_phong text DEFAULT 'Bị khóa'::text NOT NULL,
  trang_thai_thanh_toan text DEFAULT 'Chưa thanh toán'::text NOT NULL
);

CREATE TABLE public.chi_tiet_dat_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  dat_phong_id uuid NOT NULL,
  combo_id uuid,
  ten_muc_chot text NOT NULL,
  so_luong integer NOT NULL,
  don_gia_chot numeric(14,2) NOT NULL,
  thanh_tien numeric(14,2) GENERATED ALWAYS AS (((so_luong)::numeric * don_gia_chot)) STORED,
  loai_muc text DEFAULT 'combo'::text NOT NULL,
  phong_id uuid,
  thu_tu integer DEFAULT 0 NOT NULL,
  du_lieu_chot jsonb DEFAULT '{}'::jsonb NOT NULL
);

CREATE TABLE public.su_dung_khuyen_mai (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  dat_phong_id uuid NOT NULL,
  khuyen_mai_id uuid NOT NULL,
  so_tien_giam numeric(14,2) NOT NULL,
  ngay_su_dung timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.thanh_toan (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  dat_phong_id uuid NOT NULL,
  so_tien numeric(14,2) NOT NULL,
  phuong_thuc text DEFAULT 'Chuyển khoản QR'::text NOT NULL,
  trang_thai text DEFAULT 'Chờ thanh toán'::text NOT NULL,
  ma_giao_dich_ngan_hang text,
  noi_dung_chuyen_khoan text,
  nguoi_xac_nhan_id uuid,
  xac_nhan_luc timestamp with time zone,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.cong_viec_ve_sinh (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  phong_id uuid NOT NULL,
  dat_phong_id uuid,
  nhan_vien_id uuid,
  trang_thai text DEFAULT 'Chờ nhận'::text NOT NULL,
  muc_do_uu_tien text DEFAULT 'Bình thường'::text NOT NULL,
  han_hoan_thanh timestamp with time zone,
  bat_dau_luc timestamp with time zone,
  hoan_thanh_luc timestamp with time zone,
  ghi_chu text,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.danh_gia (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  dat_phong_id uuid NOT NULL,
  nguoi_dung_id uuid NOT NULL,
  so_sao integer NOT NULL,
  noi_dung text,
  trang_thai text DEFAULT 'Hiển thị'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.cuoc_tro_chuyen (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  khach_hang_id uuid,
  homestay_id uuid,
  trang_thai text DEFAULT 'Đang mở'::text NOT NULL,
  che_do_xu_ly text DEFAULT 'AI hỗ trợ'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL,
  khach_vang_lai_hash text,
  loai text DEFAULT 'ho_tro'::text NOT NULL,
  khoa_truc_tiep text,
  ma_khach_chat bigint GENERATED ALWAYS AS IDENTITY NOT NULL,
  so_dien_thoai_lien_ket text
);

CREATE TABLE public.tin_nhan (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  cuoc_tro_chuyen_id uuid NOT NULL,
  nguoi_gui_id uuid,
  loai_nguoi_gui text NOT NULL,
  noi_dung text,
  duong_dan_tep text,
  ngay_gui timestamp with time zone DEFAULT now() NOT NULL,
  ma_phia_khach uuid
);

CREATE TABLE public.phan_cong_tro_chuyen (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  cuoc_tro_chuyen_id uuid NOT NULL,
  nhan_vien_id uuid NOT NULL,
  nhan_luc timestamp with time zone DEFAULT now() NOT NULL,
  ket_thuc_luc timestamp with time zone
);

CREATE TABLE public.ho_so_khach_hang (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nguoi_dung_id uuid,
  ngan_sach_du_kien numeric(14,2),
  so_khach_uu_tien integer,
  thong_tin_bo_sung jsonb DEFAULT '{}'::jsonb NOT NULL,
  dong_y_phan_tich_ai boolean DEFAULT false NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL,
  khach_khoa text
);

CREATE TABLE public.so_thich_khach_hang (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ho_so_id uuid NOT NULL,
  ten_thuoc_tinh text NOT NULL,
  gia_tri text NOT NULL,
  nguon text DEFAULT 'Khách cung cấp'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.phan_tich_ai (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  cuoc_tro_chuyen_id uuid NOT NULL,
  ten_mo_hinh text NOT NULL,
  ket_qua jsonb DEFAULT '{}'::jsonb NOT NULL,
  tom_tat text,
  trang_thai_duyet text DEFAULT 'Chờ kiểm tra'::text NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.thong_bao (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nguoi_dung_id uuid NOT NULL,
  tieu_de text NOT NULL,
  noi_dung text NOT NULL,
  loai text DEFAULT 'Hệ thống'::text NOT NULL,
  du_lieu jsonb DEFAULT '{}'::jsonb NOT NULL,
  da_doc_luc timestamp with time zone,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.nhat_ky_he_thong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nguoi_thuc_hien_id uuid,
  homestay_id uuid,
  hanh_dong text NOT NULL,
  ten_bang text NOT NULL,
  ban_ghi_id uuid,
  du_lieu_thay_doi jsonb,
  dia_chi_ip inet,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.lich_su_dang_nhap (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nguoi_dung_id uuid,
  ket_qua text NOT NULL,
  dia_chi_ip inet,
  thiet_bi text,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.khoa_chong_lap_yeu_cau (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  nguoi_dung_id uuid,
  khoa_yeu_cau text NOT NULL,
  ten_nghiep_vu text NOT NULL,
  ma_bam_noi_dung text NOT NULL,
  trang_thai text DEFAULT 'Đang xử lý'::text NOT NULL,
  ket_qua jsonb,
  het_han_luc timestamp with time zone NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  pham_vi text NOT NULL
);

CREATE TABLE public.gia_lich_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  phong_id uuid NOT NULL,
  loai_gia text NOT NULL,
  bat_dau timestamp with time zone NOT NULL,
  ket_thuc timestamp with time zone NOT NULL,
  gia numeric(14,0) NOT NULL,
  phu_thu_gio numeric(14,0),
  ten text,
  thu_trong_tuan integer[],
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  muc_uu_tien integer DEFAULT 0 NOT NULL,
  quy_tac_gia_cu_id uuid
);

CREATE TABLE public.nhat_ky_don_dat_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  dat_phong_id uuid NOT NULL,
  nguoi_thuc_hien_id uuid,
  hanh_dong text NOT NULL,
  du_lieu_cu jsonb,
  du_lieu_moi jsonb,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  loai_su_kien text DEFAULT 'thao_tac'::text NOT NULL,
  ghi_chu text
);

CREATE TABLE public.migrations_ung_dung (
  phien_ban text NOT NULL,
  ngay_chay timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.cau_hinh_gio_dat_phong (
  id smallint DEFAULT 1 NOT NULL,
  khung_gio jsonb NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.gioi_han_truy_cap (
  khoa text NOT NULL,
  so_lan integer NOT NULL,
  het_han timestamp with time zone NOT NULL
);

CREATE TABLE public.thanh_vien_tro_chuyen (
  cuoc_tro_chuyen_id uuid NOT NULL,
  nguoi_dung_id uuid NOT NULL
);

CREATE TABLE public.cau_hinh_trang_chu (
  id smallint NOT NULL,
  ban_nhap jsonb NOT NULL,
  da_xuat_ban jsonb NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  nguoi_sua_id uuid,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL,
  xuat_ban_luc timestamp with time zone
);

CREATE TABLE public.trang_thai_doc_chat (
  cuoc_tro_chuyen_id uuid NOT NULL,
  khoa_nguoi_doc text NOT NULL,
  doc_den_luc timestamp with time zone NOT NULL,
  doc_den_id uuid NOT NULL
);

CREATE TABLE public.tep_tin_chat (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  tin_nhan_id uuid NOT NULL,
  cuoc_tro_chuyen_id uuid NOT NULL,
  duong_dan text NOT NULL,
  ten_tep text NOT NULL,
  mime text NOT NULL,
  dung_luong integer NOT NULL,
  la_anh boolean NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.cau_tra_loi_mau (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  homestay_id uuid,
  tieu_de text NOT NULL,
  nhom text NOT NULL,
  noi_dung text NOT NULL,
  hien boolean DEFAULT true NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL,
  thu_tu integer DEFAULT 0 NOT NULL
);

CREATE TABLE public.cau_hinh_hien_thi_lich (
  id smallint NOT NULL,
  mau jsonb DEFAULT '{}'::jsonb NOT NULL,
  trang_thai text[] DEFAULT '{}'::text[] NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL,
  nguoi_cap_nhat_id uuid,
  mau_phong jsonb DEFAULT '{}'::jsonb NOT NULL,
  mau_thanh_toan jsonb DEFAULT '{"Cọc": "#b6a3ef", "Đủ": "#91d4b2", "Chưa thanh toán": "#f8d394"}'::jsonb NOT NULL,
  trang_thai_phong text[] DEFAULT ARRAY['Trống'::text, 'Đang sử dụng'::text, 'Cần dọn'::text, 'Đang dọn'::text, 'Chờ kiểm tra'::text, 'Bảo trì'::text, 'Bị khóa'::text] NOT NULL,
  trang_thai_thanh_toan text[] DEFAULT ARRAY['Chưa thanh toán'::text, 'Cọc'::text, 'Đủ'::text] NOT NULL
);

CREATE TABLE public.anh_don_dat_phong (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  dat_phong_id uuid NOT NULL,
  duong_dan text NOT NULL,
  ten_tep text NOT NULL,
  mime text NOT NULL,
  dung_luong integer NOT NULL,
  nguoi_tai_id uuid NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.so_thu_chi (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  ngay date NOT NULL,
  ten text NOT NULL,
  so_tien bigint NOT NULL,
  loai text NOT NULL,
  homestay_id uuid,
  phong_id uuid,
  ghi_chu text DEFAULT ''::text NOT NULL,
  mau text DEFAULT '#ffffff'::text NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  nguoi_tao_id uuid NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.tien_ton_thang (
  thang date NOT NULL,
  so_tien bigint NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  nguoi_sua_id uuid NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.chung_tu_thu_chi (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  thu_chi_id uuid NOT NULL,
  duong_dan text NOT NULL,
  ten_tep text NOT NULL,
  mime text NOT NULL,
  dung_luong integer NOT NULL,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.cau_hinh_bieu_do_thu_chi (
  nguoi_dung_id uuid NOT NULL,
  doi_tuong jsonb DEFAULT '[]'::jsonb NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  ngay_cap_nhat timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.chatbot_cau_hinh (
  id boolean DEFAULT true NOT NULL,
  bat boolean DEFAULT false NOT NULL,
  ten_bot text DEFAULT 'Trợ lý HomeStay'::text NOT NULL,
  huong_dan text DEFAULT ''::text NOT NULL,
  loi_chuyen text DEFAULT 'Mình đã chuyển yêu cầu đến nhân viên để hỗ trợ bạn chính xác hơn nhé.'::text NOT NULL,
  gioi_han_ngay integer DEFAULT 300 NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  nguoi_sua_id uuid,
  ngay_sua timestamp with time zone DEFAULT now() NOT NULL
);

CREATE TABLE public.chatbot_kien_thuc (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  tieu_de text NOT NULL,
  nhom text NOT NULL,
  noi_dung text NOT NULL,
  xuat_ban boolean DEFAULT false NOT NULL,
  phien_ban integer DEFAULT 1 NOT NULL,
  nguoi_sua_id uuid,
  ngay_sua timestamp with time zone DEFAULT now() NOT NULL,
  dieu_kien jsonb DEFAULT '{}'::jsonb NOT NULL
);

CREATE TABLE public.chatbot_tac_vu (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  cuoc_tro_chuyen_id uuid NOT NULL,
  tin_nhan_id uuid NOT NULL,
  trang_thai text DEFAULT 'cho'::text NOT NULL,
  khoa uuid,
  han_khoa timestamp with time zone,
  so_lan integer DEFAULT 0 NOT NULL,
  ma_loi text,
  cong_cu jsonb DEFAULT '[]'::jsonb NOT NULL,
  thoi_gian_ms integer,
  token_su_dung integer,
  nhu_cau jsonb,
  ngay_tao timestamp with time zone DEFAULT now() NOT NULL,
  hoan_thanh_luc timestamp with time zone
);

CREATE TABLE public.tai_khoan_nhan_tien (
  homestay_id uuid NOT NULL,
  ngan_hang text NOT NULL,
  ten_chu_tai_khoan text NOT NULL,
  so_tai_khoan text NOT NULL
);

CREATE TABLE public.xac_nhan_dat_phong (
  dat_phong_id uuid NOT NULL,
  nguoi_xac_nhan_id uuid,
  xac_nhan_luc timestamp with time zone,
  can_xac_nhan_lai boolean DEFAULT false NOT NULL
);

CREATE TABLE public.cau_hinh_dat_phong (
  phong_id uuid NOT NULL,
  gia_moi_dem numeric(14,0) DEFAULT 0 NOT NULL,
  gia_moi_gio numeric(14,0) DEFAULT 0 NOT NULL,
  gia_moi_ngay numeric(14,0) DEFAULT 0 NOT NULL,
  gia_phu_thu_gio numeric(14,0) DEFAULT 0 NOT NULL,
  so_gio_toi_thieu integer DEFAULT 1 NOT NULL,
  cho_dat_theo_gio boolean DEFAULT true NOT NULL,
  cho_dat_theo_ngay boolean DEFAULT true NOT NULL,
  cho_dat_theo_dem boolean DEFAULT true NOT NULL
);

CREATE TABLE public.pham_vi_combo (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  combo_id uuid NOT NULL,
  homestay_id uuid,
  phong_id uuid
);

CREATE OR REPLACE FUNCTION public.chot_chi_tiet_don()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$ BEGIN IF pg_trigger_depth()>1 THEN RETURN NEW; END IF;PERFORM public.dong_bo_chi_tiet_don(NEW.id,false);RETURN NEW;END $function$
;

CREATE OR REPLACE FUNCTION public.dong_bo_chi_tiet_don(p_id uuid, p_lich_su boolean DEFAULT false)
 RETURNS void
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE d public.dat_phong%ROWTYPE; cfg jsonb; arr jsonb:='[]'; item jsonb; co public.combo%ROWTYPE; tien_combo numeric:=0; gia numeric; phu_thu numeric; tien_phong numeric; i integer:=10; clean jsonb; ten_phong_chot text;
BEGIN
 SELECT * INTO d FROM public.dat_phong WHERE id=p_id;
 IF NOT FOUND THEN RETURN; END IF;
 cfg:=coalesce(d.cau_hinh_gia_chot,'{}'::jsonb);
 IF jsonb_typeof(cfg->'combo_da_chon')='array' AND jsonb_array_length(cfg->'combo_da_chon')>0 THEN arr:=cfg->'combo_da_chon';
 ELSIF jsonb_typeof(cfg->'combo_ids')='array' THEN
  FOR co IN SELECT * FROM public.combo WHERE id::text IN(SELECT jsonb_array_elements_text(cfg->'combo_ids')) ORDER BY id LOOP arr:=arr||jsonb_build_array(jsonb_build_object('id',co.id,'ten_combo',co.ten_combo,'gia_combo',CASE WHEN p_lich_su THEN 0 ELSE co.gia_combo END,'so_gio_bao_gom',co.so_gio_bao_gom,'gia_chua_xac_dinh',p_lich_su)); END LOOP;
 ELSIF d.combo_id IS NOT NULL THEN
  SELECT coalesce(jsonb_agg(jsonb_build_object('id',combo_id,'ten_combo',ten_muc_chot,'gia_combo',don_gia_chot,'so_luong',so_luong,'so_gio_bao_gom',du_lieu_chot->'so_gio_bao_gom','gia_chua_xac_dinh',du_lieu_chot->'gia_chua_xac_dinh') ORDER BY thu_tu),'[]') INTO arr FROM public.chi_tiet_dat_phong WHERE dat_phong_id=p_id AND loai_muc='combo';
  IF NOT EXISTS(SELECT 1 FROM jsonb_array_elements(arr) x WHERE x->>'id'=d.combo_id::text) THEN
   SELECT * INTO co FROM public.combo WHERE id=d.combo_id;
   arr:=jsonb_build_array(jsonb_build_object('id',co.id,'ten_combo',co.ten_combo,'gia_combo',CASE WHEN p_lich_su THEN 0 ELSE co.gia_combo END,'so_gio_bao_gom',co.so_gio_bao_gom,'gia_chua_xac_dinh',p_lich_su));
  END IF;
 END IF;
 SELECT ten_muc_chot INTO ten_phong_chot FROM public.chi_tiet_dat_phong WHERE dat_phong_id=p_id AND loai_muc='phong' AND phong_id=d.phong_id ORDER BY thu_tu,id LIMIT 1;
 DELETE FROM public.chi_tiet_dat_phong WHERE dat_phong_id=p_id;
 FOR item IN SELECT value FROM jsonb_array_elements(arr) LOOP
  gia:=coalesce((item->>'gia_combo')::numeric,0);
  INSERT INTO public.chi_tiet_dat_phong(dat_phong_id,combo_id,loai_muc,ten_muc_chot,so_luong,don_gia_chot,thu_tu,du_lieu_chot) VALUES(p_id,(item->>'id')::uuid,'combo',coalesce(nullif(item->>'ten_combo',''),'Combo đã chọn'),coalesce((item->>'so_luong')::integer,1),gia,i,jsonb_build_object('so_gio_bao_gom',item->'so_gio_bao_gom','gia_chua_xac_dinh',coalesce((item->>'gia_chua_xac_dinh')::boolean,false)));
  tien_combo:=tien_combo+gia*coalesce((item->>'so_luong')::integer,1);i:=i+1;
 END LOOP;
 phu_thu:=greatest(0,coalesce((cfg->>'tien_phu_thu')::numeric,0));
 tien_phong:=d.tien_phong-tien_combo-phu_thu;
 INSERT INTO public.chi_tiet_dat_phong(dat_phong_id,phong_id,loai_muc,ten_muc_chot,so_luong,don_gia_chot,thu_tu) SELECT p_id,d.phong_id,'phong',coalesce(ten_phong_chot,'Phòng '||p.ma_phong),1,greatest(tien_phong,0),0 FROM public.phong p WHERE p.id=d.phong_id;
 IF phu_thu>0 THEN INSERT INTO public.chi_tiet_dat_phong(dat_phong_id,phong_id,loai_muc,ten_muc_chot,so_luong,don_gia_chot,thu_tu) VALUES(p_id,d.phong_id,'phu_thu','Nhận sớm / trả muộn',1,phu_thu,100); END IF;
 IF tien_phong<0 THEN INSERT INTO public.chi_tiet_dat_phong(dat_phong_id,phong_id,loai_muc,ten_muc_chot,so_luong,don_gia_chot,thu_tu) VALUES(p_id,d.phong_id,'dieu_chinh','Điều chỉnh theo giá chốt',1,tien_phong,110); END IF;
 IF (SELECT coalesce(sum(thanh_tien),0) FROM public.chi_tiet_dat_phong WHERE dat_phong_id=p_id)<>d.tien_phong THEN RAISE EXCEPTION 'Tổng chi tiết không khớp đơn'; END IF;
 clean:=cfg-ARRAY['combo_ids','combo_da_chon'];
 IF clean IS DISTINCT FROM cfg THEN UPDATE public.dat_phong SET cau_hinh_gia_chot=clean WHERE id=p_id; END IF;
END $function$
;

CREATE OR REPLACE FUNCTION public.ghi_lich_su_dat_phong()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  IF tg_op='INSERT' OR old.trang_thai IS DISTINCT FROM new.trang_thai THEN
    INSERT INTO public.nhat_ky_don_dat_phong
      (dat_phong_id, hanh_dong, du_lieu_cu, du_lieu_moi, loai_su_kien)
    VALUES (new.id, new.trang_thai,
      CASE WHEN tg_op='INSERT' THEN NULL ELSE to_jsonb(old.trang_thai) END,
      to_jsonb(new.trang_thai), 'doi_trang_thai');
  END IF;
  RETURN new;
END $function$
;

CREATE OR REPLACE FUNCTION public.ghi_nhat_ky_danh_muc()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
DECLARE actor uuid; oldj jsonb; newj jsonb; oldsafe jsonb; newsafe jsonb; object_id uuid; label text; changed jsonb;
BEGIN
 oldj:=CASE WHEN TG_OP='INSERT' THEN '{}'::jsonb ELSE to_jsonb(OLD) END;
 newj:=CASE WHEN TG_OP='DELETE' THEN '{}'::jsonb ELSE to_jsonb(NEW) END;
 SELECT coalesce(jsonb_agg(k),'[]') INTO changed FROM jsonb_object_keys(oldj||newj) k WHERE oldj->k IS DISTINCT FROM newj->k AND k NOT IN ('ngay_cap_nhat','trang_thai_cap_nhat_luc');
 IF TG_OP='UPDATE' AND jsonb_array_length(changed)=0 THEN RETURN NEW; END IF;
 actor:=nullif(current_setting('app.nguoi_thuc_hien_id',true),'')::uuid;
 IF actor IS NOT NULL AND NOT EXISTS(SELECT 1 FROM public.nguoi_dung WHERE id=actor) THEN actor:=NULL; END IF;
 SELECT coalesce(jsonb_object_agg(key,value),'{}') INTO oldsafe FROM jsonb_each(oldj) WHERE key=ANY(ARRAY['id','ma_phong','ten_phong','ten_loai','ten_homestay','ten_combo','homestay_id','loai_phong_id','trang_thai','trang_thai_van_hanh','gia_moi_gio','gia_moi_dem','gia_moi_ngay','gia_phu_thu_gio','gia_combo','suc_chua']);
 SELECT coalesce(jsonb_object_agg(key,value),'{}') INTO newsafe FROM jsonb_each(newj) WHERE key=ANY(ARRAY['id','ma_phong','ten_phong','ten_loai','ten_homestay','ten_combo','homestay_id','loai_phong_id','trang_thai','trang_thai_van_hanh','gia_moi_gio','gia_moi_dem','gia_moi_ngay','gia_phu_thu_gio','gia_combo','suc_chua']);
 object_id:=coalesce(newj->>'id',oldj->>'id')::uuid;
 label:=CASE TG_TABLE_NAME WHEN 'phong' THEN 'phòng' WHEN 'loai_phong' THEN 'loại phòng' WHEN 'homestay' THEN 'chi nhánh' WHEN 'combo' THEN 'combo' END;
 INSERT INTO public.nhat_ky_he_thong(nguoi_thuc_hien_id,hanh_dong,ten_bang,ban_ghi_id,du_lieu_thay_doi) VALUES(actor,(CASE TG_OP WHEN 'INSERT' THEN 'Tạo ' WHEN 'UPDATE' THEN 'Sửa ' ELSE 'Xóa ' END)||label,TG_TABLE_NAME,object_id,jsonb_build_object('truoc',oldsafe,'sau',newsafe,'truong_thay_doi',changed));
 RETURN CASE WHEN TG_OP='DELETE' THEN OLD ELSE NEW END;
END $function$
;

CREATE OR REPLACE FUNCTION public.khoa_lich_phong()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
begin
 perform 1 from public.phong where id = new.phong_id for update;
 if tg_table_name = 'dat_phong' then
  if new.trang_thai in ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng') and exists (
   select 1 from public.chan_lich_phong c where c.phong_id=new.phong_id
   and tstzrange(c.bat_dau,c.ket_thuc,'[)') && tstzrange(new.nhan_phong_luc,new.tra_phong_luc,'[)')
  ) then raise exception 'Phòng bị chặn lịch trong khoảng thời gian đã chọn'; end if;
 else
  if exists (select 1 from public.dat_phong d where d.phong_id=new.phong_id
   and d.trang_thai in ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng')
   and tstzrange(d.nhan_phong_luc,d.tra_phong_luc,'[)') && tstzrange(new.bat_dau,new.ket_thuc,'[)'))
  then raise exception 'Phòng đã có đơn đặt trong khoảng thời gian này'; end if;
 end if;
 return new;
end $function$
;

CREATE OR REPLACE FUNCTION public.kiem_tra_dem_sau_checkout()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
 IF NEW.trang_thai NOT IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng') THEN RETURN NEW; END IF;
 PERFORM 1 FROM public.phong WHERE id=NEW.phong_id FOR UPDATE;
 IF EXISTS(SELECT 1 FROM public.dat_phong d WHERE d.phong_id=NEW.phong_id AND d.id<>NEW.id
  AND d.trang_thai='Đã trả phòng'
  AND d.nhan_phong_luc<NEW.tra_phong_luc+interval '30 minutes'
  AND coalesce(d.da_tra_phong_luc,d.tra_phong_luc)>NEW.nhan_phong_luc-interval '30 minutes') THEN
  RAISE EXCEPTION 'Phòng chưa đủ khoảng đệm 30 phút sau trả phòng' USING ERRCODE='23P01';
 END IF;
 RETURN NEW;
END $function$
;

CREATE OR REPLACE FUNCTION public.tao_cau_hinh_dat_phong()
 RETURNS trigger
 LANGUAGE plpgsql
 SET search_path TO ''
AS $function$
BEGIN
  INSERT INTO public.cau_hinh_dat_phong (phong_id) VALUES (new.id);
  RETURN new;
END $function$
;

CREATE OR REPLACE FUNCTION public.thong_bao_su_kien_dat_phong()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO ''
AS $function$
DECLARE
  booking public.dat_phong%ROWTYPE;
  event_type text;
BEGIN
  IF TG_TABLE_NAME = 'nhat_ky_don_dat_phong' THEN
    SELECT d.* INTO booking
    FROM public.dat_phong d
    WHERE d.id = NEW.dat_phong_id AND d.nguoi_dung_id = NEW.nguoi_thuc_hien_id;
    IF NOT FOUND THEN RETURN NEW; END IF;
    event_type := 'Đơn hủy';
  ELSIF TG_OP = 'INSERT' THEN
    booking := NEW;
    event_type := 'Đơn mới';
  ELSE
    IF NEW.trang_thai = 'Đã hủy' AND OLD.trang_thai IS DISTINCT FROM NEW.trang_thai
       AND NEW.nguoi_dung_id IS NOT NULL THEN
      INSERT INTO public.thong_bao (nguoi_dung_id, tieu_de, noi_dung, loai, du_lieu)
      VALUES (
        NEW.nguoi_dung_id, 'Đơn đã hủy · ' || NEW.ma_dat_phong,
        'Đơn đặt phòng ' || NEW.ma_dat_phong || ' đã bị hủy.',
        'Đơn đã hủy',
        jsonb_build_object('dat_phong_id', NEW.id, 'homestay_id', NEW.homestay_id,
                           'ma_dat_phong', NEW.ma_dat_phong)
      );
    END IF;
    RETURN NEW;
  END IF;

  INSERT INTO public.thong_bao (nguoi_dung_id, tieu_de, noi_dung, loai, du_lieu)
  SELECT DISTINCT n.id, event_type || ' · ' || booking.ma_dat_phong,
         coalesce(booking.ten_don, 'Khách hàng') || ' · ' || booking.ma_dat_phong, event_type,
         jsonb_build_object('dat_phong_id', booking.id, 'homestay_id', booking.homestay_id,
                            'ma_dat_phong', booking.ma_dat_phong)
  FROM public.nguoi_dung n
  JOIN public.nguoi_dung_vai_tro nv ON nv.nguoi_dung_id = n.id
  JOIN public.vai_tro v ON v.id = nv.vai_tro_id
  WHERE n.trang_thai = 'Đang hoạt động' AND nv.ngay_thu_hoi IS NULL
    AND ((v.ma_vai_tro = 'Quản trị hệ thống' AND nv.homestay_id IS NULL)
      OR (v.ma_vai_tro = 'Quản lý' AND nv.homestay_id = booking.homestay_id));
  RETURN NEW;
END;
$function$;

ALTER TABLE public.anh_don_dat_phong ADD CONSTRAINT anh_don_dat_phong_dung_luong_check CHECK (((dung_luong >= 1) AND (dung_luong <= 5242880)));

ALTER TABLE public.anh_don_dat_phong ADD CONSTRAINT anh_don_dat_phong_duong_dan_key UNIQUE (duong_dan);

ALTER TABLE public.anh_don_dat_phong ADD CONSTRAINT anh_don_dat_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.cau_hinh_bieu_do_thu_chi ADD CONSTRAINT cau_hinh_bieu_do_thu_chi_doi_tuong_check CHECK (((jsonb_typeof(doi_tuong) = 'array'::text) AND (jsonb_array_length(doi_tuong) <= 20)));

ALTER TABLE public.cau_hinh_bieu_do_thu_chi ADD CONSTRAINT cau_hinh_bieu_do_thu_chi_pkey PRIMARY KEY (nguoi_dung_id);

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_gia_moi_dem_check CHECK ((gia_moi_dem >= (0)::numeric));

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_gia_moi_gio_check CHECK ((gia_moi_gio >= (0)::numeric));

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_gia_moi_ngay_check CHECK ((gia_moi_ngay >= (0)::numeric));

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_gia_phu_thu_gio_check CHECK ((gia_phu_thu_gio >= (0)::numeric));

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_pkey PRIMARY KEY (phong_id);

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_so_gio_toi_thieu_check CHECK (((so_gio_toi_thieu >= 1) AND (so_gio_toi_thieu <= 744)));

ALTER TABLE public.cau_hinh_gio_dat_phong ADD CONSTRAINT cau_hinh_gio_dat_phong_id_check CHECK ((id = 1));

ALTER TABLE public.cau_hinh_gio_dat_phong ADD CONSTRAINT cau_hinh_gio_dat_phong_khung_gio_check CHECK ((jsonb_typeof(khung_gio) = 'object'::text));

ALTER TABLE public.cau_hinh_gio_dat_phong ADD CONSTRAINT cau_hinh_gio_dat_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.cau_hinh_hien_thi_lich ADD CONSTRAINT cau_hinh_hien_thi_lich_id_check CHECK ((id = 1));

ALTER TABLE public.cau_hinh_hien_thi_lich ADD CONSTRAINT cau_hinh_hien_thi_lich_mau_check CHECK ((jsonb_typeof(mau) = 'object'::text));

ALTER TABLE public.cau_hinh_hien_thi_lich ADD CONSTRAINT cau_hinh_hien_thi_lich_pkey PRIMARY KEY (id);

ALTER TABLE public.cau_hinh_hien_thi_lich ADD CONSTRAINT cau_hinh_hien_thi_lich_trang_thai_check CHECK ((cardinality(trang_thai) <= 50));

ALTER TABLE public.cau_hinh_trang_chu ADD CONSTRAINT cau_hinh_trang_chu_ban_nhap_check CHECK ((jsonb_typeof(ban_nhap) = 'object'::text));

ALTER TABLE public.cau_hinh_trang_chu ADD CONSTRAINT cau_hinh_trang_chu_da_xuat_ban_check CHECK ((jsonb_typeof(da_xuat_ban) = 'object'::text));

ALTER TABLE public.cau_hinh_trang_chu ADD CONSTRAINT cau_hinh_trang_chu_id_check CHECK ((id = 1));

ALTER TABLE public.cau_hinh_trang_chu ADD CONSTRAINT cau_hinh_trang_chu_phien_ban_check CHECK ((phien_ban > 0));

ALTER TABLE public.cau_hinh_trang_chu ADD CONSTRAINT cau_hinh_trang_chu_pkey PRIMARY KEY (id);

ALTER TABLE public.cau_tra_loi_mau ADD CONSTRAINT cau_tra_loi_mau_nhom_check CHECK (((length(nhom) >= 1) AND (length(nhom) <= 80)));

ALTER TABLE public.cau_tra_loi_mau ADD CONSTRAINT cau_tra_loi_mau_noi_dung_check CHECK (((length(noi_dung) >= 1) AND (length(noi_dung) <= 4000)));

ALTER TABLE public.cau_tra_loi_mau ADD CONSTRAINT cau_tra_loi_mau_pkey PRIMARY KEY (id);

ALTER TABLE public.cau_tra_loi_mau ADD CONSTRAINT cau_tra_loi_mau_thu_tu_check CHECK (((thu_tu >= 0) AND (thu_tu <= 1000000)));

ALTER TABLE public.cau_tra_loi_mau ADD CONSTRAINT cau_tra_loi_mau_tieu_de_check CHECK (((length(tieu_de) >= 1) AND (length(tieu_de) <= 120)));

ALTER TABLE public.chan_lich_phong ADD CONSTRAINT chan_lich_phong_check CHECK ((bat_dau < ket_thuc));

ALTER TABLE public.chan_lich_phong ADD CONSTRAINT chan_lich_phong_phong_id_tstzrange_excl EXCLUDE USING gist (phong_id WITH =, tstzrange(bat_dau, ket_thuc, '[)'::text) WITH &&);

ALTER TABLE public.chan_lich_phong ADD CONSTRAINT chan_lich_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.chan_lich_phong ADD CONSTRAINT khoa_trang_thai_hop_le CHECK ((((length(btrim(trang_thai_phong)) >= 1) AND (length(btrim(trang_thai_phong)) <= 80)) AND ((length(btrim(trang_thai_thanh_toan)) >= 1) AND (length(btrim(trang_thai_thanh_toan)) <= 80))));

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_gioi_han_ngay_check CHECK (((gioi_han_ngay >= 1) AND (gioi_han_ngay <= 5000)));

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_huong_dan_check CHECK ((length(huong_dan) <= 6000));

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_id_check CHECK (id);

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_loi_chuyen_check CHECK (((length(loi_chuyen) >= 1) AND (length(loi_chuyen) <= 500)));

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_pkey PRIMARY KEY (id);

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_ten_bot_check CHECK (((length(ten_bot) >= 1) AND (length(ten_bot) <= 80)));

ALTER TABLE public.chatbot_kien_thuc ADD CONSTRAINT chatbot_kien_thuc_dieu_kien_check CHECK ((jsonb_typeof(dieu_kien) = 'object'::text));

ALTER TABLE public.chatbot_kien_thuc ADD CONSTRAINT chatbot_kien_thuc_nhom_check CHECK ((nhom = ANY (ARRAY['Câu hỏi thường gặp'::text, 'Quy định lưu trú'::text, 'Dịch vụ'::text, 'Hướng dẫn đặt phòng'::text])));

ALTER TABLE public.chatbot_kien_thuc ADD CONSTRAINT chatbot_kien_thuc_noi_dung_check CHECK (((length(noi_dung) >= 1) AND (length(noi_dung) <= 6000)));

ALTER TABLE public.chatbot_kien_thuc ADD CONSTRAINT chatbot_kien_thuc_pkey PRIMARY KEY (id);

ALTER TABLE public.chatbot_kien_thuc ADD CONSTRAINT chatbot_kien_thuc_tieu_de_check CHECK (((length(tieu_de) >= 1) AND (length(tieu_de) <= 150)));

ALTER TABLE public.chatbot_tac_vu ADD CONSTRAINT chatbot_tac_vu_nhu_cau_check CHECK (((nhu_cau IS NULL) OR (jsonb_typeof(nhu_cau) = 'object'::text)));

ALTER TABLE public.chatbot_tac_vu ADD CONSTRAINT chatbot_tac_vu_pkey PRIMARY KEY (id);

ALTER TABLE public.chatbot_tac_vu ADD CONSTRAINT chatbot_tac_vu_tin_nhan_id_key UNIQUE (tin_nhan_id);

ALTER TABLE public.chatbot_tac_vu ADD CONSTRAINT chatbot_tac_vu_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['cho'::text, 'dang_chay'::text, 'xong'::text, 'bo_qua'::text, 'loi'::text])));

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_dat_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_dat_phong_so_luong_check CHECK ((so_luong > 0));

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_gia_hop_le CHECK (((don_gia_chot >= (0)::numeric) OR (loai_muc = 'dieu_chinh'::text)));

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_loai_hop_le CHECK ((loai_muc = ANY (ARRAY['phong'::text, 'combo'::text, 'dich_vu'::text, 'phu_thu'::text, 'dieu_chinh'::text])));

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_nguon_hop_le CHECK ((((loai_muc = 'combo'::text) AND (combo_id IS NOT NULL) AND (phong_id IS NULL)) OR ((loai_muc = 'dich_vu'::text) AND (combo_id IS NULL) AND (phong_id IS NULL)) OR ((loai_muc = ANY (ARRAY['phong'::text, 'phu_thu'::text, 'dieu_chinh'::text])) AND (phong_id IS NOT NULL) AND (combo_id IS NULL))));

ALTER TABLE public.chung_tu_thu_chi ADD CONSTRAINT chung_tu_thu_chi_dung_luong_check CHECK (((dung_luong >= 1) AND (dung_luong <= 20971520)));

ALTER TABLE public.chung_tu_thu_chi ADD CONSTRAINT chung_tu_thu_chi_duong_dan_key UNIQUE (duong_dan);

ALTER TABLE public.chung_tu_thu_chi ADD CONSTRAINT chung_tu_thu_chi_pkey PRIMARY KEY (id);

ALTER TABLE public.combo ADD CONSTRAINT combo_gia_combo_check CHECK ((gia_combo >= (0)::numeric));

ALTER TABLE public.combo ADD CONSTRAINT combo_gio_hop_le CHECK (((so_gio_bao_gom IS NULL) OR ((so_gio_bao_gom >= 1) AND (so_gio_bao_gom <= 744))));

ALTER TABLE public.combo ADD CONSTRAINT combo_id_homestay_id_key UNIQUE (id, homestay_id);

ALTER TABLE public.combo ADD CONSTRAINT combo_khoang_ap_dung CHECK (((bat_dau IS NULL) OR (ket_thuc IS NULL) OR (bat_dau < ket_thuc)));

ALTER TABLE public.combo ADD CONSTRAINT combo_pham_vi_hop_le CHECK ((pham_vi = ANY (ARRAY['toan_he_thong'::text, 'chi_nhanh'::text, 'phong'::text])));

ALTER TABLE public.combo ADD CONSTRAINT combo_pkey PRIMARY KEY (id);

ALTER TABLE public.combo ADD CONSTRAINT combo_so_gio_bao_gom_check CHECK (((so_gio_bao_gom IS NULL) OR (so_gio_bao_gom > 0)));

ALTER TABLE public.combo ADD CONSTRAINT combo_toi_da_8_anh CHECK ((cardinality(anh_combo) <= 8));

ALTER TABLE public.combo ADD CONSTRAINT combo_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Đang bán'::text, 'Tạm ngưng'::text])));

ALTER TABLE public.cong_viec_ve_sinh ADD CONSTRAINT cong_viec_ve_sinh_muc_do_uu_tien_check CHECK ((muc_do_uu_tien = ANY (ARRAY['Thấp'::text, 'Bình thường'::text, 'Cao'::text])));

ALTER TABLE public.cong_viec_ve_sinh ADD CONSTRAINT cong_viec_ve_sinh_pkey PRIMARY KEY (id);

ALTER TABLE public.cong_viec_ve_sinh ADD CONSTRAINT cong_viec_ve_sinh_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Chờ nhận'::text, 'Đã nhận'::text, 'Đang thực hiện'::text, 'Chờ kiểm tra'::text, 'Hoàn thành'::text, 'Đã hủy'::text])));

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_che_do_xu_ly_check CHECK ((che_do_xu_ly = ANY (ARRAY['AI hỗ trợ'::text, 'Nhân viên tiếp quản'::text])));

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_khoa_truc_tiep_key UNIQUE (khoa_truc_tiep);

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_loai_check CHECK ((loai = ANY (ARRAY['ho_tro'::text, 'truc_tiep'::text])));

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_pkey PRIMARY KEY (id);

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Đang mở'::text, 'Đã đóng'::text])));

ALTER TABLE public.danh_gia ADD CONSTRAINT danh_gia_dat_phong_id_key UNIQUE (dat_phong_id);

ALTER TABLE public.danh_gia ADD CONSTRAINT danh_gia_pkey PRIMARY KEY (id);

ALTER TABLE public.danh_gia ADD CONSTRAINT danh_gia_so_sao_check CHECK (((so_sao >= 1) AND (so_sao <= 5)));

ALTER TABLE public.danh_gia ADD CONSTRAINT danh_gia_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Hiển thị'::text, 'Ẩn'::text, 'Chờ duyệt'::text])));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_check CHECK ((nhan_phong_luc < tra_phong_luc));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_check1 CHECK (((cuoc_tro_chuyen_id IS NULL) = (hoi_thoai_cap_nhat_luc IS NULL)));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_check2 CHECK (((trang_thai <> 'Chờ thanh toán'::text) OR (het_han_giu_cho IS NOT NULL)));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_giam_khong_vuot_gia CHECK ((tien_giam <= tien_phong));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_hinh_thuc_dat_check CHECK ((hinh_thuc_dat = ANY (ARRAY['Theo giờ'::text, 'Theo ngày'::text, 'Theo đêm'::text])));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_id_homestay_id_key UNIQUE (id, homestay_id);

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_ma_dat_phong_key UNIQUE (ma_dat_phong);

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_nguon_dat_check CHECK ((nguon_dat = ANY (ARRAY['khach'::text, 'quan_tri'::text, 'nhan_vien'::text])));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_so_khach_check CHECK (((so_khach >= 1) AND (so_khach <= 100)));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_ten_don_check CHECK (((length(btrim(ten_don)) >= 1) AND (length(btrim(ten_don)) <= 150)));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_tien_giam_check CHECK ((tien_giam >= (0)::numeric));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_tien_phong_check CHECK ((tien_phong >= (0)::numeric));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Chờ thanh toán'::text, 'Chờ xác nhận'::text, 'Đã xác nhận'::text, 'Đã nhận phòng'::text, 'Đã trả phòng'::text, 'Đã hủy'::text, 'Hết hạn'::text, 'Không nhận phòng'::text])));

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_trang_thai_thanh_toan_check CHECK ((trang_thai_thanh_toan = ANY (ARRAY['Chưa thanh toán'::text, 'Cọc'::text, 'Đủ'::text])));

ALTER TABLE public.dat_phong ADD CONSTRAINT ex_dat_phong_dem_30_phut EXCLUDE USING gist (phong_id WITH =, tstzrange(nhan_phong_luc, (((tra_phong_luc AT TIME ZONE 'UTC'::text) + '00:30:00'::interval) AT TIME ZONE 'UTC'::text), '[)'::text) WITH &&) WHERE ((trang_thai = ANY (ARRAY['Chờ thanh toán'::text, 'Chờ xác nhận'::text, 'Đã xác nhận'::text, 'Đã nhận phòng'::text])));

ALTER TABLE public.dat_phong ADD CONSTRAINT ex_dat_phong_khong_trung EXCLUDE USING gist (phong_id WITH =, tstzrange(nhan_phong_luc, tra_phong_luc, '[)'::text) WITH &&) WHERE ((trang_thai = ANY (ARRAY['Chờ thanh toán'::text, 'Chờ xác nhận'::text, 'Đã xác nhận'::text, 'Đã nhận phòng'::text])));

ALTER TABLE public.gia_lich_phong ADD CONSTRAINT gia_lich_phong_gia_check CHECK ((gia >= (0)::numeric));

ALTER TABLE public.gia_lich_phong ADD CONSTRAINT gia_lich_phong_khoang_hop_le CHECK ((bat_dau < ket_thuc));

ALTER TABLE public.gia_lich_phong ADD CONSTRAINT gia_lich_phong_loai_gia_check CHECK ((loai_gia = ANY (ARRAY['ngay'::text, 'gio'::text, 'qua-dem'::text])));

ALTER TABLE public.gia_lich_phong ADD CONSTRAINT gia_lich_phong_phu_thu_gio_check CHECK ((phu_thu_gio >= (0)::numeric));

ALTER TABLE public.gia_lich_phong ADD CONSTRAINT gia_lich_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.gioi_han_truy_cap ADD CONSTRAINT gioi_han_truy_cap_pkey PRIMARY KEY (khoa);

ALTER TABLE public.hinh_anh_phong ADD CONSTRAINT hinh_anh_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.hinh_anh_phong ADD CONSTRAINT hinh_anh_phong_thu_tu_check CHECK ((thu_tu >= 0));

ALTER TABLE public.ho_so_khach_hang ADD CONSTRAINT ho_so_khach_hang_ngan_sach_du_kien_check CHECK (((ngan_sach_du_kien IS NULL) OR (ngan_sach_du_kien >= (0)::numeric)));

ALTER TABLE public.ho_so_khach_hang ADD CONSTRAINT ho_so_khach_hang_nguoi_dung_id_key UNIQUE (nguoi_dung_id);

ALTER TABLE public.ho_so_khach_hang ADD CONSTRAINT ho_so_khach_hang_pkey PRIMARY KEY (id);

ALTER TABLE public.ho_so_khach_hang ADD CONSTRAINT ho_so_khach_hang_so_khach_uu_tien_check CHECK (((so_khach_uu_tien IS NULL) OR (so_khach_uu_tien > 0)));

ALTER TABLE public.homestay ADD CONSTRAINT homestay_kinh_do_check CHECK (((kinh_do >= ('-180'::integer)::numeric) AND (kinh_do <= (180)::numeric)));

ALTER TABLE public.homestay ADD CONSTRAINT homestay_pkey PRIMARY KEY (id);

ALTER TABLE public.homestay ADD CONSTRAINT homestay_so_dien_tho_check CHECK (((so_dien_tho IS NULL) OR (so_dien_tho ~ '^\+?[0-9]{9,15}$'::text)));

ALTER TABLE public.homestay ADD CONSTRAINT homestay_ten_homestay_check CHECK (((length(btrim(ten_homestay)) >= 2) AND (length(btrim(ten_homestay)) <= 200)));

ALTER TABLE public.homestay ADD CONSTRAINT homestay_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Chờ duyệt'::text, 'Đang hoạt động'::text, 'Tạm ngưng'::text, 'Ngừng kinh doanh'::text])));

ALTER TABLE public.homestay ADD CONSTRAINT homestay_vi_do_check CHECK (((vi_do >= ('-90'::integer)::numeric) AND (vi_do <= (90)::numeric)));

ALTER TABLE public.khoa_chong_lap_yeu_cau ADD CONSTRAINT khoa_chong_lap_yeu_cau_pkey PRIMARY KEY (id);

ALTER TABLE public.khoa_chong_lap_yeu_cau ADD CONSTRAINT khoa_chong_lap_yeu_cau_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Đang xử lý'::text, 'Hoàn thành'::text, 'Thất bại'::text])));

ALTER TABLE public.khoa_chong_lap_yeu_cau ADD CONSTRAINT khoa_pham_vi_hop_le CHECK ((((nguoi_dung_id IS NOT NULL) AND (pham_vi = ('u:'::text || (nguoi_dung_id)::text))) OR ((nguoi_dung_id IS NULL) AND (pham_vi ~ '^g:[0-9a-f]{64}$'::text))));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_check CHECK ((bat_dau < ket_thuc));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_check1 CHECK (((loai_giam <> 'Phần trăm'::text) OR (gia_tri <= (100)::numeric)));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_don_toi_thieu_check CHECK ((don_toi_thieu >= (0)::numeric));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_gia_tri_check CHECK ((gia_tri > (0)::numeric));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_giam_toi_da_check CHECK (((giam_toi_da IS NULL) OR (giam_toi_da >= (0)::numeric)));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_gioi_han_su_dung_check CHECK (((gioi_han_su_dung IS NULL) OR (gioi_han_su_dung > 0)));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_loai_giam_check CHECK ((loai_giam = ANY (ARRAY['Phần trăm'::text, 'Số tiền'::text])));

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_ma_khuyen_mai_key UNIQUE (ma_khuyen_mai);

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_pkey PRIMARY KEY (id);

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Đang hoạt động'::text, 'Tạm ngưng'::text])));

ALTER TABLE public.lich_su_dang_nhap ADD CONSTRAINT lich_su_dang_nhap_ket_qua_check CHECK ((ket_qua = ANY (ARRAY['Thành công'::text, 'Thất bại'::text, 'Bị chặn'::text])));

ALTER TABLE public.lich_su_dang_nhap ADD CONSTRAINT lich_su_dang_nhap_pkey PRIMARY KEY (id);

ALTER TABLE public.loai_phong ADD CONSTRAINT loai_phong_dien_tich_m2_check CHECK ((dien_tich_m2 > (0)::numeric));

ALTER TABLE public.loai_phong ADD CONSTRAINT loai_phong_homestay_id_ten_loai_key UNIQUE (homestay_id, ten_loai);

ALTER TABLE public.loai_phong ADD CONSTRAINT loai_phong_id_homestay_id_key UNIQUE (id, homestay_id);

ALTER TABLE public.loai_phong ADD CONSTRAINT loai_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.loai_phong ADD CONSTRAINT loai_phong_suc_chua_check CHECK (((suc_chua > 0) AND (suc_chua <= 100)));

ALTER TABLE public.migrations_ung_dung ADD CONSTRAINT migrations_ung_dung_pkey PRIMARY KEY (phien_ban);

ALTER TABLE public.nguoi_dung ADD CONSTRAINT nguoi_dung_ho_ten_check CHECK (((length(btrim(ho_ten)) >= 2) AND (length(btrim(ho_ten)) <= 150)));

ALTER TABLE public.nguoi_dung ADD CONSTRAINT nguoi_dung_pkey PRIMARY KEY (id);

ALTER TABLE public.nguoi_dung ADD CONSTRAINT nguoi_dung_so_dien_tho_check CHECK (((so_dien_thoai IS NULL) OR (so_dien_thoai ~ '^\+?[0-9]{9,15}$'::text)));

ALTER TABLE public.nguoi_dung ADD CONSTRAINT nguoi_dung_so_dien_tho_key UNIQUE (so_dien_thoai);

ALTER TABLE public.nguoi_dung ADD CONSTRAINT nguoi_dung_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Đang hoạt động'::text, 'Tạm khóa'::text])));

ALTER TABLE public.nguoi_dung_vai_tro ADD CONSTRAINT nguoi_dung_vai_tro_check CHECK (((ngay_thu_hoi IS NULL) OR (ngay_thu_hoi >= ngay_gan)));

ALTER TABLE public.nguoi_dung_vai_tro ADD CONSTRAINT nguoi_dung_vai_tro_pkey PRIMARY KEY (id);

ALTER TABLE public.nhat_ky_don_dat_phong ADD CONSTRAINT nhat_ky_don_dat_phong_loai_su_kien_check CHECK ((loai_su_kien = ANY (ARRAY['thao_tac'::text, 'doi_trang_thai'::text])));

ALTER TABLE public.nhat_ky_don_dat_phong ADD CONSTRAINT nhat_ky_don_dat_phong_pkey PRIMARY KEY (id);

ALTER TABLE public.nhat_ky_he_thong ADD CONSTRAINT nhat_ky_he_thong_pkey PRIMARY KEY (id);

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_check CHECK ((num_nonnulls(homestay_id, phong_id) = 1));

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_combo_id_homestay_id_key UNIQUE (combo_id, homestay_id);

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_combo_id_phong_id_key UNIQUE (combo_id, phong_id);

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_pkey PRIMARY KEY (id);

ALTER TABLE public.phan_cong_tro_chuyen ADD CONSTRAINT phan_cong_tro_chuyen_check CHECK (((ket_thuc_luc IS NULL) OR (ket_thuc_luc >= nhan_luc)));

ALTER TABLE public.phan_cong_tro_chuyen ADD CONSTRAINT phan_cong_tro_chuyen_pkey PRIMARY KEY (id);

ALTER TABLE public.phan_tich_ai ADD CONSTRAINT phan_tich_ai_pkey PRIMARY KEY (id);

ALTER TABLE public.phan_tich_ai ADD CONSTRAINT phan_tich_ai_trang_thai_duyet_check CHECK ((trang_thai_duyet = ANY (ARRAY['Chờ kiểm tra'::text, 'Đã duyệt'::text, 'Từ chối'::text])));

ALTER TABLE public.phong ADD CONSTRAINT phong_homestay_id_ma_phong_key UNIQUE (homestay_id, ma_phong);

ALTER TABLE public.phong ADD CONSTRAINT phong_pkey PRIMARY KEY (id);

ALTER TABLE public.phong ADD CONSTRAINT phong_trang_thai_van_hanh_check CHECK (((length(btrim(trang_thai_van_hanh)) >= 1) AND (length(btrim(trang_thai_van_hanh)) <= 80)));

ALTER TABLE public.phong ADD CONSTRAINT uq_phong_id_homestay UNIQUE (id, homestay_id);

ALTER TABLE public.so_thich_khach_hang ADD CONSTRAINT so_thich_khach_hang_ho_so_id_ten_thuoc_tinh_gia_tri_key UNIQUE (ho_so_id, ten_thuoc_tinh, gia_tri);

ALTER TABLE public.so_thich_khach_hang ADD CONSTRAINT so_thich_khach_hang_nguon_check CHECK ((nguon = ANY (ARRAY['Khách cung cấp'::text, 'AI đề xuất'::text, 'Nhân viên xác nhận'::text])));

ALTER TABLE public.so_thich_khach_hang ADD CONSTRAINT so_thich_khach_hang_pkey PRIMARY KEY (id);

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_check CHECK ((((loai = 'Thu'::text) AND (so_tien > 0)) OR ((loai = 'Chi'::text) AND (so_tien < 0))));

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_ghi_chu_check CHECK ((length(ghi_chu) <= 2000));

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_loai_check CHECK ((loai = ANY (ARRAY['Thu'::text, 'Chi'::text])));

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_mau_check CHECK ((mau ~ '^#[0-9a-fA-F]{6}$'::text));

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_pkey PRIMARY KEY (id);

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_so_tien_check CHECK (((so_tien <> 0) AND (abs(so_tien) <= '1000000000000'::bigint)));

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_ten_check CHECK (((length(btrim(ten)) >= 1) AND (length(btrim(ten)) <= 200)));

ALTER TABLE public.su_dung_khuyen_mai ADD CONSTRAINT su_dung_khuyen_mai_dat_phong_id_key UNIQUE (dat_phong_id);

ALTER TABLE public.su_dung_khuyen_mai ADD CONSTRAINT su_dung_khuyen_mai_pkey PRIMARY KEY (id);

ALTER TABLE public.su_dung_khuyen_mai ADD CONSTRAINT su_dung_khuyen_mai_so_tien_giam_check CHECK ((so_tien_giam >= (0)::numeric));

ALTER TABLE public.tai_khoan_nhan_tien ADD CONSTRAINT tai_khoan_nhan_tien_ngan_hang_check CHECK ((ngan_hang ~ '^[0-9]{6}$'::text));

ALTER TABLE public.tai_khoan_nhan_tien ADD CONSTRAINT tai_khoan_nhan_tien_pkey PRIMARY KEY (homestay_id);

ALTER TABLE public.tai_khoan_nhan_tien ADD CONSTRAINT tai_khoan_nhan_tien_so_tai_khoan_check CHECK ((so_tai_khoan ~ '^[0-9]{5,25}$'::text));

ALTER TABLE public.tai_khoan_nhan_tien ADD CONSTRAINT tai_khoan_nhan_tien_ten_chu_tai_khoan_check CHECK (((char_length(ten_chu_tai_khoan) >= 2) AND (char_length(ten_chu_tai_khoan) <= 70)));

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_dung_luong_check CHECK (((dung_luong >= 1) AND (dung_luong <= 20971520)));

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_duong_dan_key UNIQUE (duong_dan);

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_pkey PRIMARY KEY (id);

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_ten_tep_check CHECK (((length(ten_tep) >= 1) AND (length(ten_tep) <= 180)));

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_tin_nhan_id_key UNIQUE (tin_nhan_id);

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_check CHECK (((trang_thai <> 'Đã xác nhận'::text) OR ((nguoi_xac_nhan_id IS NOT NULL) AND (xac_nhan_luc IS NOT NULL))));

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_phuong_thuc_check CHECK ((phuong_thuc = ANY (ARRAY['Chuyển khoản QR'::text, 'Tiền mặt'::text])));

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_pkey PRIMARY KEY (id);

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_so_tien_check CHECK ((so_tien > (0)::numeric));

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_trang_thai_check CHECK ((trang_thai = ANY (ARRAY['Chờ thanh toán'::text, 'Khách báo đã chuyển'::text, 'Đã xác nhận'::text, 'Từ chối'::text, 'Đã hoàn tiền'::text])));

ALTER TABLE public.thanh_vien_tro_chuyen ADD CONSTRAINT thanh_vien_tro_chuyen_pkey PRIMARY KEY (cuoc_tro_chuyen_id, nguoi_dung_id);

ALTER TABLE public.thong_bao ADD CONSTRAINT thong_bao_pkey PRIMARY KEY (id);

ALTER TABLE public.tien_nghi ADD CONSTRAINT tien_nghi_pkey PRIMARY KEY (id);

ALTER TABLE public.tien_nghi ADD CONSTRAINT tien_nghi_ten_tien_nghi_key UNIQUE (ten_tien_nghi);

ALTER TABLE public.tien_ton_thang ADD CONSTRAINT tien_ton_thang_pkey PRIMARY KEY (thang);

ALTER TABLE public.tien_ton_thang ADD CONSTRAINT tien_ton_thang_so_tien_check CHECK ((abs(so_tien) <= '1000000000000000'::bigint));

ALTER TABLE public.tien_ton_thang ADD CONSTRAINT tien_ton_thang_thang_check CHECK ((EXTRACT(day FROM thang) = (1)::numeric));

ALTER TABLE public.tin_nhan ADD CONSTRAINT tin_nhan_check CHECK (((noi_dung IS NOT NULL) OR (duong_dan_tep IS NOT NULL)));

ALTER TABLE public.tin_nhan ADD CONSTRAINT tin_nhan_nguoi_gui_hop_le CHECK ((((loai_nguoi_gui = ANY (ARRAY['AI'::text, 'Hệ thống'::text, 'Khách vãng lai'::text])) AND (nguoi_gui_id IS NULL)) OR ((loai_nguoi_gui = ANY (ARRAY['Khách hàng'::text, 'Nhân viên'::text])) AND (nguoi_gui_id IS NOT NULL))));

ALTER TABLE public.tin_nhan ADD CONSTRAINT tin_nhan_pkey PRIMARY KEY (id);

ALTER TABLE public.trang_thai_doc_chat ADD CONSTRAINT trang_thai_doc_chat_khoa_nguoi_doc_check CHECK ((khoa_nguoi_doc ~ '^(u:[0-9a-f-]{36}|g:[0-9a-f]{64})$'::text));

ALTER TABLE public.trang_thai_doc_chat ADD CONSTRAINT trang_thai_doc_chat_pkey PRIMARY KEY (cuoc_tro_chuyen_id, khoa_nguoi_doc);

ALTER TABLE public.vai_tro ADD CONSTRAINT vai_tro_ma_vai_tro_key UNIQUE (ma_vai_tro);

ALTER TABLE public.vai_tro ADD CONSTRAINT vai_tro_pkey PRIMARY KEY (id);

ALTER TABLE public.vai_tro ADD CONSTRAINT vai_tro_quyen_trang_hop_le CHECK ((quyen_trang <@ ARRAY['tong-quan'::text, 'lich'::text, 'chi-nhanh'::text, 'phong'::text, 'loai-phong'::text, 'goi-combo'::text, 'dat-phong'::text, 'trang-chu'::text, 'danh-gia'::text, 'bao-cao'::text, 'tin-nhan'::text, 've-sinh'::text]));

ALTER TABLE public.vai_tro ADD CONSTRAINT vai_tro_ten_hop_le CHECK (((length(btrim(ma_vai_tro)) >= 2) AND (length(btrim(ma_vai_tro)) <= 100)));

ALTER TABLE public.xac_nhan_dat_phong ADD CONSTRAINT xac_nhan_dat_phong_pkey PRIMARY KEY (dat_phong_id);

ALTER TABLE public.anh_don_dat_phong ADD CONSTRAINT anh_don_dat_phong_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id);

ALTER TABLE public.anh_don_dat_phong ADD CONSTRAINT anh_don_dat_phong_nguoi_tai_id_fkey FOREIGN KEY (nguoi_tai_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.cau_hinh_bieu_do_thu_chi ADD CONSTRAINT cau_hinh_bieu_do_thu_chi_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.cau_hinh_dat_phong ADD CONSTRAINT cau_hinh_dat_phong_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE CASCADE;

ALTER TABLE public.cau_hinh_hien_thi_lich ADD CONSTRAINT cau_hinh_hien_thi_lich_nguoi_cap_nhat_id_fkey FOREIGN KEY (nguoi_cap_nhat_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.cau_hinh_trang_chu ADD CONSTRAINT cau_hinh_trang_chu_nguoi_sua_id_fkey FOREIGN KEY (nguoi_sua_id) REFERENCES public.nguoi_dung(id) ON DELETE SET NULL;

ALTER TABLE public.cau_tra_loi_mau ADD CONSTRAINT cau_tra_loi_mau_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.chan_lich_phong ADD CONSTRAINT chan_lich_phong_nguoi_tao_id_fkey FOREIGN KEY (nguoi_tao_id) REFERENCES public.nguoi_dung(id) ON DELETE SET NULL;

ALTER TABLE public.chan_lich_phong ADD CONSTRAINT chan_lich_phong_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE RESTRICT;

ALTER TABLE public.chatbot_cau_hinh ADD CONSTRAINT chatbot_cau_hinh_nguoi_sua_id_fkey FOREIGN KEY (nguoi_sua_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.chatbot_kien_thuc ADD CONSTRAINT chatbot_kien_thuc_nguoi_sua_id_fkey FOREIGN KEY (nguoi_sua_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.chatbot_tac_vu ADD CONSTRAINT chatbot_tac_vu_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id);

ALTER TABLE public.chatbot_tac_vu ADD CONSTRAINT chatbot_tac_vu_tin_nhan_id_fkey FOREIGN KEY (tin_nhan_id) REFERENCES public.tin_nhan(id);

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_dat_phong_combo_id_fkey FOREIGN KEY (combo_id) REFERENCES public.combo(id) ON DELETE RESTRICT;

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_dat_phong_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE RESTRICT;

ALTER TABLE public.chi_tiet_dat_phong ADD CONSTRAINT chi_tiet_dat_phong_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE RESTRICT;

ALTER TABLE public.chung_tu_thu_chi ADD CONSTRAINT chung_tu_thu_chi_thu_chi_id_fkey FOREIGN KEY (thu_chi_id) REFERENCES public.so_thu_chi(id);

ALTER TABLE public.combo ADD CONSTRAINT combo_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.cong_viec_ve_sinh ADD CONSTRAINT cong_viec_ve_sinh_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE RESTRICT;

ALTER TABLE public.cong_viec_ve_sinh ADD CONSTRAINT cong_viec_ve_sinh_nhan_vien_id_fkey FOREIGN KEY (nhan_vien_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.cong_viec_ve_sinh ADD CONSTRAINT cong_viec_ve_sinh_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE RESTRICT;

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.cuoc_tro_chuyen ADD CONSTRAINT cuoc_tro_chuyen_khach_hang_id_fkey FOREIGN KEY (khach_hang_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.danh_gia ADD CONSTRAINT danh_gia_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE RESTRICT;

ALTER TABLE public.danh_gia ADD CONSTRAINT danh_gia_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_combo_id_fkey FOREIGN KEY (combo_id) REFERENCES public.combo(id) ON DELETE RESTRICT;

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id);

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.dat_phong ADD CONSTRAINT dat_phong_phong_id_homestay_id_fkey FOREIGN KEY (phong_id, homestay_id) REFERENCES public.phong(id, homestay_id) ON DELETE RESTRICT;

ALTER TABLE public.gia_lich_phong ADD CONSTRAINT gia_lich_phong_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE CASCADE;

ALTER TABLE public.hinh_anh_phong ADD CONSTRAINT hinh_anh_phong_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE CASCADE;

ALTER TABLE public.ho_so_khach_hang ADD CONSTRAINT ho_so_khach_hang_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.khoa_chong_lap_yeu_cau ADD CONSTRAINT khoa_chong_lap_yeu_cau_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE CASCADE;

ALTER TABLE public.khuyen_mai ADD CONSTRAINT khuyen_mai_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.lich_su_dang_nhap ADD CONSTRAINT lich_su_dang_nhap_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE SET NULL;

ALTER TABLE public.loai_phong ADD CONSTRAINT loai_phong_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.nguoi_dung ADD CONSTRAINT nguoi_dung_id_fkey FOREIGN KEY (id) REFERENCES auth.users(id) ON DELETE CASCADE;

ALTER TABLE public.nguoi_dung_vai_tro ADD CONSTRAINT nguoi_dung_vai_tro_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.nguoi_dung_vai_tro ADD CONSTRAINT nguoi_dung_vai_tro_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE CASCADE;

ALTER TABLE public.nguoi_dung_vai_tro ADD CONSTRAINT nguoi_dung_vai_tro_vai_tro_id_fkey FOREIGN KEY (vai_tro_id) REFERENCES public.vai_tro(id) ON DELETE RESTRICT;

ALTER TABLE public.nhat_ky_don_dat_phong ADD CONSTRAINT nhat_ky_don_dat_phong_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE CASCADE;

ALTER TABLE public.nhat_ky_don_dat_phong ADD CONSTRAINT nhat_ky_don_dat_phong_nguoi_thuc_hien_id_fkey FOREIGN KEY (nguoi_thuc_hien_id) REFERENCES public.nguoi_dung(id) ON DELETE SET NULL;

ALTER TABLE public.nhat_ky_he_thong ADD CONSTRAINT nhat_ky_he_thong_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.nhat_ky_he_thong ADD CONSTRAINT nhat_ky_he_thong_nguoi_thuc_hien_id_fkey FOREIGN KEY (nguoi_thuc_hien_id) REFERENCES public.nguoi_dung(id) ON DELETE SET NULL;

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_combo_id_fkey FOREIGN KEY (combo_id) REFERENCES public.combo(id) ON DELETE CASCADE;

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.pham_vi_combo ADD CONSTRAINT pham_vi_combo_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id) ON DELETE RESTRICT;

ALTER TABLE public.phan_cong_tro_chuyen ADD CONSTRAINT phan_cong_tro_chuyen_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id) ON DELETE RESTRICT;

ALTER TABLE public.phan_cong_tro_chuyen ADD CONSTRAINT phan_cong_tro_chuyen_nhan_vien_id_fkey FOREIGN KEY (nhan_vien_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.phan_tich_ai ADD CONSTRAINT phan_tich_ai_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id) ON DELETE RESTRICT;

ALTER TABLE public.phong ADD CONSTRAINT phong_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE RESTRICT;

ALTER TABLE public.phong ADD CONSTRAINT phong_loai_phong_id_homestay_id_fkey FOREIGN KEY (loai_phong_id, homestay_id) REFERENCES public.loai_phong(id, homestay_id) ON DELETE RESTRICT;

ALTER TABLE public.so_thich_khach_hang ADD CONSTRAINT so_thich_khach_hang_ho_so_id_fkey FOREIGN KEY (ho_so_id) REFERENCES public.ho_so_khach_hang(id) ON DELETE CASCADE;

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id);

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_nguoi_tao_id_fkey FOREIGN KEY (nguoi_tao_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.so_thu_chi ADD CONSTRAINT so_thu_chi_phong_id_fkey FOREIGN KEY (phong_id) REFERENCES public.phong(id);

ALTER TABLE public.su_dung_khuyen_mai ADD CONSTRAINT su_dung_khuyen_mai_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE RESTRICT;

ALTER TABLE public.su_dung_khuyen_mai ADD CONSTRAINT su_dung_khuyen_mai_khuyen_mai_id_fkey FOREIGN KEY (khuyen_mai_id) REFERENCES public.khuyen_mai(id) ON DELETE RESTRICT;

ALTER TABLE public.tai_khoan_nhan_tien ADD CONSTRAINT tai_khoan_nhan_tien_homestay_id_fkey FOREIGN KEY (homestay_id) REFERENCES public.homestay(id) ON DELETE CASCADE;

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id) ON DELETE CASCADE;

ALTER TABLE public.tep_tin_chat ADD CONSTRAINT tep_tin_chat_tin_nhan_id_fkey FOREIGN KEY (tin_nhan_id) REFERENCES public.tin_nhan(id) ON DELETE CASCADE;

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE RESTRICT;

ALTER TABLE public.thanh_toan ADD CONSTRAINT thanh_toan_nguoi_xac_nhan_id_fkey FOREIGN KEY (nguoi_xac_nhan_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.thanh_vien_tro_chuyen ADD CONSTRAINT thanh_vien_tro_chuyen_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id) ON DELETE CASCADE;

ALTER TABLE public.thanh_vien_tro_chuyen ADD CONSTRAINT thanh_vien_tro_chuyen_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.thong_bao ADD CONSTRAINT thong_bao_nguoi_dung_id_fkey FOREIGN KEY (nguoi_dung_id) REFERENCES public.nguoi_dung(id) ON DELETE CASCADE;

ALTER TABLE public.tien_ton_thang ADD CONSTRAINT tien_ton_thang_nguoi_sua_id_fkey FOREIGN KEY (nguoi_sua_id) REFERENCES public.nguoi_dung(id);

ALTER TABLE public.tin_nhan ADD CONSTRAINT tin_nhan_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id) ON DELETE RESTRICT;

ALTER TABLE public.tin_nhan ADD CONSTRAINT tin_nhan_nguoi_gui_id_fkey FOREIGN KEY (nguoi_gui_id) REFERENCES public.nguoi_dung(id) ON DELETE RESTRICT;

ALTER TABLE public.trang_thai_doc_chat ADD CONSTRAINT trang_thai_doc_chat_cuoc_tro_chuyen_id_fkey FOREIGN KEY (cuoc_tro_chuyen_id) REFERENCES public.cuoc_tro_chuyen(id) ON DELETE CASCADE;

ALTER TABLE public.trang_thai_doc_chat ADD CONSTRAINT trang_thai_doc_chat_doc_den_id_fkey FOREIGN KEY (doc_den_id) REFERENCES public.tin_nhan(id) ON DELETE CASCADE;

ALTER TABLE public.xac_nhan_dat_phong ADD CONSTRAINT xac_nhan_dat_phong_dat_phong_id_fkey FOREIGN KEY (dat_phong_id) REFERENCES public.dat_phong(id) ON DELETE CASCADE;

ALTER TABLE public.xac_nhan_dat_phong ADD CONSTRAINT xac_nhan_dat_phong_nguoi_xac_nhan_id_fkey FOREIGN KEY (nguoi_xac_nhan_id) REFERENCES public.nguoi_dung(id);

CREATE INDEX anh_don_theo_don_idx ON public.anh_don_dat_phong USING btree (dat_phong_id, ngay_tao, id);

CREATE INDEX idx_chan_lich_phong ON public.chan_lich_phong USING btree (phong_id, bat_dau);

CREATE INDEX chatbot_hang_doi ON public.chatbot_tac_vu USING btree (ngay_tao) WHERE (trang_thai = ANY (ARRAY['cho'::text, 'dang_chay'::text]));

CREATE INDEX chi_tiet_don_thu_tu_idx ON public.chi_tiet_dat_phong USING btree (dat_phong_id, thu_tu, id);

CREATE INDEX idx_chi_tiet_dat_phong ON public.chi_tiet_dat_phong USING btree (dat_phong_id);

CREATE INDEX chung_tu_thu_chi_dong_idx ON public.chung_tu_thu_chi USING btree (thu_chi_id, ngay_tao);

CREATE INDEX idx_ve_sinh_nhan_vien ON public.cong_viec_ve_sinh USING btree (nhan_vien_id, trang_thai);

CREATE INDEX idx_ve_sinh_phong ON public.cong_viec_ve_sinh USING btree (phong_id, trang_thai);

CREATE INDEX ve_sinh_don_idx ON public.cong_viec_ve_sinh USING btree (dat_phong_id);

CREATE INDEX chat_cho_lien_ket_sdt_idx ON public.cuoc_tro_chuyen USING btree (so_dien_thoai_lien_ket) WHERE (khach_hang_id IS NULL);

CREATE INDEX idx_chat_ho_tro_chi_nhanh ON public.cuoc_tro_chuyen USING btree (homestay_id, ngay_cap_nhat DESC) WHERE (loai = 'ho_tro'::text);

CREATE INDEX idx_tro_chuyen_khach ON public.cuoc_tro_chuyen USING btree (khach_hang_id, ngay_cap_nhat DESC);

CREATE UNIQUE INDEX uq_chat_guest ON public.cuoc_tro_chuyen USING btree (khach_vang_lai_hash) WHERE (khach_vang_lai_hash IS NOT NULL);

CREATE UNIQUE INDEX uq_chat_ma_khach ON public.cuoc_tro_chuyen USING btree (ma_khach_chat);

CREATE INDEX danh_gia_moi_nhat_idx ON public.danh_gia USING btree (ngay_tao DESC, id DESC);

CREATE INDEX idx_danh_gia_khach ON public.danh_gia USING btree (nguoi_dung_id);

CREATE INDEX dat_phong_cuoc_tro_chuyen_idx ON public.dat_phong USING btree (cuoc_tro_chuyen_id) WHERE (cuoc_tro_chuyen_id IS NOT NULL);

CREATE INDEX dat_phong_ngay_tao_idx ON public.dat_phong USING btree (ngay_tao DESC, id DESC);

CREATE INDEX dat_phong_van_hanh_phong_idx ON public.dat_phong USING btree (phong_id, tra_phong_luc DESC) WHERE (trang_thai = ANY (ARRAY['Đã xác nhận'::text, 'Đã nhận phòng'::text, 'Đã trả phòng'::text]));

CREATE INDEX idx_dat_phong_co_so ON public.dat_phong USING btree (homestay_id, trang_thai, nhan_phong_luc);

CREATE INDEX idx_dat_phong_combo ON public.dat_phong USING btree (combo_id);

CREATE INDEX idx_dat_phong_het_han ON public.dat_phong USING btree (het_han_giu_cho) WHERE (trang_thai = 'Chờ thanh toán'::text);

CREATE INDEX idx_dat_phong_het_han_khach ON public.dat_phong USING btree (het_han_giu_cho) WHERE ((nguon_dat = 'khach'::text) AND (trang_thai = 'Chờ xác nhận'::text));

CREATE INDEX idx_dat_phong_khach ON public.dat_phong USING btree (nguoi_dung_id, ngay_tao DESC);

CREATE INDEX idx_dat_phong_so_dien_thoai_dat ON public.dat_phong USING btree (so_dien_thoai_dat) WHERE (nguoi_dung_id IS NULL);

CREATE UNIQUE INDEX uq_dat_phong_yeu_cau ON public.dat_phong USING btree (khoa_yeu_cau) WHERE (khoa_yeu_cau IS NOT NULL);

CREATE INDEX ve_sinh_checkout_idx ON public.dat_phong USING btree (tra_phong_luc) WHERE (trang_thai = 'Đã nhận phòng'::text);

CREATE UNIQUE INDEX gia_lich_quy_tac_cu_phong ON public.gia_lich_phong USING btree (phong_id, quy_tac_gia_cu_id) WHERE (quy_tac_gia_cu_id IS NOT NULL);

CREATE INDEX idx_gia_lich_phong_phong_khoang ON public.gia_lich_phong USING btree (phong_id, bat_dau, ket_thuc);

CREATE UNIQUE INDEX uq_anh_dai_dien_phong ON public.hinh_anh_phong USING btree (phong_id) WHERE la_anh_dai_dien;

CREATE UNIQUE INDEX ho_so_khach_khoa_uq ON public.ho_so_khach_hang USING btree (khach_khoa) WHERE (khach_khoa IS NOT NULL);

CREATE INDEX idx_khoa_chong_lap_het_han ON public.khoa_chong_lap_yeu_cau USING btree (het_han_luc);

CREATE UNIQUE INDEX khoa_pham_vi_nghiep_vu_idx ON public.khoa_chong_lap_yeu_cau USING btree (pham_vi, ten_nghiep_vu, khoa_yeu_cau);

CREATE INDEX idx_lich_su_dang_nhap ON public.lich_su_dang_nhap USING btree (nguoi_dung_id, ngay_tao DESC);

CREATE INDEX idx_phan_quyen_co_so ON public.nguoi_dung_vai_tro USING btree (homestay_id, nguoi_dung_id) WHERE (ngay_thu_hoi IS NULL);

CREATE UNIQUE INDEX uq_vai_tro_theo_co_so ON public.nguoi_dung_vai_tro USING btree (nguoi_dung_id, vai_tro_id, homestay_id) WHERE ((homestay_id IS NOT NULL) AND (ngay_thu_hoi IS NULL));

CREATE UNIQUE INDEX uq_vai_tro_toan_he_thong ON public.nguoi_dung_vai_tro USING btree (nguoi_dung_id, vai_tro_id) WHERE ((homestay_id IS NULL) AND (ngay_thu_hoi IS NULL));

CREATE INDEX idx_nhat_ky_don_dat_phong ON public.nhat_ky_don_dat_phong USING btree (dat_phong_id, ngay_tao DESC);

CREATE INDEX idx_nhat_ky_theo_co_so ON public.nhat_ky_he_thong USING btree (homestay_id, ngay_tao DESC);

CREATE INDEX idx_nhat_ky_theo_thoi_gian ON public.nhat_ky_he_thong USING btree (ngay_tao DESC);

CREATE INDEX pham_vi_combo_homestay_idx ON public.pham_vi_combo USING btree (homestay_id);

CREATE INDEX pham_vi_combo_phong_idx ON public.pham_vi_combo USING btree (phong_id);

CREATE UNIQUE INDEX uq_phan_cong_chat_hien_tai ON public.phan_cong_tro_chuyen USING btree (cuoc_tro_chuyen_id) WHERE (ket_thuc_luc IS NULL);

CREATE INDEX idx_ai_cho_duyet ON public.phan_tich_ai USING btree (trang_thai_duyet, ngay_tao);

CREATE INDEX idx_phong_co_so_trang_thai ON public.phong USING btree (homestay_id, trang_thai_van_hanh);

CREATE INDEX idx_phong_loai ON public.phong USING btree (loai_phong_id);

CREATE INDEX so_thu_chi_chi_nhanh_idx ON public.so_thu_chi USING btree (homestay_id, ngay);

CREATE INDEX so_thu_chi_ngay_idx ON public.so_thu_chi USING btree (ngay, id);

CREATE INDEX so_thu_chi_nguoi_tao_idx ON public.so_thu_chi USING btree (nguoi_tao_id);

CREATE INDEX so_thu_chi_phong_idx ON public.so_thu_chi USING btree (phong_id, ngay);

CREATE INDEX idx_su_dung_khuyen_mai ON public.su_dung_khuyen_mai USING btree (khuyen_mai_id);

CREATE INDEX idx_tep_chat_thoi_gian ON public.tep_tin_chat USING btree (cuoc_tro_chuyen_id, ngay_tao DESC, id DESC);

CREATE INDEX idx_thanh_toan_dat ON public.thanh_toan USING btree (dat_phong_id, trang_thai);

CREATE UNIQUE INDEX uq_ma_giao_dich_ngan_hang ON public.thanh_toan USING btree (ma_giao_dich_ngan_hang) WHERE (ma_giao_dich_ngan_hang IS NOT NULL);

CREATE INDEX idx_chat_thanh_vien ON public.thanh_vien_tro_chuyen USING btree (nguoi_dung_id);

CREATE INDEX idx_thong_bao_chua_doc ON public.thong_bao USING btree (nguoi_dung_id, ngay_tao DESC) WHERE (da_doc_luc IS NULL);

CREATE INDEX idx_thong_bao_don ON public.thong_bao USING btree (nguoi_dung_id, ngay_tao DESC, id DESC) WHERE (loai = ANY (ARRAY['Đơn mới'::text, 'Đơn hủy'::text]));

CREATE INDEX tien_ton_nguoi_sua_idx ON public.tien_ton_thang USING btree (nguoi_sua_id);

CREATE INDEX idx_chat_tin_moi ON public.tin_nhan USING btree (cuoc_tro_chuyen_id, ngay_gui DESC, id DESC);

CREATE INDEX idx_tin_nhan_phan_trang ON public.tin_nhan USING btree (cuoc_tro_chuyen_id, ngay_gui DESC, id DESC);

CREATE UNIQUE INDEX uq_chat_gui_lai ON public.tin_nhan USING btree (cuoc_tro_chuyen_id, ma_phia_khach) WHERE (ma_phia_khach IS NOT NULL);

CREATE INDEX xac_nhan_dat_phong_nguoi_idx ON public.xac_nhan_dat_phong USING btree (nguoi_xac_nhan_id);

CREATE VIEW public.phong_co_cau_hinh WITH (security_invoker=true) AS  SELECT p.id,
    p.homestay_id,
    p.loai_phong_id,
    p.ma_phong,
    p.ten_phong,
    p.tang,
    p.trang_thai_van_hanh,
    p.ngay_tao,
    p.trang_thai_cap_nhat_luc,
    p.mo_ta,
    c.gia_moi_dem,
    c.gia_moi_gio,
    c.gia_moi_ngay,
    c.gia_phu_thu_gio,
    c.so_gio_toi_thieu,
    c.cho_dat_theo_gio,
    c.cho_dat_theo_ngay,
    c.cho_dat_theo_dem
   FROM (public.phong p
     JOIN public.cau_hinh_dat_phong c ON ((c.phong_id = p.id)));

CREATE TRIGGER trg_khoa_chan_lich BEFORE INSERT OR UPDATE OF phong_id, bat_dau, ket_thuc ON public.chan_lich_phong FOR EACH ROW EXECUTE FUNCTION public.khoa_lich_phong();

CREATE TRIGGER trg_nhat_ky_combo AFTER INSERT OR DELETE OR UPDATE ON public.combo FOR EACH ROW EXECUTE FUNCTION public.ghi_nhat_ky_danh_muc();

CREATE TRIGGER trg_chot_chi_tiet_don AFTER INSERT OR UPDATE OF phong_id, tien_phong, combo_id, cau_hinh_gia_chot ON public.dat_phong FOR EACH ROW EXECUTE FUNCTION public.chot_chi_tiet_don();

CREATE TRIGGER trg_dem_sau_checkout BEFORE INSERT OR UPDATE OF phong_id, nhan_phong_luc, tra_phong_luc, trang_thai ON public.dat_phong FOR EACH ROW EXECUTE FUNCTION public.kiem_tra_dem_sau_checkout();

CREATE TRIGGER trg_khoa_dat_phong BEFORE INSERT OR UPDATE OF phong_id, nhan_phong_luc, tra_phong_luc, trang_thai ON public.dat_phong FOR EACH ROW EXECUTE FUNCTION public.khoa_lich_phong();

CREATE TRIGGER trg_lich_su_dat AFTER INSERT OR UPDATE OF trang_thai ON public.dat_phong FOR EACH ROW EXECUTE FUNCTION public.ghi_lich_su_dat_phong();

CREATE TRIGGER trg_thong_bao_su_kien_dat_phong AFTER INSERT OR UPDATE OF trang_thai ON public.dat_phong FOR EACH ROW EXECUTE FUNCTION public.thong_bao_su_kien_dat_phong();

CREATE TRIGGER trg_thong_bao_khach_huy_don
AFTER INSERT ON public.nhat_ky_don_dat_phong
FOR EACH ROW
WHEN (NEW.hanh_dong = 'khach_huy_don' AND NEW.du_lieu_moi->>'trang_thai' = 'Đã hủy')
EXECUTE FUNCTION public.thong_bao_su_kien_dat_phong();

CREATE TRIGGER trg_nhat_ky_homestay AFTER INSERT OR DELETE OR UPDATE ON public.homestay FOR EACH ROW EXECUTE FUNCTION public.ghi_nhat_ky_danh_muc();

CREATE TRIGGER trg_nhat_ky_loai_phong AFTER INSERT OR DELETE OR UPDATE ON public.loai_phong FOR EACH ROW EXECUTE FUNCTION public.ghi_nhat_ky_danh_muc();

CREATE TRIGGER trg_nhat_ky_phong AFTER INSERT OR DELETE OR UPDATE ON public.phong FOR EACH ROW EXECUTE FUNCTION public.ghi_nhat_ky_danh_muc();

CREATE TRIGGER trg_tao_cau_hinh_dat_phong AFTER INSERT ON public.phong FOR EACH ROW EXECUTE FUNCTION public.tao_cau_hinh_dat_phong();

ALTER TABLE public.anh_don_dat_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cau_hinh_bieu_do_thu_chi ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cau_hinh_dat_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cau_hinh_gio_dat_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cau_hinh_hien_thi_lich ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cau_hinh_trang_chu ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cau_tra_loi_mau ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.chan_lich_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.chatbot_cau_hinh ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.chatbot_kien_thuc ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.chatbot_tac_vu ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.chi_tiet_dat_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.chung_tu_thu_chi ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.combo ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cong_viec_ve_sinh ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.cuoc_tro_chuyen ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.danh_gia ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.dat_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.gia_lich_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.gioi_han_truy_cap ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.hinh_anh_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.ho_so_khach_hang ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.homestay ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.khoa_chong_lap_yeu_cau ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.khuyen_mai ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.lich_su_dang_nhap ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.loai_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.migrations_ung_dung ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.nguoi_dung ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.nguoi_dung_vai_tro ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.nhat_ky_don_dat_phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.nhat_ky_he_thong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.pham_vi_combo ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.phan_cong_tro_chuyen ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.phan_tich_ai ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.phong ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.so_thich_khach_hang ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.so_thu_chi ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.su_dung_khuyen_mai ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tai_khoan_nhan_tien ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tep_tin_chat ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thanh_toan ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thanh_vien_tro_chuyen ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.thong_bao ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tien_nghi ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tien_ton_thang ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.tin_nhan ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.trang_thai_doc_chat ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.vai_tro ENABLE ROW LEVEL SECURITY;

ALTER TABLE public.xac_nhan_dat_phong ENABLE ROW LEVEL SECURITY;

REVOKE ALL ON FUNCTION public.chot_chi_tiet_don() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.chot_chi_tiet_don() TO service_role;

REVOKE ALL ON FUNCTION public.dong_bo_chi_tiet_don(p_id uuid, p_lich_su boolean) FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.dong_bo_chi_tiet_don(p_id uuid, p_lich_su boolean) TO service_role;

REVOKE ALL ON FUNCTION public.ghi_lich_su_dat_phong() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.ghi_lich_su_dat_phong() TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.ghi_lich_su_dat_phong() TO anon;
GRANT EXECUTE ON FUNCTION public.ghi_lich_su_dat_phong() TO authenticated;
GRANT EXECUTE ON FUNCTION public.ghi_lich_su_dat_phong() TO service_role;

REVOKE ALL ON FUNCTION public.ghi_nhat_ky_danh_muc() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.ghi_nhat_ky_danh_muc() TO service_role;

REVOKE ALL ON FUNCTION public.khoa_lich_phong() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.khoa_lich_phong() TO PUBLIC;
GRANT EXECUTE ON FUNCTION public.khoa_lich_phong() TO anon;
GRANT EXECUTE ON FUNCTION public.khoa_lich_phong() TO authenticated;
GRANT EXECUTE ON FUNCTION public.khoa_lich_phong() TO service_role;

REVOKE ALL ON FUNCTION public.kiem_tra_dem_sau_checkout() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.kiem_tra_dem_sau_checkout() TO service_role;

REVOKE ALL ON FUNCTION public.tao_cau_hinh_dat_phong() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.tao_cau_hinh_dat_phong() TO service_role;

REVOKE ALL ON FUNCTION public.thong_bao_su_kien_dat_phong() FROM PUBLIC, anon, authenticated, service_role;

GRANT EXECUTE ON FUNCTION public.thong_bao_su_kien_dat_phong() TO service_role;

REVOKE ALL ON SEQUENCE public.cuoc_tro_chuyen_ma_khach_chat_seq FROM PUBLIC, anon, authenticated, service_role;

GRANT SELECT ON SEQUENCE public.cuoc_tro_chuyen_ma_khach_chat_seq TO service_role;
GRANT UPDATE ON SEQUENCE public.cuoc_tro_chuyen_ma_khach_chat_seq TO service_role;
GRANT USAGE ON SEQUENCE public.cuoc_tro_chuyen_ma_khach_chat_seq TO service_role;

REVOKE ALL ON TABLE public.anh_don_dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.anh_don_dat_phong TO service_role;
GRANT INSERT ON TABLE public.anh_don_dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.anh_don_dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.anh_don_dat_phong TO service_role;
GRANT SELECT ON TABLE public.anh_don_dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.anh_don_dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.anh_don_dat_phong TO service_role;
GRANT UPDATE ON TABLE public.anh_don_dat_phong TO service_role;

REVOKE ALL ON TABLE public.cau_hinh_bieu_do_thu_chi FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT INSERT ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT MAINTAIN ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT REFERENCES ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT SELECT ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT TRIGGER ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT TRUNCATE ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;
GRANT UPDATE ON TABLE public.cau_hinh_bieu_do_thu_chi TO service_role;

REVOKE ALL ON TABLE public.cau_hinh_dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT INSERT ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT SELECT ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.cau_hinh_dat_phong TO service_role;
GRANT UPDATE ON TABLE public.cau_hinh_dat_phong TO service_role;

REVOKE ALL ON TABLE public.cau_hinh_gio_dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT INSERT ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT SELECT ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.cau_hinh_gio_dat_phong TO service_role;
GRANT UPDATE ON TABLE public.cau_hinh_gio_dat_phong TO service_role;

REVOKE ALL ON TABLE public.cau_hinh_hien_thi_lich FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT INSERT ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT MAINTAIN ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT REFERENCES ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT SELECT ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT TRIGGER ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT TRUNCATE ON TABLE public.cau_hinh_hien_thi_lich TO service_role;
GRANT UPDATE ON TABLE public.cau_hinh_hien_thi_lich TO service_role;

REVOKE ALL ON TABLE public.cau_hinh_trang_chu FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT INSERT ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT MAINTAIN ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT REFERENCES ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT SELECT ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT TRIGGER ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT TRUNCATE ON TABLE public.cau_hinh_trang_chu TO service_role;
GRANT UPDATE ON TABLE public.cau_hinh_trang_chu TO service_role;

REVOKE ALL ON TABLE public.cau_tra_loi_mau FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT INSERT ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT MAINTAIN ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT REFERENCES ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT SELECT ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT TRIGGER ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT TRUNCATE ON TABLE public.cau_tra_loi_mau TO service_role;
GRANT UPDATE ON TABLE public.cau_tra_loi_mau TO service_role;

REVOKE ALL ON TABLE public.chan_lich_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.chan_lich_phong TO anon;
GRANT INSERT ON TABLE public.chan_lich_phong TO anon;
GRANT MAINTAIN ON TABLE public.chan_lich_phong TO anon;
GRANT REFERENCES ON TABLE public.chan_lich_phong TO anon;
GRANT SELECT ON TABLE public.chan_lich_phong TO anon;
GRANT TRIGGER ON TABLE public.chan_lich_phong TO anon;
GRANT TRUNCATE ON TABLE public.chan_lich_phong TO anon;
GRANT UPDATE ON TABLE public.chan_lich_phong TO anon;
GRANT DELETE ON TABLE public.chan_lich_phong TO authenticated;
GRANT INSERT ON TABLE public.chan_lich_phong TO authenticated;
GRANT MAINTAIN ON TABLE public.chan_lich_phong TO authenticated;
GRANT REFERENCES ON TABLE public.chan_lich_phong TO authenticated;
GRANT SELECT ON TABLE public.chan_lich_phong TO authenticated;
GRANT TRIGGER ON TABLE public.chan_lich_phong TO authenticated;
GRANT TRUNCATE ON TABLE public.chan_lich_phong TO authenticated;
GRANT UPDATE ON TABLE public.chan_lich_phong TO authenticated;
GRANT DELETE ON TABLE public.chan_lich_phong TO service_role;
GRANT INSERT ON TABLE public.chan_lich_phong TO service_role;
GRANT MAINTAIN ON TABLE public.chan_lich_phong TO service_role;
GRANT REFERENCES ON TABLE public.chan_lich_phong TO service_role;
GRANT SELECT ON TABLE public.chan_lich_phong TO service_role;
GRANT TRIGGER ON TABLE public.chan_lich_phong TO service_role;
GRANT TRUNCATE ON TABLE public.chan_lich_phong TO service_role;
GRANT UPDATE ON TABLE public.chan_lich_phong TO service_role;

REVOKE ALL ON TABLE public.chatbot_cau_hinh FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT INSERT ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT MAINTAIN ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT REFERENCES ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT SELECT ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT TRIGGER ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT TRUNCATE ON TABLE public.chatbot_cau_hinh TO service_role;
GRANT UPDATE ON TABLE public.chatbot_cau_hinh TO service_role;

REVOKE ALL ON TABLE public.chatbot_kien_thuc FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT INSERT ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT MAINTAIN ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT REFERENCES ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT SELECT ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT TRIGGER ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT TRUNCATE ON TABLE public.chatbot_kien_thuc TO service_role;
GRANT UPDATE ON TABLE public.chatbot_kien_thuc TO service_role;

REVOKE ALL ON TABLE public.chatbot_tac_vu FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.chatbot_tac_vu TO service_role;
GRANT INSERT ON TABLE public.chatbot_tac_vu TO service_role;
GRANT MAINTAIN ON TABLE public.chatbot_tac_vu TO service_role;
GRANT REFERENCES ON TABLE public.chatbot_tac_vu TO service_role;
GRANT SELECT ON TABLE public.chatbot_tac_vu TO service_role;
GRANT TRIGGER ON TABLE public.chatbot_tac_vu TO service_role;
GRANT TRUNCATE ON TABLE public.chatbot_tac_vu TO service_role;
GRANT UPDATE ON TABLE public.chatbot_tac_vu TO service_role;

REVOKE ALL ON TABLE public.chi_tiet_dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT INSERT ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT SELECT ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.chi_tiet_dat_phong TO service_role;
GRANT UPDATE ON TABLE public.chi_tiet_dat_phong TO service_role;

REVOKE ALL ON TABLE public.chung_tu_thu_chi FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT INSERT ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT MAINTAIN ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT REFERENCES ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT SELECT ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT TRIGGER ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT TRUNCATE ON TABLE public.chung_tu_thu_chi TO service_role;
GRANT UPDATE ON TABLE public.chung_tu_thu_chi TO service_role;

REVOKE ALL ON TABLE public.combo FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.combo TO anon;
GRANT INSERT ON TABLE public.combo TO anon;
GRANT MAINTAIN ON TABLE public.combo TO anon;
GRANT REFERENCES ON TABLE public.combo TO anon;
GRANT SELECT ON TABLE public.combo TO anon;
GRANT TRIGGER ON TABLE public.combo TO anon;
GRANT TRUNCATE ON TABLE public.combo TO anon;
GRANT UPDATE ON TABLE public.combo TO anon;
GRANT DELETE ON TABLE public.combo TO authenticated;
GRANT INSERT ON TABLE public.combo TO authenticated;
GRANT MAINTAIN ON TABLE public.combo TO authenticated;
GRANT REFERENCES ON TABLE public.combo TO authenticated;
GRANT SELECT ON TABLE public.combo TO authenticated;
GRANT TRIGGER ON TABLE public.combo TO authenticated;
GRANT TRUNCATE ON TABLE public.combo TO authenticated;
GRANT UPDATE ON TABLE public.combo TO authenticated;
GRANT DELETE ON TABLE public.combo TO service_role;
GRANT INSERT ON TABLE public.combo TO service_role;
GRANT MAINTAIN ON TABLE public.combo TO service_role;
GRANT REFERENCES ON TABLE public.combo TO service_role;
GRANT SELECT ON TABLE public.combo TO service_role;
GRANT TRIGGER ON TABLE public.combo TO service_role;
GRANT TRUNCATE ON TABLE public.combo TO service_role;
GRANT UPDATE ON TABLE public.combo TO service_role;

REVOKE ALL ON TABLE public.cong_viec_ve_sinh FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT INSERT ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT MAINTAIN ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT REFERENCES ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT SELECT ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT TRIGGER ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT TRUNCATE ON TABLE public.cong_viec_ve_sinh TO service_role;
GRANT UPDATE ON TABLE public.cong_viec_ve_sinh TO service_role;

REVOKE ALL ON TABLE public.cuoc_tro_chuyen FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT INSERT ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT MAINTAIN ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT REFERENCES ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT SELECT ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT TRIGGER ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT TRUNCATE ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT UPDATE ON TABLE public.cuoc_tro_chuyen TO anon;
GRANT DELETE ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT INSERT ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT MAINTAIN ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT REFERENCES ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT SELECT ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT TRIGGER ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT TRUNCATE ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT UPDATE ON TABLE public.cuoc_tro_chuyen TO authenticated;
GRANT DELETE ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT INSERT ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT MAINTAIN ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT REFERENCES ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT SELECT ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT TRIGGER ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT TRUNCATE ON TABLE public.cuoc_tro_chuyen TO service_role;
GRANT UPDATE ON TABLE public.cuoc_tro_chuyen TO service_role;

REVOKE ALL ON TABLE public.danh_gia FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.danh_gia TO anon;
GRANT INSERT ON TABLE public.danh_gia TO anon;
GRANT MAINTAIN ON TABLE public.danh_gia TO anon;
GRANT REFERENCES ON TABLE public.danh_gia TO anon;
GRANT SELECT ON TABLE public.danh_gia TO anon;
GRANT TRIGGER ON TABLE public.danh_gia TO anon;
GRANT TRUNCATE ON TABLE public.danh_gia TO anon;
GRANT UPDATE ON TABLE public.danh_gia TO anon;
GRANT DELETE ON TABLE public.danh_gia TO authenticated;
GRANT INSERT ON TABLE public.danh_gia TO authenticated;
GRANT MAINTAIN ON TABLE public.danh_gia TO authenticated;
GRANT REFERENCES ON TABLE public.danh_gia TO authenticated;
GRANT SELECT ON TABLE public.danh_gia TO authenticated;
GRANT TRIGGER ON TABLE public.danh_gia TO authenticated;
GRANT TRUNCATE ON TABLE public.danh_gia TO authenticated;
GRANT UPDATE ON TABLE public.danh_gia TO authenticated;
GRANT DELETE ON TABLE public.danh_gia TO service_role;
GRANT INSERT ON TABLE public.danh_gia TO service_role;
GRANT MAINTAIN ON TABLE public.danh_gia TO service_role;
GRANT REFERENCES ON TABLE public.danh_gia TO service_role;
GRANT SELECT ON TABLE public.danh_gia TO service_role;
GRANT TRIGGER ON TABLE public.danh_gia TO service_role;
GRANT TRUNCATE ON TABLE public.danh_gia TO service_role;
GRANT UPDATE ON TABLE public.danh_gia TO service_role;

REVOKE ALL ON TABLE public.dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.dat_phong TO anon;
GRANT INSERT ON TABLE public.dat_phong TO anon;
GRANT MAINTAIN ON TABLE public.dat_phong TO anon;
GRANT REFERENCES ON TABLE public.dat_phong TO anon;
GRANT SELECT ON TABLE public.dat_phong TO anon;
GRANT TRIGGER ON TABLE public.dat_phong TO anon;
GRANT TRUNCATE ON TABLE public.dat_phong TO anon;
GRANT UPDATE ON TABLE public.dat_phong TO anon;
GRANT DELETE ON TABLE public.dat_phong TO authenticated;
GRANT INSERT ON TABLE public.dat_phong TO authenticated;
GRANT MAINTAIN ON TABLE public.dat_phong TO authenticated;
GRANT REFERENCES ON TABLE public.dat_phong TO authenticated;
GRANT SELECT ON TABLE public.dat_phong TO authenticated;
GRANT TRIGGER ON TABLE public.dat_phong TO authenticated;
GRANT TRUNCATE ON TABLE public.dat_phong TO authenticated;
GRANT UPDATE ON TABLE public.dat_phong TO authenticated;
GRANT DELETE ON TABLE public.dat_phong TO service_role;
GRANT INSERT ON TABLE public.dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.dat_phong TO service_role;
GRANT SELECT ON TABLE public.dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.dat_phong TO service_role;
GRANT UPDATE ON TABLE public.dat_phong TO service_role;

REVOKE ALL ON TABLE public.gia_lich_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.gia_lich_phong TO anon;
GRANT INSERT ON TABLE public.gia_lich_phong TO anon;
GRANT MAINTAIN ON TABLE public.gia_lich_phong TO anon;
GRANT REFERENCES ON TABLE public.gia_lich_phong TO anon;
GRANT SELECT ON TABLE public.gia_lich_phong TO anon;
GRANT TRIGGER ON TABLE public.gia_lich_phong TO anon;
GRANT TRUNCATE ON TABLE public.gia_lich_phong TO anon;
GRANT UPDATE ON TABLE public.gia_lich_phong TO anon;
GRANT DELETE ON TABLE public.gia_lich_phong TO authenticated;
GRANT INSERT ON TABLE public.gia_lich_phong TO authenticated;
GRANT MAINTAIN ON TABLE public.gia_lich_phong TO authenticated;
GRANT REFERENCES ON TABLE public.gia_lich_phong TO authenticated;
GRANT SELECT ON TABLE public.gia_lich_phong TO authenticated;
GRANT TRIGGER ON TABLE public.gia_lich_phong TO authenticated;
GRANT TRUNCATE ON TABLE public.gia_lich_phong TO authenticated;
GRANT UPDATE ON TABLE public.gia_lich_phong TO authenticated;
GRANT DELETE ON TABLE public.gia_lich_phong TO service_role;
GRANT INSERT ON TABLE public.gia_lich_phong TO service_role;
GRANT MAINTAIN ON TABLE public.gia_lich_phong TO service_role;
GRANT REFERENCES ON TABLE public.gia_lich_phong TO service_role;
GRANT SELECT ON TABLE public.gia_lich_phong TO service_role;
GRANT TRIGGER ON TABLE public.gia_lich_phong TO service_role;
GRANT TRUNCATE ON TABLE public.gia_lich_phong TO service_role;
GRANT UPDATE ON TABLE public.gia_lich_phong TO service_role;

REVOKE ALL ON TABLE public.gioi_han_truy_cap FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT INSERT ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT MAINTAIN ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT REFERENCES ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT SELECT ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT TRIGGER ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT TRUNCATE ON TABLE public.gioi_han_truy_cap TO service_role;
GRANT UPDATE ON TABLE public.gioi_han_truy_cap TO service_role;

REVOKE ALL ON TABLE public.hinh_anh_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.hinh_anh_phong TO anon;
GRANT INSERT ON TABLE public.hinh_anh_phong TO anon;
GRANT MAINTAIN ON TABLE public.hinh_anh_phong TO anon;
GRANT REFERENCES ON TABLE public.hinh_anh_phong TO anon;
GRANT SELECT ON TABLE public.hinh_anh_phong TO anon;
GRANT TRIGGER ON TABLE public.hinh_anh_phong TO anon;
GRANT TRUNCATE ON TABLE public.hinh_anh_phong TO anon;
GRANT UPDATE ON TABLE public.hinh_anh_phong TO anon;
GRANT DELETE ON TABLE public.hinh_anh_phong TO authenticated;
GRANT INSERT ON TABLE public.hinh_anh_phong TO authenticated;
GRANT MAINTAIN ON TABLE public.hinh_anh_phong TO authenticated;
GRANT REFERENCES ON TABLE public.hinh_anh_phong TO authenticated;
GRANT SELECT ON TABLE public.hinh_anh_phong TO authenticated;
GRANT TRIGGER ON TABLE public.hinh_anh_phong TO authenticated;
GRANT TRUNCATE ON TABLE public.hinh_anh_phong TO authenticated;
GRANT UPDATE ON TABLE public.hinh_anh_phong TO authenticated;
GRANT DELETE ON TABLE public.hinh_anh_phong TO service_role;
GRANT INSERT ON TABLE public.hinh_anh_phong TO service_role;
GRANT MAINTAIN ON TABLE public.hinh_anh_phong TO service_role;
GRANT REFERENCES ON TABLE public.hinh_anh_phong TO service_role;
GRANT SELECT ON TABLE public.hinh_anh_phong TO service_role;
GRANT TRIGGER ON TABLE public.hinh_anh_phong TO service_role;
GRANT TRUNCATE ON TABLE public.hinh_anh_phong TO service_role;
GRANT UPDATE ON TABLE public.hinh_anh_phong TO service_role;

REVOKE ALL ON TABLE public.ho_so_khach_hang FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.ho_so_khach_hang TO service_role;
GRANT INSERT ON TABLE public.ho_so_khach_hang TO service_role;
GRANT MAINTAIN ON TABLE public.ho_so_khach_hang TO service_role;
GRANT REFERENCES ON TABLE public.ho_so_khach_hang TO service_role;
GRANT SELECT ON TABLE public.ho_so_khach_hang TO service_role;
GRANT TRIGGER ON TABLE public.ho_so_khach_hang TO service_role;
GRANT TRUNCATE ON TABLE public.ho_so_khach_hang TO service_role;
GRANT UPDATE ON TABLE public.ho_so_khach_hang TO service_role;

REVOKE ALL ON TABLE public.homestay FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.homestay TO anon;
GRANT INSERT ON TABLE public.homestay TO anon;
GRANT MAINTAIN ON TABLE public.homestay TO anon;
GRANT REFERENCES ON TABLE public.homestay TO anon;
GRANT SELECT ON TABLE public.homestay TO anon;
GRANT TRIGGER ON TABLE public.homestay TO anon;
GRANT TRUNCATE ON TABLE public.homestay TO anon;
GRANT UPDATE ON TABLE public.homestay TO anon;
GRANT DELETE ON TABLE public.homestay TO authenticated;
GRANT INSERT ON TABLE public.homestay TO authenticated;
GRANT MAINTAIN ON TABLE public.homestay TO authenticated;
GRANT REFERENCES ON TABLE public.homestay TO authenticated;
GRANT SELECT ON TABLE public.homestay TO authenticated;
GRANT TRIGGER ON TABLE public.homestay TO authenticated;
GRANT TRUNCATE ON TABLE public.homestay TO authenticated;
GRANT UPDATE ON TABLE public.homestay TO authenticated;
GRANT DELETE ON TABLE public.homestay TO service_role;
GRANT INSERT ON TABLE public.homestay TO service_role;
GRANT MAINTAIN ON TABLE public.homestay TO service_role;
GRANT REFERENCES ON TABLE public.homestay TO service_role;
GRANT SELECT ON TABLE public.homestay TO service_role;
GRANT TRIGGER ON TABLE public.homestay TO service_role;
GRANT TRUNCATE ON TABLE public.homestay TO service_role;
GRANT UPDATE ON TABLE public.homestay TO service_role;

REVOKE ALL ON TABLE public.khoa_chong_lap_yeu_cau FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT INSERT ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT MAINTAIN ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT REFERENCES ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT SELECT ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT TRIGGER ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT TRUNCATE ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;
GRANT UPDATE ON TABLE public.khoa_chong_lap_yeu_cau TO service_role;

REVOKE ALL ON TABLE public.khuyen_mai FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.khuyen_mai TO service_role;
GRANT INSERT ON TABLE public.khuyen_mai TO service_role;
GRANT MAINTAIN ON TABLE public.khuyen_mai TO service_role;
GRANT REFERENCES ON TABLE public.khuyen_mai TO service_role;
GRANT SELECT ON TABLE public.khuyen_mai TO service_role;
GRANT TRIGGER ON TABLE public.khuyen_mai TO service_role;
GRANT TRUNCATE ON TABLE public.khuyen_mai TO service_role;
GRANT UPDATE ON TABLE public.khuyen_mai TO service_role;

REVOKE ALL ON TABLE public.lich_su_dang_nhap FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT INSERT ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT MAINTAIN ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT REFERENCES ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT SELECT ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT TRIGGER ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT TRUNCATE ON TABLE public.lich_su_dang_nhap TO service_role;
GRANT UPDATE ON TABLE public.lich_su_dang_nhap TO service_role;

REVOKE ALL ON TABLE public.loai_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.loai_phong TO anon;
GRANT INSERT ON TABLE public.loai_phong TO anon;
GRANT MAINTAIN ON TABLE public.loai_phong TO anon;
GRANT REFERENCES ON TABLE public.loai_phong TO anon;
GRANT SELECT ON TABLE public.loai_phong TO anon;
GRANT TRIGGER ON TABLE public.loai_phong TO anon;
GRANT TRUNCATE ON TABLE public.loai_phong TO anon;
GRANT UPDATE ON TABLE public.loai_phong TO anon;
GRANT DELETE ON TABLE public.loai_phong TO authenticated;
GRANT INSERT ON TABLE public.loai_phong TO authenticated;
GRANT MAINTAIN ON TABLE public.loai_phong TO authenticated;
GRANT REFERENCES ON TABLE public.loai_phong TO authenticated;
GRANT SELECT ON TABLE public.loai_phong TO authenticated;
GRANT TRIGGER ON TABLE public.loai_phong TO authenticated;
GRANT TRUNCATE ON TABLE public.loai_phong TO authenticated;
GRANT UPDATE ON TABLE public.loai_phong TO authenticated;
GRANT DELETE ON TABLE public.loai_phong TO service_role;
GRANT INSERT ON TABLE public.loai_phong TO service_role;
GRANT MAINTAIN ON TABLE public.loai_phong TO service_role;
GRANT REFERENCES ON TABLE public.loai_phong TO service_role;
GRANT SELECT ON TABLE public.loai_phong TO service_role;
GRANT TRIGGER ON TABLE public.loai_phong TO service_role;
GRANT TRUNCATE ON TABLE public.loai_phong TO service_role;
GRANT UPDATE ON TABLE public.loai_phong TO service_role;

REVOKE ALL ON TABLE public.migrations_ung_dung FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.migrations_ung_dung TO service_role;
GRANT INSERT ON TABLE public.migrations_ung_dung TO service_role;
GRANT MAINTAIN ON TABLE public.migrations_ung_dung TO service_role;
GRANT REFERENCES ON TABLE public.migrations_ung_dung TO service_role;
GRANT SELECT ON TABLE public.migrations_ung_dung TO service_role;
GRANT TRIGGER ON TABLE public.migrations_ung_dung TO service_role;
GRANT TRUNCATE ON TABLE public.migrations_ung_dung TO service_role;
GRANT UPDATE ON TABLE public.migrations_ung_dung TO service_role;

REVOKE ALL ON TABLE public.nguoi_dung FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.nguoi_dung TO anon;
GRANT INSERT ON TABLE public.nguoi_dung TO anon;
GRANT MAINTAIN ON TABLE public.nguoi_dung TO anon;
GRANT REFERENCES ON TABLE public.nguoi_dung TO anon;
GRANT SELECT ON TABLE public.nguoi_dung TO anon;
GRANT TRIGGER ON TABLE public.nguoi_dung TO anon;
GRANT TRUNCATE ON TABLE public.nguoi_dung TO anon;
GRANT UPDATE ON TABLE public.nguoi_dung TO anon;
GRANT DELETE ON TABLE public.nguoi_dung TO authenticated;
GRANT INSERT ON TABLE public.nguoi_dung TO authenticated;
GRANT MAINTAIN ON TABLE public.nguoi_dung TO authenticated;
GRANT REFERENCES ON TABLE public.nguoi_dung TO authenticated;
GRANT SELECT ON TABLE public.nguoi_dung TO authenticated;
GRANT TRIGGER ON TABLE public.nguoi_dung TO authenticated;
GRANT TRUNCATE ON TABLE public.nguoi_dung TO authenticated;
GRANT UPDATE ON TABLE public.nguoi_dung TO authenticated;
GRANT DELETE ON TABLE public.nguoi_dung TO service_role;
GRANT INSERT ON TABLE public.nguoi_dung TO service_role;
GRANT MAINTAIN ON TABLE public.nguoi_dung TO service_role;
GRANT REFERENCES ON TABLE public.nguoi_dung TO service_role;
GRANT SELECT ON TABLE public.nguoi_dung TO service_role;
GRANT TRIGGER ON TABLE public.nguoi_dung TO service_role;
GRANT TRUNCATE ON TABLE public.nguoi_dung TO service_role;
GRANT UPDATE ON TABLE public.nguoi_dung TO service_role;

REVOKE ALL ON TABLE public.nguoi_dung_vai_tro FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT INSERT ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT MAINTAIN ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT REFERENCES ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT SELECT ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT TRIGGER ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT TRUNCATE ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT UPDATE ON TABLE public.nguoi_dung_vai_tro TO anon;
GRANT DELETE ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT INSERT ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT MAINTAIN ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT REFERENCES ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT SELECT ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT TRIGGER ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT TRUNCATE ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT UPDATE ON TABLE public.nguoi_dung_vai_tro TO authenticated;
GRANT DELETE ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT INSERT ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT MAINTAIN ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT REFERENCES ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT SELECT ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT TRIGGER ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT TRUNCATE ON TABLE public.nguoi_dung_vai_tro TO service_role;
GRANT UPDATE ON TABLE public.nguoi_dung_vai_tro TO service_role;

REVOKE ALL ON TABLE public.nhat_ky_don_dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT INSERT ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT MAINTAIN ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT REFERENCES ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT SELECT ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT TRIGGER ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT TRUNCATE ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT UPDATE ON TABLE public.nhat_ky_don_dat_phong TO anon;
GRANT DELETE ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT INSERT ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT MAINTAIN ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT REFERENCES ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT SELECT ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT TRIGGER ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT TRUNCATE ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT UPDATE ON TABLE public.nhat_ky_don_dat_phong TO authenticated;
GRANT DELETE ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT INSERT ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT SELECT ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.nhat_ky_don_dat_phong TO service_role;
GRANT UPDATE ON TABLE public.nhat_ky_don_dat_phong TO service_role;

REVOKE ALL ON TABLE public.nhat_ky_he_thong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.nhat_ky_he_thong TO anon;
GRANT INSERT ON TABLE public.nhat_ky_he_thong TO anon;
GRANT MAINTAIN ON TABLE public.nhat_ky_he_thong TO anon;
GRANT REFERENCES ON TABLE public.nhat_ky_he_thong TO anon;
GRANT SELECT ON TABLE public.nhat_ky_he_thong TO anon;
GRANT TRIGGER ON TABLE public.nhat_ky_he_thong TO anon;
GRANT TRUNCATE ON TABLE public.nhat_ky_he_thong TO anon;
GRANT UPDATE ON TABLE public.nhat_ky_he_thong TO anon;
GRANT DELETE ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT INSERT ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT MAINTAIN ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT REFERENCES ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT SELECT ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT TRIGGER ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT TRUNCATE ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT UPDATE ON TABLE public.nhat_ky_he_thong TO authenticated;
GRANT DELETE ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT INSERT ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT MAINTAIN ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT REFERENCES ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT SELECT ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT TRIGGER ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT TRUNCATE ON TABLE public.nhat_ky_he_thong TO service_role;
GRANT UPDATE ON TABLE public.nhat_ky_he_thong TO service_role;

REVOKE ALL ON TABLE public.pham_vi_combo FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.pham_vi_combo TO service_role;
GRANT INSERT ON TABLE public.pham_vi_combo TO service_role;
GRANT MAINTAIN ON TABLE public.pham_vi_combo TO service_role;
GRANT REFERENCES ON TABLE public.pham_vi_combo TO service_role;
GRANT SELECT ON TABLE public.pham_vi_combo TO service_role;
GRANT TRIGGER ON TABLE public.pham_vi_combo TO service_role;
GRANT TRUNCATE ON TABLE public.pham_vi_combo TO service_role;
GRANT UPDATE ON TABLE public.pham_vi_combo TO service_role;

REVOKE ALL ON TABLE public.phan_cong_tro_chuyen FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT INSERT ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT MAINTAIN ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT REFERENCES ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT SELECT ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT TRIGGER ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT TRUNCATE ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT UPDATE ON TABLE public.phan_cong_tro_chuyen TO anon;
GRANT DELETE ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT INSERT ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT MAINTAIN ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT REFERENCES ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT SELECT ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT TRIGGER ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT TRUNCATE ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT UPDATE ON TABLE public.phan_cong_tro_chuyen TO authenticated;
GRANT DELETE ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT INSERT ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT MAINTAIN ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT REFERENCES ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT SELECT ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT TRIGGER ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT TRUNCATE ON TABLE public.phan_cong_tro_chuyen TO service_role;
GRANT UPDATE ON TABLE public.phan_cong_tro_chuyen TO service_role;

REVOKE ALL ON TABLE public.phan_tich_ai FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.phan_tich_ai TO anon;
GRANT INSERT ON TABLE public.phan_tich_ai TO anon;
GRANT MAINTAIN ON TABLE public.phan_tich_ai TO anon;
GRANT REFERENCES ON TABLE public.phan_tich_ai TO anon;
GRANT SELECT ON TABLE public.phan_tich_ai TO anon;
GRANT TRIGGER ON TABLE public.phan_tich_ai TO anon;
GRANT TRUNCATE ON TABLE public.phan_tich_ai TO anon;
GRANT UPDATE ON TABLE public.phan_tich_ai TO anon;
GRANT DELETE ON TABLE public.phan_tich_ai TO authenticated;
GRANT INSERT ON TABLE public.phan_tich_ai TO authenticated;
GRANT MAINTAIN ON TABLE public.phan_tich_ai TO authenticated;
GRANT REFERENCES ON TABLE public.phan_tich_ai TO authenticated;
GRANT SELECT ON TABLE public.phan_tich_ai TO authenticated;
GRANT TRIGGER ON TABLE public.phan_tich_ai TO authenticated;
GRANT TRUNCATE ON TABLE public.phan_tich_ai TO authenticated;
GRANT UPDATE ON TABLE public.phan_tich_ai TO authenticated;
GRANT DELETE ON TABLE public.phan_tich_ai TO service_role;
GRANT INSERT ON TABLE public.phan_tich_ai TO service_role;
GRANT MAINTAIN ON TABLE public.phan_tich_ai TO service_role;
GRANT REFERENCES ON TABLE public.phan_tich_ai TO service_role;
GRANT SELECT ON TABLE public.phan_tich_ai TO service_role;
GRANT TRIGGER ON TABLE public.phan_tich_ai TO service_role;
GRANT TRUNCATE ON TABLE public.phan_tich_ai TO service_role;
GRANT UPDATE ON TABLE public.phan_tich_ai TO service_role;

REVOKE ALL ON TABLE public.phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.phong TO anon;
GRANT INSERT ON TABLE public.phong TO anon;
GRANT MAINTAIN ON TABLE public.phong TO anon;
GRANT REFERENCES ON TABLE public.phong TO anon;
GRANT SELECT ON TABLE public.phong TO anon;
GRANT TRIGGER ON TABLE public.phong TO anon;
GRANT TRUNCATE ON TABLE public.phong TO anon;
GRANT UPDATE ON TABLE public.phong TO anon;
GRANT DELETE ON TABLE public.phong TO authenticated;
GRANT INSERT ON TABLE public.phong TO authenticated;
GRANT MAINTAIN ON TABLE public.phong TO authenticated;
GRANT REFERENCES ON TABLE public.phong TO authenticated;
GRANT SELECT ON TABLE public.phong TO authenticated;
GRANT TRIGGER ON TABLE public.phong TO authenticated;
GRANT TRUNCATE ON TABLE public.phong TO authenticated;
GRANT UPDATE ON TABLE public.phong TO authenticated;
GRANT DELETE ON TABLE public.phong TO service_role;
GRANT INSERT ON TABLE public.phong TO service_role;
GRANT MAINTAIN ON TABLE public.phong TO service_role;
GRANT REFERENCES ON TABLE public.phong TO service_role;
GRANT SELECT ON TABLE public.phong TO service_role;
GRANT TRIGGER ON TABLE public.phong TO service_role;
GRANT TRUNCATE ON TABLE public.phong TO service_role;
GRANT UPDATE ON TABLE public.phong TO service_role;

REVOKE ALL ON TABLE public.phong_co_cau_hinh FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT INSERT ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT MAINTAIN ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT REFERENCES ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT SELECT ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT TRIGGER ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT TRUNCATE ON TABLE public.phong_co_cau_hinh TO service_role;
GRANT UPDATE ON TABLE public.phong_co_cau_hinh TO service_role;

REVOKE ALL ON TABLE public.so_thich_khach_hang FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.so_thich_khach_hang TO service_role;
GRANT INSERT ON TABLE public.so_thich_khach_hang TO service_role;
GRANT MAINTAIN ON TABLE public.so_thich_khach_hang TO service_role;
GRANT REFERENCES ON TABLE public.so_thich_khach_hang TO service_role;
GRANT SELECT ON TABLE public.so_thich_khach_hang TO service_role;
GRANT TRIGGER ON TABLE public.so_thich_khach_hang TO service_role;
GRANT TRUNCATE ON TABLE public.so_thich_khach_hang TO service_role;
GRANT UPDATE ON TABLE public.so_thich_khach_hang TO service_role;

REVOKE ALL ON TABLE public.so_thu_chi FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.so_thu_chi TO service_role;
GRANT INSERT ON TABLE public.so_thu_chi TO service_role;
GRANT MAINTAIN ON TABLE public.so_thu_chi TO service_role;
GRANT REFERENCES ON TABLE public.so_thu_chi TO service_role;
GRANT SELECT ON TABLE public.so_thu_chi TO service_role;
GRANT TRIGGER ON TABLE public.so_thu_chi TO service_role;
GRANT TRUNCATE ON TABLE public.so_thu_chi TO service_role;
GRANT UPDATE ON TABLE public.so_thu_chi TO service_role;

REVOKE ALL ON TABLE public.su_dung_khuyen_mai FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT INSERT ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT MAINTAIN ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT REFERENCES ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT SELECT ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT TRIGGER ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT TRUNCATE ON TABLE public.su_dung_khuyen_mai TO service_role;
GRANT UPDATE ON TABLE public.su_dung_khuyen_mai TO service_role;

REVOKE ALL ON TABLE public.tai_khoan_nhan_tien FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT INSERT ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT MAINTAIN ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT REFERENCES ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT SELECT ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT TRIGGER ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT TRUNCATE ON TABLE public.tai_khoan_nhan_tien TO service_role;
GRANT UPDATE ON TABLE public.tai_khoan_nhan_tien TO service_role;

REVOKE ALL ON TABLE public.tep_tin_chat FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.tep_tin_chat TO service_role;
GRANT INSERT ON TABLE public.tep_tin_chat TO service_role;
GRANT MAINTAIN ON TABLE public.tep_tin_chat TO service_role;
GRANT REFERENCES ON TABLE public.tep_tin_chat TO service_role;
GRANT SELECT ON TABLE public.tep_tin_chat TO service_role;
GRANT TRIGGER ON TABLE public.tep_tin_chat TO service_role;
GRANT TRUNCATE ON TABLE public.tep_tin_chat TO service_role;
GRANT UPDATE ON TABLE public.tep_tin_chat TO service_role;

REVOKE ALL ON TABLE public.thanh_toan FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.thanh_toan TO anon;
GRANT INSERT ON TABLE public.thanh_toan TO anon;
GRANT MAINTAIN ON TABLE public.thanh_toan TO anon;
GRANT REFERENCES ON TABLE public.thanh_toan TO anon;
GRANT SELECT ON TABLE public.thanh_toan TO anon;
GRANT TRIGGER ON TABLE public.thanh_toan TO anon;
GRANT TRUNCATE ON TABLE public.thanh_toan TO anon;
GRANT UPDATE ON TABLE public.thanh_toan TO anon;
GRANT DELETE ON TABLE public.thanh_toan TO authenticated;
GRANT INSERT ON TABLE public.thanh_toan TO authenticated;
GRANT MAINTAIN ON TABLE public.thanh_toan TO authenticated;
GRANT REFERENCES ON TABLE public.thanh_toan TO authenticated;
GRANT SELECT ON TABLE public.thanh_toan TO authenticated;
GRANT TRIGGER ON TABLE public.thanh_toan TO authenticated;
GRANT TRUNCATE ON TABLE public.thanh_toan TO authenticated;
GRANT UPDATE ON TABLE public.thanh_toan TO authenticated;
GRANT DELETE ON TABLE public.thanh_toan TO service_role;
GRANT INSERT ON TABLE public.thanh_toan TO service_role;
GRANT MAINTAIN ON TABLE public.thanh_toan TO service_role;
GRANT REFERENCES ON TABLE public.thanh_toan TO service_role;
GRANT SELECT ON TABLE public.thanh_toan TO service_role;
GRANT TRIGGER ON TABLE public.thanh_toan TO service_role;
GRANT TRUNCATE ON TABLE public.thanh_toan TO service_role;
GRANT UPDATE ON TABLE public.thanh_toan TO service_role;

REVOKE ALL ON TABLE public.thanh_vien_tro_chuyen FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT INSERT ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT MAINTAIN ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT REFERENCES ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT SELECT ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT TRIGGER ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT TRUNCATE ON TABLE public.thanh_vien_tro_chuyen TO service_role;
GRANT UPDATE ON TABLE public.thanh_vien_tro_chuyen TO service_role;

REVOKE ALL ON TABLE public.thong_bao FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.thong_bao TO anon;
GRANT INSERT ON TABLE public.thong_bao TO anon;
GRANT MAINTAIN ON TABLE public.thong_bao TO anon;
GRANT REFERENCES ON TABLE public.thong_bao TO anon;
GRANT SELECT ON TABLE public.thong_bao TO anon;
GRANT TRIGGER ON TABLE public.thong_bao TO anon;
GRANT TRUNCATE ON TABLE public.thong_bao TO anon;
GRANT UPDATE ON TABLE public.thong_bao TO anon;
GRANT DELETE ON TABLE public.thong_bao TO authenticated;
GRANT INSERT ON TABLE public.thong_bao TO authenticated;
GRANT MAINTAIN ON TABLE public.thong_bao TO authenticated;
GRANT REFERENCES ON TABLE public.thong_bao TO authenticated;
GRANT SELECT ON TABLE public.thong_bao TO authenticated;
GRANT TRIGGER ON TABLE public.thong_bao TO authenticated;
GRANT TRUNCATE ON TABLE public.thong_bao TO authenticated;
GRANT UPDATE ON TABLE public.thong_bao TO authenticated;
GRANT DELETE ON TABLE public.thong_bao TO service_role;
GRANT INSERT ON TABLE public.thong_bao TO service_role;
GRANT MAINTAIN ON TABLE public.thong_bao TO service_role;
GRANT REFERENCES ON TABLE public.thong_bao TO service_role;
GRANT SELECT ON TABLE public.thong_bao TO service_role;
GRANT TRIGGER ON TABLE public.thong_bao TO service_role;
GRANT TRUNCATE ON TABLE public.thong_bao TO service_role;
GRANT UPDATE ON TABLE public.thong_bao TO service_role;

REVOKE ALL ON TABLE public.tien_nghi FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.tien_nghi TO anon;
GRANT INSERT ON TABLE public.tien_nghi TO anon;
GRANT MAINTAIN ON TABLE public.tien_nghi TO anon;
GRANT REFERENCES ON TABLE public.tien_nghi TO anon;
GRANT SELECT ON TABLE public.tien_nghi TO anon;
GRANT TRIGGER ON TABLE public.tien_nghi TO anon;
GRANT TRUNCATE ON TABLE public.tien_nghi TO anon;
GRANT UPDATE ON TABLE public.tien_nghi TO anon;
GRANT DELETE ON TABLE public.tien_nghi TO authenticated;
GRANT INSERT ON TABLE public.tien_nghi TO authenticated;
GRANT MAINTAIN ON TABLE public.tien_nghi TO authenticated;
GRANT REFERENCES ON TABLE public.tien_nghi TO authenticated;
GRANT SELECT ON TABLE public.tien_nghi TO authenticated;
GRANT TRIGGER ON TABLE public.tien_nghi TO authenticated;
GRANT TRUNCATE ON TABLE public.tien_nghi TO authenticated;
GRANT UPDATE ON TABLE public.tien_nghi TO authenticated;
GRANT DELETE ON TABLE public.tien_nghi TO service_role;
GRANT INSERT ON TABLE public.tien_nghi TO service_role;
GRANT MAINTAIN ON TABLE public.tien_nghi TO service_role;
GRANT REFERENCES ON TABLE public.tien_nghi TO service_role;
GRANT SELECT ON TABLE public.tien_nghi TO service_role;
GRANT TRIGGER ON TABLE public.tien_nghi TO service_role;
GRANT TRUNCATE ON TABLE public.tien_nghi TO service_role;
GRANT UPDATE ON TABLE public.tien_nghi TO service_role;

REVOKE ALL ON TABLE public.tien_ton_thang FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.tien_ton_thang TO service_role;
GRANT INSERT ON TABLE public.tien_ton_thang TO service_role;
GRANT MAINTAIN ON TABLE public.tien_ton_thang TO service_role;
GRANT REFERENCES ON TABLE public.tien_ton_thang TO service_role;
GRANT SELECT ON TABLE public.tien_ton_thang TO service_role;
GRANT TRIGGER ON TABLE public.tien_ton_thang TO service_role;
GRANT TRUNCATE ON TABLE public.tien_ton_thang TO service_role;
GRANT UPDATE ON TABLE public.tien_ton_thang TO service_role;

REVOKE ALL ON TABLE public.tin_nhan FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.tin_nhan TO anon;
GRANT INSERT ON TABLE public.tin_nhan TO anon;
GRANT MAINTAIN ON TABLE public.tin_nhan TO anon;
GRANT REFERENCES ON TABLE public.tin_nhan TO anon;
GRANT SELECT ON TABLE public.tin_nhan TO anon;
GRANT TRIGGER ON TABLE public.tin_nhan TO anon;
GRANT TRUNCATE ON TABLE public.tin_nhan TO anon;
GRANT UPDATE ON TABLE public.tin_nhan TO anon;
GRANT DELETE ON TABLE public.tin_nhan TO authenticated;
GRANT INSERT ON TABLE public.tin_nhan TO authenticated;
GRANT MAINTAIN ON TABLE public.tin_nhan TO authenticated;
GRANT REFERENCES ON TABLE public.tin_nhan TO authenticated;
GRANT SELECT ON TABLE public.tin_nhan TO authenticated;
GRANT TRIGGER ON TABLE public.tin_nhan TO authenticated;
GRANT TRUNCATE ON TABLE public.tin_nhan TO authenticated;
GRANT UPDATE ON TABLE public.tin_nhan TO authenticated;
GRANT DELETE ON TABLE public.tin_nhan TO service_role;
GRANT INSERT ON TABLE public.tin_nhan TO service_role;
GRANT MAINTAIN ON TABLE public.tin_nhan TO service_role;
GRANT REFERENCES ON TABLE public.tin_nhan TO service_role;
GRANT SELECT ON TABLE public.tin_nhan TO service_role;
GRANT TRIGGER ON TABLE public.tin_nhan TO service_role;
GRANT TRUNCATE ON TABLE public.tin_nhan TO service_role;
GRANT UPDATE ON TABLE public.tin_nhan TO service_role;

REVOKE ALL ON TABLE public.trang_thai_doc_chat FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT INSERT ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT MAINTAIN ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT REFERENCES ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT SELECT ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT TRIGGER ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT TRUNCATE ON TABLE public.trang_thai_doc_chat TO service_role;
GRANT UPDATE ON TABLE public.trang_thai_doc_chat TO service_role;

REVOKE ALL ON TABLE public.vai_tro FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.vai_tro TO anon;
GRANT INSERT ON TABLE public.vai_tro TO anon;
GRANT MAINTAIN ON TABLE public.vai_tro TO anon;
GRANT REFERENCES ON TABLE public.vai_tro TO anon;
GRANT SELECT ON TABLE public.vai_tro TO anon;
GRANT TRIGGER ON TABLE public.vai_tro TO anon;
GRANT TRUNCATE ON TABLE public.vai_tro TO anon;
GRANT UPDATE ON TABLE public.vai_tro TO anon;
GRANT DELETE ON TABLE public.vai_tro TO authenticated;
GRANT INSERT ON TABLE public.vai_tro TO authenticated;
GRANT MAINTAIN ON TABLE public.vai_tro TO authenticated;
GRANT REFERENCES ON TABLE public.vai_tro TO authenticated;
GRANT SELECT ON TABLE public.vai_tro TO authenticated;
GRANT TRIGGER ON TABLE public.vai_tro TO authenticated;
GRANT TRUNCATE ON TABLE public.vai_tro TO authenticated;
GRANT UPDATE ON TABLE public.vai_tro TO authenticated;
GRANT DELETE ON TABLE public.vai_tro TO service_role;
GRANT INSERT ON TABLE public.vai_tro TO service_role;
GRANT MAINTAIN ON TABLE public.vai_tro TO service_role;
GRANT REFERENCES ON TABLE public.vai_tro TO service_role;
GRANT SELECT ON TABLE public.vai_tro TO service_role;
GRANT TRIGGER ON TABLE public.vai_tro TO service_role;
GRANT TRUNCATE ON TABLE public.vai_tro TO service_role;
GRANT UPDATE ON TABLE public.vai_tro TO service_role;

REVOKE ALL ON TABLE public.xac_nhan_dat_phong FROM PUBLIC, anon, authenticated, service_role;

GRANT DELETE ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT INSERT ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT MAINTAIN ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT REFERENCES ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT SELECT ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT TRIGGER ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT TRUNCATE ON TABLE public.xac_nhan_dat_phong TO service_role;
GRANT UPDATE ON TABLE public.xac_nhan_dat_phong TO service_role;

-- Cấu hình cách tính giá và khung áp dụng combo.
create table public.combo_cach_tinh_gia (
  combo_id uuid primary key references public.combo(id) on delete cascade,
  hinh_thuc_dat text not null check (hinh_thuc_dat in ('Theo giờ', 'Theo ngày', 'Theo đêm')),
  cach_tinh text not null check (cach_tinh in ('gia_phong', 'gia_co_dinh')),
  so_don_vi smallint not null check (so_don_vi between 1 and 168),
  so_phut_tang smallint not null default 0 check (so_phut_tang between 0 and 1440 and so_phut_tang % 30 = 0),
  gia_co_dinh numeric(14,2),
  constraint combo_cach_tinh_gia_hop_le check (
    (cach_tinh = 'gia_phong' and gia_co_dinh is null)
    or (cach_tinh = 'gia_co_dinh' and gia_co_dinh is not null and gia_co_dinh >= 0 and so_phut_tang = 0)
  )
);

create table public.combo_khung_ap_dung (
  combo_id uuid not null references public.combo_cach_tinh_gia(combo_id) on delete cascade,
  thu_iso smallint not null check (thu_iso between 1 and 7),
  tu_phut smallint not null check (tu_phut between 0 and 1439 and tu_phut % 30 = 0),
  den_phut smallint not null check (den_phut between 30 and 1440 and den_phut % 30 = 0),
  primary key (combo_id, thu_iso, tu_phut),
  constraint combo_khung_ap_dung_dung_thu_tu check (tu_phut < den_phut)
);

alter table public.combo_cach_tinh_gia enable row level security;
alter table public.combo_khung_ap_dung enable row level security;
revoke all on public.combo_cach_tinh_gia, public.combo_khung_ap_dung from public, anon, authenticated;

comment on table public.combo_cach_tinh_gia is 'Cấu hình giá theo hình thức đặt. Combo cũ không có dòng cấu hình mới.';
comment on table public.combo_khung_ap_dung is 'Khung nhận lượt theo thứ ISO và phút địa phương Asia/Ho_Chi_Minh. Khung qua nửa đêm lưu thành hai hàng.';

COMMIT;
