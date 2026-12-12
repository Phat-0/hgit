import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
import { qlApi, tien, luc } from "./api";
import TomTatKhach from "./TomTatKhach";
import HopThoaiKhach from "./HopThoaiKhach";
import ThemKhach from "./ThemKhach";
import "./quan-ly.css";
import "./khach-hang-gon.css";
type CustomerAccount = {
  khach_khoa: string;
  ho_ten: string | null;
  email: string | null;
  so_dien_thoai: string | null;
};

export default function KhachHang({
  token,
  onBooking,
}: {
  token: string;
  onBooking: (id: string) => void;
}) {
  const [data, setData] = useState<any>({ khach: [], chi_nhanh: [] }),
    [filters, setFilters] = useState({
      tim: "",
      chi_nhanh: "",
      tu: "",
      den: "",
      toi_thieu: "",
    }),
    [sort, setSort] = useState("gan_nhat"),
    [registered, setRegistered] = useState(false),
    [revision, setRevision] = useState(0),
    [error, setError] = useState(""),
    [selected, setSelected] = useState<any>(null),
    [detail, setDetail] = useState<any>(null),
    [profile, setProfile] = useState<any>(null),
    [account, setAccount] = useState<{ ho_ten?: string; so_dien_thoai?: string; email?: string } | null>(null),
    [accountStatus, setAccountStatus] = useState(""),
    [deleteAccountKey, setDeleteAccountKey] = useState<string | null>(null),
    [editingAccount, setEditingAccount] = useState<CustomerAccount | null>(null),
    [accounts, setAccounts] = useState<CustomerAccount[] | null>(null),
    [accountsError, setAccountsError] = useState(""),
    [create, setCreate] = useState(false),
    [action, setAction] = useState<"edit" | "delete" | null>(null),
    [draft, setDraft] = useState({ ten_khach: "", so_dien_thoai: "", ghi_chu: "", ngan_sach_du_kien: "", so_khach_uu_tien: "" }),
    [saving, setSaving] = useState(false),
    [actionError, setActionError] = useState(""),
    [actionPosition, setActionPosition] = useState<{ left: number; top: number } | null>(null);
  const actionCard = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (!actionPosition) return;
    function closeOutside(event: PointerEvent) {
      if (event.target instanceof Node && !actionCard.current?.contains(event.target)) {
        setActionPosition(null);
      }
    }
    function closeOnEscape(event: KeyboardEvent) {
      if (event.key === "Escape") setActionPosition(null);
    }
    document.addEventListener("pointerdown", closeOutside);
    document.addEventListener("keydown", closeOnEscape);
    return () => {
      document.removeEventListener("pointerdown", closeOutside);
      document.removeEventListener("keydown", closeOnEscape);
    };
  }, [actionPosition]);
  useEffect(() => {
    let active = true;
    const timer = setTimeout(() => {
      void qlApi(token, "khach-hang?" + new URLSearchParams(filters))
        .then((x) => {
          if (active) {
            setData(x);
            setError("");
          }
        })
        .catch((e) => {
          if (active) setError(e.message);
        });
    }, 250);
    return () => {
      active = false;
      clearTimeout(timer);
    };
  }, [token, filters, revision]);
  useEffect(() => {
    let active = true;
    setDetail(null);
    if (selected)
      void qlApi(
        token,
        "khach-hang/chi-tiet?" +
          new URLSearchParams({ khoa: selected.khach_khoa }),
      )
        .then((d) => {
          if (active) setDetail(d);
        })
        .catch((e) => {
          if (active) setError(e.message);
        });
    return () => {
      active = false;
    };
  }, [token, selected]);
  useEffect(() => {
    if (!profile) return;
    let active = true;
    setAccount(null);
    setAccountStatus("Đang tải thông tin tài khoản…");
    void qlApi(token, "khach-hang/chi-tiet?" + new URLSearchParams({ khoa: profile.khach_khoa }))
      .then((result) => {
        if (!active) return;
        setAccount(result.tai_khoan);
        setAccountStatus(result.tai_khoan ? "" : "Khách chưa có tài khoản liên kết.");
      })
      .catch(() => { if (active) setAccountStatus("Không tải được thông tin tài khoản."); });
    return () => { active = false; };
  }, [token, profile, revision]);
  useEffect(() => {
    if (!registered) return;
    let active = true;
    setAccountsError("");
    void qlApi(token, "khach-hang/tai-khoan")
      .then((result) => { if (active) setAccounts(result); })
      .catch((error) => { if (active) setAccountsError(error.message); });
    return () => { active = false; };
  }, [token, registered, revision]);

  const rows = [...data.khach]
    .filter((r: any) => !r.thong_tin_bo_sung?.luu_tru)
    .sort((a: any, b: any) =>
      sort === "ten"
        ? String(a.ten_khach || "").localeCompare(
            String(b.ten_khach || ""),
            "vi",
          )
        : sort === "gan_nhat"
          ? +new Date(b.gan_nhat || 0) - +new Date(a.gan_nhat || 0)
          : Number(b[sort] || 0) - Number(a[sort] || 0),
    );
  function startAction(next: "edit" | "delete") {
    const saved = detail.ho_so;
    const extra = saved?.thong_tin_bo_sung;
    setDraft({
      ten_khach: extra?.ten_khach ?? selected.ten_khach ?? "",
      so_dien_thoai: extra?.so_dien_thoai ?? selected.so_dien_thoai ?? "",
      ghi_chu: extra?.ghi_chu ?? "",
      ngan_sach_du_kien: String(saved?.ngan_sach_du_kien ?? ""),
      so_khach_uu_tien: String(saved?.so_khach_uu_tien ?? ""),
    });
    setActionError("");
    setActionPosition(null);
    setAction(next);
  }

  async function saveCustomer() {
    if (saving || !selected || !detail || !action) return;
    const saved = detail.ho_so;
    setSaving(true);
    setActionError("");
    try {
      await qlApi(token, "khach-hang", "POST", {
        ...draft,
        khach_khoa: selected.khach_khoa,
        luu_tru: action === "delete",
        dong_y_phan_tich_ai: saved?.dong_y_phan_tich_ai === true,
        bang_chung_dong_y: saved?.thong_tin_bo_sung?.bang_chung_dong_y ?? "",
        so_thich: (detail.so_thich ?? []).map((item: any) => ({
          ten: item.ten_thuoc_tinh,
          gia_tri: item.gia_tri,
          nguon: item.nguon,
        })),
      });
      setAction(null);
      setSelected(null);
      setRevision((value) => value + 1);
    } catch (e) {
      setActionError((e as Error).message);
    } finally {
      setSaving(false);
    }
  }

  function startAccountEdit(item: CustomerAccount) {
    setActionError("");
    setEditingAccount(item);
  }

  async function saveAccount(event: React.FormEvent) {
    event.preventDefault();
    if (!editingAccount || saving) return;
    setSaving(true);
    setActionError("");
    try {
      const { khach_khoa, ho_ten, so_dien_thoai } = editingAccount;
      await qlApi(token, "khach-hang/tai-khoan/" + encodeURIComponent(khach_khoa), "PUT", {
        ho_ten,
        so_dien_thoai,
      });
      setEditingAccount(null);
      setRevision((value) => value + 1);
    } catch (error) {
      setActionError((error as Error).message);
    } finally {
      setSaving(false);
    }
  }

  async function deleteAccount() {
    if (saving || !deleteAccountKey) return;
    setSaving(true);
    setActionError("");
    try {
      await qlApi(token, "khach-hang/tai-khoan/" + encodeURIComponent(deleteAccountKey), "DELETE");
      setAccounts((list) => list?.filter((item) => item.khach_khoa !== deleteAccountKey) ?? null);
      setDeleteAccountKey(null);
      setAccount(null);
      setProfile(null);
      setRevision((value) => value + 1);
    } catch (error) {
      setActionError((error as Error).message);
    } finally {
      setSaving(false);
    }
  }

  function frequency(r: any) {
    const first = Date.parse(r.lan_dau),
      last = Date.parse(r.gan_nhat);
    return r.so_don > 1 && Number.isFinite(first) && Number.isFinite(last)
      ? Math.round((last - first) / 86400000 / (r.so_don - 1)) +
          " ngày / lần đặt"
      : "—";
  }
  return (
    <section className="ql-page kh-customers" aria-label="Quản lý khách hàng">
      {!registered && error && (
        <p className="ql-error" role="alert">
          {error}
        </p>
      )}
      <div className="kh-customer-tools">
        {!registered && <>
        <input
          aria-label="Tìm khách"
          placeholder="Tên, điện thoại…"
          value={filters.tim}
          onChange={(e) => setFilters({ ...filters, tim: e.target.value })}
        />
        <select
          aria-label="Chi nhánh khách"
          value={filters.chi_nhanh}
          onChange={(e) =>
            setFilters({ ...filters, chi_nhanh: e.target.value })
          }
        >
          <option value="">Tất cả chi nhánh</option>
          {data.chi_nhanh.map((b: any) => (
            <option key={b.id} value={b.id}>
              {b.ten_homestay}
            </option>
          ))}
        </select>
        <input
          type="date"
          aria-label="Từ ngày khách"
          value={filters.tu}
          onChange={(e) => setFilters({ ...filters, tu: e.target.value })}
        />
        <input
          type="date"
          aria-label="Đến ngày khách"
          value={filters.den}
          onChange={(e) => setFilters({ ...filters, den: e.target.value })}
        />
        <input
          type="number"
          aria-label="Số đơn tối thiểu"
          placeholder="Số đơn tối thiểu"
          min={0}
          value={filters.toi_thieu}
          onChange={(e) =>
            setFilters({ ...filters, toi_thieu: e.target.value })
          }
        />
        <select
          aria-label="Sắp xếp khách" style={{width:120}}
          value={sort}
          onChange={(e) => setSort(e.target.value)}
        >
          {[
            ["gan_nhat", "Gần nhất"],
            ["so_don", "Số đơn"],
            ["huy", "Hủy"],
            ["gia_tri_don", "Giá trị đơn"],
            ["da_thu", "Đã thu"],
            ["ten", "Tên A–Z"],
          ].map(([v, n]) => (
            <option key={v} value={v}>
              {n}
            </option>
          ))}
        </select>
        </>}
        <button type="button" aria-pressed={!registered} onClick={() => setRegistered(false)}>Khách hàng</button>
        <button type="button" aria-pressed={registered} onClick={() => {
          setActionPosition(null);
          setSelected(null);
          setRegistered(true);
        }}>Tài khoản</button>
        <button type="button" aria-label="Thêm khách" title="Thêm khách" onClick={()=>setCreate(true)}>＋</button>
      </div>
      {registered ? (
        <div className="ql-table">
          {accountsError && <p role="alert" className="ql-error">{accountsError}</p>}
          <table>
            <thead>
              <tr><th>Họ tên</th><th>Email</th><th>Điện thoại</th><th>Thao tác</th></tr>
            </thead>
            <tbody>
              {accounts?.map((item) => (
                <tr key={item.khach_khoa}>
                  <td>{item.ho_ten || "—"}</td>
                  <td>{item.email || "—"}</td>
                  <td>{item.so_dien_thoai || "—"}</td>
                  <td>
                    <button type="button" onClick={() => startAccountEdit(item)}>Sửa thông tin</button>{" "}
                    <button type="button" onClick={() => {
                      setActionError("");
                      setDeleteAccountKey(item.khach_khoa);
                    }}>Xóa tài khoản</button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
          {!accountsError && !accounts?.length && (
            <p role="status">{accounts ? "Chưa có tài khoản khách" : "Đang tải tài khoản…"}</p>
          )}
        </div>
      ) : <div className="ql-table">
        <table>
          <thead>
            <tr>
              {[
                "Khách",
                "Đơn / hủy",
                "Tần suất đặt",
                "Giá trị đơn / đã thu",
                "Điểm chung",
                "Gần nhất",
                "Hồ sơ",
              ].map((h) => (
                <th key={h}>{h}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {rows.map((r: any) => (
              <tr
                key={r.khach_khoa}
                className={
                  selected?.khach_khoa === r.khach_khoa ? "ql-selected" : ""
                }
                onClick={(event) => {
                  if (selected?.khach_khoa !== r.khach_khoa) {
                    setDetail(null);
                    setSelected(r);
                  }
                  setActionPosition({
                    left: Math.max(8, Math.min(event.clientX, window.innerWidth - 168)),
                    top: Math.max(8, Math.min(event.clientY + 8, window.innerHeight - 62)),
                  });
                }}
              >
                <td>
                  {r.ten_khach}
                  <small>
                    {r.so_dien_thoai || "Chưa có điện thoại"}
                    {!r.co_tai_khoan ? " · Chưa có tài khoản" : ""}
                  </small>
                </td>
                <td>
                  {r.so_don || 0} đơn · {r.huy || 0} hủy
                </td>
                <td>
                  {frequency(r)}
                  <small>
                    {r.gio_trung_binh
                      ? Number(r.gio_trung_binh).toFixed(1) + " giờ / đơn"
                      : ""}
                  </small>
                </td>
                <td>
                  {tien(r.gia_tri_don)}
                  <small>Đã thu {tien(r.da_thu)}</small>
                </td>
                <td>
                  {(r.loai_dat || []).join(", ")}
                  <small>
                    {(r.so_thich || []).map((p: any) => p.gia_tri).join(", ")}
                  </small>
                </td>
                <td>{luc(r.gan_nhat)}</td>
                <td>
                  {r.khach_khoa?.startsWith("u:") ? (
                    <button
                      className="kh-profile-icon"
                      aria-label={"Hồ sơ " + r.ten_khach}
                      title="Hồ sơ khách"
                      onClick={(e) => {
                        e.stopPropagation();
                        setProfile(r);
                      }}
                    >
                      <svg
                        width="19"
                        height="19"
                        viewBox="0 0 24 24"
                        fill="none"
                        stroke="currentColor"
                        strokeWidth="1.7"
                        aria-hidden="true"
                      >
                        <path d="M14 3H6a2 2 0 0 0-2 2v14a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2V9zM14 3v6h6" />
                        <circle cx="10" cy="12" r="2" />
                        <path d="M7 18v-1a3 3 0 0 1 6 0v1M16 13h1M16 17h1" />
                      </svg>
                    </button>
                  ) : (
                    "—"
                  )}
                </td>
              </tr>
            ))}
          </tbody>
        </table>
        {!rows.length && <p>Chưa có khách phù hợp</p>}
      </div>}
      {actionPosition && createPortal(
        <div
          ref={actionCard}
          className="kh-customer-action-card"
          style={actionPosition}
          role="group"
          aria-label="Thao tác khách hàng"
          aria-busy={!detail && !error}
        >
          <button type="button" disabled={!detail} onClick={() => startAction("edit")}>Sửa</button>
          <button type="button" disabled={!detail} onClick={() => startAction("delete")}>Xóa</button>
        </div>,
        document.body,
      )}
      {selected && detail && (
        <section className="kh-order-history">
          <div className="ql-head">
            <strong>Đơn của {selected.ten_khach}</strong>
            <button
              aria-label="Đóng lịch sử khách"
              onClick={() => setSelected(null)}
            >
              ×
            </button>
          </div>
          <div className="ql-table">
            <table>
              <thead>
                <tr>
                  <th>Đơn / phòng</th>
                  <th>Thời gian</th>
                  <th>Loại đặt</th>
                  <th>Trạng thái</th>
                  <th>Giá trị</th>
                </tr>
              </thead>
              <tbody>
                {detail.don.map((d: any) => (
                  <tr key={d.id} onClick={() => onBooking(d.id)}>
                    <td>
                      <button type="button" onClick={(event) => {
                        event.stopPropagation();
                        onBooking(d.id);
                      }}>{d.ma_dat_phong}</button>
                      <small>
                        {d.ten_homestay} · {d.ten_phong}
                      </small>
                    </td>
                    <td>
                      {luc(d.nhan_phong_luc)}
                      <small>→ {luc(d.tra_phong_luc)}</small>
                    </td>
                    <td>{d.hinh_thuc_dat}</td>
                    <td>{d.trang_thai}</td>
                    <td>{tien(d.tong_tien)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
            {!detail.don.length && <p>Chưa có đơn</p>}
          </div>
        </section>
      )}
      {action && (
        <HopThoaiKhach
          title={action === "delete" ? "Xóa hồ sơ khách?" : "Sửa hồ sơ khách"}
          busy={saving}
          onClose={() => setAction(null)}
        >
          <form className="ql-form" onSubmit={(event) => {
            event.preventDefault();
            void saveCustomer();
          }}>
            {action === "delete" ? (
              <p>Ẩn hồ sơ khỏi danh sách khách hàng. Tài khoản và lịch sử đơn vẫn được lưu.</p>
            ) : (
              <>
                <label>Email<input type="email" readOnly value={detail?.tai_khoan?.email ?? ""} /></label>
                {([
                  ["ten_khach", "Tên khách", "text"],
                  ["so_dien_thoai", "Điện thoại", "tel"],
                  ["ghi_chu", "Ghi chú", "text"],
                  ["ngan_sach_du_kien", "Ngân sách", "number"],
                  ["so_khach_uu_tien", "Số khách ưu tiên", "number"],
                ] as const).map(([key, label, type]) => (
                  <label key={key}>
                    {label}
                    <input type={type} required={key === "ten_khach"} value={draft[key]}
                      onChange={(event) => setDraft({ ...draft, [key]: event.target.value })} />
                  </label>
                ))}
              </>
            )}
            {actionError && <p role="alert" className="ql-error">{actionError}</p>}
            <footer><button type="submit" disabled={saving}>{action === "delete" ? "Xác nhận xóa" : "Lưu"}</button></footer>
          </form>
        </HopThoaiKhach>
      )}
      {deleteAccountKey && (
        <HopThoaiKhach
          title="Xác nhận xóa tài khoản?"
          narrow
          busy={saving}
          onClose={() => setDeleteAccountKey(null)}
        >
          {actionError && <p role="alert" className="ql-error">{actionError}</p>}
          <div className="ql-actions">
            <button type="button" disabled={saving} onClick={() => setDeleteAccountKey(null)}>
              Quay lại
            </button>
            <button type="button" className="ql-primary" disabled={saving} onClick={() => void deleteAccount()}>
              {saving ? "Đang xóa…" : "Xác nhận xóa"}
            </button>
          </div>
        </HopThoaiKhach>
      )}
      {editingAccount && (
        <HopThoaiKhach title="Sửa thông tin tài khoản" narrow busy={saving} onClose={() => setEditingAccount(null)}>
          <form className="ql-form" onSubmit={saveAccount}>
            <label className="ql-wide">Họ tên
              <input required minLength={2} maxLength={150} value={editingAccount.ho_ten ?? ""}
                onChange={(event) => setEditingAccount({ ...editingAccount, ho_ten: event.target.value })} />
            </label>
            <label className="ql-wide">Số điện thoại
              <input type="tel" maxLength={24} value={editingAccount.so_dien_thoai ?? ""}
                onChange={(event) => setEditingAccount({ ...editingAccount, so_dien_thoai: event.target.value })} />
            </label>
            <label className="ql-wide">Email
              <input type="email" readOnly value={editingAccount.email ?? ""} />
            </label>
            {actionError && <p role="alert" className="ql-error ql-wide">{actionError}</p>}
            <footer><button type="submit" className="ql-primary" disabled={saving}>Lưu thông tin</button></footer>
          </form>
        </HopThoaiKhach>
      )}
      {profile && !deleteAccountKey && !editingAccount && (
        <HopThoaiKhach title={"Hồ sơ · " + profile.ten_khach} onClose={() => setProfile(null)}>
          <section aria-label="Thông tin tài khoản" className="kh-customer-account">
            <h4>Thông tin tài khoản</h4>
            {accountStatus && <p role="status">{accountStatus}</p>}
            {account && <>
              <dl>
                <dt>Họ tên</dt><dd>{account.ho_ten || profile.ten_khach || "Chưa cập nhật"}</dd>
                <dt>Số điện thoại</dt><dd>{account.so_dien_thoai || "Chưa liên kết"}</dd>
                <dt>Email</dt><dd>{account.email || "Chưa liên kết"}</dd>
              </dl>
              {profile.khach_khoa.startsWith("u:") && (
                <>
                  <button type="button" onClick={() => startAccountEdit({
                    khach_khoa: profile.khach_khoa,
                    ho_ten: account.ho_ten || profile.ten_khach || null,
                    email: account.email ?? null,
                    so_dien_thoai: account.so_dien_thoai ?? null,
                  })}>Sửa thông tin</button>{" "}
                  <button type="button" onClick={() => {
                    setActionError("");
                    setDeleteAccountKey(profile.khach_khoa);
                  }}>Xóa tài khoản</button>
                </>
              )}
            </>}
          </section>
          <TomTatKhach
            key={profile.khach_khoa}
            token={token}
            khoa={profile.khach_khoa}
            revision={revision}
          />
        </HopThoaiKhach>
      )}
      {create && (
        <ThemKhach
          token={token}
          onClose={() => setCreate(false)}
          onSaved={() => {
            setCreate(false);
            setRevision((r) => r + 1);
          }}
        />
      )}
    </section>
  );
}
