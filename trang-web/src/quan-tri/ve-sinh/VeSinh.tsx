import { useEffect, useState } from "react";
import { qlApi } from "../khach-hang/api";
import TheVeSinh, { quaHan, type ViecVeSinh } from "./TheVeSinh";
import "../khach-hang/quan-ly.css";
export default function VeSinh({ token }: { token: string }) {
  const [rows, setRows] = useState<ViecVeSinh[]>([]),
    [branch, setBranch] = useState(""),
    [error, setError] = useState(""),
    [loading, setLoading] = useState(true),
    [tab, setTab] = useState<"pending" | "upcoming" | "done">("pending"),
    [now, setNow] = useState(Date.now());
  async function load() {
    try {
      setRows(await qlApi(token, "ve-sinh"));
      setError("");
      setNow(Date.now());
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setLoading(false);
    }
  }
  useEffect(() => {
    void load();
    const timer = setInterval(() => {
      setNow(Date.now());
      void load();
    }, 30000);
    return () => clearInterval(timer);
  }, [token]);
  const branches = new Map(rows.map((v) => [v.homestay_id, v.ten_homestay]));
  const visible = rows
    .filter(
      (v) =>
        (!branch || v.homestay_id === branch) && v.trang_thai !== "Đã hủy" &&
        (tab === "done" ? v.trang_thai === "Hoàn thành" : v.trang_thai !== "Hoàn thành" &&
          (tab === "upcoming" ? Date.parse(v.tra_phong_luc)>now : Date.parse(v.tra_phong_luc)<=now)),
    )
    .sort((a, b) =>
      tab !== "done"
        ? Number(quaHan(b, now)) - Number(quaHan(a, now)) ||
          Date.parse(a.tra_phong_luc) - Date.parse(b.tra_phong_luc)
        : Date.parse(b.hoan_thanh_luc || b.tra_phong_luc) -
          Date.parse(a.hoan_thanh_luc || a.tra_phong_luc),
    );
  return (
    <section className="ql-page vs-page" aria-label="Vệ sinh">
      <nav className="vs-tabs">
        <select
          aria-label="Chi nhánh"
          value={branch}
          disabled={!branches.size}
          onChange={(e) => setBranch(e.target.value)}
        >
          <option value="">Tất cả chi nhánh</option>
          {[...branches].map(([id, name]) => <option key={id} value={id}>{name}</option>)}
        </select>
        {(
          [
            ["pending", "Chưa hoàn thành"],
            ["upcoming", "Sắp tới"],
            ["done", "Hoàn thành"],
          ] as const
        ).map(([value, label]) => (
          <button
            key={value}
            aria-pressed={tab === value}
            onClick={() => setTab(value)}
          >
            {label}
          </button>
        ))}
      </nav>
      {error && (
        <p role="alert" className="ql-error">
          {error}
        </p>
      )}
      <div className="vs-board" aria-busy={loading}>
        {visible.length > 0 && (
          <div className="vs-grid">
            {visible.map((v) => (
              <TheVeSinh key={v.id} viec={v} token={token} now={now} onDone={load} />
            ))}
          </div>
        )}
        {!visible.length && !error && (
          <p className="vs-empty" role="status">
            {loading ? "Đang tải công việc…" : "Chưa có công việc"}
          </p>
        )}
      </div>
    </section>
  );
}