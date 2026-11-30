import { useEffect, useRef, useState } from "react";
import { createPortal } from "react-dom";
type Mau = {
  id: string;
  tieu_de: string;
  nhom: string;
  noi_dung: string;
  homestay_id: string | null;
  hien: boolean;
};
const blank = {
  tieu_de: "",
  nhom: "Hỗ trợ",
  noi_dung: "",
  homestay_id: "",
  hien: true,
};
export async function apiCauTraLoiMau(token: string | undefined, path = "", method = "GET", body?: unknown) {
  if (!token) throw Error("Vui lòng đăng nhập lại để quản lý mẫu.");
  const response = await fetch("/api/quan-tri/cau-tra-loi-mau" + path, {
    method,
    headers: {
      Authorization: "Bearer " + token,
      ...(body !== undefined ? { "Content-Type": "application/json" } : {}),
    },
    body: body === undefined ? undefined : JSON.stringify(body),
  });
  const raw = (await response.text()).trim();
  let data;
  if (raw) {
    try {
      data = JSON.parse(raw);
    } catch {
      throw Error(`Máy chủ trả về dữ liệu mẫu không hợp lệ (HTTP ${response.status}).`);
    }
  }
  if (!response.ok) {
    const message = data?.message;
    throw Error((Array.isArray(message) ? message.join("; ") : message)
      || `Không xử lý được câu trả lời mẫu (HTTP ${response.status}).`);
  }
  if (method === "GET" && (!Array.isArray(data?.mau) || !Array.isArray(data?.chi_nhanh)))
    throw Error("Máy chủ không trả về danh sách câu trả lời mẫu hợp lệ.");
  return data;
}
export default function QuanLyCauTraLoi({
  token,
  onClose,
  initialId,
  formOnly = false,
}: {
  token: string;
  onClose: () => void;
  initialId?: string;
  formOnly?: boolean;
}) {
  const [rows, setRows] = useState<Mau[]>([]),
    [branches, setBranches] = useState<{ id: string; ten_homestay: string }[]>(
      [],
    ),
    [form, setForm] = useState({ ...blank }),
    [edit, setEdit] = useState(""),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    [search, setSearch] = useState(""),
    [branchFilter, setBranchFilter] = useState("*");
  const initialApplied = useRef(false);
  const draftOf = (m: Mau) => ({
    tieu_de: m.tieu_de,
    nhom: m.nhom,
    noi_dung: m.noi_dung,
    homestay_id: m.homestay_id || "",
    hien: m.hien,
  });
  useEffect(() => {
    if (initialId && !initialApplied.current && rows.length) {
      const m = rows.find((v) => v.id === initialId);
      if (m) {
        setEdit(m.id);
        setForm(draftOf(m));
      }
      initialApplied.current = true;
    }
  }, [initialId, rows]);
  async function load() {
    const d = await apiCauTraLoiMau(token);
    setRows(d.mau);
    setBranches(d.chi_nhanh);
  }
  useEffect(() => {
    void load().catch((e) => setError(e.message));
  }, [token]);
  async function save(e: React.FormEvent) {
    e.preventDefault();
    setBusy(true);
    setError("");
    try {
      await apiCauTraLoiMau(token, edit ? "/" + edit : "", edit ? "PUT" : "POST", {
        tieu_de: form.tieu_de,
        nhom: form.nhom,
        noi_dung: form.noi_dung,
        hien: form.hien,
        homestay_id: form.homestay_id || null,
      });
      setForm({ ...blank });
      setEdit("");
      if (formOnly) onClose();
      else await load();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  async function remove(m: Mau) {
    if (
      !window.confirm(
        "Xóa câu trả lời mẫu “" + m.tieu_de + "”? Tin đã gửi vẫn được giữ.",
      )
    )
      return;
    setBusy(true);
    try {
      await apiCauTraLoiMau(token, "/" + m.id, "DELETE");
      if (edit === m.id) {
        setEdit("");
        setForm({ ...blank });
      }
      await load();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  return createPortal(
    <div className="nv-backdrop" onClick={e=>{if(e.target===e.currentTarget&&!busy)onClose()}}>
      <section
        className="nv-dialog chat-template-dialog"
        role="dialog"
        aria-modal="true"
        aria-label="Quản lý câu trả lời mẫu"
      >
        <header>
          <h2>{formOnly ? initialId ? "Sửa câu trả lời" : "Tạo câu trả lời" : "Câu trả lời soạn sẵn"}</h2>
          <button
            aria-label="Đóng quản lý câu trả lời"
            disabled={busy}
            onClick={onClose}
          >
            ×
          </button>
        </header>
        {error && (
          <p role="alert" className="chat-error">
            {error}
          </p>
        )}
        <div className="chat-template-grid" style={formOnly ? {gridTemplateColumns:"minmax(0, 1fr)"} : undefined}>
          {!formOnly && <div>
            <input
              aria-label="Tìm mẫu quản lý"
              placeholder="Tìm tên hoặc nội dung…"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
            <label>Lọc theo chi nhánh
              <select value={branchFilter} onChange={e => setBranchFilter(e.target.value)}>
                <option value="*">Mọi chi nhánh</option>
                <option value="">Dùng chung</option>
                {branches.map(b => <option key={b.id} value={b.id}>{b.ten_homestay}</option>)}
              </select>
            </label>
            <div className="chat-template-list">
              {rows
                .filter((m) =>
                  (branchFilter === "*" || (m.homestay_id || "") === branchFilter) &&
                  (m.tieu_de + " " + m.noi_dung)
                    .toLowerCase()
                    .includes(search.toLowerCase()),
                )
                .map((m) => (
                  <article key={m.id}>
                    <strong>{m.tieu_de}</strong>
                    <small>
                      {m.homestay_id ? branches.find(b => b.id === m.homestay_id)?.ten_homestay : "Dùng chung"} · {m.hien ? "Đang dùng" : "Đã ẩn"}
                    </small>
                    <p>{m.noi_dung}</p>
                    <button
                      disabled={busy}
                      onClick={() => {
                        setEdit(m.id);
                        setForm(draftOf(m));
                      }}
                    >
                      Sửa
                    </button>
                    <button disabled={busy} onClick={() => void remove(m)}>
                      Xóa
                    </button>
                  </article>
                ))}
            </div>
          </div>}
          <form onSubmit={save}>
            {!formOnly && <h3>{edit ? "Sửa mẫu" : "Tạo mẫu"}</h3>}
            <label>
              Tên mẫu
              <input
                required
                maxLength={120}
                value={form.tieu_de}
                onChange={(e) => setForm({ ...form, tieu_de: e.target.value })}
              />
            </label>

            <label>
              Chi nhánh
              <select
                value={form.homestay_id}
                onChange={(e) =>
                  setForm({ ...form, homestay_id: e.target.value })
                }
              >
                <option value="">Dùng chung</option>
                {branches.map((b) => (
                  <option key={b.id} value={b.id}>
                    {b.ten_homestay}
                  </option>
                ))}
              </select>
            </label>
            <label>
              Nội dung
              <textarea
                required
                maxLength={4000}
                rows={6}
                value={form.noi_dung}
                onChange={(e) => setForm({ ...form, noi_dung: e.target.value })}
              />
            </label>
            <small>
              Có thể dùng {"{{ten_khach}}"} và {"{{chi_nhanh}}"}. Thiếu dữ liệu
              sẽ đưa vào ô soạn để kiểm tra.
            </small>
            <label>
              <input
                type="checkbox"
                checked={form.hien}
                onChange={(e) => setForm({ ...form, hien: e.target.checked })}
              />{" "}
              Cho phép sử dụng
            </label>
            <footer>
              {!formOnly && <button
                type="button"
                disabled={busy}
                onClick={() => {
                  setEdit("");
                  setForm({ ...blank });
                }}
              >
                Tạo mẫu khác
              </button>}
              <button disabled={busy || (!!initialId && !edit)}>{busy ? "Đang lưu…" : "Lưu mẫu"}</button>
            </footer>
          </form>
        </div>
      </section>
    </div>,
    document.body,
  );
}
