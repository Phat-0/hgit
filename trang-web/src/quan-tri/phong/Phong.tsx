import { useBamNgoai } from "../../dung-chung/bieu-mau/lua-chon-noi";
import { tenTrangThai, phongGoc, chuTrenMau, hienThiMacDinh } from "../lich/ThietLapTrangThai";
import NhapTien from "../../dung-chung/bieu-mau/NhapTien";
import AnhPhongNoi from "../../dung-chung/giao-dien/AnhPhongNoi";
import "./phong-kieu-dat.css";
import { createPortal } from "react-dom";
import { useCallback, useEffect, useState } from "react";
type RoomImage = { id: string; url: string | null; la_anh_dai_dien: boolean };
type Room = {
  mo_ta?: string | null;
  so_gio_toi_thieu: number;
  cho_dat_theo_gio: boolean;
  cho_dat_theo_ngay: boolean;
  cho_dat_theo_dem: boolean;
  gia_moi_gio: string | number;
  gia_moi_ngay: string | number;
  gia_phu_thu_gio: string | number;
  id: string;
  homestay_id: string;
  loai_phong_id: string;
  ma_phong: string;
  ten_phong: string;
  tang: number | null;
  trang_thai_van_hanh: string;
  trang_thai_hien_thi?: string;
  ten_homestay: string;
  ten_loai: string;
  gia_moi_dem: string | number;
  anh_dai_dien: string | null;
};
type Form = {
  mo_ta: string;
  so_gio_toi_thieu: string;
  cho_dat_theo_gio: boolean;
  cho_dat_theo_ngay: boolean;
  cho_dat_theo_dem: boolean;
  gia_moi_gio: string;
  gia_moi_ngay: string;
  gia_phu_thu_gio: string;
  homestay_id: string;
  loai_phong_id: string;
  ma_phong: string;
  ten_phong: string;
  tang: string;
  trang_thai_van_hanh: string;
  gia_moi_dem: string;
};
type Options = {
  chi_nhanh: { id: string; ten_homestay: string }[];
  loai_phong: { id: string; homestay_id: string; ten_loai: string }[];
};
type Page = { du_lieu: Room[]; tong_so: number };

const empty: Form = {
  mo_ta: "",
  so_gio_toi_thieu: "1",
  cho_dat_theo_gio: true,
  cho_dat_theo_ngay: true,
  cho_dat_theo_dem: true,
  gia_moi_gio: "0",
  gia_moi_ngay: "0",
  gia_phu_thu_gio: "0",
  homestay_id: "",
  loai_phong_id: "",
  ma_phong: "",
  ten_phong: "",
  tang: "",
  trang_thai_van_hanh: "Trống",
  gia_moi_dem: "0",
};
async function api<T>(token: string, path: string, method = "GET", body?: unknown): Promise<T> {
  const r = await fetch("/api/quan-tri/phong" + path, {
    method,
    headers: {
      Authorization: "Bearer " + token,
      ...(body ? { "Content-Type": "application/json" } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const data = (await r.json().catch(() => ({}))) as { message?: string | string[] };
  if (!r.ok)
    throw new Error(
      Array.isArray(data.message) ? data.message.join(", ") : data.message || "Yêu cầu thất bại",
    );
  return data as T;
}
export default function PhongPage({ token }: { token: string }) {
  const [mauPhong, setMauPhong] = useState(hienThiMacDinh.mau_phong);
  const [states, setStates] = useState(phongGoc);
  useEffect(() => {
    void fetch("/api/quan-tri/lich-phong/hien-thi", {
      headers: { Authorization: "Bearer " + token },
    })
      .then((r) => (r.ok ? r.json() : null))
      .then((x) => {
        if (x?.trang_thai_phong) setStates(x.trang_thai_phong);
        if (x?.mau_phong) setMauPhong({ ...hienThiMacDinh.mau_phong, ...x.mau_phong });
      })
      .catch(() => {});
  }, [token]);
  const [viewImage, setViewImage] = useState<{ url: string; title: string } | null>(null);
  const [viewPosition, setViewPosition] = useState<{ top: number; left: number }>({
    top: 100,
    left: 100,
  });
  function positionView(target: HTMLElement) {
    const r = target.getBoundingClientRect();
    setViewPosition({
      top: Math.max(12, Math.min(window.innerHeight - 440, r.top + 24)),
      left: Math.max(12, Math.min(window.innerWidth - 420, r.right + 12)),
    });
  }
  const [images, setImages] = useState<RoomImage[]>([]),
    [pendingFiles, setPendingFiles] = useState<File[]>([]),
    [previews, setPreviews] = useState<string[]>([]);
  useEffect(() => {
    const urls = pendingFiles.map((file) => URL.createObjectURL(file));
    setPreviews(urls);
    return () => urls.forEach((url) => URL.revokeObjectURL(url));
  }, [pendingFiles]);
  const [options, setOptions] = useState<Options>({ chi_nhanh: [], loai_phong: [] });
  const [data, setData] = useState<Page | null>(null);
  const [page, setPage] = useState(1);
  const [filter, setFilter] = useState(""),
    [query, setQuery] = useState(""),
    [branch, setBranch] = useState(""),
    [status, setStatus] = useState("");
  const [loading, setLoading] = useState(false),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    [success, setSuccess] = useState("");
  const [modal, setModal] = useState<"create" | "edit" | "view" | "delete" | null>(null),
    [selected, setSelected] = useState<Room | null>(null),
    [form, setForm] = useState<Form>(empty),
    [menu, setMenu] = useState<string | null>(null);
  const [menuPosition, setMenuPosition] = useState({ x: 0, y: 0, above: false });
  useBamNgoai(!!menu, ".cn-menu-wrap,.phong-menu-noi", () => setMenu(null));
  const load = useCallback(
    async (silent = false) => {
      if (!silent) setLoading(true);
      setError("");
      try {
        const p = new URLSearchParams({
          tim: query,
          homestay_id: branch,
          trang_thai: status,
          trang: String(page),
          gioi_han: "10",
        });
        setData(await api<Page>(token, "?" + p));
      } catch (e) {
        setError(e instanceof Error ? e.message : "Không tải được phòng");
      } finally {
        setLoading(false);
      }
    },
    [token, query, branch, status, page],
  );
  useEffect(() => {
    void load();
    const timer = window.setInterval(() => {
      if (!document.hidden) void load(true);
    }, 30000);
    return () => window.clearInterval(timer);
  }, [load]);
  useEffect(() => {
    void api<Options>(token, "/tuy-chon")
      .then(setOptions)
      .catch((e) => setError(e instanceof Error ? e.message : "Không tải được lựa chọn"));
  }, [token]);
  function open(mode: "create" | "edit" | "view" | "delete", room?: Room) {
    setError("");
    setSuccess("");
    setMenu(null);
    setSelected(room ?? null);
    setForm(
      room
        ? {
            mo_ta: room.mo_ta || "",
            so_gio_toi_thieu: String(room.so_gio_toi_thieu),
            cho_dat_theo_gio: room.cho_dat_theo_gio,
            cho_dat_theo_ngay: room.cho_dat_theo_ngay,
            cho_dat_theo_dem: room.cho_dat_theo_dem,
            gia_moi_gio: String(room.gia_moi_gio ?? 0),
            gia_moi_ngay: String(room.gia_moi_ngay ?? 0),
            gia_phu_thu_gio: String(room.gia_phu_thu_gio ?? 0),
            homestay_id: room.homestay_id,
            loai_phong_id: room.loai_phong_id,
            ma_phong: room.ma_phong,
            ten_phong: room.ten_phong,
            tang: room.tang === null ? "" : String(room.tang),
            trang_thai_van_hanh: room.trang_thai_van_hanh,
            gia_moi_dem: String(room.gia_moi_dem ?? 0),
          }
        : { ...empty },
    );
    setModal(mode);
    setImages([]);
    setPendingFiles([]);
    if (room && (mode === "edit" || mode === "view"))
      void api<RoomImage[]>(token, "/" + room.id + "/anh")
        .then(setImages)
        .catch(() => {});
  }
  async function uploadFiles(roomId: string, files: File[]) {
    for (const file of files) {
      const body = new FormData();
      body.append("file", file);
      const r = await fetch("/api/quan-tri/phong/" + roomId + "/anh", {
        method: "POST",
        headers: { Authorization: "Bearer " + token },
        body,
      });
      if (!r.ok) {
        const d = (await r.json().catch(() => ({}))) as { message?: string };
        throw new Error(d.message || "Không tải được ảnh " + file.name);
      }
    }
  }
  async function save(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError("");
    try {
      const payload = {
        ...form,
        so_gio_toi_thieu: Number(form.so_gio_toi_thieu),
        gia_moi_gio: Number(form.gia_moi_gio),
        gia_moi_ngay: Number(form.gia_moi_ngay),
        gia_phu_thu_gio: Number(form.gia_phu_thu_gio),
        tang: form.tang.trim() === "" ? null : Number(form.tang),
        gia_moi_dem: Number(form.gia_moi_dem),
      };
      let roomId = selected?.id;
      if (modal === "edit" && selected) await api(token, "/" + selected.id, "PUT", payload);
      else {
        const room = await api<{ id: string }>(token, "", "POST", payload);
        roomId = room.id;
      }
      if (roomId && pendingFiles.length) await uploadFiles(roomId, pendingFiles);
      setModal(null);
      setPendingFiles([]);
      setSuccess("Đã lưu phòng và ảnh");
      await load();
    } catch (e) {
      setError(
        (e instanceof Error ? e.message : "Không lưu được phòng") +
          " — Nếu phòng đã được tạo, hãy mở Chỉnh sửa để tiếp tục tải ảnh.",
      );
    } finally {
      setBusy(false);
    }
  }
  async function remove() {
    if (!selected) return;
    setBusy(true);
    setError("");
    try {
      await api(token, "/" + selected.id, "DELETE");
      setModal(null);
      setSuccess("Đã xóa phòng");
      if (data?.du_lieu.length === 1 && page > 1) setPage(page - 1);
      else await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không xóa được phòng");
    } finally {
      setBusy(false);
    }
  }
  async function coverImage(imageId: string) {
    if (!selected) return;
    setBusy(true);
    setError("");
    try {
      await api(token, "/" + selected.id + "/anh/" + imageId + "/dai-dien", "PUT");
      setImages(await api<RoomImage[]>(token, "/" + selected.id + "/anh"));
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không đặt được ảnh đại diện");
    } finally {
      setBusy(false);
    }
  }
  async function deleteImage(imageId: string) {
    if (!selected) return;
    setBusy(true);
    try {
      await api(token, "/" + selected.id + "/anh/" + imageId, "DELETE");
      setImages((current) => current.filter((x) => x.id !== imageId));
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không xóa được ảnh");
    } finally {
      setBusy(false);
    }
  }
  const total = Math.max(1, Math.ceil((data?.tong_so ?? 0) / 10));
  return (
    <section className="cn-page">
      <div className="cn-panel">
        <div className="cn-toolbar">
          <form
            className="cn-filters cn-filters-compact"
            onSubmit={(e) => {
              e.preventDefault();
              setPage(1);
              setQuery(filter);
            }}
          >
            <input
              aria-label="Tìm phòng, loại phòng"
              placeholder="Mã phòng, tên phòng..."
              value={filter}
              onChange={(e) => setFilter(e.target.value)}
              maxLength={150}
            />
            <select
              aria-label="Chi nhánh"
              value={branch}
              onChange={(e) => {
                setBranch(e.target.value);
                setPage(1);
              }}
            >
              <option value="">Tất cả chi nhánh</option>
              {options.chi_nhanh.map((x) => (
                <option key={x.id} value={x.id}>
                  {x.ten_homestay}
                </option>
              ))}
            </select>
            <select
              aria-label="Trạng thái"
              value={status}
              onChange={(e) => {
                setStatus(e.target.value);
                setPage(1);
              }}
            >
              <option value="">Tất cả trạng thái</option>
              {states.map((x) => (
                <option key={x} value={x}>
                  {tenTrangThai(x)}
                </option>
              ))}
            </select>
            <button type="submit">Tìm kiếm</button>
            <button
              type="button"
              className="cn-light"
              onClick={() => {
                setFilter("");
                setQuery("");
                setBranch("");
                setStatus("");
                setPage(1);
              }}
            >
              Đặt lại
            </button>
          </form>
          <button className="cn-primary cn-add-button" onClick={() => open("create")}>
            ＋ Thêm phòng
          </button>
        </div>
        {success && <p className="cn-success">{success}</p>}
        {error && !modal && (
          <p className="cn-error" role="alert">
            {error}
          </p>
        )}
        <div className="cn-table-wrap">
          <table className="cn-table">
            <thead>
              <tr>
                <th>Phòng</th>
                <th>Chi nhánh</th>
                <th>Loại phòng</th>
                <th>Giá giờ đầu</th>
                <th>Giá/ngày</th>
                <th>Giá/đêm</th>
                <th>Tầng</th>
                <th>Trạng thái</th>
                <th aria-label="Tùy chọn" />
              </tr>
            </thead>
            <tbody>
              {loading ? (
                <tr>
                  <td colSpan={9}>Đang tải...</td>
                </tr>
              ) : data?.du_lieu.length ? (
                data.du_lieu.map((x) => (
                  <tr
                    key={x.id}
                    className="cn-clickable-row"
                    onClick={(e) => {
                      if ((e.target as HTMLElement).closest("button,.cn-menu-wrap")) return;
                      positionView(e.currentTarget);
                      open("view", x);
                    }}
                  >
                    <td>
                      <div className="cn-name">
                        {x.anh_dai_dien ? (
                          <button
                            type="button"
                            className="cn-photo-open"
                            aria-label={"Xem ảnh " + x.ten_phong}
                            onClick={(e) => {
                              e.stopPropagation();
                              setViewImage({ url: x.anh_dai_dien!, title: x.ten_phong });
                            }}
                          >
                            <img
                              className="cn-room-thumb"
                              src={x.anh_dai_dien}
                              alt={x.ten_phong}
                              loading="lazy"
                            />
                          </button>
                        ) : (
                          <span className="cn-branch-icon cn-room-thumb">▤</span>
                        )}
                        <div>
                          <strong>{x.ten_phong}</strong>
                          <small>{x.ma_phong}</small>
                        </div>
                      </div>
                    </td>
                    <td>{x.ten_homestay}</td>
                    <td>{x.ten_loai}</td>
                    <td>
                      {Number(x.gia_moi_gio || 0).toLocaleString("vi-VN")} ₫
                      <small>{x.so_gio_toi_thieu} giờ đầu</small>
                    </td>
                    <td>{Number(x.gia_moi_ngay || 0).toLocaleString("vi-VN")} ₫</td>
                    <td>{Number(x.gia_moi_dem).toLocaleString("vi-VN")} ₫</td>
                    <td>{x.tang ?? "—"}</td>
                    <td onClick={(e) => e.stopPropagation()}>
                      <select
                        className="phong-status-select"
                        style={{
                          backgroundColor:
                            mauPhong[x.trang_thai_hien_thi || x.trang_thai_van_hanh] || "#d6c5f4",
                          color: chuTrenMau(
                            mauPhong[x.trang_thai_hien_thi || x.trang_thai_van_hanh] || "#d6c5f4",
                          ),
                        }}
                        disabled={busy}
                        aria-label={"Trạng thái phòng " + x.ten_phong}
                        value={x.trang_thai_hien_thi || x.trang_thai_van_hanh}
                        onChange={async (e) => {
                          const state = e.target.value;
                          setBusy(true);
                          try {
                            await api(token, "/" + x.id + "/trang-thai", "PATCH", {
                              trang_thai: state,
                            });
                            await load();
                          } catch (err) {
                            setError(
                              err instanceof Error ? err.message : "Không cập nhật được trạng thái",
                            );
                          } finally {
                            setBusy(false);
                          }
                        }}
                      >
                        {[
                          ...new Set([...states, x.trang_thai_hien_thi || x.trang_thai_van_hanh]),
                        ].map((n) => (
                          <option key={n} value={n}>
                            {tenTrangThai(n)}
                          </option>
                        ))}
                      </select>
                    </td>
                    <td className="cn-menu-cell">
                      <div className="cn-menu-wrap">
                        <button
                          className="cn-menu-trigger"
                          aria-label={"Tùy chọn " + x.ten_phong}
                          aria-expanded={menu === x.id}
                          onClick={(e) => {
                            const bounds = e.currentTarget.getBoundingClientRect();
                            const row = e.currentTarget.closest("tr");
                            const above =
                              !row?.nextElementSibling || innerHeight - bounds.bottom < 120;
                            setMenuPosition({
                              x: innerWidth - bounds.right,
                              y: above ? bounds.top - 5 : bounds.bottom + 5,
                              above,
                            });
                            setMenu(menu === x.id ? null : x.id);
                          }}
                        >
                          <span className="cn-dots">
                            <i />
                            <i />
                            <i />
                          </span>
                        </button>
                        {menu === x.id &&
                          createPortal(
                            <div
                              className="cn-menu phong-menu-noi"
                              role="menu"
                              style={{
                                position: "fixed",
                                right: menuPosition.x,
                                top: menuPosition.y,
                                transform: menuPosition.above ? "translateY(-100%)" : undefined,
                                zIndex: 1100,
                              }}
                            >
                              <button onClick={() => open("edit", x)}>
                                <span className="cn-menu-icon">✎</span>Chỉnh sửa
                              </button>
                              <button className="cn-danger-text" onClick={() => open("delete", x)}>
                                <span className="cn-menu-icon">▤</span>Xóa
                              </button>
                            </div>,
                            document.body,
                          )}
                      </div>
                    </td>
                  </tr>
                ))
              ) : (
                <tr>
                  <td colSpan={9} className="cn-empty">
                    Chưa có phòng phù hợp.
                  </td>
                </tr>
              )}
            </tbody>
          </table>
        </div>
        <div className="cn-pagination">
          <div>
            <button disabled={page === 1 || loading} onClick={() => setPage(page - 1)}>
              ‹ Trước
            </button>
            <span>
              {page} / {total}
            </span>
            <button disabled={page >= total || loading} onClick={() => setPage(page + 1)}>
              Sau ›
            </button>
          </div>
        </div>
      </div>
      {modal && (
        <div
          className={modal === "view" ? "cn-view-layer" : "cn-backdrop"}
          onMouseDown={(e) => {
            if (e.target === e.currentTarget && !busy) setModal(null);
          }}
        >
          <div
            className={modal === "view" ? "cn-dialog cn-view-popover" : "cn-dialog"}
            style={modal === "view" ? viewPosition : undefined}
            role="dialog"
            aria-modal="true"
            aria-label="Thông tin phòng"
          >
            <div className="cn-dialog-header">
              <h3>
                {modal === "create"
                  ? "Thêm phòng"
                  : modal === "edit"
                    ? "Chỉnh sửa phòng"
                    : modal === "delete"
                      ? "Xóa phòng"
                      : "Chi tiết phòng"}
              </h3>
              <button
                className="cn-close"
                aria-label="Đóng"
                onClick={() => {
                  if (!busy) setModal(null);
                }}
              >
                ×
              </button>
            </div>
            {error && <p className="cn-error">{error}</p>}
            {modal === "delete" ? (
              <div className="cn-confirm">
                <p>
                  Xóa phòng <strong>{selected?.ten_phong}</strong>? Phòng có đơn đặt liên quan có
                  thể không xóa được.
                </p>
                <div className="cn-form-actions">
                  <button className="cn-light" onClick={() => setModal(null)}>
                    Hủy
                  </button>
                  <button className="cn-danger" disabled={busy} onClick={() => void remove()}>
                    Xóa phòng
                  </button>
                </div>
              </div>
            ) : modal === "view" && selected ? (
              <div className="cn-details">
                {(
                  [
                    ["Mã phòng", selected.ma_phong],
                    ["Tên phòng", selected.ten_phong],
                    ["Mô tả", selected.mo_ta || "—"],
                    ["Chi nhánh", selected.ten_homestay],
                    ["Loại phòng", selected.ten_loai],
                    ["Tầng", String(selected.tang ?? "—")],
                    [
                      "Trạng thái",
                      tenTrangThai(selected.trang_thai_hien_thi || selected.trang_thai_van_hanh),
                    ],
                    ["Số giờ tối thiểu", selected.so_gio_toi_thieu + " giờ"],
                    [
                      "Giá " + selected.so_gio_toi_thieu + " giờ đầu",
                      Number(selected.gia_moi_gio || 0).toLocaleString("vi-VN") + " ₫",
                    ],
                    [
                      "Phụ thu/giờ",
                      Number(selected.gia_phu_thu_gio || 0).toLocaleString("vi-VN") + " ₫",
                    ],
                    [
                      "Giá mỗi ngày",
                      Number(selected.gia_moi_ngay || 0).toLocaleString("vi-VN") + " ₫",
                    ],
                    ["Giá mỗi đêm", Number(selected.gia_moi_dem).toLocaleString("vi-VN") + " ₫"],
                  ] as [string, string][]
                ).map(([k, v]) => (
                  <div key={k}>
                    <span>{k}</span>
                    <strong>{v}</strong>
                  </div>
                ))}
                <div className="cn-room-images">
                  {images.map((img) => (
                    <img
                      key={img.id}
                      src={img.url || undefined}
                      alt="Ảnh phòng"
                      loading="lazy"
                      onClick={() => {
                        if (img.url) setViewImage({ url: img.url, title: selected.ten_phong });
                      }}
                    />
                  ))}
                </div>
                <div className="cn-form-actions">
                  <button className="cn-primary" onClick={() => open("edit", selected)}>
                    Chỉnh sửa
                  </button>
                </div>
              </div>
            ) : (
              <form className="cn-form" onSubmit={(e) => void save(e)}>
                <div className="cn-field">
                  <label>Chi nhánh *</label>
                  <select
                    required
                    value={form.homestay_id}
                    onChange={(e) =>
                      setForm({ ...form, homestay_id: e.target.value, loai_phong_id: "" })
                    }
                  >
                    <option value="">Chọn chi nhánh</option>
                    {options.chi_nhanh.map((x) => (
                      <option key={x.id} value={x.id}>
                        {x.ten_homestay}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="cn-field">
                  <label>Loại phòng *</label>
                  <select
                    required
                    value={form.loai_phong_id}
                    onChange={(e) => setForm({ ...form, loai_phong_id: e.target.value })}
                  >
                    <option value="">Chọn loại phòng</option>
                    {options.loai_phong
                      .filter((x) => x.homestay_id === form.homestay_id)
                      .map((x) => (
                        <option key={x.id} value={x.id}>
                          {x.ten_loai}
                        </option>
                      ))}
                  </select>
                </div>
                <div className="cn-form-grid">
                  <div className="cn-field">
                    <label>Mã phòng *</label>
                    <input
                      required
                      maxLength={50}
                      value={form.ma_phong}
                      onChange={(e) => setForm({ ...form, ma_phong: e.target.value })}
                    />
                  </div>
                  <div className="cn-field">
                    <label>Tên phòng *</label>
                    <input
                      required
                      maxLength={150}
                      value={form.ten_phong}
                      onChange={(e) => setForm({ ...form, ten_phong: e.target.value })}
                    />
                  </div>
                </div>
                <div className="cn-form-grid">
                  <div className="cn-field">
                    <label>Tầng</label>
                    <input
                      type="number"
                      min={-20}
                      max={300}
                      value={form.tang}
                      onChange={(e) => setForm({ ...form, tang: e.target.value })}
                    />
                  </div>
                  <div className="cn-field">
                    <label>Trạng thái</label>
                    <select
                      value={form.trang_thai_van_hanh}
                      onChange={(e) => setForm({ ...form, trang_thai_van_hanh: e.target.value })}
                    >
                      {states.map((x) => (
                        <option key={x} value={x}>
                          {tenTrangThai(x)}
                        </option>
                      ))}
                    </select>
                  </div>
                </div>
                <div className="cn-field">
                  <label>Số giờ tối thiểu *</label>
                  <input
                    type="number"
                    required
                    min="1"
                    max="744"
                    step="1"
                    value={form.so_gio_toi_thieu}
                    onChange={(e) => setForm({ ...form, so_gio_toi_thieu: e.target.value })}
                  />
                </div>

                {(
                  [
                    ["gia_moi_gio", `Giá ${form.so_gio_toi_thieu || "X"} giờ đầu`],
                    ["gia_phu_thu_gio", "Phụ thu mỗi giờ"],
                    ["gia_moi_ngay", "Giá mỗi ngày"],
                    ["gia_moi_dem", "Giá mỗi đêm"],
                  ] as [
                    keyof Pick<
                      Form,
                      "gia_moi_gio" | "gia_phu_thu_gio" | "gia_moi_ngay" | "gia_moi_dem"
                    >,
                    string,
                  ][]
                ).map(([key, label]) => (
                  <div
                    className="cn-field cn-price-field"
                    style={{
                      display: "grid",
                      gridTemplateColumns:
                        key === "gia_phu_thu_gio" ? "1fr" : "minmax(108px, 1fr) minmax(0, 1fr)",
                      alignItems: "center",
                      gap: 10,
                    }}
                    key={key}
                  >
                    {key !== "gia_phu_thu_gio" &&
                      (() => {
                        const flag =
                          key === "gia_moi_gio"
                            ? "cho_dat_theo_gio"
                            : key === "gia_moi_ngay"
                              ? "cho_dat_theo_ngay"
                              : "cho_dat_theo_dem";
                        return (
                          <label style={{ display: "flex", alignItems: "center", gap: 6 }}>
                            <input
                              style={{ width: 18, minWidth: 18, height: 18, padding: 0 }}
                              type="checkbox"
                              checked={form[flag]}
                              onChange={(e) => setForm({ ...form, [flag]: e.target.checked })}
                            />{" "}
                            Mở bán{" "}
                            {key === "gia_moi_gio"
                              ? "theo giờ"
                              : key === "gia_moi_ngay"
                                ? "theo ngày"
                                : "qua đêm"}
                          </label>
                        );
                      })()}
                    <div className="cn-field">
                      <label>{label} (VND)</label>
                      <NhapTien
                        required
                        value={form[key]}
                        onValueChange={(v) => setForm({ ...form, [key]: v })}
                      />
                    </div>
                  </div>
                ))}
                <div className="cn-field">
                  <label htmlFor="phong-mo-ta">Mô tả phòng</label>
                  <textarea
                    id="phong-mo-ta"
                    rows={3}
                    maxLength={5000}
                    value={form.mo_ta}
                    onChange={(e) => setForm({ ...form, mo_ta: e.target.value })}
                  />
                </div>
                <div className="cn-field">
                  <label>Ảnh phòng</label>
                  <input
                    aria-label="Ảnh phòng"
                    type="file"
                    accept="image/jpeg,image/png,image/webp"
                    multiple
                    onChange={(e) => {
                      const incoming = Array.from(e.target.files || []);
                      if (incoming.some((x) => x.size > 5 * 1024 * 1024)) {
                        setError("Mỗi ảnh phải nhỏ hơn 5 MB");
                        return;
                      }
                      setError("");
                      setPendingFiles(incoming);
                    }}
                  />
                  <div className="cn-room-images">
                    {pendingFiles.map((file, i) => (
                      <div key={file.name + i}>
                        <img
                          src={previews[i]}
                          alt={file.name}
                          onClick={() => setViewImage({ url: previews[i], title: file.name })}
                        />
                      </div>
                    ))}
                    {images.map((img) => (
                      <div key={img.id}>
                        {img.url && (
                          <img
                            src={img.url}
                            alt="Ảnh phòng"
                            loading="lazy"
                            onClick={() =>
                              setViewImage({
                                url: img.url!,
                                title: selected?.ten_phong || "Ảnh phòng",
                              })
                            }
                          />
                        )}
                        <div className="cn-image-actions">
                          <button
                            type="button"
                            className="cn-light"
                            disabled={busy || img.la_anh_dai_dien}
                            onClick={() => void coverImage(img.id)}
                          >
                            {img.la_anh_dai_dien ? "Đại diện" : "Đặt đại diện"}
                          </button>
                          <button
                            type="button"
                            className="cn-light"
                            disabled={busy}
                            onClick={() => void deleteImage(img.id)}
                          >
                            Xóa
                          </button>
                        </div>
                      </div>
                    ))}
                  </div>
                </div>
                <div className="cn-form-actions">
                  <button type="button" className="cn-light" onClick={() => setModal(null)}>
                    Hủy
                  </button>
                  <button className="cn-primary" disabled={busy}>
                    {busy ? "Đang lưu..." : "Lưu phòng"}
                  </button>
                </div>
              </form>
            )}
          </div>
        </div>
      )}
      {viewImage && (
        <AnhPhongNoi
          url={viewImage.url}
          title={viewImage.title}
          onClose={() => setViewImage(null)}
        />
      )}
    </section>
  );
}
