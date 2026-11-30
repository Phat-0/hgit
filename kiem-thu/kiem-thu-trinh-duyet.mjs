// Các ca nhận đối tượng page từ Playwright đang chạy.
import { kiemTraAnhChuChuyenDong } from "./anh-chu-chuyen-dong.playwright.mjs";
import { kiemTraBoCucChat } from "./chat-bo-cuc.playwright.mjs";
import { kiemTraCheDoChuyenDong } from "./che-do-chuyen-dong.playwright.mjs";
import { kiemTraHieuUngRo } from "./cuon-trang-chu-ro.playwright.mjs";
import { kiemTraCuonTrangChu } from "./cuon-trang-chu.playwright.mjs";
import { kiemTraThietLapTrangChu } from "./cuon-trang-chu.playwright.mjs";
import { kiemTraGonDatPhongBanDo } from "./gon-dat-phong-ban-do.playwright.mjs";
import { kiemTraPhongGia } from "./khach-phong-gia.playwright.mjs";
import { kiemTraTrangChuMoi } from "./khach-phong-gia.playwright.mjs";
import { kiemTraDatPhongKhach } from "./khach-phong-gia.playwright.mjs";
import { kiemTraAnhVaBanDo } from "./khach-phong-gia.playwright.mjs";
import { kiemTraNhieuCombo } from "./khach-phong-gia.playwright.mjs";
import { kiemTraNenTinhVaNutAnh } from "./nen-tinh-nut-anh.playwright.mjs";
import { kiemTraTraiNghiemDong } from "./trai-nghiem-dong.playwright.mjs";
import { kiemTraFallbackCuon } from "./trai-nghiem-dong.playwright.mjs";
import { kiemTraTrangChuAnhNoi } from "./trang-chu-anh-noi.playwright.mjs";
import { kiemTraChatbotUi } from "./chatbot.playwright.mjs";
import { kiemTraTaiKhoanKhachUi } from "./dem-30-tai-khoan.playwright.mjs";
import { kiemTraGuiDonKhachUi } from "./dem-30-tai-khoan.playwright.mjs";
import { kiemTraLichSuVaAnimation } from "./don-db-lich-su-animation.playwright.mjs";
import { kiemTraGiaoDienToanTrang } from "./giao-dien-toan-trang.playwright.mjs";
import { kiemTraLuaChonNoi } from "./lua-chon-noi.playwright.mjs";
import { kiemTraMenuQuanTri } from "./lua-chon-noi.playwright.mjs";
import { kiemTraTomTatKhachUi } from "./tom-tat-khach.playwright.mjs";
import { kiemTraVanHanhUi } from "./van-hanh.playwright.mjs";
import { kiemTraGiaoDienGon } from "./ve-sinh-khach-gon.playwright.mjs";
import { kiemTraThongBaoVeSinh } from "./ve-sinh-khach-gon.playwright.mjs";
import { kiemTraCanChinhBieuDo } from "./bieu-do-can-chinh.playwright.mjs";
import { kiemTraBieuDoInline } from "./bieu-do-inline.playwright.mjs";
import { kiemTraCotVaDoiTuong } from "./cot-va-doi-tuong.playwright.mjs";
import { kiemTraGomCotVaNgay } from "./gom-cot-va-ngay.playwright.mjs";
import { kiemTraNhieuBieuDo } from "./nhieu-bieu-do.playwright.mjs";
import { kiemTraThietLapTrenBang } from "./thiet-lap-tren-bang.playwright.mjs";
import { kiemTraThongKeGon } from "./thong-ke-gon.playwright.mjs";
import { kiemTraThuChiGon } from "./thong-ke-gon.playwright.mjs";
import { kiemTraNhomGiaTri } from "./thong-ke-gon.playwright.mjs";
import { kiemTraTrangChonBieuDo } from "./trang-chon-bieu-do.playwright.mjs";

export const nhomKiemThuTrinhDuyet = {
  khach: [
    kiemTraAnhChuChuyenDong,
    kiemTraBoCucChat,
    kiemTraCheDoChuyenDong,
    kiemTraHieuUngRo,
    kiemTraCuonTrangChu,
    kiemTraThietLapTrangChu,
    kiemTraGonDatPhongBanDo,
    kiemTraPhongGia,
    kiemTraTrangChuMoi,
    kiemTraDatPhongKhach,
    kiemTraAnhVaBanDo,
    kiemTraNhieuCombo,
    kiemTraNenTinhVaNutAnh,
    kiemTraTraiNghiemDong,
    kiemTraFallbackCuon,
    kiemTraTrangChuAnhNoi,
  ],
  quanTri: [
    kiemTraChatbotUi,
    kiemTraTaiKhoanKhachUi,
    kiemTraGuiDonKhachUi,
    kiemTraLichSuVaAnimation,
    kiemTraGiaoDienToanTrang,
    kiemTraLuaChonNoi,
    kiemTraMenuQuanTri,
    kiemTraTomTatKhachUi,
    kiemTraVanHanhUi,
    kiemTraGiaoDienGon,
    kiemTraThongBaoVeSinh,
  ],
  baoCao: [
    kiemTraCanChinhBieuDo,
    kiemTraBieuDoInline,
    kiemTraCotVaDoiTuong,
    kiemTraGomCotVaNgay,
    kiemTraNhieuBieuDo,
    kiemTraThietLapTrenBang,
    kiemTraThongKeGon,
    kiemTraThuChiGon,
    kiemTraNhomGiaTri,
    kiemTraTrangChonBieuDo,
  ],
};

export async function chayNhomTrinhDuyet(taoTrang, nhom) {
  const cases = nhomKiemThuTrinhDuyet[nhom];
  if (!cases) throw new Error(`Không có nhóm kiểm thử: ${nhom}`);
  for (const run of cases) {
    const page = await taoTrang();
    try {
      await run(page);
    } finally {
      await page.close();
    }
  }
}
