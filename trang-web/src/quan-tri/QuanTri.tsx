import charmyLogo from "../dung-chung/giao-dien/charmy.svg";
import "../dung-chung/giao-dien/dang-nhap.css";
import KhachHang from "./khach-hang/KhachHang";
import ThanhToan from "./ThanhToan";
import LichSu from "./lich-su/LichSu";
import VeSinh from "./ve-sinh/VeSinh";
import Chatbot from "./chatbot/Chatbot";
import BieuTuong, { type TenBieuTuong } from "../dung-chung/giao-dien/BieuTuong";
import { useBamNgoai } from "../dung-chung/bieu-mau/lua-chon-noi";
import TongQuan from "./tong-quan/TongQuan";
import BaoCao from "./bao-cao/BaoCao";
import DanhGia from "./danh-gia/DanhGia";
import ThongBaoDon from "./thong-bao/ThongBaoDon";
import HoTroNoiBo from "./thong-bao/HoTroNoiBo";
import "./thong-bao/thong-bao-don.css";
import TrangChuQuanTri from "./trang-chu/TrangChuQuanTri";
import NhanVien from "./nhan-vien/NhanVien";
import TroChuyen from "../dung-chung/tro-chuyen/TroChuyen";
import { useEffect, useState } from "react";
import PhongPage from "./phong/Phong.js";
import LichPhong from "./lich/LichPhong.js";
import DonDatPhong from "./don-dat-phong/DonDatPhong.js";
import GoiGiaCombo from "./combo/ComboVaVoucher";
import LoaiPhongPage from "./loai-phong/LoaiPhong.js";
import ChiNhanhPage from "./chi-nhanh/ChiNhanh.js";

type Login = {
  access_token: string;
  refresh_token: string;
  expires_in: number;
  nguoi_dung: { id: string; email: string };
};
type SavedSession = { refresh_token: string; email: string; remember: boolean };
const SESSION_KEY = "homestay_admin_session";
function stored(): SavedSession | null {
  try {
    const raw = localStorage.getItem(SESSION_KEY) || sessionStorage.getItem(SESSION_KEY);
    return raw ? (JSON.parse(raw) as SavedSession) : null;
  } catch {
    return null;
  }
}
function persist(x: SavedSession) {
  sessionStorage.removeItem(SESSION_KEY);
  localStorage.removeItem(SESSION_KEY);
  (x.remember ? localStorage : sessionStorage).setItem(SESSION_KEY, JSON.stringify(x));
}
function clearSaved() {
  sessionStorage.removeItem(SESSION_KEY);
  localStorage.removeItem(SESSION_KEY);
}

type Muc =
  | "tong-quan"
  | "lich"
  | "chi-nhanh"
  | "phong"
  | "loai-phong"
  | "goi-combo"
  | "dat-phong"
  | "trang-chu"
  | "khach-hang"
  | "lich-su"
  | "thanh-toan"
  | "ve-sinh"
  | "chatbot"
  | "nhan-vien"
  | "danh-gia"
  | "bao-cao"
  | "thong-tin"
  | "tin-nhan";
const danhMuc: { id: Muc; nhan: string; icon: TenBieuTuong }[] = [
  { id: "tong-quan", nhan: "Tổng quan", icon: "grid" },
  { id: "lich", nhan: "Lịch", icon: "calendar" },
  { id: "chi-nhanh", nhan: "Chi nhánh", icon: "building" },
  { id: "phong", nhan: "Phòng", icon: "bed" },
  { id: "loai-phong", nhan: "Loại phòng", icon: "layers" },
  { id: "goi-combo", nhan: "Combo", icon: "gift" },
  { id: "dat-phong", nhan: "Đơn đặt phòng", icon: "clipboard" },
  { id: "trang-chu", nhan: "Trang chủ", icon: "home" },
  { id: "khach-hang", nhan: "Khách hàng", icon: "users" },
  { id: "nhan-vien", nhan: "Nhân viên", icon: "badge" },
  { id: "lich-su", nhan: "Lịch sử", icon: "history" },
  { id: "thanh-toan", nhan: "Thanh toán", icon: "wallet" },
  { id: "ve-sinh", nhan: "Vệ sinh", icon: "sparkles" },
  { id: "chatbot", nhan: "Chatbot AI", icon: "robot" },
  { id: "tin-nhan", nhan: "Tin nhắn", icon: "message" },
  { id: "danh-gia", nhan: "Đánh giá", icon: "star" },
  { id: "bao-cao", nhan: "Báo cáo thống kê", icon: "chart" },
  { id: "thong-tin", nhan: "Thông tin cá nhân", icon: "user" },
];
function mucTuDiaChi(): string {
  return window.location.pathname.split("/")[2] || "tong-quan";
}

function mucDuocPhep(trang: string[]): Muc {
  const requested = mucTuDiaChi();
  if (requested === "thong-tin" || trang.includes(requested)) return requested as Muc;
  return (trang.includes("tong-quan") ? "tong-quan" : trang[0] || "thong-tin") as Muc;
}

function capNhatDiaChi(muc: Muc, replace = false) {
  const path = "/quan-tri/" + muc;
  if (window.location.pathname === path) return;
  const url = path + window.location.search + window.location.hash;
  if (replace) window.history.replaceState(null, "", url);
  else window.history.pushState(null, "", url);
}

async function api<T>(url: string, method = "GET", body?: unknown, token?: string): Promise<T> {
  const response = await fetch("/api" + url, {
    method,
    headers: {
      ...(body ? { "Content-Type": "application/json" } : {}),
      ...(token ? { Authorization: "Bearer " + token } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = (await response.json().catch(() => ({}))) as {
    message?: string | string[];
  };
  if (!response.ok)
    throw new Error(
      Array.isArray(data.message)
        ? data.message.join(", ")
        : data.message || "Yêu cầu thất bại (HTTP " + response.status + ")",
    );
  return data as T;
}
export default function QuanTri() {
  const [remember, setRemember] = useState(false);
  const [restoring, setRestoring] = useState(!!stored());
  const [email, setEmail] = useState("");
  const [matKhau, setMatKhau] = useState("");
  const [hienMatKhau, setHienMatKhau] = useState(false);
  const [roleName, setRoleName] = useState("Nhân viên");
  const [token, setToken] = useState("");
  const [taiKhoan, setTaiKhoan] = useState("");
  const [profile, setProfile] = useState<{
    ho_ten?: string;
    email?: string;
    so_dien_thoai?: string;
  } | null>(null);
  const [profileError, setProfileError] = useState("");
  const [permissions, setPermissions] = useState<string[]>([]);
  const [linked, setLinked] = useState<{
    tu_ngay?: string;
    den_ngay?: string;
    don_id?: string;
  }>({});
  const [navRevision, setNavRevision] = useState(0);
  function choPhepRoiTrang() {
    return window.dispatchEvent(new Event("homestay:truoc-chuyen-trang", { cancelable: true }));
  }
  function go(page: string, filter: typeof linked = {}) {
    if (page !== "thong-tin" && !permissions.includes(page)) {
      setThongBao("Bạn chưa được cấp quyền vào mục này");
      return;
    }
    if (page === muc && !Object.keys(filter).length) {
      setMenuMo(false);
      return;
    }
    if (!choPhepRoiTrang()) return;
    capNhatDiaChi(page as Muc);
    setLinked(filter);
    setNavRevision((v) => v + 1);
    setMuc(page as Muc);
    setMenuMo(false);
  }
  const [thongBao, setThongBao] = useState("");
  const [dangXuLy, setDangXuLy] = useState(false);
  const [sidebarHidden, setSidebarHidden] = useState(false);
  const [muc, setMuc] = useState<Muc>("tong-quan");
  const [menuMo, setMenuMo] = useState(false);
  const [hoSoMo, setHoSoMo] = useState(false);
  const [timMo, setTimMo] = useState(false);
  const [tim, setTim] = useState("");
  useEffect(() => {
    if (!token) return;
    const restorePage = () => {
      const target = mucDuocPhep(permissions);
      if (target !== muc && !choPhepRoiTrang()) {
        capNhatDiaChi(muc, true);
        return;
      }
      capNhatDiaChi(target, true);
      setLinked({});
      setMuc(target);
      setMenuMo(false);
    };
    window.addEventListener("popstate", restorePage);
    return () => window.removeEventListener("popstate", restorePage);
  }, [token, permissions, muc]);
  useEffect(() => {
    if (!token || muc !== "thong-tin") return;
    let active = true;
    setProfileError("");
    void api<NonNullable<typeof profile>>("/xac-thuc/ho-so", "GET", undefined, token)
      .then((value) => { if (active) setProfile(value); })
      .catch(() => { if (active) setProfileError("Không tải được hồ sơ"); });
    return () => { active = false; };
  }, [token, muc]);
  useBamNgoai(menuMo, ".qt-sidebar,.qt-mobile-menu", () => setMenuMo(false));
  useBamNgoai(hoSoMo, ".qt-profile-wrap", () => setHoSoMo(false));
  useBamNgoai(timMo, ".qt-header-search-group", () => {
    setTimMo(false);
    setTim("");
  });
  useEffect(() => {
    let active = true;
    const saved = stored();
    if (!saved) {
      setRestoring(false);
      return;
    }
    setRemember(saved.remember);
    async function restore() {
      try {
        const login = await api<Login>("/xac-thuc/lam-moi", "POST", {
          refresh_token: saved!.refresh_token,
        });
        const access = await api<{ trang: string[]; vai_tro: string }>(
          "/quan-tri/toi",
          "GET",
          undefined,
          login.access_token,
        );

        if (!active) return;
        persist({
          refresh_token: login.refresh_token,
          email: login.nguoi_dung.email,
          remember: saved!.remember,
        });
        setToken(login.access_token);
        setTaiKhoan(login.nguoi_dung.email);
        setPermissions(access.trang);
        setRoleName(access.vai_tro || "Nhân viên");
        const target = mucDuocPhep(access.trang);
      setMuc(target);
      capNhatDiaChi(target, true);
      } catch {
        if (active) {
          clearSaved();
          setThongBao("Phiên đăng nhập đã hết hạn hoặc không thể kết nối. Vui lòng đăng nhập lại.");
        }
      } finally {
        if (active) setRestoring(false);
      }
    }
    void restore();
    return () => {
      active = false;
    };
  }, []);
  useEffect(() => {
    if (!token) return;
    let active = true;
    const timer = window.setInterval(
      async () => {
        const saved = stored();
        if (!saved) return;
        try {
          const next = await api<Login>("/xac-thuc/lam-moi", "POST", {
            refresh_token: saved.refresh_token,
          });
          if (!active) return;
          persist({
            refresh_token: next.refresh_token,
            email: next.nguoi_dung.email,
            remember: saved.remember,
          });
          setToken(next.access_token);
        } catch {}
      },
      40 * 60 * 1000,
    );
    return () => {
      active = false;
      window.clearInterval(timer);
    };
  }, [token]);
  async function xuLy(e: React.FormEvent) {
    e.preventDefault();
    setDangXuLy(true);
    setThongBao("");
    try {
      const login = await api<Login>("/xac-thuc/dang-nhap", "POST", {
        email,
        matKhau,
      });
      const access = await api<{ trang: string[]; vai_tro: string }>(
        "/quan-tri/toi",
        "GET",
        undefined,
        login.access_token,
      );

      persist({
        refresh_token: login.refresh_token,
        email: login.nguoi_dung.email,
        remember,
      });
      setToken(login.access_token);
      setTaiKhoan(login.nguoi_dung.email);
      setPermissions(access.trang);
      setRoleName(access.vai_tro || "Nhân viên");
      const target = mucDuocPhep(access.trang);
        setMuc(target);
        capNhatDiaChi(target, true);
      setMatKhau("");
    } catch (e) {
      setThongBao(e instanceof Error ? e.message : "Có lỗi xảy ra");
    } finally {
      setDangXuLy(false);
    }
  }
  function thoat() {
    if (!choPhepRoiTrang()) return;
    clearSaved();
    setToken("");
    setPermissions([]);
    setTaiKhoan("");
    setThongBao("");
    setMuc("tong-quan");
  }
  return restoring ? (
    <main className="admin-shell">
      <div className="admin-auth">
        <p>Đang khôi phục phiên đăng nhập...</p>
      </div>
    </main>
  ) : !token ? (
    <main className="admin-shell admin-login-simple">
      <a href="/" className="admin-login-home">
        <BieuTuong ten="home" size={18} />
        <span>Về trang chủ</span>
      </a>
      <section className="admin-auth" aria-labelledby="admin-login-title">
        <form className="panel admin-form" onSubmit={xuLy} aria-busy={dangXuLy}>
          <img className="admin-login-logo" src={charmyLogo} alt="Charmy Homestay" width={76} height={76} />
          <h1 id="admin-login-title">Đăng nhập quản trị</h1>
          <label>
            Email
            <input
              type="email"
              required
              autoComplete="username"
              placeholder="Nhập email"
              value={email}
              onChange={(e) => setEmail(e.target.value)}
            />
          </label>
          <label htmlFor="admin-login-password">Mật khẩu</label>
          <div className="admin-login-password">
            <input
              id="admin-login-password"
              type={hienMatKhau ? "text" : "password"}
              required
              minLength={8}
              maxLength={128}
              autoComplete="current-password"
              placeholder="Nhập mật khẩu"
              value={matKhau}
              onChange={(e) => setMatKhau(e.target.value)}
            />
            <button
              type="button"
              aria-controls="admin-login-password"
              aria-label={hienMatKhau ? "Ẩn mật khẩu" : "Hiện mật khẩu"}
              onClick={() => setHienMatKhau((v) => !v)}
            >
              {hienMatKhau ? "Ẩn" : "Hiện"}
            </button>
          </div>
          <label className="qt-remember">
            <input
              type="checkbox"
              checked={remember}
              onChange={(e) => setRemember(e.target.checked)}
            />
            Ghi nhớ đăng nhập
          </label>
          {thongBao && <p role="alert" className="admin-message">{thongBao}</p>}
          <button className="admin-login-submit" type="submit" disabled={dangXuLy}>
            {dangXuLy ? "Đang đăng nhập…" : "Đăng nhập"}
          </button>
        </form>
      </section>
    </main>
  ) : (
    <div className={"qt-layout " + (sidebarHidden ? "qt-sidebar-hidden" : "")}>
      <aside className={"qt-sidebar " + (menuMo ? "qt-sidebar-open" : "")}>
        <div className="qt-logo">
          <img
            src={charmyLogo}
            alt="Charmy Homestay"
            width={47}
            height={47}
            style={{ objectFit: "contain", flexShrink: 0 }}
          />
          <span>Charmy</span>
        </div>
        <button
          type="button"
          className="qt-sidebar-inside-toggle"
          title={sidebarHidden ? "Mở rộng thanh bên" : "Thu gọn thanh bên"}
          aria-label={sidebarHidden ? "Mở rộng thanh bên" : "Thu gọn thanh bên"}
          onClick={() => setSidebarHidden((v) => !v)}
        >
          <span
            style={{ display: "flex", transform: sidebarHidden ? undefined : "rotate(180deg)" }}
          >
            <BieuTuong ten="chevron" size={16} />
          </span>
        </button>
        <div className="qt-menu-scroll">
          {danhMuc
            .filter((item) => item.id !== "thong-tin" && permissions.includes(item.id))
            .map((item) => (
              <button
                type="button"
                key={item.id}
                className={"qt-nav-item " + (muc === item.id ? "qt-nav-active" : "")}
                title={sidebarHidden ? item.nhan : undefined}
                aria-label={item.nhan}
                onClick={() => {
                  go(item.id);
                  setMenuMo(false);
                  setThongBao("");
                }}
              >
                <span className="qt-nav-icon">
                  <BieuTuong ten={item.icon} />
                </span>
                <span>{item.nhan}</span>
                <span className="qt-nav-arrow">
                  <BieuTuong ten="chevron" size={14} />
                </span>
              </button>
            ))}
        </div>
        <div className="qt-sidebar-account">
          <div className="qt-profile-wrap qt-sidebar-profile-wrap">
            <button
              type="button"
              className="qt-profile-button"
              aria-haspopup="menu"
              aria-expanded={hoSoMo}
              onClick={() => setHoSoMo(!hoSoMo)}
            >
              <span className="qt-avatar">{taiKhoan.slice(0, 1).toUpperCase()}</span>
              <span className="qt-profile-name" title={roleName}>
                {roleName}
              </span>
              <span
                className="qt-profile-chevron"
                style={{
                  display: "grid",
                  placeItems: "center",
                  marginInlineStart: "auto",
                  marginInlineEnd: 6,
                  flex: "0 0 16px",
                }}
              >
                <span style={{ display: "flex", transform: `rotate(${hoSoMo ? -90 : 90}deg)` }}>
                  <BieuTuong ten="chevron" size={16} />
                </span>
              </span>
            </button>
            {hoSoMo && (
              <>
                <button
                  className="qt-profile-dismiss"
                  aria-label="Đóng menu tài khoản"
                  onClick={() => setHoSoMo(false)}
                />
                <div className="qt-profile-dropdown" role="menu">
                  <div className="qt-profile-email" title={taiKhoan}>
                    {taiKhoan}
                  </div>
                  <button
                    role="menuitem"
                    onClick={() => {
                      go("thong-tin");
                      setHoSoMo(false);
                    }}
                  >
                    <BieuTuong ten="user" size={17} /> <span>Thông tin cá nhân</span>
                  </button>
                  <div className="qt-profile-divider" />
                  <button
                    role="menuitem"
                    className="qt-profile-logout"
                    onClick={() => {
                      setHoSoMo(false);
                      thoat();
                    }}
                  >
                    <BieuTuong ten="logout" size={17} /> <span>Đăng xuất</span>
                  </button>
                </div>
              </>
            )}
          </div>
        </div>
      </aside>
      {menuMo && (
        <button className="qt-overlay" aria-label="Đóng menu" onClick={() => setMenuMo(false)} />
      )}
      <div className="qt-workspace">
        <div className={"qt-topbar" + (muc === "tong-quan" ? "" : " qt-topbar-compact")}>
          <div className="qt-header-search-row">
            {muc === "tong-quan" && <h1 className="qt-page-title">Bảng điều khiển</h1>}
            <button
              className="qt-mobile-menu"
              onClick={() => setMenuMo(!menuMo)}
              aria-label="Mở menu"
            >
              <BieuTuong ten="menu" />
            </button>
            {muc === "tong-quan" && (
              <div
                className={"qt-header-search-group " + (timMo ? "qt-search-expanded" : "")}
                role="search"
              >
                <button
                  type="button"
                  className="qt-search-toggle"
                  aria-label={timMo ? "Thu gọn tìm kiếm" : "Mở tìm kiếm"}
                  aria-expanded={timMo}
                  onClick={() => {
                    setTimMo(!timMo);
                    if (timMo) setTim("");
                  }}
                >
                  ⌕
                </button>
                {timMo && (
                  <div className="qt-search">
                    <input
                      autoFocus
                      aria-label="Tìm menu"
                      value={tim}
                      onChange={(e) => setTim(e.target.value)}
                      placeholder="Tìm chức năng..."
                      onKeyDown={(e) => {
                        if (e.key === "Escape") {
                          setTimMo(false);
                          setTim("");
                        }
                        if (e.key === "Enter") {
                          const x = danhMuc.find((x) =>
                            x.nhan.toLowerCase().includes(tim.trim().toLowerCase()),
                          );
                          if (x && tim.trim()) {
                            go(x.id);
                            setTimMo(false);
                            setTim("");
                          }
                        }
                      }}
                    />
                  </div>
                )}
              </div>
            )}
          </div>
          <div className="qt-top-actions">
            {(permissions.includes("dat-phong") || permissions.includes("ve-sinh")) && (
              <>
                <ThongBaoDon
                  token={token}
                  onVeSinh={() => go("ve-sinh")}
                  onBooking={(id) => go("dat-phong", { don_id: id })}
                />
              </>
            )}
            {permissions.includes("tin-nhan") && <HoTroNoiBo token={token} />}
          </div>
        </div>
        <main className={"qt-content " + (muc === "tin-nhan" ? "qt-content-chat" : "")}>
          {thongBao && (
            <div className="qt-alert" role="status">
              {thongBao}
            </div>
          )}
          {muc === "thanh-toan" ? (
            <ThanhToan token={token} />
          ) : muc === "khach-hang" ? (
            <KhachHang
              token={token}
              onBooking={(id) => go("dat-phong", { don_id: id })}
            />
          ) : muc === "lich-su" ? (
            <LichSu token={token} />
          ) : muc === "ve-sinh" ? (
            <VeSinh token={token} />
          ) : muc === "chatbot" ? (
            <Chatbot token={token} />
          ) : muc === "trang-chu" ? (
            <TrangChuQuanTri token={token} />
          ) : muc === "tin-nhan" ? null : muc === "nhan-vien" ? (
            <NhanVien token={token} />
          ) : muc === "chi-nhanh" ? (
            <ChiNhanhPage token={token} />
          ) : muc === "phong" ? (
            <PhongPage token={token} />
          ) : muc === "lich" ? (
            <LichPhong token={token} />
          ) : muc === "dat-phong" ? (
            <DonDatPhong
              key={navRevision}
              token={token}
              initialId={linked.don_id}
              onOpenChat={(thread) => {
                go("tin-nhan");
                window.dispatchEvent(new CustomEvent("homestay:mo-chat", { detail: thread }));
              }}
            />
          ) : muc === "loai-phong" ? (
            <LoaiPhongPage token={token} />
          ) : muc === "goi-combo" ? (
            <GoiGiaCombo token={token} />
          ) : muc === "tong-quan" ? (
            <TongQuan key={navRevision} token={token} onGo={go} />
          ) : muc === "bao-cao" ? (
            <BaoCao key={navRevision} token={token} initial={linked} onGo={go} />
          ) : muc === "danh-gia" ? (
            <DanhGia key={navRevision} token={token} initial={linked} />
          ) : (
            <section className="qt-placeholder">
              <div className="qt-placeholder-icon">
                <BieuTuong ten={danhMuc.find((x) => x.id === muc)?.icon || "grid"} size={28} />
              </div>
              <h2>{danhMuc.find((x) => x.id === muc)?.nhan}</h2>
              {muc === "thong-tin" ? (
                <div className="qt-profile-card">
                  <div className="qt-profile-identity">
                    <span className="qt-profile-mark">
                      <BieuTuong ten="user" size={24} />
                    </span>
                    <div>
                      <strong>{profile?.ho_ten || taiKhoan}</strong>
                      <span>{roleName}</span>
                    </div>
                  </div>
                  <dl>
                    <div>
                      <dt>Email</dt>
                      <dd>{profile?.email || taiKhoan}</dd>
                    </div>
                    <div>
                      <dt>Số điện thoại</dt>
                      <dd>{profile?.so_dien_thoai || "Chưa cập nhật"}</dd>
                    </div>
                  </dl>
                  {profileError && <p role="alert">{profileError}</p>}
                </div>
              ) : null}
              <button onClick={() => go(permissions.includes("tong-quan") ? "tong-quan" : permissions[0] || "thong-tin")}>← Trở về tổng quan</button>
            </section>
          )}
        </main>
        {permissions.includes("tin-nhan") && (
          <TroChuyen token={token} inline={muc === "tin-nhan"} admin />
        )}
      </div>
    </div>
  );
}