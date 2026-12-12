type ComboPhanLoai = {
  so_gio_bao_gom?: number | null;
  kieu_combo?: string | null;
  cau_hinh_gia?: { hinh_thuc_dat?: string } | null;
  cach_tinh_combo?: string | null;
  gia_co_dinh_combo?: number | string | null;
  gia_combo: number | string;
};

export function loaiCombo(combo: ComboPhanLoai) {
  return combo.kieu_combo || combo.cau_hinh_gia?.hinh_thuc_dat || Number(combo.so_gio_bao_gom) > 0
    ? "luu_tru" : "dich_vu";
}

export function nhanLoaiCombo(combo: ComboPhanLoai) {
  return loaiCombo(combo) === "luu_tru" ? "Combo lưu trú" : "Combo dịch vụ";
}

export function giaHienThiCombo(combo: ComboPhanLoai) {
  if (combo.kieu_combo && combo.cach_tinh_combo !== "gia_co_dinh") return "Theo giá phòng";
  return Number(combo.gia_co_dinh_combo ?? combo.gia_combo).toLocaleString("vi-VN") + " ₫";
}
