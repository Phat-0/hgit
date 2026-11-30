import HopThoaiKhach from "../khach-hang/HopThoaiKhach";
import { useState } from "react";
import { qlApi, luc } from "../khach-hang/api";
import "./ve-sinh.css";
export type ViecVeSinh = {
  id: string;
  ma_phong: string;
  ten_phong?: string | null;
  homestay_id: string;
  ten_homestay: string;
  tra_phong_luc: string;
  trang_thai: string;
  trang_thai_don?: string;
  co_the_hoan_thanh?: boolean;
  hoan_thanh_luc?: string;
};
export const quaHan = (v: ViecVeSinh, now = Date.now()) =>
  v.trang_thai !== "Hoàn thành" &&
  v.trang_thai !== "Đã hủy" &&
  Number.isFinite(Date.parse(v.tra_phong_luc)) &&
  now - Date.parse(v.tra_phong_luc) > 30 * 60000;
export default function TheVeSinh({
  viec,
  token,
  now,
  onDone,
}: {
  viec: ViecVeSinh;
  token: string;
  now: number;
  onDone: () => void | Promise<void>;
}) {
  const [confirm, setConfirm] = useState(false);
  const [busy, setBusy] = useState(false),
    [error, setError] = useState("");
  if (viec.trang_thai === "Đã hủy") return null;
  const roomLabel = viec.ten_phong && viec.ten_phong !== viec.ma_phong
    ? `${viec.ma_phong} · ${viec.ten_phong}`
    : viec.ma_phong;
  const done = viec.trang_thai === "Hoàn thành";
  async function finish() {
    if (busy) return;
    setBusy(true);
    setError("");
    try {
      await qlApi(token, "ve-sinh/" + viec.id, "PUT", {
        hanh_dong: "hoan-thanh",
      });
      setConfirm(false);
      await onDone();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  return (
    <article
      className={"vs-card" + (quaHan(viec, now) ? " vs-overdue" : "") + (done ? " vs-done" : "")}
    >
      <div>
        <strong>{roomLabel}</strong>
        {quaHan(viec, now) && (
          <span
            role="img"
            aria-label="Quá 30 phút chưa hoàn thành"
            title="Quá 30 phút sau checkout"
          >
            ⚠
          </span>
        )}
      </div>
      <small>{viec.ten_homestay}</small>
      <time>Out · {luc(viec.tra_phong_luc)}</time>
      {!done && (
        <button
          type="button"
          disabled={busy || !viec.co_the_hoan_thanh}
          title={!viec.co_the_hoan_thanh ? "Chưa đến giờ checkout" : undefined}
          onClick={() => setConfirm(true)}
        >
          {busy ? "Đang xác nhận…" : "Xác nhận đã hoàn thành"}
        </button>
      )}
      {error && <p role="alert">{error}</p>}
      {confirm && (
        <HopThoaiKhach
          narrow
          title="Xác nhận hoàn thành"
          busy={busy}
          onClose={() => {
            setConfirm(false);
            setError("");
          }}
        >
          <p>
            Phòng <strong>{roomLabel}</strong> đã hoàn thành vệ sinh?
          </p>
          {error && <p role="alert">{error}</p>}
          <div className="ql-actions">
            <button type="button" disabled={busy} onClick={() => setConfirm(false)}>
              Quay lại
            </button>
            <button
              type="button"
              className="ql-primary"
              disabled={busy}
              onClick={() => void finish()}
            >
              {busy ? "Đang xác nhận…" : "Xác nhận hoàn thành"}
            </button>
          </div>
        </HopThoaiKhach>
      )}
    </article>
  );
}
