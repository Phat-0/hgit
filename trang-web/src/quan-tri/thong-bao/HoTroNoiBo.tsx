import { docPhanHoi } from "../../dung-chung/api/doc-phan-hoi";
import { useEffect, useState } from "react";
import BieuTuong from "../../dung-chung/giao-dien/BieuTuong";

type Thread = {
  id: string;
  noi_bo?: boolean;
  ten_hien_thi: string;
  tin_cuoi: string | null;
  tin_cuoi_luc: string | null;
  chua_doc: number;
};
type Message = { id: string; noi_dung: string; ngay_gui: string; cua_toi: boolean };
export default function HoTroNoiBo({ token }: { token: string }) {
  const [open, setOpen] = useState(false);
  const [threads, setThreads] = useState<Thread[]>([]);
  const [error, setError] = useState("");
  const [expanded, setExpanded] = useState<Record<string, Message[]>>({});
  const openThread = (item: Thread) => {
    setOpen(false);
    window.dispatchEvent(new CustomEvent("homestay:mo-chat", { detail: item }));
  };
  async function expand(item: Thread) {
    try {
      const response = await fetch("/api/khach/chat/" + encodeURIComponent(item.id) + "/tin-nhan", {
        headers: { Authorization: "Bearer " + token },
      });
      const data = await docPhanHoi(response, "Không tải được nội dung nhóm tin nhắn");
      if (!Array.isArray(data?.tin_nhan)) throw Error();
      const incoming = (data.tin_nhan as Message[])
        .filter((message) => !message.cua_toi)
        .slice(-item.chua_doc);
      setExpanded((previous) => ({ ...previous, [item.id]: incoming }));
      setError("");
    } catch {
      setError("Không tải được nội dung nhóm tin nhắn.");
    }
  }
  useEffect(() => {
    if (!open) return;
    let active = true;
    const load = async () => {
      try {
        const response = await fetch("/api/khach/chat?noi_bo=1", {
          headers: { Authorization: "Bearer " + token },
        });
        const data = await docPhanHoi(response, "Không tải được tin nhắn nội bộ");
        if (!Array.isArray(data?.hoi_thoai)) throw Error();
        if (active) {
          setThreads((data.hoi_thoai as Thread[]).filter((item) => item.noi_bo === true));
          setError("");
        }
      } catch {
        if (active) setError("Không tải được tin nhắn nội bộ.");
      }
    };
    void load();
    const timer = window.setInterval(load, 10000);
    return () => {
      active = false;
      window.clearInterval(timer);
    };
  }, [open, token]);
  return (
    <div style={{ position: "relative" }}>
      <button
        type="button"
        className="qt-icon-button"
        aria-label="Hỗ trợ"
        title="Hỗ trợ"
        aria-expanded={open}
        onClick={() => setOpen(!open)}
      >
        <BieuTuong ten="message" />
      </button>
      {open && (
        <section
          aria-label="Tin nhắn nội bộ"
          style={{
            position: "absolute",
            right: 0,
            zIndex: 110,
            width: "min(310px,80vw)",
            background: "white",
            padding: 12,
            borderRadius: 12,
            boxShadow: "0 10px 35px #0003",
            maxHeight: 460,
            overflow: "auto",
          }}
        >
          <button type="button" onClick={() => setOpen(false)}>
            Thu lại
          </button>
          {error && <p role="alert">{error}</p>}
          {!threads.length && !error && <p>Chưa có tin nhắn nội bộ.</p>}
          {threads.map((item) => (
            <div key={item.id}>
              <button
                type="button"
                style={{
                  display: "grid",
                  textAlign: "left",
                  width: "100%",
                  marginTop: 8,
                  padding: 8,
                }}
                onClick={() => {
                  if (item.chua_doc >= 5 && !expanded[item.id]) void expand(item);
                  else openThread(item);
                }}
              >
                <strong>
                  {item.ten_hien_thi}
                  {item.chua_doc > 0 && ` · ${item.chua_doc} chưa đọc`}
                </strong>
                <span>{item.tin_cuoi?.slice(0, 100) || "Tệp đính kèm"}</span>
                {item.tin_cuoi_luc && (
                  <small>
                    {new Date(item.tin_cuoi_luc).toLocaleString("vi-VN", {
                      timeZone: "Asia/Ho_Chi_Minh",
                    })}
                  </small>
                )}
                {item.chua_doc >= 5 && !expanded[item.id] && (
                  <small>Bấm để tách nhóm tin nhắn</small>
                )}
              </button>
              {expanded[item.id] && (
                <>
                  {expanded[item.id].map((message) => (
                    <button
                      type="button"
                      key={message.id}
                      style={{ display: "grid", textAlign: "left", width: "100%", marginTop: 4 }}
                      onClick={() => openThread(item)}
                    >
                      <strong>{item.ten_hien_thi}</strong>
                      <span>{message.noi_dung?.slice(0, 100) || "Tệp đính kèm"}</span>
                      <small>
                        {new Date(message.ngay_gui).toLocaleString("vi-VN", {
                          timeZone: "Asia/Ho_Chi_Minh",
                        })}
                      </small>
                    </button>
                  ))}
                  <button
                    type="button"
                    onClick={() =>
                      setExpanded((previous) =>
                        Object.fromEntries(
                          Object.entries(previous).filter(([id]) => id !== item.id),
                        ),
                      )
                    }
                  >
                    Thu nhóm
                  </button>
                </>
              )}
            </div>
          ))}
        </section>
      )}
    </div>
  );
}
