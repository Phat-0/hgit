import { useEffect, useRef, useState } from "react";
import { khachApi } from "../../dung-chung/api/khach-api";
import "./thong-bao-khach.css";
type Notice = {
  id: string;
  loai?: string;
  tieu_de: string;
  noi_dung: string;
  ngay_tao: string;
  da_doc_luc: string | null;
  du_lieu: {
    ma_voucher?: string;
    voucher?: {
      loai_giam: string;
      gia_tri: number;
      don_toi_thieu: number;
      giam_toi_da: number | null;
      bat_dau: string;
      ket_thuc: string;
      gioi_han_su_dung: number | null;
      chi_nhanh: string | null;
    };
    ma_dat_phong?: string;
  };
};
export default function ThongBaoKhach({
  token,
  onBooking,
}: {
  token: string;
  onBooking: (code: string) => void;
}) {
  const [rows, setRows] = useState<Notice[]>([]),
    [open, setOpen] = useState(false),
    [error, setError] = useState(""),
    [voucher, setVoucher] = useState<Notice | null>(null);
  const wrap = useRef<HTMLDivElement>(null);
  useEffect(() => {
    let active = true;
    const load = () =>
      void khachApi<Notice[]>("/thong-bao", "GET", undefined, token)
        .then((x) => {
          if (active && Array.isArray(x)) setRows(x);
        })
        .catch(() => {});
    load();
    const timer = setInterval(() => {
      if (!document.hidden) load();
    }, 30000);
    return () => {
      active = false;
      clearInterval(timer);
    };
  }, [token]);
  useEffect(() => {
    if (!open) return;
    const outside = (e: MouseEvent) => {
      if (!wrap.current?.contains(e.target as Node)) setOpen(false);
    };
    const key = (e: KeyboardEvent) => {
      if (e.key === "Escape") setOpen(false);
    };
    document.addEventListener("mousedown", outside);
    document.addEventListener("keydown", key);
    return () => {
      document.removeEventListener("mousedown", outside);
      document.removeEventListener("keydown", key);
    };
  }, [open]);
  async function read(n: Notice) {
    try {
      await khachApi("/thong-bao/" + n.id + "/doc", "PUT", {}, token);
      setRows((x) =>
        x.map((v) => (v.id === n.id ? { ...v, da_doc_luc: new Date().toISOString() } : v)),
      );
    } catch (e) {
      setError((e as Error).message);
    }
  }
  const count = rows.filter((x) => !x.da_doc_luc).length;
  return (
    <div className="kh-notices" ref={wrap}>
      <button
        className="kh-notices-toggle"
        aria-label={"Thông báo của tôi" + (count ? ", " + count + " chưa đọc" : "")}
        aria-expanded={open}
        onClick={() => {
          setVoucher(null);
          setOpen(!open);
        }}
      >
        <svg
          width="20"
          height="20"
          viewBox="0 0 24 24"
          fill="none"
          stroke="currentColor"
          strokeWidth="1.7"
          aria-hidden="true"
        >
          <path d="M18 8a6 6 0 0 0-12 0c0 7-3 7-3 9h18c0-2-3-2-3-9M10 21h4" />
        </svg>
        {count > 0 && <span>{count > 99 ? "99+" : count}</span>}
      </button>
      {open && (
        <section className="kh-notices-panel" aria-label="Ưu đãi và thông báo">
          <header>
            <strong>{voucher ? "Ưu đãi" : "Thông báo"}</strong>
            <button
              className="kh-notice-close"
              aria-label="Đóng thông báo của tôi"
              onClick={() => {
                setVoucher(null);
                setOpen(false);
              }}
            >
              ×
            </button>
          </header>
          {error && <p role="alert">{error}</p>}
          {voucher && (
            <section className="kh-voucher-detail" aria-label="Chi tiết voucher">
              <button
                className="kh-notice-close"
                type="button"
                onClick={() => setVoucher(null)}
                aria-label="Quay lại thông báo"
              >
                ‹
              </button>
              <strong>
                {voucher.tieu_de} · {voucher.du_lieu.ma_voucher}
              </strong>
              {voucher.du_lieu.voucher &&
                (() => {
                  const v = voucher.du_lieu.voucher;
                  const money = (n: number) => Number(n).toLocaleString("vi-VN") + " ₫";
                  const date = (s: string) =>
                    new Date(s).toLocaleString("vi-VN", { timeZone: "Asia/Ho_Chi_Minh" });
                  return (
                    <dl>
                      <dt>Giảm</dt>
                      <dd>{v.loai_giam === "Phần trăm" ? v.gia_tri + "%" : money(v.gia_tri)}</dd>
                      <dt>Đơn tối thiểu</dt>
                      <dd>{money(v.don_toi_thieu)}</dd>
                      <dt>Giảm tối đa</dt>
                      <dd>{v.giam_toi_da == null ? "—" : money(v.giam_toi_da)}</dd>
                      <dt>Thời hạn</dt>
                      <dd>
                        {date(v.bat_dau)} – {date(v.ket_thuc)}
                      </dd>
                      <dt>Chi nhánh</dt>
                      <dd>{v.chi_nhanh || "Toàn hệ thống"}</dd>
                      <dt>Giới hạn lượt</dt>
                      <dd>{v.gioi_han_su_dung ?? "Không giới hạn"}</dd>
                    </dl>
                  );
                })()}
            </section>
          )}
          {!voucher && (
            <div>
              {!rows.length && <p>Chưa có thông báo</p>}
              {rows.map((n) => (
                <article key={n.id} className={n.da_doc_luc ? "" : "is-unread"}>
                  <button
                    className="kh-notice-content"
                    onClick={() => {
                      void read(n);
                      if (n.du_lieu.ma_voucher) setVoucher(n);
                      if (n.du_lieu.ma_dat_phong) {
                        setOpen(false);
                        onBooking(n.du_lieu.ma_dat_phong);
                      }
                    }}
                  >
                    <strong>
                      {n.tieu_de === "Đã xác nhận nhận phòng" ? "Đã đến nhận phòng" : n.tieu_de}
                    </strong>
                    <span>{n.noi_dung}</span>
                    {!["Xác nhận phòng", "Đơn đã xác nhận", "Đã xác nhận nhận phòng"].includes(
                      n.loai || "",
                    ) && (
                      <time>
                        {new Date(n.ngay_tao).toLocaleString("vi-VN", {
                          timeZone: "Asia/Ho_Chi_Minh",
                        })}
                      </time>
                    )}
                  </button>
                  {n.du_lieu.ma_voucher && (
                    <button
                      className="kh-voucher-copy"
                      onClick={() => {
                        if (!navigator.clipboard) {
                          setError("Mã voucher: " + n.du_lieu.ma_voucher);
                          return;
                        }
                        void navigator.clipboard
                          .writeText(n.du_lieu.ma_voucher!)
                          .then(() => read(n))
                          .catch(() => setError("Mã voucher: " + n.du_lieu.ma_voucher));
                      }}
                    >
                      Sao chép {n.du_lieu.ma_voucher}
                    </button>
                  )}
                </article>
              ))}
            </div>
          )}
        </section>
      )}
    </div>
  );
}
