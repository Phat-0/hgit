import BieuTuong from "../../dung-chung/giao-dien/BieuTuong";
import { useEffect, useState } from "react";
import { qlApi, tien, luc } from "../khach-hang/api";
import "../khach-hang/quan-ly.css";
import { RangePicker } from "../../dung-chung/lich/RangePicker";
import NhapTien from "../../dung-chung/bieu-mau/NhapTien";
import { TimePicker } from "../../dung-chung/lich/GioNuaTieng";
const blank = () => ({
  ma_khuyen_mai: "",
  ten_khuyen_mai: "",
  loai_giam: "Phần trăm",
  gia_tri: "",
  giam_toi_da: "",
  don_toi_thieu: "0",
  gioi_han_su_dung: "",
  bat_dau: "",
  ket_thuc: "",
  trang_thai: "Đang hoạt động",
  homestay_id: "",
});
const local = (s: string) =>
  s ? new Date(+new Date(s) + 7 * 3600000).toISOString().slice(0, 16) : "";
export default function Voucher({ token }: { token: string }) {
  const [data, setData] = useState<any>({ voucher: [], chi_nhanh: [] }),
    [loading, setLoading] = useState(true),
    [edit, setEdit] = useState<any>(null),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false),
    [recipients, setRecipients] = useState<any[] | null>(null),
    [sendId, setSendId] = useState(""),
    [chosen, setChosen] = useState<string[]>([]),
    [notice, setNotice] = useState(""),
    [search, setSearch] = useState("");
  async function load() {
    try {
      setData(await qlApi(token, "voucher"));
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setLoading(false);
    }
  }
  useEffect(() => {
    void load();
  }, [token]);
  return (
    <section className="ql-page">
      <div className="ql-head">
        <button
          onClick={() => {
            setError("");
            setEdit(blank());
          }}
        >
          + Thêm voucher
        </button>
      </div>
      {error && !edit && <p className="ql-error">{error}</p>}
      {notice && <p role="status">{notice}</p>}
      <div className="ql-table voucher-table voucher-table-spaced" aria-busy={loading}>
        <table>
          <thead>
            <tr>
              {["Mã / tên", "Ưu đãi", "Thời hạn", "Lượt dùng", "Trạng thái", ""].map((x, i) => (
                <th key={i}>{x}</th>
              ))}
            </tr>
          </thead>
          <tbody>
            {loading && (
              <tr>
                <td colSpan={6}>Đang tải voucher…</td>
              </tr>
            )}
            {!loading && !data.voucher.length && (
              <tr>
                <td colSpan={6}>Chưa có voucher</td>
              </tr>
            )}
            {data.voucher.map((v: any) => (
              <tr key={v.id}>
                <td>
                  <strong className="voucher-code">{v.ma_khuyen_mai}</strong>
                  <span className="voucher-name">{v.ten_khuyen_mai}</span>
                </td>
                <td>
                  <strong className="voucher-value">
                    {v.loai_giam === "Phần trăm" ? v.gia_tri + "%" : tien(v.gia_tri)}
                  </strong>
                  <span className="voucher-condition">
                    Đơn từ {tien(v.don_toi_thieu)}
                    {v.giam_toi_da !== null ? " · Tối đa " + tien(v.giam_toi_da) : ""}
                  </span>
                </td>
                <td className="voucher-date-cell">
                  <span>{luc(v.bat_dau)}</span>
                  <span>→ {luc(v.ket_thuc)}</span>
                </td>
                <td>
                  {v.da_dung} / {v.gioi_han_su_dung ?? "∞"}
                </td>
                <td>
                  <span className="voucher-state" data-active={v.trang_thai === "Đang hoạt động"}>
                    {v.trang_thai}
                  </span>
                </td>
                <td>
                  <div className="ql-actions">
                    <button
                      onClick={() =>
                        setEdit({
                          ...v,
                          bat_dau: local(v.bat_dau),
                          ket_thuc: local(v.ket_thuc),
                          homestay_id: v.homestay_id || "",
                          giam_toi_da: v.giam_toi_da ?? "",
                          gioi_han_su_dung: v.gioi_han_su_dung ?? "",
                        })
                      }
                      aria-label="Sửa voucher"
                      title="Sửa voucher"
                    >
                      <BieuTuong ten="edit" size={16} />
                    </button>
                    <button
                      onClick={async () => {
                        setError("");
                        try {
                          setRecipients(await qlApi(token, "voucher/khach"));
                          setSendId(v.id);
                          setChosen([]);
                        } catch (e) {
                          setError((e as Error).message);
                        }
                      }}
                      aria-label="Gửi voucher cho khách"
                      title="Gửi khách"
                    >
                      <BieuTuong ten="send" size={16} />
                    </button>
                    <button
                      onClick={() =>
                        void navigator.clipboard
                          .writeText(v.ma_khuyen_mai)
                          .catch(() => setError("Không sao chép được; chọn mã để sao chép"))
                      }
                      aria-label="Sao chép mã voucher"
                      title="Sao chép mã"
                    >
                      <BieuTuong ten="copy" size={16} />
                    </button>
                  </div>
                </td>
              </tr>
            ))}
          </tbody>
        </table>
      </div>
      {edit && (
        <form
          className="ql-card ql-form voucher-form"
          style={{ marginTop: 12 }}
          onSubmit={async (e) => {
            e.preventDefault();
            setBusy(true);
            setError("");
            try {
              const start = new Date(edit.bat_dau + ":00+07:00");
              const end = new Date(edit.ket_thuc + ":00+07:00");
              if (!Number.isFinite(+start) || !Number.isFinite(+end) || start >= end)
                throw new Error("Chọn ngày và giờ kết thúc sau thời điểm bắt đầu.");
              const body = {
                ...edit,
                giam_toi_da: edit.loai_giam === "Phần trăm" ? edit.giam_toi_da : null,
                bat_dau: start.toISOString(),
                ket_thuc: end.toISOString(),
              };
              await qlApi(
                token,
                "voucher" + (edit.id ? "/" + edit.id : ""),
                edit.id ? "PUT" : "POST",
                body,
              );
              setEdit(null);
              await load();
            } catch (e) {
              setError((e as Error).message);
            } finally {
              setBusy(false);
            }
          }}
        >
          <label>
            Loại giảm
            <select
              value={edit.loai_giam}
              onChange={(e) =>
                setEdit({ ...edit, loai_giam: e.target.value, gia_tri: "", giam_toi_da: "" })
              }
            >
              <option>Phần trăm</option>
              <option>Số tiền</option>
            </select>
          </label>
          {[
            "ma_khuyen_mai",
            "ten_khuyen_mai",
            "gia_tri",
            "don_toi_thieu",
            "giam_toi_da",
            "gioi_han_su_dung",
          ].map((key, i) =>
            key === "giam_toi_da" && edit.loai_giam !== "Phần trăm" ? null : (
              <label key={key}>
                {
                  [
                    "Mã voucher",
                    "Tên voucher",
                    "Giá trị giảm",
                    "Đơn tối thiểu",
                    "Giảm tối đa",
                    "Giới hạn lượt",
                  ][i]
                }
                {key === "gia_tri" && (edit.loai_giam === "Số tiền" ? " (.000 đ)" : " (%)")}
                {key === "giam_toi_da" || (key === "gia_tri" && edit.loai_giam === "Số tiền") ? (
                  <NhapTien
                    required={key === "gia_tri"}
                    value={edit[key]}
                    onValueChange={(value) =>
                      setEdit((current: any) => ({ ...current, [key]: value }))
                    }
                  />
                ) : (
                  <input
                    aria-label={
                      [
                        "Mã voucher",
                        "Tên voucher",
                        "Giá trị giảm",
                        "Đơn tối thiểu",
                        "Giảm tối đa",
                        "Giới hạn lượt",
                      ][i]
                    }
                    required={![4, 5].includes(i)}
                    type={i > 1 ? "number" : "text"}
                    min={
                      i === 2 ? (edit.loai_giam === "Phần trăm" ? 0.01 : 0.001) : i === 5 ? 1 : 0
                    }
                    max={i === 2 && edit.loai_giam === "Phần trăm" ? 100 : undefined}
                    step={key === "gia_tri" ? (edit.loai_giam === "Phần trăm" ? 0.01 : 0.001) : 1}
                    value={
                      key === "gia_tri" && edit.loai_giam === "Số tiền" && edit[key] !== ""
                        ? Number(edit[key]) / 1000
                        : edit[key]
                    }
                    onChange={(e) =>
                      setEdit({
                        ...edit,
                        [key]:
                          key === "gia_tri" && edit.loai_giam === "Số tiền" && e.target.value !== ""
                            ? Number(e.target.value) * 1000
                            : e.target.value,
                      })
                    }
                  />
                )}
              </label>
            ),
          )}
          <div className="voucher-validity voucher-validity-inline voucher-validity-calendar">
            <div className="voucher-calendar-date">
              <span>Ngày áp dụng</span>
              <RangePicker
                start={edit.bat_dau.slice(0, 10)}
                end={edit.ket_thuc.slice(0, 10)}
                ariaLabel="Chọn ngày áp dụng voucher"
                placeholder="Chọn khoảng ngày"
                disabled={busy}
                onChange={(start, end) =>
                  setEdit({
                    ...edit,
                    bat_dau: start + "T" + (edit.bat_dau.slice(11) || "00:00"),
                    ket_thuc: end + "T" + (edit.ket_thuc.slice(11) || "23:30"),
                  })
                }
              />
            </div>
            <div className="voucher-validity-hours">
              <label>
                Giờ bắt đầu{" "}
                <TimePicker
                  label="Giờ bắt đầu voucher"
                  value={edit.bat_dau.slice(11) || "00:00"}
                  onChange={(value) => {
                    if (edit.bat_dau)
                      setEdit({ ...edit, bat_dau: edit.bat_dau.slice(0, 10) + "T" + value });
                  }}
                />
              </label>
              <label>
                Giờ kết thúc{" "}
                <TimePicker
                  label="Giờ kết thúc voucher"
                  value={edit.ket_thuc.slice(11) || "23:30"}
                  onChange={(value) => {
                    if (edit.ket_thuc)
                      setEdit({ ...edit, ket_thuc: edit.ket_thuc.slice(0, 10) + "T" + value });
                  }}
                />
              </label>
            </div>
          </div>
          <label>
            Chi nhánh
            <select
              value={edit.homestay_id}
              onChange={(e) => setEdit({ ...edit, homestay_id: e.target.value })}
            >
              <option value="">Toàn hệ thống</option>
              {data.chi_nhanh.map((b: any) => (
                <option value={b.id} key={b.id}>
                  {b.ten_homestay}
                </option>
              ))}
            </select>
          </label>
          <label>
            Trạng thái
            <select
              value={edit.trang_thai}
              onChange={(e) => setEdit({ ...edit, trang_thai: e.target.value })}
            >
              <option>Đang hoạt động</option>
              <option>Tạm ngưng</option>
            </select>
          </label>
          {error && (
            <p role="alert" className="ql-error">
              {error}
            </p>
          )}
          <footer>
            <button type="button" onClick={() => setEdit(null)}>
              Đóng
            </button>
            <button className="ql-primary" disabled={busy}>
              Lưu voucher
            </button>
          </footer>
        </form>
      )}
      {recipients && (
        <section className="ql-card" style={{ marginTop: 12 }}>
          <div className="ql-head">
            <h3>Gửi voucher</h3>
            <button onClick={() => setRecipients(null)}>Đóng</button>
          </div>
          <input
            placeholder="Tìm khách…"
            aria-label="Tìm khách nhận voucher"
            value={search}
            onChange={(e) => setSearch(e.target.value)}
          />
          <div className="ql-common" style={{ marginTop: 12, maxHeight: 240, overflow: "auto" }}>
            {recipients
              .filter((r) =>
                (r.ho_ten + " " + (r.so_dien_thoai || ""))
                  .toLowerCase()
                  .includes(search.toLowerCase()),
              )
              .map((r) => (
                <label className="ql-check" key={r.id}>
                  <input
                    type="checkbox"
                    checked={chosen.includes(r.id)}
                    disabled={!chosen.includes(r.id) && chosen.length >= 100}
                    onChange={(e) =>
                      setChosen(
                        e.target.checked ? [...chosen, r.id] : chosen.filter((x) => x !== r.id),
                      )
                    }
                  />
                  {r.ho_ten} · {r.so_dien_thoai}
                </label>
              ))}
          </div>
          <button
            className="ql-primary"
            disabled={busy || !chosen.length}
            onClick={async () => {
              setBusy(true);
              try {
                const r = await qlApi(token, "voucher/" + sendId + "/gui", "POST", {
                  khach_ids: chosen,
                });
                setNotice("Đã gửi thông báo voucher đến " + r.da_gui + " khách");
                setRecipients(null);
              } catch (e) {
                setError((e as Error).message);
              } finally {
                setBusy(false);
              }
            }}
          >
            Gửi ({chosen.length})
          </button>
        </section>
      )}
    </section>
  );
}
