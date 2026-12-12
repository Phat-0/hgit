import { io } from "socket.io-client";
import { useChatPosition } from "./useChatPosition";

import ChatCongCu from "./ChatCongCu";
import { TepDinhKem, chatUpload, sizeTep, type TepChat } from "./chat-tep";
import "./chat-tien-ich.css";
import { useCallback, useEffect, useLayoutEffect, useRef, useState } from "react";
import { khachApi } from "../api/khach-api";
import "./tro-chuyen.css";
import "./chat-bo-cuc.css";
import "./chat-khach.css";
import "./chat-bong-bong.css";
import BieuTuong from "../giao-dien/BieuTuong";
type Thread = {
  id: string;
  loai: string;
  noi_bo?: boolean;
  ten_hien_thi: string;
  ten_homestay: string | null;
  tin_cuoi: string | null;
  tin_cuoi_luc: string | null;
  chua_doc: number;
};
type Message = {
  id: string;
  tep?: TepChat | null;
  nguoi_gui_id: string | null;
  cua_toi: boolean;
  loai_nguoi_gui?: string;
  noi_dung: string;
  ngay_gui: string;
  ten_nguoi_gui: string;
};
type Person = { id: string; ten_hien_thi: string };
type Inbox = {
  toi: string | null;
  hoi_thoai: Thread[];
  tong_so: number;
  tong_chua_doc: number;
};
const clock = (value?: string | null) => {
  if (!value) return "";
  const d = new Date(value);
  if (!Number.isFinite(+d)) return "";
  return d.toLocaleDateString("vi-VN") === new Date().toLocaleDateString("vi-VN")
    ? d.toLocaleTimeString("vi-VN", { hour: "2-digit", minute: "2-digit" })
    : d.toLocaleDateString("vi-VN", { day: "2-digit", month: "2-digit" });
};
const initials = (name: string) =>
  name
    .split(/\s+/)
    .filter(Boolean)
    .slice(-2)
    .map((s) => s[0])
    .join("")
    .toLocaleUpperCase("vi");
type ChatProps = {
  token?: string;
  branch?: string;
  inline?: boolean;
  admin?: boolean;
  onNhapDatPhong?: (text: string) => void;
};

function accountKey(token?: string) {
  if (!token) return "guest";
  try {
    const payload = token.split(".")[1].replace(/-/g, "+").replace(/_/g, "/");
    const subject = JSON.parse(atob(payload)).sub;
    if (typeof subject === "string" && subject) return subject;
  } catch {}
  return token;
}

export default function TroChuyen(props: ChatProps) {
  const key = accountKey(props.token);
  return (
    <ChatSession
      key={`${props.admin ? "admin" : "web"}:${key}`}
      {...props}
      account={key === props.token ? "unknown" : key}
    />
  );
}

const EMPTY_MESSAGES: Message[] = [];

function ChatSession({
  token,
  branch,
  inline = false,
  admin = false,
  onNhapDatPhong,
  account,
}: ChatProps & { account: string }) {
  const hiddenKey = `homestay_chat_hidden:${admin ? "admin" : "web"}:${account}`;
  const [open, setOpen] = useState(false),
    [threads, setThreads] = useState<Thread[]>([]),
    [current, setCurrent] = useState(""),
    [currentName, setCurrentName] = useState(""),
    [history, setHistory] = useState<{ thread: string; messages: Message[] }>(() => ({
      thread: "",
      messages: [],
    })),
    [text, setText] = useState(""),
    [error, setError] = useState(""),
    [busy, setBusy] = useState(false),
    [search, setSearch] = useState(""),
    [peopleMode, setPeopleMode] = useState(false),
    [internalOnly, setInternalOnly] = useState(false),
    [people, setPeople] = useState<Person[]>([]),
    [coworkers, setCoworkers] = useState<Person[]>([]),
    [finding, setFinding] = useState(false),
    [pages, setPages] = useState(1),
    [total, setTotal] = useState(0),
    [unread, setUnread] = useState(0),
    [older, setOlder] = useState(false),
    [loadingOlder, setLoadingOlder] = useState(false);
  const floating = useChatPosition(admin);
  const imageInput = useRef<HTMLInputElement>(null);

  const [hidden, setHidden] = useState(() => sessionStorage.getItem(hiddenKey) === "1"),
    [tool, setTool] = useState<"tim" | "anh" | "tep" | "mau" | null>(null),
    [canReply, setCanReply] = useState(false),
    [aiMode, setAiMode] = useState<string | null>(null),
    [canEnableAi, setCanEnableAi] = useState(false),
    [aiBusy, setAiBusy] = useState(false),
    [selectedFile, setSelectedFile] = useState<File | null>(null),
    [preview, setPreview] = useState(""),
    [contextMode, setContextMode] = useState(false),
    [newIncoming, setNewIncoming] = useState(false),
    [hint, setHint] = useState("");
  const sendLock = useRef(false),
    olderLock = useRef(false),
    restore = useRef<{ id: string; height: number; top: number } | null>(null),
    fileInput = useRef<HTMLInputElement>(null),
    autoStarting = useRef(false),
    autoAttempted = useRef(""),
    latestPoll = useRef("");
  useEffect(() => {
    const fn = (event: Event) => {
      setHidden(false);
      sessionStorage.removeItem(hiddenKey);
      const detail = (event as CustomEvent<{ id?: string; ten_hien_thi?: string }>).detail;
      if (detail?.id) {
        setCurrent(detail.id);
        setCurrentName(detail.ten_hien_thi || "Tin nhắn của đơn");
        setPeopleMode(false);
      }
      setOpen(true);
    };
    window.addEventListener("homestay:mo-chat", fn);
    return () => window.removeEventListener("homestay:mo-chat", fn);
  }, [hiddenKey]);
  useEffect(() => {
    if (inline) {
      setHidden(false);
      sessionStorage.removeItem(hiddenKey);
    }
  }, [inline, hiddenKey]);
  useEffect(() => {
    if (!selectedFile?.type.startsWith("image/")) {
      setPreview("");
      return;
    }
    const url = URL.createObjectURL(selectedFile);
    setPreview(url);
    return () => URL.revokeObjectURL(url);
  }, [selectedFile]);
  const [guestSession, setGuest] = useState(
    () => sessionStorage.getItem("homestay_chat_guest:" + (branch || "all")) || "",
  );
  const guest = token ? "" : guestSession;
  const visible = inline || open,
    active = useRef(current),
    viewport = useRef<HTMLDivElement>(null),
    input = useRef<HTMLInputElement>(null),
    nearBottom = useRef(true),
    readIds = useRef<Record<string, string>>({}),
    listSerial = useRef(0),
    pending = useRef<{
      thread: string;
      text: string;
      id: string;
      file?: File | null;
    } | null>(null),
    historyInitial = useRef(false);
  active.current = current;
  const shell = useRef<HTMLDivElement>(null);
  useEffect(() => {
    if (inline || !open) return;
    const outside = (event: PointerEvent) => {
      if (
        !(event.target instanceof Element) ||
        shell.current?.contains(event.target) ||
        event.target.closest(".nv-backdrop")
      )
        return;
      setOpen(false);
    };
    document.addEventListener("pointerdown", outside);
    return () => document.removeEventListener("pointerdown", outside);
  }, [inline, open]);
  const messages = history.thread === current ? history.messages : EMPTY_MESSAGES;
  const setMessages = useCallback(
    (next: Message[] | ((prev: Message[]) => Message[])) => {
      if (active.current !== current) return;
      setHistory((old) => ({
        thread: current,
        messages:
          typeof next === "function"
            ? next(old.thread === current ? old.messages : EMPTY_MESSAGES)
            : next,
      }));
    },
    [current],
  );
  useEffect(() => {
    setGuest(sessionStorage.getItem("homestay_chat_guest:" + (branch || "all")) || "");
    setCurrent("");
    setMessages([]);
    setThreads([]);
    setUnread(0);
  }, [branch]);
  useEffect(() => {
    if (!token) {
      setCurrent("");
      setThreads([]);
      setPeople([]);
      setPeopleMode(false);
    }
    readIds.current = {};
  }, [token]);
  useEffect(() => {
    setMessages([]);
    setText("");
    setTool(null);
    setContextMode(false);
    setNewIncoming(false);
    setSelectedFile(null);
    setHint("");
    latestPoll.current = "";
    setOlder(false);
    historyInitial.current = false;
    pending.current = null;
    nearBottom.current = true;
  }, [current]);
  useEffect(() => {
    setPages(1);
  }, [search, peopleMode]);
  const list = useCallback(async () => {
    if (!token && !guest) return;
    const seq = ++listSerial.current;
    const all: Thread[] = [];
    let response: Inbox | undefined;
    for (let i = 0; i < pages; i++) {
      response = await khachApi<Inbox>(
        "/chat?" +
          new URLSearchParams({
            tim: peopleMode ? "" : search,
            bo_qua: String(i * 40),
            don_gian: admin ? "0" : "1",
          }),
        "GET",
        undefined,
        token,
        guest,
      );
      all.push(...response.hoi_thoai);
      if (all.length >= response.tong_so || !response.hoi_thoai.length) break;
    }
    if (seq !== listSerial.current || !response) return;
    setThreads([...new Map(all.map((t) => [t.id, t])).values()]);
    setTotal(response.tong_so);
    setUnread(response.tong_chua_doc || 0);
  }, [token, guest, search, pages, peopleMode, admin]);
  useEffect(() => {
    let alive = true;
    const poll = () => {
      if (!document.hidden)
        void list().catch((e) => {
          if (alive) setError(e.message);
        });
    };
    poll();
    const timer = window.setInterval(poll, visible ? 10000 : 4000);
    document.addEventListener("visibilitychange", poll);
    return () => {
      alive = false;
      listSerial.current++;
      clearInterval(timer);
      document.removeEventListener("visibilitychange", poll);
    };
  }, [list, visible]);
  useEffect(() => {
    if (!peopleMode || !token || search.trim().length < 2) {
      setPeople([]);
      return;
    }
    let alive = true;
    setFinding(true);
    const timer = window.setTimeout(() => {
      void khachApi<{ nguoi_dung: Person[] }>(
        "/chat/nguoi-dung?" + new URLSearchParams({ tim: search.trim() }),
        "GET",
        undefined,
        token,
      )
        .then((r) => {
          if (alive) setPeople(r.nguoi_dung);
        })
        .catch((e) => {
          if (alive) setError(e.message);
        })
        .finally(() => {
          if (alive) setFinding(false);
        });
    }, 350);
    return () => {
      alive = false;
      clearTimeout(timer);
    };
  }, [peopleMode, search, token]);
  useEffect(() => {
    if (!admin || !internalOnly || !token) return;
    let active = true;
    setCoworkers([]);
    void khachApi<{ nguoi_dung: Person[] }>("/chat/noi-bo", "GET", undefined, token)
      .then((data) => {
        if (active) setCoworkers(data.nguoi_dung);
      })
      .catch((error) => {
        if (active) setError(error.message);
      });
    return () => {
      active = false;
    };
  }, [admin, internalOnly, token]);
  useEffect(() => {
    if (!visible || !current || contextMode) return;
    let alive = true,
      loading = false,
      refreshAgain = false;
    const poll = async (immediate = false) => {
      if (!alive || document.hidden || active.current !== current) return;
      if (loading) {
        refreshAgain ||= immediate;
        return;
      }
      loading = true;
      try {
        const r = await khachApi<{
          tin_nhan: Message[];
          co_tin_cu: boolean;
          duoc_dung_mau?: boolean;
          che_do_ai?: string;
          co_the_bat_ai?: boolean;
        }>("/chat/" + current + "/tin-nhan", "GET", undefined, token, guest);
        if (alive && active.current === current) {
          setCanReply(!!r.duoc_dung_mau);
          setAiMode(r.che_do_ai || null);
          setCanEnableAi(!!r.co_the_bat_ai);
          const last = r.tin_nhan.at(-1)?.id || "";
          if (latestPoll.current && latestPoll.current !== last && !nearBottom.current)
            setNewIncoming(true);
          latestPoll.current = last;
          setMessages((prev) => {
            const ids = new Set(r.tin_nhan.map((m) => m.id));
            return [...prev.filter((m) => !ids.has(m.id)), ...r.tin_nhan].sort(
              (a, b) => a.ngay_gui.localeCompare(b.ngay_gui) || a.id.localeCompare(b.id),
            );
          });
          if (!historyInitial.current) {
            setOlder(r.co_tin_cu);
            historyInitial.current = true;
          }
        }
      } catch (e) {
        if (alive && active.current === current) setError((e as Error).message);
      } finally {
        loading = false;
        if (refreshAgain) {
          refreshAgain = false;
          void poll();
        }
      }
    };
    const refresh = () => {
      void poll(true);
      void list().catch(() => {});
    };
    void poll();
    const socket = io({
      path: "/api/chat-socket",
      transports: ["websocket"],
      auth: { hoi_thoai: current, token, guest },
    });
    socket.on("tin-moi", refresh);
    socket.on("connect", refresh);
    const fallback = window.setInterval(() => {
      if (!socket.connected) void poll();
    }, 1500);
    const reconcile = window.setInterval(() => {
      if (socket.connected) void poll();
    }, 30000);
    document.addEventListener("visibilitychange", refresh);
    return () => {
      alive = false;
      clearInterval(fallback);
      clearInterval(reconcile);
      socket.disconnect();
      document.removeEventListener("visibilitychange", refresh);
    };
  }, [visible, current, token, guest, contextMode, setMessages, list]);
  useEffect(() => {
    if (visible || !current || contextMode || (!token && !guest)) return;
    const socket = io({
      path: "/api/chat-socket",
      transports: ["websocket"],
      auth: { hoi_thoai: current, token, guest },
    });
    const refresh = () => {
      void list().catch(() => {});
    };
    socket.on("tin-moi", refresh);
    socket.on("connect", refresh);
    return () => {
      socket.disconnect();
    };
  }, [visible, current, contextMode, token, guest, list]);
  const markRead = useCallback(async () => {
    const last = messages.at(-1);
    if (
      !visible ||
      contextMode ||
      document.hidden ||
      !nearBottom.current ||
      !last ||
      !current ||
      active.current !== current ||
      readIds.current[current] === last.id
    )
      return;
    readIds.current[current] = last.id;
    try {
      await khachApi(
        "/chat/" + current + "/da-doc",
        "POST",
        { tin_nhan_id: last.id },
        token,
        guest,
      );
      await list();
    } catch (e) {
      if (readIds.current[current] === last.id) delete readIds.current[current];
      if (active.current === current) setError((e as Error).message);
    }
  }, [messages, visible, current, token, guest, list, contextMode]);
  useEffect(() => {
    if (!visible) return;
    const timer = window.setTimeout(() => {
      if (nearBottom.current && viewport.current)
        viewport.current.scrollTop = viewport.current.scrollHeight;
      void markRead();
    }, 0);
    return () => clearTimeout(timer);
  }, [messages, visible, markRead]);
  useLayoutEffect(() => {
    const v = viewport.current,
      r = restore.current;
    if (v && r && r.id === current) {
      v.scrollTop = r.top + v.scrollHeight - r.height;
      restore.current = null;
    }
  }, [messages, current]);
  useEffect(() => {
    const key = (branch || "all") + "|" + (token ? "user" : "guest") + "|" + guest;
    if (
      !admin &&
      visible &&
      !current &&
      !busy &&
      !autoStarting.current &&
      autoAttempted.current !== key
    ) {
      autoStarting.current = true;
      autoAttempted.current = key;
      void start().finally(() => {
        autoStarting.current = false;
      });
    }
  }, [admin, visible, current, branch, token, guest, busy]);
  async function jump(message: string) {
    setError("");
    try {
      const r = await khachApi<{
        tin_nhan: Message[];
        co_tin_cu: boolean;
        duoc_dung_mau?: boolean;
      }>("/chat/" + current + "/tin-nhan?den=" + message, "GET", undefined, token, guest);
      if (active.current !== current) return;
      setContextMode(true);
      nearBottom.current = false;
      setMessages(r.tin_nhan);
      setOlder(r.co_tin_cu);
      setTool(null);
      window.setTimeout(
        () =>
          document
            .getElementById("chat-msg-" + message)
            ?.scrollIntoView({ block: "center", behavior: "smooth" }),
        0,
      );
    } catch (e) {
      if (active.current === current) setError((e as Error).message);
    }
  }
  function newest() {
    nearBottom.current = true;
    setNewIncoming(false);
    if (contextMode) {
      historyInitial.current = false;
      setMessages([]);
      setContextMode(false);
    } else if (viewport.current) {
      viewport.current.scrollTop = viewport.current.scrollHeight;
      void markRead();
    }
  }
  function hideBubble() {
    setOpen(false);
    setHidden(true);
    sessionStorage.setItem(hiddenKey, "1");
  }
  function choose(t: Thread) {
    setCurrent(t.id);
    setCurrentName(t.ten_hien_thi);
    setError("");
  }
  async function start(person?: Person) {
    setBusy(true);
    setError("");
    try {
      const r = await khachApi<{ id: string; guest_token?: string }>(
        "/chat",
        "POST",
        person ? { nguoi_nhan_id: person.id } : { chi_nhanh_id: branch || null },
        token,
        guest,
      );
      if (!token && r.guest_token) {
        setGuest(r.guest_token);
        sessionStorage.setItem("homestay_chat_guest:" + (branch || "all"), r.guest_token);
      }
      setCurrent(r.id);
      setCurrentName(person?.ten_hien_thi || "Hỗ trợ");
      setPeopleMode(false);
      setSearch("");
      await list();
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setBusy(false);
    }
  }
  async function send(e: React.FormEvent) {
    e.preventDefault();
    await sendContent(text.trim());
  }
  async function sendContent(content: string, quick = false) {
    const file = quick ? null : selectedFile;
    if (!current || (!content && !file) || busy || sendLock.current) return;
    sendLock.current = true;
    const id = current;
    if (
      !pending.current ||
      pending.current.thread !== id ||
      pending.current.text !== content ||
      pending.current.file !== file
    )
      pending.current = {
        thread: id,
        text: content,
        id: crypto.randomUUID(),
        file,
      };
    setBusy(true);
    setError("");
    setHint("");
    try {
      if (file) await chatUpload(id, file, content, pending.current.id, token, guest);
      else
        await khachApi(
          "/chat/" + id + "/tin-nhan",
          "POST",
          { noi_dung: content, ma_phia_khach: pending.current.id },
          token,
          guest,
        );
      if (active.current !== id) return;
      pending.current = null;
      if (!quick) {
        setText("");
        setSelectedFile(null);
      }
      nearBottom.current = true;
      setContextMode(false);
      setNewIncoming(false);
      const r = await khachApi<{ tin_nhan: Message[] }>(
        "/chat/" + id + "/tin-nhan",
        "GET",
        undefined,
        token,
        guest,
      );
      if (active.current === id)
        setMessages((prev) => {
          const keys = new Set(r.tin_nhan.map((m) => m.id));
          return [...prev.filter((m) => !keys.has(m.id)), ...r.tin_nhan].sort(
            (a, b) => a.ngay_gui.localeCompare(b.ngay_gui) || a.id.localeCompare(b.id),
          );
        });
      await list();
    } catch (e) {
      if (active.current === id) setError((e as Error).message);
    } finally {
      setBusy(false);
      sendLock.current = false;
    }
  }
  function chooseFile(file?: File) {
    if (!file) return;
    if (file.size > 20971520 || (file.type.startsWith("image/") && file.size > 10485760)) {
      setError("Ảnh tối đa 10 MB; tệp tối đa 20 MB");
      return;
    }
    setSelectedFile(file);
    setError("");
  }
  async function loadOlder() {
    if (!messages.length || olderLock.current) return;
    olderLock.current = true;
    const id = current;
    setLoadingOlder(true);
    try {
      const r = await khachApi<{
        tin_nhan: Message[];
        co_tin_cu: boolean;
        duoc_dung_mau?: boolean;
      }>("/chat/" + id + "/tin-nhan?truoc=" + messages[0].id, "GET", undefined, token, guest);
      if (active.current === id) {
        nearBottom.current = false;
        if (viewport.current)
          restore.current = {
            id,
            height: viewport.current.scrollHeight,
            top: viewport.current.scrollTop,
          };
        setMessages((prev) => {
          const keys = new Set(prev.map((m) => m.id));
          return [...r.tin_nhan.filter((m) => !keys.has(m.id)), ...prev];
        });
        setOlder(r.co_tin_cu);
      }
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setLoadingOlder(false);
      olderLock.current = false;
    }
  }
  const activeConversation = useRef(current);
  activeConversation.current = current;
  useEffect(() => {
    setAiMode(null);
    setCanEnableAi(false);
  }, [current]);
  async function toggleAi() {
    if (!current || !aiMode || aiBusy) return;
    const id = current;
    setAiBusy(true);
    setError("");
    try {
      const r = await khachApi<{ che_do_ai: string }>(
        "/chat/" + id + "/ai",
        "POST",
        {
          che_do: aiMode === "AI hỗ trợ" ? "Nhân viên tiếp quản" : "AI hỗ trợ",
        },
        token,
        guest,
      );
      if (activeConversation.current === id) setAiMode(r.che_do_ai);
    } catch (e) {
      setError((e as Error).message);
    } finally {
      setAiBusy(false);
    }
  }
  const toolsBar = (
    <div className="chat-tool-buttons">
      {admin && canReply && aiMode && (
        <button
          type="button"
          className={"chat-ai-toggle " + (aiMode === "AI hỗ trợ" ? "is-on" : "")}
          disabled={aiBusy || !current || (aiMode !== "AI hỗ trợ" && !canEnableAi)}
          aria-label={aiMode === "AI hỗ trợ" ? "Tắt AI trả lời" : "Bật AI trả lời"}
          aria-pressed={aiMode === "AI hỗ trợ"}
          title={
            aiMode === "AI hỗ trợ"
              ? "Tắt AI và tiếp quản hội thoại"
              : "Bật AI từ tin khách tiếp theo"
          }
          onClick={() => void toggleAi()}
        >
          {aiBusy ? "…" : aiMode === "AI hỗ trợ" ? "AI · Tắt" : "AI · Bật"}
        </button>
      )}
      <button
        disabled={!current}
        aria-label="Tìm tin nhắn"
        aria-pressed={tool === "tim"}
        title="Tìm tin nhắn"
        data-chat-tool-trigger
        onClick={() => setTool(tool === "tim" ? null : "tim")}
      >
        <BieuTuong ten="search" />
      </button>
      <button
        disabled={!current}
        aria-label="Xem ảnh đã gửi"
        aria-pressed={tool === "anh"}
        title="Ảnh đã gửi"
        data-chat-tool-trigger
        onClick={() => setTool(tool === "anh" ? null : "anh")}
      >
        <BieuTuong ten="image" />
      </button>
      <button
        disabled={!current}
        aria-label="Xem tệp đã gửi"
        aria-pressed={tool === "tep"}
        title="Tệp đã gửi"
        data-chat-tool-trigger
        onClick={() => setTool(tool === "tep" ? null : "tep")}
      >
        <BieuTuong ten="file" />
      </button>
    </div>
  );
  const title = threads.find((t) => t.id === current)?.ten_hien_thi || currentName || "Tin nhắn";
  return (
    <div
      ref={shell}
      className={"chat-shell " + (inline ? "chat-inline " : "") + (!admin ? "chat-simple" : "")}
    >
      {!inline && !hidden && (
        <>
          <button
            className="chat-launch"
            style={floating.launcherStyle}
            {...floating.handlers}
            aria-label={"Tin nhắn" + (unread ? ", " + unread + " tin chưa đọc" : "")}
            title="Mở tin nhắn · Kéo để đổi vị trí · Phím mũi tên để di chuyển"
            aria-expanded={visible}
            onClick={() => {
              if (floating.consumeDrag()) return;
              inline ? input.current?.focus() : setOpen((v) => !v);
            }}
          >
            <BieuTuong ten="message" size={24} />
            {unread > 0 && (
              <span className="chat-total-badge">
                {unread > 99 ? "99+" : unread.toLocaleString("vi-VN")}
              </span>
            )}
          </button>
          {
            <button
              className="chat-hide-launch"
              style={floating.hideStyle}
              aria-label="Thu gọn bong bóng chat"
              title="Thu gọn vào mép màn hình"
              onClick={hideBubble}
            >
              <span
                style={{
                  transform: floating.dockRight ? undefined : "rotate(180deg)",
                  display: "flex",
                }}
              >
                <BieuTuong ten="chevron" size={16} />
              </span>
            </button>
          }
        </>
      )}
      {!inline && hidden && (
        <button
          className="chat-dock-handle"
          style={floating.dockStyle}
          aria-label="Mở lại bong bóng chat"
          title="Mở lại bong bóng chat"
          onClick={() => {
            setHidden(false);
            sessionStorage.removeItem(hiddenKey);
          }}
        >
          <span style={{ transform: undefined, display: "flex" }}>
            <BieuTuong ten="message" size={18} />
          </span>
          {unread > 0 && <span>{unread > 99 ? "99+" : unread.toLocaleString("vi-VN")}</span>}
        </button>
      )}
      {visible && (
        <section
          className="chat-window"
          style={inline ? undefined : floating.windowStyle}
          aria-label="Hộp thư"
          onDragOver={(e) => {
            if (current) {
              e.preventDefault();
            }
          }}
          onDrop={(e) => {
            e.preventDefault();
            if (current && !busy) chooseFile(e.dataTransfer.files[0]);
          }}
        >
          <header>
            {admin ? (
              <div>
                <h2>Tin nhắn</h2>
                <small>Kết nối cùng HomeStay</small>
              </div>
            ) : (
              <span className="chat-home-avatar" role="img" aria-label="HomeStay" title="HomeStay">
                <svg
                  viewBox="0 0 32 32"
                  fill="none"
                  stroke="currentColor"
                  strokeWidth="1.5"
                  aria-hidden="true"
                >
                  <path d="m5 15 11-10 11 10M9 13v14h14V13M13 27v-9h6v9" />
                  <path d="M23 6c5-1 6-4 6-4 1 5-1 8-5 8" />
                </svg>
              </span>
            )}
            {!admin && toolsBar}
            {!inline && (
              <button aria-label="Đóng chat" onClick={() => setOpen(false)}>
                <BieuTuong ten="close" />
              </button>
            )}
          </header>
          <div className="chat-body">
            {admin && (
              <aside>
                <div className="chat-sidebar-head">
                  <div className="chat-sidebar-title">
                    <strong>Hội thoại</strong>
                    <span>{total}</span>
                  </div>
                  <div className="chat-find-tabs">
                    <button
                      className={!peopleMode && !internalOnly ? "active" : ""}
                      onClick={() => {
                        setPeopleMode(false);
                        setInternalOnly(false);
                        setSearch("");
                      }}
                    >
                      Tất cả
                    </button>
                    {admin && (
                      <button
                        className={internalOnly && !peopleMode ? "active" : ""}
                        onClick={() => {
                          setPeopleMode(false);
                          setInternalOnly(true);
                          setSearch("");
                        }}
                      >
                        Nội bộ
                      </button>
                    )}
                    {token && (
                      <button
                        className={peopleMode ? "active" : ""}
                        onClick={() => {
                          setPeopleMode(true);
                          setSearch("");
                        }}
                      >
                        Nhắn mới
                      </button>
                    )}
                  </div>
                  <input
                    className="chat-search"
                    aria-label={peopleMode ? "Tìm người để nhắn" : "Tìm cuộc trò chuyện"}
                    maxLength={100}
                    value={search}
                    onChange={(e) => setSearch(e.target.value)}
                    placeholder={peopleMode ? "Tên hoặc SĐT đầy đủ…" : "Tìm cuộc trò chuyện…"}
                  />
                  <button
                    className="chat-support"
                    title="Mở cuộc trò chuyện hỗ trợ cho tài khoản hiện tại; không tạo đơn đặt phòng"
                    disabled={busy}
                    onClick={() => void start()}
                  >
                    + Hỗ trợ homestay
                  </button>
                </div>
                <div className="chat-thread-list">
                  {internalOnly && !peopleMode && (
                    <div aria-label="Danh bạ nhân viên">
                      <p className="chat-empty">Danh bạ nhân viên</p>
                      {coworkers
                        .filter((p) =>
                          p.ten_hien_thi
                            .toLocaleLowerCase("vi")
                            .includes(search.trim().toLocaleLowerCase("vi")),
                        )
                        .map((p) => (
                          <button
                            key={p.id}
                            className="chat-person"
                            disabled={busy}
                            onClick={() => void start(p)}
                          >
                            <span className="chat-avatar">{initials(p.ten_hien_thi)}</span>
                            {p.ten_hien_thi}
                          </button>
                        ))}
                    </div>
                  )}
                  {peopleMode ? (
                    <>
                      {search.trim().length < 2 ? (
                        <p className="chat-empty">
                          Nhập tên người từng liên hệ, nhóm hỗ trợ hoặc SĐT đầy đủ.
                        </p>
                      ) : finding ? (
                        <p className="chat-empty">Đang tìm…</p>
                      ) : !people.length ? (
                        <p className="chat-empty">Không tìm thấy người phù hợp. Thử SĐT đầy đủ.</p>
                      ) : (
                        people.map((p) => (
                          <button
                            key={p.id}
                            className="chat-person"
                            disabled={busy}
                            onClick={() => void start(p)}
                          >
                            <span className="chat-avatar">{initials(p.ten_hien_thi)}</span>
                            <strong>{p.ten_hien_thi}</strong>
                          </button>
                        ))
                      )}
                    </>
                  ) : (
                    <>
                      {threads
                        .filter((t) => !internalOnly || t.noi_bo === true)
                        .map((t) => (
                          <button
                            key={t.id}
                            className={
                              "chat-thread " +
                              (current === t.id ? "chat-chosen " : "") +
                              (t.chua_doc ? "chat-unread" : "")
                            }
                            onClick={() => choose(t)}
                          >
                            <span className="chat-avatar">{initials(t.ten_hien_thi)}</span>
                            <span className="chat-thread-text">
                              <span className="chat-thread-top">
                                <strong>{t.ten_hien_thi}</strong>
                                <time
                                  title={
                                    t.tin_cuoi_luc
                                      ? new Date(t.tin_cuoi_luc).toLocaleString("vi-VN")
                                      : ""
                                  }
                                >
                                  {clock(t.tin_cuoi_luc)}
                                </time>
                              </span>
                              <span className="chat-thread-bottom">
                                <small>{t.tin_cuoi || "Bắt đầu trò chuyện"}</small>
                                {t.chua_doc > 0 && (
                                  <b
                                    className="chat-unread-badge"
                                    aria-label={t.chua_doc + " tin chưa đọc"}
                                  >
                                    {t.chua_doc.toLocaleString("vi-VN")}
                                  </b>
                                )}
                              </span>
                              {t.ten_homestay && (
                                <span className="chat-branch">{t.ten_homestay}</span>
                              )}
                            </span>
                          </button>
                        ))}
                      {!threads.length && (
                        <p className="chat-empty">
                          {search
                            ? "Không có cuộc trò chuyện phù hợp."
                            : "Chưa có cuộc trò chuyện. Hãy gửi lời chào!"}
                        </p>
                      )}
                      {threads.length < total && (
                        <button className="chat-more" onClick={() => setPages((v) => v + 1)}>
                          Tải thêm hội thoại ({threads.length}/{total})
                        </button>
                      )}
                    </>
                  )}
                </div>
              </aside>
            )}
            <div className="chat-main">
              <div className="chat-conversation-head" hidden={!admin}>
                <span className="chat-avatar">{initials(title)}</span>
                <div>
                  <strong>{title}</strong>
                  <small>
                    {current ? "Cuộc trò chuyện của bạn" : "Chọn một cuộc trò chuyện để bắt đầu"}
                  </small>
                </div>
                {toolsBar}
              </div>
              {error && (
                <p role="alert" className="chat-error">
                  {error}
                </p>
              )}
              {hint && (
                <p role="status" className="chat-hint">
                  {hint}
                </p>
              )}
              {contextMode && (
                <button className="chat-context-back" onClick={newest}>
                  Đang xem kết quả tìm kiếm · Về tin mới ↓
                </button>
              )}
              <div
                className="chat-messages"
                ref={viewport}
                onScroll={() => {
                  const v = viewport.current;
                  if (v) {
                    nearBottom.current = v.scrollHeight - v.scrollTop - v.clientHeight < 36;
                    if (nearBottom.current) {
                      setNewIncoming(false);
                      void markRead();
                    }
                    if (v.scrollTop < 60 && older && !loadingOlder) void loadOlder();
                  }
                }}
              >
                {loadingOlder && (
                  <p className="chat-history-loading" role="status">
                    Đang tải tin trước…
                  </p>
                )}
                {!loadingOlder && older && (
                  <p className="chat-history-loading">Kéo lên để xem tin trước</p>
                )}
                {!current && (
                  <p className="chat-empty">
                    {admin
                      ? "Chọn một cuộc trò chuyện hoặc bấm Hỗ trợ đặt phòng."
                      : busy
                        ? "Đang kết nối…"
                        : "Chào bạn! HomeStay sẵn sàng hỗ trợ."}
                  </p>
                )}
                {!admin && !current && !busy && (
                  <button className="chat-more" onClick={() => void start()}>
                    Bắt đầu trò chuyện
                  </button>
                )}
                {current && !messages.length && (
                  <p className="chat-empty">Gửi lời chào để bắt đầu cuộc trò chuyện.</p>
                )}
                {messages.map((m) => (
                  <article
                    id={"chat-msg-" + m.id}
                    key={m.id}
                    className={m.cua_toi ? "chat-mine" : ""}
                  >
                    <small>{m.ten_nguoi_gui}</small>
                    {m.tep && <TepDinhKem tep={m.tep} />}
                    <p>{m.noi_dung}</p>
                    <time title={new Date(m.ngay_gui).toLocaleString("vi-VN")}>
                      {clock(m.ngay_gui)}
                    </time>
                  </article>
                ))}
              </div>
              {newIncoming && !contextMode && (
                <button className="chat-new-message" onClick={newest}>
                  Tin mới ↓
                </button>
              )}
              {selectedFile && (
                <div className="chat-file-preview">
                  {preview && <img src={preview} alt="Xem trước tệp" />}
                  <span>
                    {selectedFile.name}
                    <small>{sizeTep(selectedFile.size)}</small>
                  </span>
                  <button
                    disabled={busy}
                    aria-label="Bỏ tệp đang chọn"
                    onClick={() => setSelectedFile(null)}
                  >
                    ×
                  </button>
                </div>
              )}
              {(admin || canReply) && (
                <div style={{ display: "flex", justifyContent: "flex-end", padding: "4px 10px" }}>
                  <button
                    type="button"
                    aria-label="Câu trả lời soạn sẵn"
                    aria-expanded={tool === "mau"}
                    title="Câu trả lời soạn sẵn"
                    disabled={!current || busy}
                    data-chat-tool-trigger
                    onClick={() => setTool(tool === "mau" ? null : "mau")}
                  >
                    <svg
                      width="18"
                      height="18"
                      viewBox="0 0 24 24"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="1.7"
                      aria-hidden="true"
                    >
                      <path d="M5 4h14v16l-7-4-7 4zM8 8h8M8 11h8" />
                    </svg>
                  </button>
                </div>
              )}
              <form onSubmit={send}>
                <div className="chat-compose-tools">
                  <input
                    type="file"
                    ref={imageInput}
                    hidden
                    accept="image/jpeg,image/png,image/webp"
                    disabled={!current || busy}
                    onChange={(e) => {
                      chooseFile(e.target.files?.[0]);
                      e.target.value = "";
                    }}
                  />
                  <button
                    type="button"
                    disabled={!current || busy}
                    aria-label="Chọn ảnh"
                    title="Chọn ảnh"
                    onClick={() => imageInput.current?.click()}
                  >
                    <svg
                      viewBox="0 0 24 24"
                      width="19"
                      height="19"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="1.7"
                      aria-hidden="true"
                    >
                      <rect x="3" y="3" width="18" height="18" rx="3" />
                      <circle cx="8" cy="8" r="2" />
                      <path d="m3 17 5-5 4 4 4-6 5 7" />
                    </svg>
                  </button>
                  <input
                    ref={fileInput}
                    type="file"
                    hidden
                    accept="application/pdf,text/plain,text/csv,.docx,.xlsx"
                    disabled={!current || busy}
                    onChange={(e) => {
                      chooseFile(e.target.files?.[0]);
                      e.target.value = "";
                    }}
                  />
                  <button
                    type="button"
                    disabled={!current || busy}
                    aria-label="Chọn tệp"
                    title="Chọn tệp"
                    onClick={() => fileInput.current?.click()}
                  >
                    <svg
                      viewBox="0 0 24 24"
                      width="19"
                      height="19"
                      fill="none"
                      stroke="currentColor"
                      strokeWidth="1.7"
                      aria-hidden="true"
                    >
                      <path d="m8 12 6-6a3 3 0 0 1 4 4l-8 8a5 5 0 0 1-7-7l9-9" />
                    </svg>
                  </button>
                </div>
                <input
                  ref={input}
                  aria-label="Nội dung tin nhắn"
                  disabled={!current}
                  maxLength={4000}
                  value={text}
                  onChange={(e) => {
                    setText(e.target.value);
                    if (!admin) onNhapDatPhong?.(e.target.value);
                  }}
                  placeholder="Nhập tin nhắn…"
                />
                <div style={{ display: "grid", justifyItems: "center", gap: 4 }}>
                  <button
                    type="submit"
                    disabled={busy || !current || (!text.trim() && !selectedFile)}
                  >
                    {busy ? (selectedFile ? "Đang gửi tệp…" : "Đang gửi…") : "Gửi"}
                  </button>
                </div>
              </form>
              {tool && current && (
                <ChatCongCu
                  key={current + tool}
                  id={current}
                  token={token}
                  guest={guest}
                  mode={tool}
                  admin={admin}
                  onClose={() => setTool(null)}
                  onJump={(id) => void jump(id)}
                  onReply={(content, now) => {
                    if (now) {
                      void sendContent(content, true);
                      setTool(null);
                    } else {
                      setText(content);
                      setHint("Kiểm tra thông tin còn thiếu trước khi gửi.");
                      setTool(null);
                      input.current?.focus();
                    }
                  }}
                />
              )}
            </div>
          </div>
        </section>
      )}
    </div>
  );
}