begin;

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

commit;
