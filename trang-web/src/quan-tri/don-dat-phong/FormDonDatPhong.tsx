import { useEffect, useMemo, useRef, useState, type FormEvent } from "react";
import { createPortal } from "react-dom";
import { RangePicker } from "../../dung-chung/lich/RangePicker";
import { TimePicker } from "../../dung-chung/lich/GioNuaTieng";
import NhapTien from "../../dung-chung/bieu-mau/NhapTien";
import { khoangThoiGianLich } from "../../dung-chung/lich/khung-gio-dat-phong";
import { goiYThoiGian, ngayDatSomNhat } from "../../dung-chung/lich/mac-dinh-thoi-gian";
import { quanTriApi, lucVN, ngayVN, vnd } from "../bao-cao/bao-cao-api";
import { tinhGiaDon, type GiaPhong } from "./tinh-gia-don";
import "./form-don-chung.css";
export type DonSua = {
  id: string;
  phong_id: string;
  ten_khach: string;
  so_dien_thoai: string;
  hinh_thuc_dat: string;
  nhan_phong_luc: string;
  tra_phong_luc: string;
  so_khach: number;
  tien_phong: string;
  ghi_chu: string | null;
  ten_phong: string;
  ma_khuyen_mai?: string;
  combo_id?: string | null;
  combo_da_chon?: {
    id: string;
    ten_combo: string;
    so_luong?: number;
    gia_combo: number;
    so_gio_bao_gom?: number | null;
    gia_chua_xac_dinh?: boolean;
  }[];
  cau_hinh_gia_chot?: { gio_nhan_som?: number; gio_tra_muon?: number };
  trang_thai?: string;
  trang_thai_thanh_toan?: string;
  tien_da_thanh_toan?: string;
  tien_giam?: string;
};
export type SeedDon = {
  phong_id?: string;
  date?: string;
  kind?: "gio" | "ngay" | "dem";
  time?: string;
};
type Room = GiaPhong & {
  id: string;
  homestay_id: string;
  ten_homestay: string;
  ten_phong: string;
  ten_loai: string;
  cho_dat_theo_gio: boolean;
  cho_dat_theo_ngay: boolean;
  cho_dat_theo_dem: boolean;
};
type Combo = {
  id: string;
  ten_combo: string;
  gia_combo: number | string;
  so_gio_bao_gom: number | null;
  pham_vi: string;
  chi_nhanh_ids: string[];
  phong_ids: string[];
  bat_dau: string | null;
  ket_thuc: string | null;
};
const dayOf = (s: string) =>
  new Date(new Date(s).getTime() + 7 * 3600000).toISOString().slice(0, 10);
const clockOf = (s: string) =>
  new Date(new Date(s).getTime() + 7 * 3600000).toISOString().slice(11, 16);
function gioTraMacDinh(from: string, max: string, minHours: number) {
  const minutes = (v: string) => Number(v.slice(0, 2)) * 60 + Number(v.slice(3));
  const end = Math.min(minutes(max), minutes(from) + minHours * 60);
  return end > minutes(from)
    ? String(Math.floor(end / 60)).padStart(2, "0") + ":" + String(end % 60).padStart(2, "0")
    : "";
}

export default function FormDonDatPhong({
  token,
  don,
  seed,
  onClose,
  onSaved,
  embedded = false,
}: {
  token: string;
  don?: DonSua;
  seed?: SeedDon;
  onClose: () => void;
  onSaved: () => Promise<void>;
  embedded?: boolean;
}) {
  const requestKey = useRef({ body: "", id: crypto.randomUUID() });
  const [rooms, setRooms] = useState<Room[]>([]),
    [branches, setBranches] = useState<{ id: string; ten_homestay: string; trang_thai: string }[]>(
      [],
    ),
    [combos, setCombos] = useState<Combo[]>([]),
    [formTab, setFormTab] = useState<"don" | "combo">("don"),
    [hours, setHours] = useState<Record<string, string>>({}),
    [ready, setReady] = useState(false),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false);
  const [kind, setKind] = useState<"gio" | "ngay" | "dem">(
    don
      ? don.hinh_thuc_dat === "Theo giờ"
        ? "gio"
        : don.hinh_thuc_dat === "Theo ngày"
          ? "ngay"
          : "dem"
      : seed?.kind || "gio",
  );
  const [roomId, setRoomId] = useState(don?.phong_id || seed?.phong_id || ""),
    [branch, setBranch] = useState(""),
    [combo, setCombo] = useState(don?.combo_id || ""),
    [comboQuantity, setComboQuantity] = useState(
      String(don?.combo_da_chon?.find((c) => c.id === don.combo_id)?.so_luong ?? 1),
    ),
    [name, setName] = useState(don?.ten_khach || ""),
    [phone, setPhone] = useState(don?.so_dien_thoai || ""),
    [guests, setGuests] = useState(String(don?.so_khach || 1)),
    [note, setNote] = useState(don?.ghi_chu || ""),
    [price, setPrice] = useState(don?.tien_phong || "0"),
    [priceManual, setPriceManual] = useState(!!don),
    [payment, setPayment] = useState(don?.trang_thai_thanh_toan || "Chưa thanh toán");
  const autoGuestName = useRef("");
  const guestNameRevision = useRef(0);
  useEffect(() => {
    const number = phone.replace(/[\s().-]/g, "");
    if (don || !/^\+?[0-9]{9,15}$/.test(number)) return;
    let active = true;
    const revision = guestNameRevision.current;
    const timer = window.setTimeout(async () => {
      try {
        const result = await quanTriApi<{ found: boolean; guest?: { ho_ten: string } }>(
          token,
          "lich-phong/khach-theo-sdt?" + new URLSearchParams({ so_dien_thoai: number }),
        );
        const guestName = result.found ? result.guest?.ho_ten?.trim() : "";
        if (active && guestName && guestNameRevision.current === revision) {
          autoGuestName.current = guestName;
          setName(guestName);
        }
      } catch {
        // Giữ form nhập tay khi không tra cứu được hồ sơ.
      }
    }, 300);
    return () => {
      active = false;
      window.clearTimeout(timer);
    };
  }, [don, phone, token]);
  const [paymentTouched, setPaymentTouched] = useState(!don);
  const [paid, setPaid] = useState(String(don?.tien_da_thanh_toan || "0")),
    [newState, setNewState] = useState(don?.trang_thai || "Đã xác nhận"),
    [stateReason, setStateReason] = useState("");
  const [voucher, setVoucher] = useState(don?.ma_khuyen_mai || ""),
    [voucherTouched, setVoucherTouched] = useState(false),
    [discount, setDiscount] = useState(Number(don?.tien_giam || 0)),
    [voucherError, setVoucherError] = useState(""),
    [voucherBusy, setVoucherBusy] = useState(false);
  const fullAmount = Number(price || 0) - discount;
  useEffect(() => {
    if (
      !voucherTouched &&
      (!voucher || (Number(price) === Number(don?.tien_phong) && roomId === don?.phong_id))
    )
      return;
    let active = true;
    setVoucherError("");
    if (!voucher.trim()) {
      setDiscount(0);
      setVoucherBusy(false);
      return;
    }
    setVoucherBusy(true);
    const t = setTimeout(
      () =>
        void quanTriApi<{ tien_giam: number }>(token, "voucher/thu", "POST", {
          ma_voucher: voucher,
          dat_phong_id: don?.id,
          phong_id: roomId,
          tong_tien: Number(price || 0),
        })
          .then((x) => {
            if (active) setDiscount(x.tien_giam);
          })
          .catch((e) => {
            if (active) setVoucherError(e.message);
          })
          .finally(() => {
            if (active) setVoucherBusy(false);
          }),
      300,
    );
    return () => {
      active = false;
      clearTimeout(t);
    };
  }, [voucher, voucherTouched, roomId, price, token]);
  useEffect(() => {
    if (!paymentTouched) return;
    if (payment === "Đủ") setPaid(String(fullAmount));
    else if (payment === "Chưa thanh toán") setPaid("0");
  }, [payment, fullAmount, paymentTouched]);
  const [early, setEarly] = useState(String(don?.cau_hinh_gia_chot?.gio_nhan_som ?? 0));
  const [late, setLate] = useState(String(don?.cau_hinh_gia_chot?.gio_tra_muon ?? 0));
  const validExtra =
    kind === "gio" || [early, late].every((v) => /^[0-9]*$/.test(v) && Number(v) <= 12);
  const earlyHours = kind !== "gio" && validExtra ? Number(early) : 0;
  const lateHours = kind !== "gio" && validExtra ? Number(late) : 0;
  const [start, setStart] = useState(seed?.date || ngayVN()),
    [end, setEnd] = useState(seed?.date || ngayVN()),
    [from, setFrom] = useState(seed?.time || "08:00"),
    [to, setTo] = useState("10:00");
  useEffect(() => {
    let active = true;
    void quanTriApi<{
      rooms: Room[];
      chi_nhanh?: { id: string; ten_homestay: string; trang_thai: string }[];
      combos: Combo[];
      cau_hinh_gio: Record<string, string>;
    }>(token, "lich-phong/don-dat-phong/tuy-chon")
      .then((j) => {
        if (!active) return;
        setRooms(j.rooms);
        setBranches(j.chi_nhanh ?? []);
        setCombos(j.combos);
        setHours(j.cau_hinh_gio);
        setBranch(
          j.rooms.find((r) => r.id === (don?.phong_id || seed?.phong_id))?.homestay_id || "",
        );
        if (don) {
          const coreStart = new Date(
            Date.parse(don.nhan_phong_luc) + earlyHours * 3600000,
          ).toISOString();
          const coreEnd = new Date(
            Date.parse(don.tra_phong_luc) - lateHours * 3600000,
          ).toISOString();
          const a = dayOf(coreStart),
            b = dayOf(coreEnd);
          setStart(a);
          setEnd(
            kind !== "gio" && clockOf(coreEnd) <= clockOf(coreStart)
              ? new Date(new Date(b + "T12:00:00+07:00").getTime() - 86400000)
                  .toISOString()
                  .slice(0, 10)
              : b,
          );
          setFrom(clockOf(coreStart));
          setTo(clockOf(coreEnd));
        } else {
          const t = goiYThoiGian(kind, j.cau_hinh_gio);
          setStart(seed?.date || t.day);
          setEnd(seed?.date || t.endDay);
          setFrom(seed?.time || t.start);
          const seededRoom = j.rooms.find((r) => r.id === seed?.phong_id);
          setTo(kind === "gio" && (seed?.time || seededRoom)
            ? gioTraMacDinh(seed?.time || t.start, j.cau_hinh_gio.gio_den, Number(seededRoom?.so_gio_toi_thieu) || 1)
            : t.end);
        }
        setReady(true);
      })
      .catch((e) => {
        if (active) setError(e.message);
      });
    return () => {
      active = false;
    };
  }, [token, don?.id]);
  const room = rooms.find((r) => r.id === roomId),
    savedCombo = don?.combo_da_chon?.find((c) => c.id === combo),
    selectedCombo = savedCombo ?? combos.find((c) => c.id === combo);
  const quantity = Number(comboQuantity);
  const validQuantity =
    !combo ||
    (/^[0-9]+$/.test(comboQuantity) &&
      quantity >= 1 &&
      quantity <= (selectedCombo?.so_gio_bao_gom != null ? 1 : 20));
  const otherCombos =
    combo === don?.combo_id
      ? (don?.combo_da_chon ?? [])
          .filter((c) => c.id !== combo)
          .reduce((sum, c) => sum + c.gia_combo * (c.so_luong ?? 1), 0)
      : 0;
  const coreInterval = useMemo(
    () => khoangThoiGianLich(kind === "dem" ? "qua-dem" : kind, start, end, from, to),
    [kind, start, end, from, to, hours],
  );
  const interval = useMemo(() => {
    function keepSavedTime(time: number, saved?: string) {
      const exact = saved ? Date.parse(saved) : NaN;
      return new Date(Math.floor(time / 60000) === Math.floor(exact / 60000) ? exact : time);
    }
    return {
      start: keepSavedTime(+coreInterval.start - earlyHours * 3600000, don?.nhan_phong_luc),
      end: keepSavedTime(+coreInterval.end + lateHours * 3600000, don?.tra_phong_luc),
    };
  }, [coreInterval, earlyHours, lateHours, don]);
  const slot = useMemo(() => {
    if (!ready || !roomId || !(interval.start < interval.end)) return "";
    if (
      don &&
      roomId === don.phong_id &&
      +interval.start === Date.parse(don.nhan_phong_luc) &&
      +interval.end === Date.parse(don.tra_phong_luc)
    )
      return "";
    return new URLSearchParams({
      phong_id: roomId,
      bat_dau: interval.start.toISOString(),
      ket_thuc: interval.end.toISOString(),
      don_id: don?.id ?? "",
    }).toString();
  }, [ready, roomId, interval, don]);
  const [blockedSlot, setBlockedSlot] = useState("");
  const [, setVerifiedSlot] = useState("");
  const [failedSlot, setFailedSlot] = useState("");
  const unavailable = !!slot && blockedSlot === slot;
  const conflictMessage = "Lịch của bạn đã được đặt, xin vui lòng chọn lại.";
  useEffect(() => {
    if (!slot) return;
    let active = true;
    const timer = window.setTimeout(() => {
      void quanTriApi<{ kha_dung: boolean }>(token, "lich-phong/kiem-tra-khung-gio?" + slot)
        .then((result) => {
          if (active) {
            setBlockedSlot(result.kha_dung ? "" : slot);
            setVerifiedSlot(slot);
            setFailedSlot("");
          }
        })
        .catch(() => {
          if (active) {
            setBlockedSlot("");
            setVerifiedSlot("");
            setFailedSlot(slot);
          }
        });
    }, 250);
    return () => {
      active = false;
      window.clearTimeout(timer);
    };
  }, [slot, token]);
  const auto =
    tinhGiaDon(
      room,
      kind,
      coreInterval.start,
      coreInterval.end,
      hours,
      selectedCombo
        ? {
            gia_combo: Number(selectedCombo.gia_combo) * (validQuantity ? quantity : 1),
            so_gio_bao_gom: selectedCombo.so_gio_bao_gom ?? null,
          }
        : undefined,
    ) +
    otherCombos +
    (earlyHours + lateHours) * (Number(room?.gia_phu_thu_gio) || 0);
  useEffect(() => {
    if (ready && !priceManual) setPrice(String(auto));
  }, [auto, ready, priceManual]);
  function currentHours() {
    if (kind !== "gio") {
      setFrom(hours[kind + "_tu"]);
      setTo(hours[kind + "_den"]);
    }
  }
  function changeKind(k: typeof kind) {
    setKind(k);
    setPriceManual(false);
    setCombo("");
    setComboQuantity("1");
    const t = goiYThoiGian(k, hours);
    setFrom(t.start);
    setTo(k === "gio" && room
      ? gioTraMacDinh(t.start, hours.gio_den, Number(room.so_gio_toi_thieu) || 1)
      : t.end);
  }
  const selectedHours = (+interval.end - +interval.start) / 3600000;
  const changes = don
    ? [
        ...(roomId !== don.phong_id
          ? ["Phòng: " + don.ten_phong + " → " + (room?.ten_phong || roomId)]
          : []),
        ...(Number.isFinite(interval.start.getTime()) &&
        interval.start.getTime() !== Date.parse(don.nhan_phong_luc)
          ? ["Nhận: " + lucVN(don.nhan_phong_luc) + " → " + lucVN(interval.start.toISOString())]
          : []),
        ...(Number.isFinite(interval.end.getTime()) &&
        interval.end.getTime() !== Date.parse(don.tra_phong_luc)
          ? ["Trả: " + lucVN(don.tra_phong_luc) + " → " + lucVN(interval.end.toISOString())]
          : []),
      ]
    : [];
  async function save(e: FormEvent) {
    e.preventDefault();
    setError("");
    if (unavailable) {
      setError(don ? "Khoảng giờ mới trùng với đơn khác hoặc lịch khóa." : conflictMessage);
      return;
    }
    if (!ready || !roomId || voucherBusy || voucherError) return;
    if (!validQuantity || !validExtra) {
      setError(
        validExtra ? "Nhập số lượng combo hợp lệ." : "Nhập số giờ phụ thu nguyên từ 0 đến 12.",
      );
      return;
    }
    if (
      !Number.isFinite(interval.start.getTime()) ||
      !Number.isFinite(interval.end.getTime()) ||
      interval.end <= interval.start
    ) {
      setError("Thời gian trả phải sau thời gian nhận");
      return;
    }
    setBusy(true);
    try {
      const body = {
        ten_khach: name,
        so_dien_thoai: phone,
        phong_id: roomId,
        hinh_thuc_dat: kind === "gio" ? "Theo giờ" : kind === "ngay" ? "Theo ngày" : "Theo đêm",
        combo_id: combo || null,
        ...(combo && (!don || combo !== don.combo_id || quantity !== (savedCombo?.so_luong ?? 1))
          ? { combo_so_luong: { [combo]: quantity } }
          : {}),
        ...(!don || voucherTouched ? { ma_voucher: voucher } : {}),
        gio_nhan_som: earlyHours,
        gio_tra_muon: lateHours,
        nhan_phong_luc: interval.start.toISOString(),
        tra_phong_luc: interval.end.toISOString(),
        so_khach: Number(guests),
        tien_phong: priceManual ? Number(price) : auto,
        ghi_chu: note,
        ...(!don || paymentTouched
          ? { trang_thai_thanh_toan: payment, tien_da_thanh_toan: Number(paid) }
          : {}),
        ...(don ? { trang_thai_sua: newState, ly_do_sua_trang_thai: stateReason } : {}),
      };
      const fingerprint = JSON.stringify(body);
      if (requestKey.current.body !== fingerprint)
        requestKey.current = { body: fingerprint, id: crypto.randomUUID() };
      await quanTriApi(
        token,
        "lich-phong/don-dat-phong" + (don ? "/" + don.id : ""),
        don ? "PUT" : "POST",
        don
          ? body
          : {
              ...body,
              khoa_yeu_cau: requestKey.current.id,
              so_dien_thoai: phone,
              trang_thai_thanh_toan: payment,
            },
      );
      await onSaved();
      onClose();
    } catch (e) {
      const message = e instanceof Error ? e.message : "Không lưu được đơn";
      if (slot && /Khoảng thời gian đã có khóa|Phòng có lịch trùng/i.test(message)) {
        setBlockedSlot(slot);
        setError(don ? "Khoảng giờ mới trùng với đơn khác hoặc lịch khóa." : conflictMessage);
      } else setError(message);
    } finally {
      setBusy(false);
    }
  }
  const dialog = (
    <section
      className={"fd-dialog" + (embedded ? " fd-embedded" : "")}
      role={embedded ? undefined : "dialog"}
      aria-modal={embedded ? undefined : true}
      aria-labelledby={embedded ? undefined : "fd-title"}
      aria-label={embedded ? "Tạo đơn đặt phòng" : undefined}
    >
      {!embedded && (
        <header>
          <h2 id="fd-title">{don ? "Chỉnh sửa đơn đặt phòng" : "Tạo đơn đặt phòng"}</h2>
          {unavailable && (
            <span role="img" aria-label="Phòng không thể đặt" title="Phòng không thể đặt">
              ⚠
            </span>
          )}
          <button aria-label="Đóng biểu mẫu đơn" disabled={busy} onClick={onClose}>
            ×
          </button>
        </header>
      )}
      <form onSubmit={save}>
        <div className="fd-tabs lp-create-switch" role="tablist" aria-label="Nội dung đơn">
          <button
            type="button"
            role="tab"
            aria-selected={formTab === "don"}
            className={formTab === "don" ? "active" : undefined}
            onClick={() => setFormTab("don")}
          >
            Giờ và thông tin
          </button>
          <button
            type="button"
            role="tab"
            aria-selected={formTab === "combo"}
            className={formTab === "combo" ? "active" : undefined}
            onClick={() => setFormTab("combo")}
          >
            Combo
          </button>
        </div>
        {formTab === "combo" && (
          <div className="fd-fields" role="tabpanel" aria-label="Combo">
            <label>
              Combo
              <select
                value={combo}
                onChange={(e) => {
                  setCombo(e.target.value);
                  setComboQuantity(
                    String(don?.combo_da_chon?.find((c) => c.id === e.target.value)?.so_luong ?? 1),
                  );
                  setPriceManual(false);
                }}
              >
                <option value="">Không chọn combo</option>
                {combos
                  .filter(
                    (c) =>
                      (!c.so_gio_bao_gom || kind === "gio") &&
                      (!c.bat_dau || Date.parse(c.bat_dau) <= interval.start.getTime()) &&
                      (!c.ket_thuc || Date.parse(c.ket_thuc) >= interval.end.getTime()) &&
                      (c.pham_vi === "toan_he_thong" ||
                        (c.pham_vi === "chi_nhanh" && c.chi_nhanh_ids.includes(branch)) ||
                        (c.pham_vi === "phong" && c.phong_ids.includes(roomId))),
                  )
                  .map((c) => (
                    <option key={c.id} value={c.id}>
                      {c.ten_combo} · {vnd(c.gia_combo)}
                    </option>
                  ))}
              </select>
            </label>
            {combo && selectedCombo?.so_gio_bao_gom == null && (
              <label>
                Số lượng combo
                <input
                  inputMode="numeric"
                  maxLength={2}
                  value={comboQuantity}
                  aria-invalid={!validQuantity}
                  onChange={(e) => {
                    setComboQuantity(e.target.value);
                    setPriceManual(false);
                  }}
                />
              </label>
            )}
          </div>
        )}
        <div className="fd-fields" style={formTab === "combo" ? { display: "none" } : undefined}>
          <label>
            Tên khách hàng
            <input
              required
              maxLength={150}
              value={name}
              onChange={(e) => {
                guestNameRevision.current++;
                autoGuestName.current = "";
                setName(e.target.value);
              }}
            />
          </label>
          <label>
            Số điện thoại
            <input
              type="tel"
              required
              value={phone}
              onChange={(e) => {
                guestNameRevision.current++;
                const previous = autoGuestName.current;
                autoGuestName.current = "";
                if (previous) setName((current) => current === previous ? "" : current);
                setPhone(e.target.value);
              }}
            />
          </label>
          <label>
            Chi nhánh
            <select
              value={branch}
              onChange={(e) => {
                setBranch(e.target.value);
                setRoomId("");
                setCombo("");
                setPriceManual(false);
              }}
            >
              <option value="">Chọn chi nhánh</option>
              {[
                ...new Map(
                  branches.length
                    ? branches.map(
                        (b) =>
                          [
                            b.id,
                            b.trang_thai === "Đang hoạt động"
                              ? b.ten_homestay
                              : b.ten_homestay + " · " + b.trang_thai,
                          ] as const,
                      )
                    : rooms.map((r) => [r.homestay_id, r.ten_homestay] as const),
                ).entries(),
              ].map(([id, n]) => (
                <option key={id} value={id}>
                  {n}
                </option>
              ))}
            </select>
          </label>
          <label>
            Loại phòng muốn đặt
            <select
              value={kind}
              disabled={!ready}
              onChange={(e) => changeKind(e.target.value as typeof kind)}
            >
              <option value="gio">Theo giờ</option>
              <option value="ngay">Theo ngày</option>
              <option value="dem">Qua đêm</option>
            </select>
          </label>
          <label>
            Phòng
            <select
              required
              value={roomId}
              onChange={(e) => {
                setRoomId(e.target.value);
                if (kind === "gio" && !don) {
                  const nextRoom = rooms.find((r) => r.id === e.target.value);
                  setTo(gioTraMacDinh(from, hours.gio_den, Number(nextRoom?.so_gio_toi_thieu) || 1));
                } else currentHours();
                setCombo("");
                setPriceManual(false);
              }}
            >
              <option value="">Chọn phòng</option>
              {don && !rooms.some((r) => r.id === don.phong_id) && (
                <option value={don.phong_id}>{don.ten_phong}</option>
              )}
              {rooms
                .filter(
                  (r) =>
                    (!branch || r.homestay_id === branch) &&
                    r[
                      kind === "gio"
                        ? "cho_dat_theo_gio"
                        : kind === "ngay"
                          ? "cho_dat_theo_ngay"
                          : "cho_dat_theo_dem"
                    ],
                )
                .map((r) => (
                  <option key={r.id} value={r.id}>
                    {r.ten_phong} · {r.ten_loai}
                  </option>
                ))}
            </select>
          </label>
          <div className="fd-field">
            <span>Khoảng ngày</span>
            <RangePicker
              compact
              start={start}
              end={end}
              minDate={don ? undefined : ngayDatSomNhat(kind)}
              onChange={(a, b) => {
                setStart(a);
                setEnd(b);
                currentHours();
                setPriceManual(false);
              }}
            />
          </div>
          {kind === "gio" ? (
            <div className="fd-field fd-full">
              <span>Khung giờ</span>
              <div className="fd-times">
                <TimePicker
                  label="Giờ nhận"
                  placeholder="Từ giờ"
                  firstValue={hours.gio_tu}
                  maxValue={hours.gio_den}
                  value={from}
                  onChange={(v) => {
                    setFrom(v);
                    if (start === end && (!to || to <= v))
                      setTo(gioTraMacDinh(v, hours.gio_den, Number(room?.so_gio_toi_thieu) || 1));
                    setPriceManual(false);
                  }}
                />
                <span aria-hidden="true">–</span>
                <TimePicker
                  label="Giờ trả"
                  placeholder="Đến giờ"
                  firstValue={hours.gio_tu}
                  minValue={start === end ? from : undefined}
                  maxValue={hours.gio_den}
                  value={to}
                  onChange={(v) => {
                    setTo(v);
                    setPriceManual(false);
                  }}
                />
              </div>
            </div>
          ) : (
            <p className="fd-full fd-summary">
              {Number.isFinite(selectedHours) && selectedHours > 0 && (
                <>{selectedHours.toLocaleString("vi-VN")} giờ · Check-in: {lucVN(interval.start.toISOString())} · Check-out:{" "}
                  {lucVN(interval.end.toISOString())}</>
              )}
            </p>
          )}
          <label>
            Voucher
            <input
              aria-label="Voucher đơn quản trị"
              value={voucher}
              maxLength={40}
              onChange={(e) => {
                setVoucher(e.target.value.toUpperCase());
                setVoucherTouched(true);
              }}
            />
            {voucherBusy && <small>Đang kiểm tra…</small>}
            {voucherError && <small role="alert">{voucherError}</small>}
            {discount > 0 && <small>Giảm {vnd(discount)}</small>}
          </label>
          {kind !== "gio" &&
            (
              [
                ["Check-in sớm (giờ)", early, setEarly],
                ["Check-out muộn (giờ)", late, setLate],
              ] as const
            ).map(([label, value, setValue]) => (
              <label key={label}>
                {label}
                <input
                  inputMode="numeric"
                  maxLength={2}
                  value={value}
                  onChange={(e) => {
                    setValue(e.target.value);
                    setPriceManual(false);
                  }}
                />
              </label>
            ))}
          <label>
            Số khách
            <input
              type="number"
              required
              min={1}
              max={100}
              value={guests}
              onChange={(e) => setGuests(e.target.value)}
            />
          </label>
          <label>
            Tiền phòng
            <NhapTien
              required
              value={price}
              onValueChange={(v) => {
                setPrice(v);
                setPriceManual(true);
              }}
            />
          </label>
          <label>
            Thanh toán
            <select
              value={payment}
              onChange={(e) => {
                setPayment(e.target.value);
                setPaymentTouched(true);
              }}
            >
              <option>Chưa thanh toán</option>
              <option value="Cọc">Đã cọc</option>
              <option value="Đủ">Đã thanh toán</option>
            </select>
          </label>
          <label>
            Số tiền đã thanh toán
            <NhapTien
              required
              readOnly={payment !== "Cọc"}
              value={paid}
              onValueChange={(v) => {
                setPaid(v);
                setPaymentTouched(true);
              }}
            />
          </label>
          {don && (
            <>
              <label>
                Trạng thái đơn
                <select value={newState} onChange={(e) => setNewState(e.target.value)}>
                  {[
                    "Chờ xác nhận",
                    "Đã xác nhận",
                    "Đã nhận phòng",
                    "Đã trả phòng",
                    "Không nhận phòng",
                    ...(don.trang_thai === "Chờ thanh toán" ? ["Chờ thanh toán"] : []),
                  ].map((v) => (
                    <option key={v}>{v}</option>
                  ))}
                </select>
              </label>
              {newState !== don.trang_thai && (
                <label>
                  Lý do sửa thao tác
                  <input
                    required
                    maxLength={500}
                    value={stateReason}
                    onChange={(e) => setStateReason(e.target.value)}
                    placeholder="Ghi rõ thao tác bấm nhầm…"
                  />
                </label>
              )}
            </>
          )}
          <div className="fd-full fd-price">
            <span>Giá tổng: {vnd(auto)}</span>{" "}
            <span>Giảm: {vnd(Math.max(0, auto - fullAmount))}</span>{" "}
            {priceManual && (
              <button type="button" onClick={() => setPriceManual(false)}>
                Dùng giá tự tính
              </button>
            )}
          </div>
          <label className="fd-full">
            Ghi chú
            <textarea maxLength={2000} value={note} onChange={(e) => setNote(e.target.value)} />
          </label>
        </div>
        {changes.length > 0 && (
          <div className="fd-changes">
            <strong>Thay đổi dự kiến</strong>
            {changes.map((c) => (
              <p key={c}>{c}</p>
            ))}
          </div>
        )}
        {slot && (unavailable || failedSlot === slot) && (
          <p className="cn-error" role="status">
            {unavailable ? "Không trống trong khoảng đã chọn" : "Chưa kiểm tra được lịch"}
          </p>
        )}
        {error && (
          <p className="cn-error" role="alert">
            {error}
          </p>
        )}
        <footer>
          <button type="button" disabled={busy} onClick={onClose}>
            Thoát
          </button>
          {formTab === "combo" ? (
            <button type="button" onClick={() => setFormTab("don")}>
              Về đơn đặt phòng
            </button>
          ) : (
            <button
              type="submit"
              disabled={
                busy || !ready || voucherBusy || !!voucherError || !validQuantity || !validExtra
              }
            >
              {busy ? "Đang lưu…" : "Lưu đơn"}
            </button>
          )}
        </footer>
      </form>
    </section>
  );
  return embedded
    ? dialog
    : createPortal(
        <div
          className="fd-backdrop"
          onMouseDown={(e) => {
            if (e.target === e.currentTarget && !busy) onClose();
          }}
        >
          {dialog}
        </div>,
        document.body,
      );
}
