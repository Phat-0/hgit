import { useEffect, useState } from "react";
import { createPortal } from "react-dom";
import { khachApi } from "../../dung-chung/api/khach-api";
import type { DonGioHang } from "./gio-hang";

export type DonKhach = DonGioHang & {
  tong_tien?: number | string;
  tien_da_thanh_toan?: number | string;
  hinh_thuc_dat?: string;
  combo_da_chon?: { ten_combo: string; so_luong?: number }[];
  ten_phong?: string;
  ten_homestay?: string;
  nhan_phong_luc?: string;
  trang_thai_thanh_toan?: string;
  ghi_chu?: string | null;
  co_the_sua?: boolean;
  chua_thanh_toan?: boolean;
  khach_xac_nhan_den_luc?: string | null;
  can_xac_nhan_den?: boolean;
  diem_danh_gia?: number | null;
  tien_giam?: number | string;
};

const cancelLeadTime = 15 * 60_000;

const tabs = ["Đơn đặt", "Đã hoàn thành", "Đơn hủy"] as const;
const group = (d: DonKhach) =>
  ["Đã hủy", "Hết hạn"].includes(d.trang_thai) ||
  (d.trang_thai === "Chờ xác nhận" &&
    d.het_han_giu_cho != null &&
    Date.parse(d.het_han_giu_cho) <= Date.now())
    ? 2
    : d.da_tra_phong_luc || d.trang_thai === "Đã trả phòng"
      ? 1
      : 0;
const date = (value?: string) =>
  value ? new Date(value).toLocaleString("vi-VN", { timeZone: "Asia/Ho_Chi_Minh" }) : "—";
const cardTime = new Intl.DateTimeFormat("vi-VN", {
  timeZone: "Asia/Ho_Chi_Minh",
  day: "2-digit",
  month: "2-digit",
  hour: "2-digit",
  minute: "2-digit",
});
const shortTime = (value?: string) =>
  value && Number.isFinite(Date.parse(value)) ? cardTime.format(new Date(value)) : "—";
const money = (value?: string | number) =>
  value == null ? "—" : Number(value).toLocaleString("vi-VN") + " ₫";

type PaymentQr = {
  anh_png: string;
  so_tien: number;
  ten_chu_tai_khoan: string;
  so_tai_khoan: string;
  noi_dung: string;
};

function BookingPaymentQr({ code, token, branch }: { code: string; token: string; branch?: string }) {
  const [qr, setQr] = useState<PaymentQr | null>(null);
  const [status, setStatus] = useState("Đang tải mã QR…");

  useEffect(() => {
    let active = true;
    setQr(null);
    setStatus("Đang tải mã QR…");
    void khachApi<PaymentQr | null>(
      "/don-cua-toi/" + encodeURIComponent(code) + "/qr-thanh-toan",
      "GET",
      undefined,
      token,
    ).then((result) => {
      if (!active) return;
      setQr(result);
      setStatus(result ? "" : "Chi nhánh chưa có mã QR cho đơn này.");
    }).catch(() => {
      if (active) setStatus("Chưa tải được mã QR chuyển khoản.");
    });
    return () => { active = false; };
  }, [code, token]);

  return (
    <section aria-label="QR chuyển khoản">
      <h4>QR chuyển khoản{branch ? " · " + branch : ""}</h4>
      {qr ? (
        <>
          <img src={qr.anh_png} alt="Mã QR chuyển khoản" width={180} height={180} />
          <p>{money(qr.so_tien)} · {qr.ten_chu_tai_khoan} · {qr.so_tai_khoan}</p>
          <p>{qr.noi_dung}</p>
        </>
      ) : <p role="status">{status}</p>}
    </section>
  );
}

export default function GioHangKhach({
  orders,
  target,
  token,
  error,
  busy,
  onArrival,
  onChanged,
  onNotice,
}: {
  orders: DonKhach[];
  target: string;
  token: string;
  error: string;
  busy: string;
  onArrival: (code: string) => void;
  onNotice: (text: string) => void;

  onChanged: (code: string, data: Partial<DonKhach>) => void;
}) {
  const [review, setReview] = useState<{ code: string; stars: number; message: string } | null>(
    null,
  );
  const [reviewBusy, setReviewBusy] = useState(false);
  const [reviewed, setReviewed] = useState<Record<string, number>>({});
  async function saveReview() {
    if (!review || !review.stars || reviewBusy) return;
    setReviewBusy(true);
    try {
      await khachApi(
        "/don-cua-toi/" + encodeURIComponent(review.code) + "/danh-gia",
        "POST",
        { so_sao: review.stars, noi_dung: review.message },
        token,
      );
      setReviewed((values) => ({ ...values, [review.code]: review.stars }));
      setReview(null);
      onNotice("Đã gửi đánh giá");
    } catch (e) {
      onNotice((e as Error).message);
    } finally {
      setReviewBusy(false);
    }
  }
  const [tab, setTab] = useState(0);
  const [page, setPage] = useState(0);
  const [detail, setDetail] = useState(target);
  const [saving, setSaving] = useState(false);
  const [now, setNow] = useState(Date.now);
  const [cancelTarget, setCancelTarget] = useState<DonKhach | null>(null);
  const [visibleError, setVisibleError] = useState("");
  useEffect(() => {
    setVisibleError(error);
    if (!error) return;
    const timer = window.setTimeout(() => setVisibleError(""), 2600);
    return () => window.clearTimeout(timer);
  }, [error]);
  const order = orders.find((d) => d.ma_dat_phong === detail);
  const checkIn = Date.parse(order?.nhan_phong_luc || "");
  const cutoff = checkIn - cancelLeadTime;
  const canCancel = !!(order?.co_the_sua && order.chua_thanh_toan && now < cutoff);
  useEffect(() => {
    const current = Date.now();
    setNow(current);
    if (!(cutoff > current)) return;
    const timer = window.setTimeout(
      () => setNow(Date.now()),
      Math.min(cutoff - current, 2147483647),
    );
    return () => window.clearTimeout(timer);
  }, [cutoff]);
  useEffect(() => {
    setDetail(target);
  }, [target]);
  const rows = orders.filter((d) => group(d) === tab);
  const pages = Math.max(1, Math.ceil(rows.length / 6));
  const currentPage = Math.min(page, pages - 1);
  const status = (d: DonKhach) =>
    d.trang_thai === "Chờ xác nhận"
      ? group(d) === 2
        ? "Hết hạn"
        : "Chưa được xác nhận"
      : d.trang_thai;

  async function cancel(d: DonKhach) {
    if (saving) return;
    if (Date.now() >= Date.parse(d.nhan_phong_luc || "") - cancelLeadTime) {
      setCancelTarget(null);
      setNow(Date.now());
      onNotice("Đã hết thời hạn hủy đơn.");
      return;
    }
    setCancelTarget(null);
    setSaving(true);
    try {
      const changed = await khachApi<Partial<DonKhach>>(
        "/don-cua-toi/" + encodeURIComponent(d.ma_dat_phong),
        "PATCH",
        { huy: true },
        token,
      );
      onChanged(d.ma_dat_phong, { ...changed, co_the_sua: false, can_xac_nhan_den: false });
      setTab(2);
      setPage(0);
      onNotice("Đã hủy đơn");
    } catch (e) {
      onNotice((e as Error).message);
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="kh-history kh-cart">
      {review &&
        createPortal(
          <div
            className="kh-order-confirm-shade"
            onClick={(e) => {
              if (e.target === e.currentTarget && !reviewBusy) setReview(null);
            }}
          >
            <section
              className="kh-order-confirm kh-review-dialog"
              role="dialog"
              aria-modal="true"
              aria-label="Đánh giá đơn"
              onKeyDown={(e) => {
                if (e.key === "Escape" && !reviewBusy) {
                  e.stopPropagation();
                  setReview(null);
                }
              }}
            >
              <h2>Đánh giá kỳ nghỉ</h2>
              <div className="kh-review-stars" role="group" aria-label="Chọn số sao">
                {[1, 2, 3, 4, 5].map((stars) => (
                  <button
                    key={stars}
                    type="button"
                    autoFocus={stars === 1}
                    disabled={reviewBusy}
                    data-filled={stars <= review.stars}
                    aria-label={stars + " sao"}
                    aria-pressed={stars === review.stars}
                    onClick={() => setReview({ ...review, stars })}
                  >
                    {stars <= review.stars ? "★" : "☆"}
                  </button>
                ))}
              </div>
              <textarea
                aria-label="Nội dung đánh giá"
                placeholder="Để lại nhận xét"
                maxLength={2000}
                rows={3}
                disabled={reviewBusy}
                value={review.message}
                onChange={(e) => setReview({ ...review, message: e.target.value })}
              />
              <div>
                <button type="button" disabled={reviewBusy} onClick={() => setReview(null)}>
                  Đóng
                </button>
                <button
                  type="button"
                  disabled={!review.stars || reviewBusy}
                  onClick={() => void saveReview()}
                >
                  Gửi đánh giá
                </button>
              </div>
            </section>
          </div>,
          document.body,
        )}
      {visibleError &&
        createPortal(
          <div role="status" className="kh-order-toast">
            {visibleError}
          </div>,
          document.body,
        )}
      {cancelTarget &&
        createPortal(
          <div
            className="kh-order-confirm-shade"
            onClick={(e) => {
              if (e.target === e.currentTarget) setCancelTarget(null);
            }}
          >
            <section
              className="kh-order-confirm"
              role="alertdialog"
              aria-modal="true"
              aria-label="Xác nhận hủy đơn"
              onKeyDown={(e) => {
                if (e.key === "Escape") {
                  e.stopPropagation();
                  setCancelTarget(null);
                }
              }}
            >
              <div>
                <button type="button" autoFocus onClick={() => setCancelTarget(null)}>
                  Giữ đơn
                </button>
                <button type="button" onClick={() => void cancel(cancelTarget)}>
                  Xác nhận hủy
                </button>
              </div>
            </section>
          </div>,
          document.body,
        )}
      {order ? (
        <>
          <button
            type="button"
            className="kh-cart-back"
            disabled={saving}
            onClick={() => {
              setTab(group(order));
              setPage(0);
              setDetail("");
            }}
          >
            ← Danh sách đơn
          </button>
          <article className="kh-cart-detail">
            <div className="kh-cart-card-head">
              <strong>{order.ten_phong || order.ma_dat_phong}</strong>
              <span className="kh-cart-status">{status(order)}</span>
            </div>
            <small>
              {order.ma_dat_phong} · {order.ten_homestay || "Charmy Homestay"}
            </small>
            <dl>
              <div>
                <dt>Nhận phòng</dt>
                <dd>{date(order.nhan_phong_luc)}</dd>
              </div>
              <div>
                <dt>Trả phòng</dt>
                <dd>{date(order.tra_phong_luc)}</dd>
              </div>
              <div>
                <dt>Thanh toán</dt>
                <dd>{order.trang_thai_thanh_toan || "Chưa thanh toán"}</dd>
              </div>
              {!!order.combo_da_chon?.length && (
                <div>
                  <dt>Combo đã dùng</dt>
                  <dd>
                    {order.combo_da_chon.map((combo, index) => (
                      <span key={index} style={{ display: "block" }}>
                        {combo.ten_combo} ×{combo.so_luong ?? 1}
                      </span>
                    ))}
                  </dd>
                </div>
              )}
              {Number(order.tien_giam) > 0 && (
                <div>
                  <dt>Đã giảm</dt>
                  <dd>{money(order.tien_giam)}</dd>
                </div>
              )}
              <div>
                <dt>Tổng tiền</dt>
                <dd>{money(order.tong_tien)}</dd>
              </div>
            </dl>
            {token && group(order) === 0 &&
              ["Đã xác nhận", "Đã nhận phòng"].includes(order.trang_thai) &&
              order.trang_thai_thanh_toan !== "Đủ" &&
              Number(order.tong_tien) > Number(order.tien_da_thanh_toan ?? 0) && (
                <BookingPaymentQr
                  key={JSON.stringify([order.ma_dat_phong, order.tong_tien, order.tien_da_thanh_toan, order.ten_homestay])}
                  code={order.ma_dat_phong}
                  token={token}
                  branch={order.ten_homestay}
                />
              )}
            <p className="kh-cart-note">{order.ghi_chu || "Chưa có ghi chú"}</p>
            <div className="kh-cart-actions">
              {order.khach_xac_nhan_den_luc ? (
                <span>Đã đến nhận phòng</span>
              ) : (
                order.can_xac_nhan_den &&
                token && (
                  <button
                    type="button"
                    disabled={!!busy}
                    onClick={() => onArrival(order.ma_dat_phong)}
                  >
                    Báo đã đến nhận phòng
                  </button>
                )
              )}
              {token && group(order) === 0 && (
                <div className="kh-cart-cancel-wrap">
                  <button
                    className="kh-cart-cancel"
                    type="button"
                    aria-describedby="kh-cart-cancel-hint"
                    disabled={saving || !canCancel}
                    onClick={() => setCancelTarget(order)}
                  >
                    {saving ? "Đang hủy…" : "Hủy đơn"}
                  </button>
                  <p id="kh-cart-cancel-hint" className="kh-cart-cancel-hint">
                    Được hủy trước giờ check-in 15 phút.
                  </p>
                </div>
              )}
            </div>
          </article>
        </>
      ) : (
        <>
          <div className="kh-book-tabs" aria-label="Lọc đơn trong giỏ hàng">
            {tabs.map((label, i) => (
              <button
                type="button"
                key={label}
                className={tab === i ? "active" : ""}
                aria-pressed={tab === i}
                onClick={() => {
                  setTab(i);
                  setPage(0);
                }}
              >
                {label}
              </button>
            ))}
          </div>
          {!rows.length && <p>Chưa có đơn trong mục này.</p>}
          {rows.slice(currentPage * 6, (currentPage + 1) * 6).map((d) => (
            <article
              key={d.ma_dat_phong}
              className={tab === 1 && token ? "kh-cart-can-review" : undefined}
            >
              <button
                type="button"
                className="kh-cart-card"
                onClick={() => {
                  setDetail(d.ma_dat_phong);
                }}
              >
                <div className="kh-cart-card-head">
                  <strong>{d.ten_phong || d.ma_dat_phong}</strong>
                  <span className="kh-cart-status">{status(d)}</span>
                </div>
                <span>
                  {d.hinh_thuc_dat && <>{d.hinh_thuc_dat} · </>}
                  {shortTime(d.nhan_phong_luc)} – {shortTime(d.tra_phong_luc)}
                </span>
                {d.ghi_chu && <span className="kh-cart-note">{d.ghi_chu}</span>}
                <div className="kh-cart-card-head">
                  <b>{money(d.tong_tien)}</b>
                  <small>{d.trang_thai_thanh_toan || "Chưa thanh toán"}</small>
                </div>
              </button>
              {tab === 1 && token && (
                <button
                  className="kh-cart-review-button"
                  type="button"
                  title="Đánh giá đơn"
                  aria-label="Đánh giá đơn"
                  disabled={!!(reviewed[d.ma_dat_phong] || d.diem_danh_gia)}
                  onClick={() => setReview({ code: d.ma_dat_phong, stars: 0, message: "" })}
                >
                  ★{reviewed[d.ma_dat_phong] || d.diem_danh_gia || ""}
                </button>
              )}
            </article>
          ))}
          {pages > 1 && (
            <nav className="kh-cart-pages" aria-label="Trang đơn đặt">
              <button
                type="button"
                disabled={currentPage === 0}
                onClick={() => setPage(currentPage - 1)}
              >
                ← Trước
              </button>
              <span>
                {currentPage + 1} / {pages}
              </span>
              <button
                type="button"
                disabled={currentPage + 1 === pages}
                onClick={() => setPage(currentPage + 1)}
              >
                Sau →
              </button>
            </nav>
          )}
        </>
      )}
    </div>
  );
}
