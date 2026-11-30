import { useEffect, useState, type FormEvent } from "react";
import { qlApi } from "./khach-hang/api";

const banks = {
  "970436": "Vietcombank",
  "970418": "BIDV",
  "970415": "VietinBank",
  "970405": "Agribank",
  "970422": "MB",
  "970407": "Techcombank",
  "970416": "ACB",
  "970432": "VPBank",
  "970403": "Sacombank",
  "970423": "TPBank",
  "970437": "HDBank",
  "970448": "OCB",
} as Record<string, string>;
type Branch = {
  homestay_id: string;
  ten_homestay: string;
  ngan_hang: string | null;
  ten_chu_tai_khoan: string | null;
  so_tai_khoan: string | null;
};

export default function ThanhToan({ token }: { token: string }) {
  const [rows, setRows] = useState<Branch[]>([]);
  const [open, setOpen] = useState(false);
  const [bank, setBank] = useState("");
  const [name, setName] = useState("");
  const [number, setNumber] = useState("");
  const [branches, setBranches] = useState<string[]>([]);
  const [error, setError] = useState("");
  const [busy, setBusy] = useState(false);
  useEffect(() => {
    let active = true;
    void qlApi(token, "thanh-toan")
      .then((data) => {
        if (active) setRows(data);
      })
      .catch((error) => {
        if (active) setError(error.message);
      });
    return () => {
      active = false;
    };
  }, [token]);

  function show(row?: Branch) {
    setBank(row?.ngan_hang || "");
    setName(row?.ten_chu_tai_khoan || "");
    setNumber(row?.so_tai_khoan || "");
    setBranches(row ? [row.homestay_id] : []);
    setError("");
    setOpen(true);
  }

  async function save(event: FormEvent) {
    event.preventDefault();
    if (!branches.length || busy) return;
    setBusy(true);
    setError("");
    try {
      await qlApi(token, "thanh-toan", "PUT", {
        ngan_hang: bank,
        ten_chu_tai_khoan: name,
        so_tai_khoan: number,
        chi_nhanh: branches,
      });
      setRows(await qlApi(token, "thanh-toan"));
      setOpen(false);
    } catch (error) {
      setError(error instanceof Error ? error.message : "Không lưu được cấu hình thanh toán.");
    } finally {
      setBusy(false);
    }
  }

  return (
    <section className="cn-page" aria-label="Thanh toán">
      <button
        className="cn-primary"
        type="button"
        style={{ alignSelf: "flex-start", padding: "6px 12px", minHeight: 32, fontSize: 13 }}
        onClick={() => show()}
      >
        ＋ Thêm mới
      </button>
      {!open && error && <p role="alert">{error}</p>}
      <div className="cn-table-wrap">
        <table className="cn-table">
          <thead>
            <tr>
              <th>Chi nhánh</th>
              <th>Ngân hàng</th>
              <th>Chủ tài khoản</th>
              <th>Số tài khoản</th>
              <th>Thao tác</th>
            </tr>
          </thead>
          <tbody>
            {rows.map((row) => (
              <tr key={row.homestay_id}>
                <td>{row.ten_homestay}</td>
                <td>{row.ngan_hang ? (banks[row.ngan_hang] ?? row.ngan_hang) : "Chưa cấu hình"}</td>
                <td>{row.ten_chu_tai_khoan || "—"}</td>
                <td>{row.so_tai_khoan || "—"}</td>
                <td>
                  <button type="button" onClick={() => show(row)}>
                    Cấu hình
                  </button>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {open && (
        <div className="cn-backdrop">
          <section
            className="cn-dialog"
            role="dialog"
            aria-modal="true"
            aria-label="Cấu hình thanh toán"
          >
            <header className="cn-dialog-header">
              <h3>Cấu hình thanh toán</h3>
              <button
                type="button"
                className="cn-close"
                aria-label="Đóng"
                disabled={busy}
                onClick={() => setOpen(false)}
              >
                ×
              </button>
            </header>
            <form className="cn-form" onSubmit={save}>
              {error && <p role="alert">{error}</p>}
              <label className="cn-field">
                Ngân hàng nhận chuyển khoản
                <select value={bank} onChange={(e) => setBank(e.target.value)} required>
                  <option value="">Chọn ngân hàng</option>
                  {Object.entries(banks).map(([code, label]) => (
                    <option value={code} key={code}>
                      {label}
                    </option>
                  ))}
                </select>
              </label>
              <label className="cn-field">
                Tên chủ tài khoản
                <input
                  value={name}
                  onChange={(e) => setName(e.target.value)}
                  required
                  minLength={2}
                  maxLength={70}
                />
              </label>
              <label className="cn-field">
                Số tài khoản
                <input
                  value={number}
                  onChange={(e) => setNumber(e.target.value)}
                  required
                  inputMode="numeric"
                  pattern="[0-9]{5,25}"
                />
              </label>
              <fieldset>
                <legend>Chi nhánh áp dụng</legend>
                <p>Lưu sẽ thay tài khoản nhận tiền hiện tại của các chi nhánh đã chọn.</p>
                {rows.map((row) => (
                  <label key={row.homestay_id} style={{ display: "block" }}>
                    <input
                      type="checkbox"
                      checked={branches.includes(row.homestay_id)}
                      onChange={(e) =>
                        setBranches((current) =>
                          e.target.checked
                            ? [...current, row.homestay_id]
                            : current.filter((id) => id !== row.homestay_id),
                        )
                      }
                    />
                    {row.ten_homestay}
                  </label>
                ))}
              </fieldset>
              <button className="cn-primary" disabled={busy || !branches.length}>
                Lưu thanh toán
              </button>
            </form>
          </section>
        </div>
      )}
    </section>
  );
}
