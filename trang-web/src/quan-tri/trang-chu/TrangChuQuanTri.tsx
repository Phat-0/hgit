import { useEffect, useState } from "react";
import {
  type Khoi,
  type NoiDungTrangChu,
  macDinh,
  layGiaoDien,
} from "../../dung-chung/du-lieu/trang-chu-noi-dung";
import "./trang-chu-quan-tri.css";
import charmyLogo from "../../dung-chung/giao-dien/charmy-trong-suot.svg";
import AnhDauTrang from "./AnhDauTrang";
import AnhPhongNoi from "../../dung-chung/giao-dien/AnhPhongNoi";
const khoiMoi = (): Khoi => ({
  hien: true,
  tieu_de: "Nội dung mới",
  noi_dung: "",
  anh: "",
});
type Row = {
  ban_nhap: NoiDungTrangChu;
  da_xuat_ban: NoiDungTrangChu;
  phien_ban: number;
  xuat_ban_luc: string | null;
};
export default function TrangChuQuanTri({ token }: { token: string }) {
  useEffect(() => {
    const outside = (event: PointerEvent) => {
      if (!(event.target instanceof Node)) return;
      for (const menu of document.querySelectorAll(".tc-page details[open]")) {
        if (!menu.contains(event.target)) menu.removeAttribute("open");
      }
    };
    document.addEventListener("pointerdown", outside);
    return () => document.removeEventListener("pointerdown", outside);
  }, []);
  const [preview, setPreview] = useState("");
  const [featureBranch, setFeatureBranch] = useState("");
  const [options, setOptions] = useState<{
      phong: {
        id: string;
        ten_phong: string;
        homestay_id?: string;
        ten_homestay: string;
        anh_chon?: { id: string; url: string | null }[];
      }[];
      combo: {
        id: string;
        ten_combo: string;
        pham_vi?: string;
        chi_nhanh_ids?: string[];
        phong_ids?: string[];
      }[];
      chi_nhanh: { id: string; ten_homestay: string }[];
    }>({ phong: [], combo: [], chi_nhanh: [] }),
    [optionError, setOptionError] = useState("");
  useEffect(() => {
    let active = true;
    void fetch("/api/khach/gioi-thieu")
      .then(async (r) => {
        if (!r.ok) throw Error("Chưa tải được danh sách nổi bật");
        return r.json();
      })
      .then((d) => {
        if (active)
          setOptions({
            phong: Array.isArray(d.phong) ? d.phong : [],
            combo: Array.isArray(d.combo) ? d.combo : [],
            chi_nhanh: Array.isArray(d.chi_nhanh) ? d.chi_nhanh : [],
          });
      })
      .catch((e) => {
        if (active) setOptionError(e.message);
      });
    return () => {
      active = false;
    };
  }, []);
  const [data, setData] = useState<NoiDungTrangChu>(macDinh),
    [revision, setRevision] = useState(0),
    [published, setPublished] = useState<string | null>(null),
    [busy, setBusy] = useState(false),
    [error, setError] = useState(""),
    [notice, setNotice] = useState(""),
    [dirty, setDirty] = useState(false);
  async function api(path = "", method = "GET", body?: unknown) {
    const upload = body instanceof FormData;
    const r = await fetch("/api/quan-tri/trang-chu" + path, {
      method,
      headers: {
        Authorization: "Bearer " + token,
        ...(body && !upload ? { "Content-Type": "application/json" } : {}),
      },
      body: body ? (upload ? body : JSON.stringify(body)) : undefined,
    });
    const d = await r.json();
    if (!r.ok) throw Error(d.message || "Không thể xử lý Trang chủ");
    return d;
  }
  function apply(row: Row) {
    setData({
      ...row.ban_nhap,
      giao_dien: {
        ...layGiaoDien(row.ban_nhap.giao_dien),
        hien_hoat_anh: true,
        hien_thong_ke: true,
        hien_danh_gia: true,
        hien_ban_do: true,
      },
    });
    setRevision(row.phien_ban);
    setPublished(row.xuat_ban_luc);
    setDirty(false);
  }
  async function load() {
    if (dirty && !window.confirm("Tải lại sẽ bỏ thay đổi chưa xuất bản. Tiếp tục?")) return;
    setBusy(true);
    setError("");
    try {
      apply(await api());
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  useEffect(() => {
    void load();
  }, [token]);
  useEffect(() => {
    const fn = (e: BeforeUnloadEvent) => {
      if (dirty) {
        e.preventDefault();
        e.returnValue = "";
      }
    };
    window.addEventListener("beforeunload", fn);
    return () => window.removeEventListener("beforeunload", fn);
  }, [dirty]);
  function change(next: NoiDungTrangChu) {
    setData(next);
    setDirty(true);
    setNotice("");
  }
  async function publish() {
    setBusy(true);
    setError("");
    try {
      apply(
        await api("", "PUT", {
          cau_hinh: data,
          phien_ban: revision,
          xuat_ban: true,
        }),
      );
      setNotice("Đã xuất bản trang chủ.");
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  async function image(file: File | undefined, replace: (url: string) => void) {
    if (!file) return;
    setBusy(true);
    setError("");
    try {
      if (file.size > 5242880) throw Error("Ảnh tối đa 5 MB");
      const body = new FormData();
      body.append("file", file);
      const r = await api("/anh", "POST", body);
      replace(r.url);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  function block(
    title: string,
    b: Khoi | null,
    onChange: (v: Khoi) => void,
    role?: "hero" | "footer",
  ) {
    const x = b || { ...khoiMoi(), hien: false };
    return (
      <fieldset className="tc-block" disabled={busy}>
        <legend>{title}</legend>

        <label>
          Tiêu đề
          {role === "hero" ? (
            <textarea
              rows={2}
              maxLength={180}
              value={x.tieu_de}
              onChange={(e) => onChange({ ...x, tieu_de: e.target.value })}
            />
          ) : (
            <input
              maxLength={180}
              value={x.tieu_de}
              onChange={(e) => onChange({ ...x, tieu_de: e.target.value })}
            />
          )}
        </label>
        <label>
          Nội dung
          <textarea
            maxLength={4000}
            rows={3}
            value={x.noi_dung}
            onChange={(e) => onChange({ ...x, noi_dung: e.target.value })}
          />
        </label>
        {role === "hero" ? (
          <AnhDauTrang value={x} phong={options.phong} onChange={onChange} onUpload={image} />
        ) : role !== "footer" ? (
          <div className="tc-image">
            <label>
              Ảnh
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp"
                onChange={(e) => {
                  void image(e.target.files?.[0], (url) => onChange({ ...x, anh: url }));
                  e.target.value = "";
                }}
              />
            </label>
            {x.anh && (
              <div className="tc-image-thumb">
                <button
                  type="button"
                  onClick={() => setPreview(x.anh)}
                  aria-label={"Phóng to ảnh " + title}
                >
                  <img src={x.anh} alt={x.tieu_de} />
                </button>
                <button
                  type="button"
                  className="tc-image-remove"
                  aria-label={"Bỏ ảnh " + title}
                  onClick={() => onChange({ ...x, anh: "" })}
                >
                  ×
                </button>
              </div>
            )}
          </div>
        ) : null}
        {title.includes("Giới thiệu") && (
          <button
            type="button"
            onClick={() =>
              onChange({
                ...x,
                tieu_de: "Nghỉ yên, tận hưởng từng khoảnh khắc.",
                noi_dung: "Không gian riêng tư, tiện nghi vừa đủ cho một kỳ nghỉ thoải mái.",
              })
            }
          >
            Dùng nội dung giới thiệu gợi ý
          </button>
        )}
        {role === "footer" && (
          <div className="tc-contact-fields">
            {(
              [
                ["dia_chi", "Địa chỉ liên hệ"],
                ["dien_thoai", "Số điện thoại liên hệ"],
                ["zalo", "Liên kết Zalo (HTTPS)"],
                ["facebook", "Facebook (HTTPS)"],
                ["instagram", "Instagram (HTTPS)"],
                ["tiktok", "TikTok (HTTPS)"],
                ["chinh_sach", "Chính sách (HTTPS)"],
                ["ban_quyen", "Dòng bản quyền"],
              ] as const
            ).map(([key, label]) => (
              <label key={key}>
                {label}
                <input
                  type="text"
                  maxLength={key === "dien_thoai" ? 30 : 500}
                  value={x[key] || ""}
                  onChange={(e) => onChange({ ...x, [key]: e.target.value })}
                />
              </label>
            ))}
          </div>
        )}
      </fieldset>
    );
  }
  const ui = layGiaoDien(data.giao_dien);
  function setUi(key: keyof typeof ui, value: string | number | boolean | string[]) {
    change({ ...data, giao_dien: { ...ui, [key]: value } });
  }
  return (
    <section className="tc-page">
      <div className="tc-toolbar">
        <a href="/" target="_blank" rel="noopener noreferrer">
          ↗ Xem trang khách
        </a>
        <button disabled={busy} onClick={() => void load()}>
          ↻ Tải lại
        </button>
        <button disabled={busy || !revision} onClick={() => void publish()}>
          Xuất bản trang chủ
        </button>
      </div>
      <p>
        Đường dẫn trang khách:{" "}
        <a href="/" target="_blank" rel="noopener noreferrer">
          {window.location.origin}/
        </a>
      </p>
      <p>
        {dirty ? "Có thay đổi chưa xuất bản. " : ""}Bản xuất bản gần nhất:{" "}
        {published ? new Date(published).toLocaleString("vi-VN") : "Chưa có"}.
      </p>
      {error && (
        <p className="cn-error" role="alert">
          {error}
        </p>
      )}
      {notice && <p role="status">{notice}</p>}
      <fieldset className="tc-block tc-design" disabled={busy}>
        <legend>00 · Thương hiệu và nền</legend>
        <div className="tc-design-grid">
          {[
            ["ten_web", "Tên website"],
            ["khau_hieu", "Dòng giới thiệu ngắn"],
          ].map(([key, label]) => (
            <label key={key}>
              {label}
              <input
                maxLength={150}
                value={String(ui[key as keyof typeof ui])}
                onChange={(e) => setUi(key as keyof typeof ui, e.target.value)}
              />
            </label>
          ))}
          <label>
            Màu nền tối bên dưới
            <input
              type="color"
              value={ui.mau_nen}
              onChange={(e) => setUi("mau_nen", e.target.value)}
            />
          </label>
          <div className="tc-image-setting">
            <label>
              Ảnh nền đầu trang
              <input
                type="file"
                accept="image/jpeg,image/png,image/webp"
                onChange={(e) => {
                  void image(e.target.files?.[0], (url) => setUi("anh_nen_chung", url));
                  e.target.value = "";
                }}
              />
            </label>
            {ui.anh_nen_chung && (
              <div className="tc-image-thumb">
                <img src={ui.anh_nen_chung} alt="Ảnh nền đầu trang" />
                <button
                  type="button"
                  className="tc-image-remove"
                  aria-label="Bỏ ảnh nền đầu trang"
                  onClick={() => setUi("anh_nen_chung", "")}
                >
                  ×
                </button>
              </div>
            )}
          </div>
          <label>
            Chữ nhấn cuối tiêu đề
            <input
              maxLength={80}
              value={ui.chu_nhan_dau_trang || ""}
              onChange={(e) => setUi("chu_nhan_dau_trang", e.target.value)}
            />
          </label>
          <label>
            Font tiêu đề đầu trang
            <select
              value={ui.font_chu || "georgia"}
              onChange={(e) => setUi("font_chu", e.target.value)}
            >
              <option value="georgia">Home Serif</option>
              <option value="palatino">Palatino</option>
              <option value="system">Sans-serif</option>
              <option value="tahoma">Tahoma</option>
            </select>
          </label>
          <label className="tc-toggle">
            <input
              type="checkbox"
              checked={!!ui.hien_nen_logo}
              onChange={(e) => setUi("hien_nen_logo", e.target.checked)}
            />{" "}
            Hiện nền logo
          </label>
          <label>
            Màu nền logo
            <input
              type="color"
              disabled={!ui.hien_nen_logo}
              value={ui.mau_nen_logo || "#261e18"}
              onChange={(e) => setUi("mau_nen_logo", e.target.value)}
            />
          </label>
          <label>
            Màu nút chính
            <input
              type="color"
              value={ui.mau_nhan}
              onChange={(e) => setUi("mau_nhan", e.target.value)}
            />
          </label>
          {data.the.some((b) => b.hien) && (
            <label>
              Số thẻ mỗi hàng
              <select value={ui.so_cot} onChange={(e) => setUi("so_cot", Number(e.target.value))}>
                {[2, 3, 4].map((n) => (
                  <option key={n}>{n}</option>
                ))}
              </select>
            </label>
          )}
          <label>
            Vị trí ảnh nổi
            <select
              value={String(ui.anh_ben_trai)}
              onChange={(e) => setUi("anh_ben_trai", e.target.value === "true")}
            >
              <option value="false">Bên phải</option>
              <option value="true">Bên trái</option>
            </select>
          </label>
        </div>
        <div
          className="tc-preview"
          style={{
            fontFamily: '"Home Serif",Georgia,serif',
            background: ui.mau_nen,
            backgroundImage: ui.anh_nen_chung
              ? `url(${JSON.stringify(ui.anh_nen_chung)})`
              : undefined,
            backgroundSize: "cover",
            backgroundPosition: "center",
          }}
        >
          <img
            className="tc-logo-preview"
            src={charmyLogo}
            alt={ui.ten_web}
            style={{ backgroundColor: ui.hien_nen_logo ? ui.mau_nen_logo : undefined }}
          />
          <small>{ui.khau_hieu}</small>
          <h3>
            {data.hero?.tieu_de} {ui.chu_nhan_dau_trang && <em>{ui.chu_nhan_dau_trang}</em>}
          </h3>
          <p>{data.hero?.noi_dung}</p>
          <span style={{ background: ui.mau_nhan }}>Xem trước màu nút</span>
        </div>
      </fieldset>
      <div className="tc-grid">
        {block(
          "01 · Đầu trang: nội dung và dải ảnh",
          data.hero,
          (b) => change({ ...data, hero: b }),
          "hero",
        )}
        {block("02 · Giới thiệu bổ sung", data.gioi_thieu, (b) =>
          change({ ...data, gioi_thieu: b }),
        )}
      </div>
      <div className="tc-section-head">
        <h2>03 · Các thẻ nội dung bổ sung</h2>
        <button
          disabled={busy || data.the.length >= 8}
          onClick={() => change({ ...data, the: [...data.the, khoiMoi()] })}
        >
          + Thêm thẻ ({data.the.length}/8)
        </button>
      </div>
      <div className="tc-grid">
        {data.the.map((b, i) => (
          <div key={i}>
            {block("Thẻ " + (i + 1), b, (next) =>
              change({
                ...data,
                the: data.the.map((v, j) => (j === i ? next : v)),
              }),
            )}
            <div className="tc-card-actions">
              <button
                disabled={busy || i === 0}
                onClick={() => {
                  const a = [...data.the];
                  [a[i - 1], a[i]] = [a[i], a[i - 1]];
                  change({ ...data, the: a });
                }}
              >
                ↑ Lên
              </button>
              <button
                disabled={busy || i === data.the.length - 1}
                onClick={() => {
                  const a = [...data.the];
                  [a[i + 1], a[i]] = [a[i], a[i + 1]];
                  change({ ...data, the: a });
                }}
              >
                ↓ Xuống
              </button>
              <button
                disabled={busy}
                onClick={() => {
                  if (window.confirm("Xóa thẻ này khỏi bản nháp?"))
                    change({
                      ...data,
                      the: data.the.filter((_, j) => i !== j),
                    });
                }}
              >
                Xóa thẻ
              </button>
            </div>
          </div>
        ))}
      </div>
      <fieldset className="tc-block tc-search-settings" disabled={busy}>
        <legend>04 · Tìm phòng và kết quả phòng trống</legend>
        <label className="tc-toggle">
          <input
            type="checkbox"
            checked={data.hien_phong}
            onChange={(e) => change({ ...data, hien_phong: e.target.checked })}
          />
          Hiện bộ tìm phòng và danh mục lưu trú
        </label>
      </fieldset>
      <h2 className="tc-stage-title">05 · Tab Giá phòng và Combo</h2>
      {optionError && <p role="alert">{optionError}</p>}
      <label className="tc-feature-branch">
        Chi nhánh
        <select value={featureBranch} onChange={(e) => setFeatureBranch(e.target.value)}>
          <option value="">Tất cả chi nhánh</option>
          {options.chi_nhanh.map((b) => (
            <option key={b.id} value={b.id}>
              {b.ten_homestay}
            </option>
          ))}
        </select>
      </label>
      <div className="tc-feature-grid">
        <fieldset className="tc-block" disabled={busy}>
          <legend>Phòng nổi bật · {(ui.phong_noi_bat || []).length}/20</legend>

          <div className="tc-feature-options">
            {options.phong
              .filter((p) => !featureBranch || p.homestay_id === featureBranch)
              .map((p) => (
                <label key={p.id}>
                  <input
                    type="checkbox"
                    checked={(ui.phong_noi_bat || []).includes(p.id)}
                    onChange={(e) =>
                      setUi(
                        "phong_noi_bat",
                        e.target.checked
                          ? [...(ui.phong_noi_bat || []), p.id].slice(0, 20)
                          : (ui.phong_noi_bat || []).filter((id) => id !== p.id),
                      )
                    }
                  />
                  <span>
                    {p.ten_phong}
                    <small>{p.ten_homestay}</small>
                  </span>
                </label>
              ))}
          </div>
        </fieldset>
        <fieldset className="tc-block" disabled={busy}>
          <legend>Combo nổi bật · {(ui.combo_noi_bat || []).length}/20</legend>
          <label className="tc-toggle">
            <input
              type="checkbox"
              checked={data.hien_combo !== false}
              onChange={(e) => change({ ...data, hien_combo: e.target.checked })}
            />
            Hiện Combo
          </label>

          <div className="tc-feature-options">
            {options.combo
              .filter(
                (c) =>
                  !featureBranch ||
                  ["toan_he_thong", "Tất cả"].includes(c.pham_vi || "") ||
                  c.chi_nhanh_ids?.includes(featureBranch) ||
                  options.phong.some(
                    (p) => p.homestay_id === featureBranch && c.phong_ids?.includes(p.id),
                  ),
              )
              .map((c) => (
                <label key={c.id}>
                  <input
                    type="checkbox"
                    checked={(ui.combo_noi_bat || []).includes(c.id)}
                    onChange={(e) =>
                      setUi(
                        "combo_noi_bat",
                        e.target.checked
                          ? [...(ui.combo_noi_bat || []), c.id].slice(0, 20)
                          : (ui.combo_noi_bat || []).filter((id) => id !== c.id),
                      )
                    }
                  />
                  <span>{c.ten_combo}</span>
                </label>
              ))}
          </div>
        </fieldset>
      </div>
      <div className="tc-bottom-settings">
        <fieldset className="tc-block tc-review-settings" disabled={busy}>
          <legend>06 · Đánh giá khách hàng</legend>
          <label>
            Tiêu đề
            <input
              maxLength={150}
              value={ui.tieu_de_danh_gia || "Khách hàng nói về HomeStay"}
              onChange={(e) => setUi("tieu_de_danh_gia", e.target.value)}
            />
          </label>
        </fieldset>
        <section className="tc-footer-settings">
          {block(
            "07 · Footer: logo, nội dung và liên hệ",
            data.chan_trang,
            (b) => change({ ...data, chan_trang: b }),
            "footer",
          )}
        </section>
      </div>
      {preview && (
        <AnhPhongNoi url={preview} title="Ảnh Trang chủ" onClose={() => setPreview("")} />
      )}
    </section>
  );
}
