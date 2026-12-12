import { useCallback, useEffect, useState } from "react";
type Category = {
  id: string;
  homestay_id: string;
  ten_homestay: string;
  ten_loai: string;
  suc_chua: number;
  dien_tich_m2: string | null;
  so_phong: number;
};
type Branch = { id: string; ten_homestay: string };
type Form = { homestay_id: string; ten_loai: string; suc_chua: string; dien_tich_m2: string };
const blank: Form = { homestay_id: "", ten_loai: "", suc_chua: "2", dien_tich_m2: "" };
async function request<T>(token: string, url: string, method = "GET", body?: unknown): Promise<T> {
  const r = await fetch("/api/quan-tri/loai-phong" + url, {
    method,
    headers: {
      Authorization: "Bearer " + token,
      ...(body ? { "Content-Type": "application/json" } : {}),
    },
    body: body ? JSON.stringify(body) : undefined,
  });
  const d = (await r.json().catch(() => ({}))) as { message?: string | string[] };
  if (!r.ok)
    throw new Error(
      Array.isArray(d.message) ? d.message.join(", ") : d.message || "Yêu cầu thất bại",
    );
  return d as T;
}
export default function LoaiPhongPage({ token }: { token: string }) {
  const [query, setQuery] = useState("");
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
  const [branches, setBranches] = useState<Branch[]>([]),
    [items, setItems] = useState<Category[]>([]),
    [branch, setBranch] = useState(""),
    [modal, setModal] = useState<"create" | "edit" | "delete" | "view" | null>(null),
    [selected, setSelected] = useState<Category | null>(null),
    [form, setForm] = useState<Form>(blank),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    [success, setSuccess] = useState(""),
    [menu, setMenu] = useState<string | null>(null);
  const load = useCallback(async () => {
    try {
      setError("");
      setItems(await request<Category[]>(token, "?homestay_id=" + encodeURIComponent(branch)));
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không tải được loại phòng");
    }
  }, [token, branch]);
  useEffect(() => {
    void load();
  }, [load]);
  useEffect(() => {
    void fetch("/api/quan-tri/phong/tuy-chon", { headers: { Authorization: "Bearer " + token } })
      .then(async (r) => {
        if (!r.ok) throw Error("Không tải được chi nhánh");
        return r.json() as Promise<{ chi_nhanh: Branch[] }>;
      })
      .then((x) => setBranches(x.chi_nhanh))
      .catch((e) => setError(String(e)));
  }, [token]);
  function open(mode: "create" | "edit" | "delete" | "view", x?: Category) {
    setMenu(null);
    setError("");
    setSelected(x ?? null);
    setForm(
      x
        ? {
            homestay_id: x.homestay_id,
            ten_loai: x.ten_loai,
            suc_chua: String(x.suc_chua),
            dien_tich_m2: x.dien_tich_m2 ?? "",
          }
        : { ...blank, homestay_id: branch },
    );
    setModal(mode);
  }
  async function save(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError("");
    try {
      const payload = {
        ...form,
        suc_chua: Number(form.suc_chua),
        dien_tich_m2: form.dien_tich_m2 === "" ? null : Number(form.dien_tich_m2),
      };
      if (modal === "edit" && selected) await request(token, "/" + selected.id, "PUT", payload);
      else await request(token, "", "POST", payload);
      setModal(null);
      setSuccess("Đã lưu loại phòng");
      await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không lưu được");
    } finally {
      setBusy(false);
    }
  }
  async function remove() {
    if (!selected) return;
    setBusy(true);
    setError("");
    try {
      await request(token, "/" + selected.id, "DELETE");
      setModal(null);
      setSuccess("Đã xóa loại phòng");
      await load();
    } catch (e) {
      setError(e instanceof Error ? e.message : "Không thể xóa");
    } finally {
      setBusy(false);
    }
  }
  return (
    <section className="cn-page">
      <div className="cn-panel">
        <div className="cn-toolbar">
          <div className="cn-filters cn-filters-compact">
            <input
              aria-label="Tìm loại phòng"
              maxLength={150}
              placeholder="Tìm loại phòng, chi nhánh…"
              value={query}
              onChange={(e) => setQuery(e.target.value)}
            />
            <select
              aria-label="Lọc theo chi nhánh"
              value={branch}
              onChange={(e) => setBranch(e.target.value)}
            >
              <option value="">Tất cả chi nhánh</option>
              {branches.map((x) => (
                <option key={x.id} value={x.id}>
                  {x.ten_homestay}
                </option>
              ))}
            </select>
          </div>
          <button className="cn-primary cn-add-button" onClick={() => open("create")}>
            ＋ Thêm loại phòng
          </button>
        </div>
        {success && <p className="cn-success">{success}</p>}
        {error && !modal && <p className="cn-error">{error}</p>}
        <div className="cn-table-wrap">
          <table className="cn-table">
            <thead>
              <tr>
                <th>Loại phòng</th>
                <th>Chi nhánh</th>
                <th>Sức chứa</th>
                <th>Diện tích</th>
                <th>Số phòng</th>
                <th aria-label="Tùy chọn" />
              </tr>
            </thead>
            <tbody>
              {items.filter((x) =>
                (x.ten_loai + " " + x.ten_homestay)
                  .toLocaleLowerCase("vi")
                  .includes(query.toLocaleLowerCase("vi")),
              ).length ? (
                items
                  .filter((x) =>
                    (x.ten_loai + " " + x.ten_homestay)
                      .toLocaleLowerCase("vi")
                      .includes(query.toLocaleLowerCase("vi")),
                  )
                  .map((x) => (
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
                          <span className="cn-branch-icon">▤</span>
                          <div>
                            <strong>{x.ten_loai}</strong>
                          </div>
                        </div>
                      </td>
                      <td>{x.ten_homestay}</td>
                      <td>{x.suc_chua} người</td>
                      <td>{x.dien_tich_m2 ? x.dien_tich_m2 + " m²" : "—"}</td>
                      <td>{x.so_phong}</td>
                      <td className="cn-menu-cell">
                        <div className="cn-menu-wrap">
                          <button
                            className="cn-menu-trigger"
                            aria-label="Tùy chọn loại phòng"
                            onClick={() => setMenu(menu === x.id ? null : x.id)}
                          >
                            <span className="cn-dots">
                              <i />
                              <i />
                              <i />
                            </span>
                          </button>
                          {menu === x.id && (
                            <div className="cn-menu">
                              <button onClick={() => open("edit", x)}>
                                <span className="cn-menu-icon">✎</span>Chỉnh sửa
                              </button>
                              <button className="cn-danger-text" onClick={() => open("delete", x)}>
                                <span className="cn-menu-icon">▤</span>Xóa
                              </button>
                            </div>
                          )}
                        </div>
                      </td>
                    </tr>
                  ))
              ) : (
                <tr>
                  <td colSpan={6} className="cn-empty">
                    {query
                      ? "Không có loại phòng phù hợp."
                      : "Chưa có loại phòng. Nhấn “Thêm loại phòng” để tạo."}
                  </td>
                </tr>
              )}
            </tbody>
          </table>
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
            aria-label="Quản lý loại phòng"
          >
            <div className="cn-dialog-header">
              <h3>
                {modal === "create"
                  ? "Thêm loại phòng"
                  : modal === "edit"
                    ? "Sửa loại phòng"
                    : "Chi tiết loại phòng"}
              </h3>
              <button className="cn-close" onClick={() => setModal(null)}>
                ×
              </button>
            </div>
            {error && <p className="cn-error">{error}</p>}
            {modal === "view" && selected ? (
              <div className="cn-details">
                {(
                  [
                    ["Tên loại", selected.ten_loai],
                    ["Chi nhánh", selected.ten_homestay],
                    ["Sức chứa", selected.suc_chua + " người"],
                    ["Số phòng", String(selected.so_phong)],
                  ] as [string, string][]
                ).map(([k, v]) => (
                  <div key={k}>
                    <span>{k}</span>
                    <strong>{v}</strong>
                  </div>
                ))}
              </div>
            ) : modal === "delete" ? (
              <div className="cn-confirm">
                <p>
                  Xóa loại phòng <strong>{selected?.ten_loai}</strong>? Loại đã có phòng sẽ không
                  thể xóa.
                </p>
                <div className="cn-form-actions">
                  <button className="cn-light" onClick={() => setModal(null)}>
                    Hủy
                  </button>
                  <button className="cn-danger" disabled={busy} onClick={() => void remove()}>
                    Xóa
                  </button>
                </div>
              </div>
            ) : (
              <form className="cn-form" onSubmit={(e) => void save(e)}>
                <div className="cn-field">
                  <label>Thuộc chi nhánh *</label>
                  <select
                    required
                    value={form.homestay_id}
                    onChange={(e) => setForm({ ...form, homestay_id: e.target.value })}
                  >
                    <option value="">Chọn chi nhánh</option>
                    {branches.map((x) => (
                      <option key={x.id} value={x.id}>
                        {x.ten_homestay}
                      </option>
                    ))}
                  </select>
                </div>
                <div className="cn-field">
                  <label>Tên loại phòng *</label>
                  <input
                    required
                    maxLength={150}
                    value={form.ten_loai}
                    onChange={(e) => setForm({ ...form, ten_loai: e.target.value })}
                  />
                </div>
                <div className="cn-form-grid">
                  <div className="cn-field">
                    <label>Sức chứa (người) *</label>
                    <input
                      type="number"
                      min={1}
                      max={100}
                      required
                      value={form.suc_chua}
                      onChange={(e) => setForm({ ...form, suc_chua: e.target.value })}
                    />
                  </div>
                  <div className="cn-field">
                    <label>Diện tích (m²)</label>
                    <input
                      type="number"
                      step="0.01"
                      min="0.01"
                      value={form.dien_tich_m2}
                      onChange={(e) => setForm({ ...form, dien_tich_m2: e.target.value })}
                    />
                  </div>
                </div>
                <div className="cn-form-actions">
                  <button type="button" className="cn-light" onClick={() => setModal(null)}>
                    Hủy
                  </button>
                  <button className="cn-primary" disabled={busy}>
                    Lưu loại phòng
                  </button>
                </div>
              </form>
            )}
          </div>
        </div>
      )}
    </section>
  );
}
