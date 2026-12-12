import { useEffect, useMemo, useRef, useState, type FormEvent } from "react";
import { loaiCombo, nhanLoaiCombo } from "../../dung-chung/phan-loai-combo";
import { createPortal } from "react-dom";
import { KhachApiError, khachApi } from "../../dung-chung/api/khach-api";
import { RangePicker } from "../../dung-chung/lich/RangePicker";
import { choPhepDemTruoc, goiYThoiGian, ngayDatSomNhat, ngayVietNam } from "../../dung-chung/lich/mac-dinh-thoi-gian";
import { khoangThoiGianLich } from "../../dung-chung/lich/khung-gio-dat-phong";
import ChonKhoangGio from "./ChonKhoangGio";
import { mocTraPhong } from "./moc-gio-khach";
import type { PhongKhach } from "../trang-chu/GioiThieuLuuTru";
export type KetQuaDatPhong = {
  ma_dat_phong: string;
  tong_tien: number | string;
  trang_thai: string;
  het_han_giu_cho: string | null;
  combo_da_chon?: { ten_combo: string; so_luong?: number }[];
  thanh_toan_qr?: {
    anh_png: string;
    ten_chu_tai_khoan: string;
    so_tai_khoan: string;
    noi_dung: string;
  };
};
export type MucDatPhong = {
  room?: PhongKhach;
  seed?: Record<string, string>;
  comboId?: string;
  comboQuantity?: number;
  comboBookingKind?: "gio" | "ngay" | "dem";
  roomIds?: string[];
};
type Kind = "" | "gio" | "ngay" | "dem";
type BaoGiaCombo = { id: string; thanh_tien?: number };
type Combo = {
  anh?: string[];
  mo_ta?: string;
  id: string;
  ten_combo: string;
  tong_gia: number;
  gia_combo: number | string;
  so_gio_bao_gom: number | null;
  kieu_combo?: string;
  cach_tinh_combo?: string | null;
  gia_co_dinh_combo?: number | string | null;
  so_don_vi_combo?: number;
};
const day = (s: string) => new Date(Date.parse(s) + 7 * 3600000).toISOString().slice(0, 10),
  clock = (s: string) => new Date(Date.parse(s) + 7 * 3600000).toISOString().slice(11, 16);
const money = (v: number) => v.toLocaleString("vi-VN") + " ₫";
export default function DatPhongKhach({
  target,
  rooms,
  config,
  token,
  hidden = false,
  guests = 1,
  onClose,
  onProfile,
  onSaved,
}: {
  target: MucDatPhong;
  rooms: PhongKhach[];
  config: Record<string, string>;
  token: string;
  hidden?: boolean;
  guests?: number;
  onClose: () => void;
  onProfile: () => void;
  onSaved: (
    result: KetQuaDatPhong,
    room: PhongKhach,
    phone: string,
    details: { nhan_phong_luc: string; tra_phong_luc: string; ghi_chu: string; hinh_thuc_dat: string },
  ) => void;
}) {
  const seed = target.seed,
    initialKind: Kind =
      seed?.hinh_thuc_dat === "Theo giờ"
        ? "gio"
        : seed?.hinh_thuc_dat === "Theo ngày"
          ? "ngay"
          : seed?.hinh_thuc_dat === "Theo đêm"
            ? "dem"
            : target.comboBookingKind ?? "";
  const initial = initialKind
    ? goiYThoiGian(initialKind, config)
    : { day: ngayVietNam(), endDay: ngayVietNam(), start: "", end: "" };
  const [kind, setKind] = useState<Kind>(initialKind),
    [roomId, setRoomId] = useState(target.room?.id || ""),
    [branch, setBranch] = useState(target.room?.homestay_id || ""),
    [start, setStart] = useState(seed ? day(seed.bat_dau) : initial.day),
    [end, setEnd] = useState(
      seed
        ? initialKind !== "gio" && clock(seed.ket_thuc) <= clock(seed.bat_dau)
          ? day(new Date(Date.parse(seed.ket_thuc) - 86400000).toISOString())
          : day(seed.ket_thuc)
        : initial.endDay,
    ),
    [st, setSt] = useState(seed ? clock(seed.bat_dau) : initial.start),
    [et, setEt] = useState(seed ? clock(seed.ket_thuc) : initial.end),
    [comboIds, setComboIds] = useState<string[]>(target.comboId ? [target.comboId] : []),
    [comboQuantities, setComboQuantities] = useState<Record<string, number>>(
      target.comboId ? { [target.comboId]: target.comboQuantity ?? 1 } : {},
    ),
    [showCombos, setShowCombos] = useState(false),
    [comboFilter, setComboFilter] = useState(""),
    [comboCategory, setComboCategory] = useState(""),
    [early, setEarly] = useState(0),
    [late, setLate] = useState(0),
    [comboNotice, setComboNotice] = useState<{ id: string; text: string } | null>(null),
    [placement, setPlacement] = useState<Record<string, "som" | "muon">>({}),
    [quotedTime, setQuotedTime] = useState<{
      nhan_phong_luc: string;
      tra_phong_luc: string;
      tien_giam?: number;
      combo_da_chon?: BaoGiaCombo[];
    } | null>(null),
    [combos, setCombos] = useState<Combo[]>([]),
    [price, setPrice] = useState<number | null>(null),
    [voucher, setVoucher] = useState(""),
    [quoteKey, setQuoteKey] = useState(""),
    [error, setError] = useState(""),
    [conflictKey, setConflictKey] = useState(""),
    [quoting, setQuoting] = useState(false),
    [busy, setBusy] = useState(false),
    [form, setForm] = useState({
      ten_khach: "",
      so_dien_thoai: "",
      so_khach: guests,
      ghi_chu: "",
    });
  useEffect(() => {
    if (!token || hidden) return;
    const controller = new AbortController();
    void fetch("/api/xac-thuc/ho-so", {
      headers: { Authorization: "Bearer " + token },
      signal: controller.signal,
    })
      .then(async (response) => {
        if (!response.ok) return;
        const profile = await response.json();
        if (controller.signal.aborted) return;
        setForm((current) => ({
          ...current,
          ten_khach: current.ten_khach || profile.ho_ten || "",
          so_dien_thoai: profile.so_dien_thoai || profile.dien_thoai_tai_khoan || "",
        }));
      })
      .catch(() => {});
    return () => controller.abort();
  }, [token, hidden]);
  const allRooms = rooms.filter((p) => !target.roomIds || target.roomIds.includes(p.id)),
    room = allRooms.find((p) => p.id === roomId),
    branches = [
      ...new Map(
        allRooms.filter((p) => p.homestay_id).map((p) => [p.homestay_id!, p.ten_homestay]),
      ).entries(),
    ];
  const request = useMemo(() => {
    if (!room || !kind || !start || !end) return { q: null, message: "" };
    const time = khoangThoiGianLich(
      kind === "dem" ? "qua-dem" : kind,
      start,
      end,
      kind === "gio" ? st : config[kind + "_tu"],
      kind === "gio" ? et : config[kind + "_den"],
    );
    if (kind !== "gio") {
      time.start = new Date(+time.start - early * 3600000);
      time.end = new Date(+time.end + late * 3600000);
    }
    if (!Number.isFinite(+time.start) || !Number.isFinite(+time.end) || time.end <= time.start)
      return { q: null, message: "Chọn giờ trả sau giờ nhận." };
    if (+time.start < Date.now() - 60000 && !choPhepDemTruoc(kind, time.start, time.end))
      return { q: null, message: "Vui lòng chọn thời gian sắp tới." };
    if (+time.end - +time.start > 31 * 86400000)
      return { q: null, message: "Khoảng đặt tối đa 31 ngày." };
    if (kind === "gio" && +time.end - +time.start < Number(room.so_gio_toi_thieu || 1) * 3600000)
      return {
        q: null,
        message: "Phòng cần đặt tối thiểu " + (room.so_gio_toi_thieu || 1) + " giờ.",
      };
    return {
      q: {
        phong_id: room.id,
        bat_dau: time.start.toISOString(),
        ket_thuc: time.end.toISOString(),
        hinh_thuc_dat: kind === "gio" ? "Theo giờ" : kind === "ngay" ? "Theo ngày" : "Theo đêm",
        combo_id: comboIds[0] || null,
        combo_ids: comboIds,
        combo_vi_tri: placement,
        combo_so_luong: Object.fromEntries(comboIds.map((id) => [id, comboQuantities[id] || 1])),
        ma_voucher: voucher,
        gio_nhan_som: kind === "gio" ? 0 : early,
        gio_tra_muon: kind === "gio" ? 0 : late,
      },
      message: "",
    };
  }, [
    roomId,
    kind,
    start,
    end,
    st,
    et,
    config,
    comboIds,
    room,
    early,
    late,
    voucher,
    comboQuantities,
    placement,
  ]);
  const serialized = JSON.stringify(request.q),
    key = useRef(crypto.randomUUID()),
    inFlight = useRef(false),
    comboCache = useRef(new Map<string, Combo>()),
    fingerprintRef = useRef(""),
    dialog = useRef<HTMLElement>(null),
    closeRef = useRef(onClose),
    busyRef = useRef(false),
    hiddenRef = useRef(hidden);
  const unavailable = !!request.q && conflictKey === serialized;
  const conflictMessage = "Lịch của bạn đã được đặt, xin vui lòng chọn lại.";
  closeRef.current = onClose;
  busyRef.current = busy;
  hiddenRef.current = hidden;

  useEffect(() => {
    if (hidden) return;
    setQuoteKey("");
    setConflictKey("");
    setError("");
    if (!request.q) {
      setPrice(null);
      setCombos([]);
      setQuoting(false);
      return;
    }

    const q = request.q;
    const controller = new AbortController();
    const { signal } = controller;
    setQuoting(true);
    const timer = setTimeout(async () => {
      try {
        const total = await khachApi<{
          tien_phong: number;
          tong_tien?: number;
          tien_giam?: number;
          combo_da_chon?: BaoGiaCombo[];
          nhan_phong_luc: string;
          tra_phong_luc: string;
        }>("/bao-gia", "POST", q, undefined, undefined, signal);
        if (signal.aborted) return;
        const list = await khachApi<Combo[]>("/combo", "POST", q, undefined, undefined, signal);
        if (signal.aborted) return;
        if (
          !Array.isArray(list) ||
          !Number.isSafeInteger(Number(total.tien_phong)) ||
          Number(total.tien_phong) < 0
        )
          throw Error("Chưa tính được giá phòng. Vui lòng thử lại.");
        list.forEach((c) => comboCache.current.set(c.id, c));
        setCombos(list);
        if (q.combo_ids.some((id) => !list.some((c) => c.id === id)))
          throw Error("Combo không áp dụng cho phòng hoặc lịch này. Vui lòng chọn lại combo.");
        setPrice(Number(total.tong_tien ?? total.tien_phong));
        setQuotedTime(total);
        setQuoteKey(serialized);
      } catch (e) {
        if (signal.aborted) return;
        if (e instanceof KhachApiError && e.phongKhongKhaDung) {
          setConflictKey(serialized);
        }
        if (e instanceof KhachApiError && e.code?.startsWith("COMBO_HET_HAN:")) {
          const [, rejected, allowed] = e.code.split(":");
          const count = Number(allowed);
          const requested = q.combo_so_luong[rejected] ?? 0;
          if (requested > 0 && Number.isInteger(count) && count >= 0 && count < requested) {
            setComboNotice({ id: rejected, text: e.message });
            if (count > 0) {
              setComboQuantities((values) => ({ ...values, [rejected]: count }));
            } else {
              setComboIds((ids) => ids.filter((id) => id !== rejected));
            }
            return;
          }
        }
        setError((e as Error).message);
      } finally {
        if (!signal.aborted) setQuoting(false);
      }
    }, 250);
    return () => {
      clearTimeout(timer);
      controller.abort();
    };
  }, [serialized, hidden]);
  useEffect(() => {
    const previous = document.activeElement as HTMLElement | null,
      overflow = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    dialog.current?.querySelector<HTMLButtonElement>("button")?.focus();
    const listener = (e: KeyboardEvent) => {
      if (hiddenRef.current) return;
      if (e.key === "Escape" && !busyRef.current) closeRef.current();
      if (e.key === "Tab") {
        const nodes = Array.from(
            dialog.current?.querySelectorAll<HTMLElement>(
              'button:not(:disabled),input,select,textarea,[tabindex="0"]',
            ) || [],
          ),
          first = nodes[0],
          last = nodes.at(-1);
        if (e.shiftKey && document.activeElement === first) {
          e.preventDefault();
          last?.focus();
        } else if (!e.shiftKey && document.activeElement === last) {
          e.preventDefault();
          first?.focus();
        }
      }
    };
    document.addEventListener("keydown", listener);
    return () => {
      document.body.style.overflow = overflow;
      document.removeEventListener("keydown", listener);
      previous?.focus();
    };
  }, []);
  function changeKind(next: Kind) {
    setKind(next);
    setEarly(0);
    setLate(0);
    if (!next) return;
    const t = goiYThoiGian(next, config);
    if (next === "gio") {
      const minimum = Number(room?.so_gio_toi_thieu) || 1;
      const find = () => {
        const begin = Date.parse(t.day + "T" + t.start + ":00+07:00"),
          desired = begin + minimum * 3600000,
          last = new Date(desired + 7 * 3600000).toISOString().slice(0, 10);
        return mocTraPhong(t.day, t.start, last, config).find((s) => s.time >= desired);
      };
      let finish = find();
      if (!finish) {
        const begin = Date.parse(t.day + "T" + t.start + ":00+07:00"),
          open = Date.parse(t.day + "T" + config.gio_tu + ":00+07:00");
        if (open <= begin)
          t.day = new Date(begin + 86400000 + 7 * 3600000).toISOString().slice(0, 10);
        t.start = config.gio_tu;
        finish = find();
      }
      if (finish) {
        t.endDay = finish.ngay;
        t.end = finish.gio;
      }
    }
    setStart(t.day);
    setEnd(t.endDay);
    setSt(t.start);
    setEt(t.end);
  }
  const lastComboSidebar = useRef(false);
  useEffect(() => {
    if (!comboNotice) return;
    const timer = window.setTimeout(() => setComboNotice(null), 2400);
    return () => window.clearTimeout(timer);
  }, [comboNotice]);
  useEffect(() => {
    if (!error) return;
    const timer = window.setTimeout(() => setError(""), 2600);
    return () => window.clearTimeout(timer);
  }, [error]);

  function changeComboQuantity(id: string, count: number, sidebar: boolean) {
    lastComboSidebar.current = sidebar;
    if (!Number.isInteger(count) || count < 0 || count > 20) return;
    if (count && !comboIds.includes(id) && comboIds.length >= 10) return;
    setComboNotice(null);
    setComboQuantities((values) => ({ ...values, [id]: count }));
    setComboIds((ids) =>
      count ? (ids.includes(id) ? ids : [...ids, id]) : ids.filter((value) => value !== id),
    );
  }

  function renderComboQuantity(id: string, name: string, sidebar = false) {
    const count = comboIds.includes(id) ? comboQuantities[id] || 1 : 0;
    return (
      <div className="kh-reserve-combo-quantity" data-sidebar={sidebar}>
        {comboNotice?.id === id && sidebar === lastComboSidebar.current && (
          <span className="kh-combo-tooltip" role="status">
            {comboNotice.text}
          </span>
        )}
        <button
          type="button"
          aria-label={"Giảm " + name}
          disabled={busy || count === 0}
          onClick={() => changeComboQuantity(id, count - 1, sidebar)}
        >
          −
        </button>
        <input
          aria-label={"Số lượng " + name}
          type="number"
          inputMode="numeric"
          min={0}
          max={20}
          disabled={busy}
          value={count}
          onChange={(e) => changeComboQuantity(id, Number(e.target.value), sidebar)}
        />
        <button
          type="button"
          aria-label={"Thêm " + name}
          disabled={busy || count >= 20 || (!count && comboIds.length >= 10)}
          onClick={() => changeComboQuantity(id, count + 1, sidebar)}
        >
          +
        </button>
      </div>
    );
  }
  async function submit(e?: FormEvent) {
    e?.preventDefault();
    if (unavailable) {
      setError(conflictMessage);
      return;
    }
    if (showCombos) {
      setShowCombos(false);
      return;
    }
    const nameLength = form.ten_khach.trim().length;
    if (nameLength < 2 || nameLength > 150) {
      dialog.current?.querySelector<HTMLInputElement>('input[name="ten_khach"]')?.focus();
      setError(nameLength === 0
        ? "Vui lòng nhập tên khách hàng."
        : "Tên khách hàng phải có từ 2 đến 150 ký tự.");
      return;
    }
    if (!form.so_dien_thoai) {
      setError(token ? "Cập nhật số điện thoại trong Thông tin tài khoản trước khi đặt." : "Nhập số điện thoại liên hệ.");
      return;
    }
    const invalid = dialog.current?.querySelector<HTMLElement>(
      "form :is(input, select, textarea):invalid",
    );
    if (invalid) {
      invalid.focus({ preventScroll: true });
      setError("Kiểm tra thông tin bắt buộc trước khi đặt phòng.");
      return;
    }
    if (inFlight.current || !room || !request.q || price === null || quoteKey !== serialized)
      return;
    const fingerprint = JSON.stringify({ ...request.q, ...form });
    if (fingerprintRef.current !== fingerprint) {
      key.current = crypto.randomUUID();
      fingerprintRef.current = fingerprint;
    }
    inFlight.current = true;
    setBusy(true);
    setError("");
    try {
      const result = await khachApi<KetQuaDatPhong>(
        "/dat-phong",
        "POST",
        { ...request.q, ...form, khoa_yeu_cau: key.current },
        token || undefined,
      );
      onSaved(result, room, form.so_dien_thoai, {
        nhan_phong_luc: quotedTime?.nhan_phong_luc || request.q.bat_dau,
        tra_phong_luc: quotedTime?.tra_phong_luc || request.q.ket_thuc,
        ghi_chu: form.ghi_chu,
        hinh_thuc_dat: request.q.hinh_thuc_dat,
      });
    } catch (e) {
      if (e instanceof KhachApiError && e.phongKhongKhaDung) {
        setConflictKey(serialized);
        setQuoteKey("");
      }
      setError((e as Error).message);
    } finally {
      inFlight.current = false;
      setBusy(false);
    }
  }
  useEffect(() => {
    if (!hidden) dialog.current?.querySelector<HTMLButtonElement>("button")?.focus();
  }, [hidden]);
  if (hidden) return null;
  return createPortal(
    <div
      className="kh-reserve-shade"
      onMouseDown={(e) => {
        if (e.target === e.currentTarget && !busy) onClose();
      }}
    >
      <section
        ref={dialog}
        className="kh-reserve"
        role="dialog"
        aria-modal="true"
        aria-labelledby="kh-reserve-title"
      >
        <header>
          <div>
            <h2 id="kh-reserve-title">Chọn lịch nghỉ của bạn</h2>
          </div>
          <div className="kh-reserve-heading-actions">
            {room && (unavailable || typeof room.dang_su_dung === "boolean") && (
              <span
                className={"kh-room-status" + (unavailable || room.dang_su_dung ? " is-busy" : "")}
                role="status"
              >
                {unavailable
                  ? "Giờ không khả dụng"
                  : room.dang_su_dung
                    ? "Đang sử dụng"
                    : "Đang trống"}
              </span>
            )}
            <button type="button" disabled={busy} aria-label="Đóng đặt phòng" onClick={onClose}>
              ×
            </button>
          </div>
        </header>
        <form onSubmit={(e) => void submit(e)} noValidate>
          <fieldset disabled={busy} className="kh-reserve-fields">
            <div className="kh-reserve-combo-toolbar">
              <button type="button" aria-pressed={!showCombos} onClick={() => setShowCombos(false)}>
                Phòng
              </button>
              <button type="button" aria-pressed={showCombos} onClick={() => setShowCombos(true)}>
                Combo ({comboIds.length})
              </button>
            </div>
            {showCombos && (
              <div className="kh-reserve-combo-list" aria-label="Danh sách combo phù hợp">
                <input
                  className="kh-reserve-combo-filter"
                  type="search"
                  aria-label="Lọc combo"
                  placeholder="Tìm combo…"
                  value={comboFilter}
                  onChange={(e) => setComboFilter(e.target.value)}
                />
                <select aria-label="Loại combo" value={comboCategory} onChange={(e) => setComboCategory(e.target.value)}>
                  <option value="">Tất cả combo</option>
                  <option value="luu_tru">Lưu trú</option>
                  <option value="dich_vu">Dịch vụ</option>
                </select>
                {!combos.length && <p>Chưa có combo phù hợp với lịch này.</p>}
                {combos
                  .filter((c) =>
                    (!comboCategory || loaiCombo(c) === comboCategory) &&
                    c.ten_combo.toLocaleLowerCase("vi")
                      .includes(comboFilter.trim().toLocaleLowerCase("vi")),
                  )
                  .map((c) => {
                    const count = comboIds.includes(c.id) ? comboQuantities[c.id] || 1 : 0;
                    const quotedCombo = quoteKey === serialized
                      ? quotedTime?.combo_da_chon?.find((item) => item.id === c.id)
                      : undefined;
                    const comboPrice = c.kieu_combo && c.cach_tinh_combo !== "gia_co_dinh"
                      ? quotedCombo?.thanh_tien == null
                        ? "Theo giá phòng"
                        : money(quotedCombo.thanh_tien) + (count > 1 ? ` / ${count} gói` : "")
                      : money(Number(c.gia_co_dinh_combo ?? c.gia_combo));

                    return (
                      <article className="kh-reserve-combo-card" key={c.id}>
                        <div>
                          <strong>{c.ten_combo}</strong>
                          <small>{nhanLoaiCombo(c)}</small>
                          <div>{comboPrice}</div>
                        </div>
                        {renderComboQuantity(c.id, c.ten_combo)}
                        {count > 0 && c.kieu_combo === "Theo giờ" && kind !== "gio" && (
                          <label>
                            Áp dụng vào
                            <select
                              value={placement[c.id] || "muon"}
                              onChange={(e) =>
                                setPlacement((v) => ({
                                  ...v,
                                  [c.id]: e.target.value === "som" ? "som" : "muon",
                                }))
                              }
                            >
                              <option value="som">Nhận sớm</option>
                              <option value="muon">Trả muộn</option>
                            </select>
                          </label>
                        )}
                      </article>
                    );
                  })}
              </div>
            )}

            <fieldset className="kh-reserve-form-fields" hidden={showCombos} disabled={showCombos}>
              <label>
                Chi nhánh
                <select
                  value={branch}
                  onChange={(e) => {
                    setBranch(e.target.value);
                    setRoomId("");
                  }}
                >
                  <option value="">Tất cả chi nhánh</option>
                  {branches.map(([id, name]) => (
                    <option key={id} value={id}>
                      {name}
                    </option>
                  ))}
                </select>
              </label>
              <label>
                Phòng muốn đặt
                <select
                  required
                  value={roomId}
                  onChange={(e) => {
                    setRoomId(e.target.value);
                    const next = allRooms.find((p) => p.id === e.target.value);
                    if (next?.homestay_id) setBranch(next.homestay_id);
                  }}
                >
                  <option value="">Chọn phòng</option>
                  {allRooms
                    .filter((p) => !branch || p.homestay_id === branch)
                    .map((p) => (
                      <option key={p.id} value={p.id}>
                        {p.ma_phong} · {p.ten_phong}
                      </option>
                    ))}
                </select>
              </label>
              <div className="kh-reserve-kind" role="group" aria-label="Loại đặt phòng của khách">
                <span>Loại đặt phòng</span>
                <div>
                  {(
                    [
                      ["gio", "Theo giờ"],
                      ["ngay", "Theo ngày"],
                      ["dem", "Qua đêm"],
                    ] as const
                  )
                    .filter(
                      ([k]) => !room || room[("cho_dat_theo_" + k) as keyof PhongKhach] !== false,
                    )
                    .map(([k, title]) => (
                      <button
                        type="button"
                        key={k}
                        aria-pressed={kind === k}
                        onClick={() => changeKind(k)}
                      >
                        {title}
                      </button>
                    ))}
                </div>
              </div>
              <div className="kh-reserve-dates">
                <span>Ngày lưu trú</span>
                <RangePicker
                  start={start}
                  end={end}
                  minDate={ngayDatSomNhat(kind)}
                  onChange={(a, b) => {
                    setStart(a);
                    setEnd(b);
                  }}
                  compact
                />
              </div>
              {kind === "gio" && (
                <div className="kh-reserve-hours">
                  <ChonKhoangGio
                    minimum={Number(room?.so_gio_toi_thieu) || 1}
                    date={start}
                    endDate={end}
                    start={st}
                    end={et}
                    quotedCheckout={quoteKey === serialized ? quotedTime?.tra_phong_luc : undefined}
                    config={config}
                    onChange={(a, b, x, y) => {
                      setStart(a);
                      setEnd(b);
                      setSt(x);
                      setEt(y);
                    }}
                  />
                </div>
              )}
              {kind && kind !== "gio" && (
                <div className="kh-reserve-extra">
                  <div>
                    {(
                      [
                        ["Check-in sớm", early, setEarly],
                        ["Check-out muộn", late, setLate],
                      ] as const
                    ).map(([title, value, setter]) => (
                      <label key={title}>
                        {title}
                        <input
                          type="number"
                          inputMode="numeric"
                          min={0}
                          max={12}
                          step={1}
                          value={value}
                          onChange={(e) => {
                            const n = Number(e.target.value);
                            if (Number.isInteger(n) && n >= 0 && n <= 12) setter(n);
                          }}
                        />
                      </label>
                    ))}
                  </div>
                </div>
              )}
              <label>
                Tên khách hàng
                <input
                  required
                  minLength={2}
                  maxLength={150}
                  name="ten_khach"
                  autoComplete="name"
                  value={form.ten_khach}
                  onChange={(e) => setForm({ ...form, ten_khach: e.target.value })}
                />
              </label>
              <label>
                {token ? "Số điện thoại tài khoản" : "Số điện thoại liên hệ"}
                <input
                  type="tel"
                  required
                  readOnly={!!token}
                  value={form.so_dien_thoai}
                  onChange={(e) => setForm({ ...form, so_dien_thoai: e.target.value })}
                  placeholder={token ? "Chưa cập nhật số điện thoại" : "Nhập số điện thoại"}
                />
                {token && !form.so_dien_thoai && (
                  <button type="button" onClick={onProfile}>
                    Mở thông tin tài khoản
                  </button>
                )}
              </label>
              <label>
                Số khách
                <input
                  required
                  type="number"
                  min={1}
                  max={room?.suc_chua || 100}
                  value={form.so_khach}
                  onChange={(e) => setForm({ ...form, so_khach: Number(e.target.value) })}
                />
              </label>
              <label>
                Ghi chú
                <textarea
                  rows={2}
                  maxLength={2000}
                  value={form.ghi_chu}
                  onChange={(e) => setForm({ ...form, ghi_chu: e.target.value })}
                />
              </label>
            </fieldset>
          </fieldset>
          <aside className="kh-reserve-summary">
            <h3>{room?.ten_phong || "Chọn phòng để bắt đầu"}</h3>
            <p>{room?.ten_homestay}</p>
            {request.q && (
              <p className="kh-reserve-time">
                {kind === "gio" ? "Theo giờ" : kind === "ngay" ? "Theo ngày" : "Qua đêm"} ·
                {new Date(
                  (quoteKey === serialized && quotedTime?.nhan_phong_luc) || request.q.bat_dau,
                ).toLocaleString("vi-VN", {
                  timeZone: "Asia/Ho_Chi_Minh",
                  hour: "2-digit",
                  minute: "2-digit",
                  day: "2-digit",
                  month: "2-digit",
                })}{" "}
                →{" "}
                {new Date(
                  (quoteKey === serialized && quotedTime?.tra_phong_luc) || request.q.ket_thuc,
                ).toLocaleString("vi-VN", {
                  timeZone: "Asia/Ho_Chi_Minh",
                  hour: "2-digit",
                  minute: "2-digit",
                  day: "2-digit",
                  month: "2-digit",
                })}
              </p>
            )}
            <div className="kh-reserve-selected-combos">
              <span>Combo đã chọn ({comboIds.length})</span>
              {(comboNotice && lastComboSidebar.current && !comboIds.includes(comboNotice.id)
                ? [...comboIds, comboNotice.id]
                : comboIds
              ).map((id) => {
                const name = comboCache.current.get(id)?.ten_combo || "Combo cần kiểm tra lại";
                return (
                  <div key={id}>
                    <span>{name}</span>
                    {renderComboQuantity(id, name, true)}
                  </div>
                );
              })}
            </div>
            <label className="kh-reserve-voucher">
              Voucher
              <input
                aria-label="Voucher đặt phòng"
                placeholder="Nhập mã voucher"
                maxLength={40}
                value={voucher}
                onChange={(e) => setVoucher(e.target.value.toUpperCase())}
              />
            </label>
            {quoteKey === serialized && Number(quotedTime?.tien_giam) > 0 && (
              <p className="kh-voucher-saved">Đã giảm {money(Number(quotedTime?.tien_giam))}</p>
            )}
            <div className="kh-reserve-total">
              <span>Tổng dự kiến</span>
              <strong>{price !== null ? money(price) : "Chọn phòng, loại đặt và lịch"}</strong>
            </div>
            {request.message && (
              <p role="status" className="kh-error">
                {request.message}
              </p>
            )}
            {error && (
              <div className="kh-order-toast" role="status">
                {error}
              </div>
            )}
            <button
              className="kh-reserve-submit"
              type={showCombos ? "button" : "submit"}
              onClick={showCombos ? () => setShowCombos(false) : undefined}
              disabled={
                busy ||
                (!showCombos &&
                  !unavailable &&
                  (quoting || price === null || quoteKey !== serialized))
              }
            >
              {busy
                ? "Đang gửi…"
                : showCombos
                  ? "Tiếp tục thông tin đặt phòng"
                  : "Gửi yêu cầu đặt phòng"}
            </button>
          </aside>
        </form>
      </section>
    </div>,
    document.body,
  );
}