import "../dung-chung/giao-dien/dang-nhap.css";
import useTuyChonChuyenDong from './useTuyChonChuyenDong';
import {giamChuyenDong} from '../dung-chung/giao-dien/chuyen-dong';
import useParallaxTrangChu from './useParallaxTrangChu';
import useDieuHuongKhach,{denTrangKhach} from './useDieuHuongKhach';
import useHieuUngCuon from './useHieuUngCuon';
import ThongBaoKhach from "./thanh-phan/ThongBaoKhach";
import KhungDatDonChim from "./thanh-phan/KhungDatDonChim";
import ChanTrangKhach from "./thanh-phan/ChanTrangKhach";
import {layGiaoDien, type NoiDungTrangChu } from "../dung-chung/du-lieu/trang-chu-noi-dung";
import { useEffect, useRef, useState,type CSSProperties } from "react";
import { createPortal } from "react-dom";
import { RangePicker } from "../dung-chung/lich/RangePicker";
import ChonKhoangGio from "./thanh-phan/ChonKhoangGio";
import DatPhongKhach,{type MucDatPhong} from "./thanh-phan/DatPhongKhach";
import KetQuaTimPhong from "./thanh-phan/KetQuaTimPhong";
import ChiTietComboKhach from "./thanh-phan/ChiTietComboKhach";
import { ngayVietNam, goiYThoiGian } from "../dung-chung/lich/mac-dinh-thoi-gian";
import { khoangThoiGianLich } from "../dung-chung/lich/khung-gio-dat-phong";
import { khachApi } from "../dung-chung/api/khach-api";
import TroChuyen from "../dung-chung/tro-chuyen/TroChuyen";
import { lichTuTinNhan } from "./thanh-phan/dat-phong-tu-tin-nhan";
import AnhPhongNoi from "../dung-chung/giao-dien/AnhPhongNoi";
import "./giao-dien/trang-khach.css";
import "./giao-dien/khach-am.css";
import BieuTuong from "../dung-chung/giao-dien/BieuTuong";
import ThuVienAnhKhach from "./thanh-phan/ThuVienAnhKhach";
import {docDonCucBo,donChuaHoanThanh,nhoDonCucBo} from "./thanh-phan/gio-hang";
import ChiTietPhongKhach from "./thanh-phan/ChiTietPhongKhach";
import "./giao-dien/trang-chu-bo-cuc.css";
import "./giao-dien/phong-va-combo.css";
import GioiThieuLuuTru,{DanhGiaTrangChu,type PhongKhach as Room,type DuLieuGioiThieu} from './thanh-phan/GioiThieuLuuTru';

import './giao-dien/trang-chu-trai-nghiem.css';
import './giao-dien/trang-chu-anh-noi.css';
import './giao-dien/trang-chu-gon.css';
import './giao-dien/font-tieng-viet.css';
import './giao-dien/can-chinh-khach.css';
import './giao-dien/trang-chu-hoan-thien.css';
import './giao-dien/tham-khao-charmy.css';
import charmyLogo from '../charmy.svg';
import './giao-dien/cuon-va-chuyen-trang.css';
import './giao-dien/chuyen-dong-trai-nghiem.css';
import './giao-dien/lua-chon-chuyen-dong.css';
import './giao-dien/tinh-chinh-gon.css';
type Receipt = {
  ma_dat_phong: string;
  tong_tien: number | string;
  trang_thai: string;
  het_han_giu_cho: string | null;
  thanh_toan_qr?: { anh_png: string; so_tien?: number; ten_chu_tai_khoan: string; so_tai_khoan: string; noi_dung: string };
};
type BookingHistory = {
  ma_dat_phong: string;
  tong_tien: number | string;
  trang_thai: string;
  ten_phong: string;
  ten_homestay: string;
  nhan_phong_luc: string;
  tra_phong_luc: string;
  trang_thai_thanh_toan: string;
  het_han_giu_cho?:string|null;
  da_tra_phong_luc?:string|null;
  khach_xac_nhan_den_luc?:string|null;
  can_xac_nhan_den?:boolean;
};
type Branch = { id: string; ten_homestay: string };
const money = (n: number | string) => Number(n).toLocaleString("vi-VN") + " ₫";
const defaults = {
  ngay_tu: "14:00",
  ngay_den: "12:00",
  gio_tu: "08:00",
  gio_den: "22:00",
  dem_tu: "20:00",
  dem_den: "08:00",
};
export default function App() {
  const route=useDieuHuongKhach();
  const motion=useTuyChonChuyenDong();
  const page=location.pathname.startsWith('/phong/')?'chi-tiet':location.pathname.startsWith('/ket-qua-phong')?'ket-qua':location.pathname.startsWith('/phong-gia')?'phong':location.pathname.startsWith('/uu-dai-combo')?'combo':'home';
  const [fullResults,setFullResults]=useState<Room[]>([]),[fullLoading,setFullLoading]=useState(false),[fullError,setFullError]=useState('');
  useEffect(()=>{if(page!=='ket-qua'&&page!=='chi-tiet')return;setFullResults([]);setFullError('');setFullLoading(false);let active=true;const q=new URLSearchParams(location.search);if(page==='chi-tiet'&&!['bat_dau','ket_thuc','hinh_thuc_dat'].every(k=>q.has(k)))return;const params=new URLSearchParams();for(const k of ['bat_dau','ket_thuc','hinh_thuc_dat','chi_nhanh_id'])if(q.get(k))params.set(k,q.get(k)!);setFullLoading(true);void khachApi<Room[]>('/phong?'+params).then(items=>{if(active){setFullResults(items);lastSearch.current=Object.fromEntries(params);setRooms(items);}}).catch(e=>{if(active)setFullError(e.message);}).finally(()=>{if(active)setFullLoading(false);});return()=>{active=false;};},[route]);
  const [catalogLoaded,setCatalogLoaded]=useState(false);
  const [catalog,setCatalog]=useState<DuLieuGioiThieu>({phong:[],combo:[],danh_gia:[],chi_nhanh:[]}),[catalogError,setCatalogError]=useState(''),[comboChon,setComboChon]=useState(new URLSearchParams(location.search).get('combo')||'');
  const [comboDetail,setComboDetail]=useState(''),[roomIntent,setRoomIntent]=useState(new URLSearchParams(location.search).get('phong')||'');
  useEffect(()=>{let active=true;void khachApi<DuLieuGioiThieu>('/gioi-thieu').then(d=>{if(active)setCatalog(d);}).catch(e=>{if(active)setCatalogError(e.message);}).finally(()=>{if(active)setCatalogLoaded(true);});return()=>{active=false;};},[]);
  const [bookingOpen,setBookingOpen]=useState(false);
  const [accountOpen,setAccountOpen]=useState(false);
  const [account,setAccount]=useState<{name?:string;email?:string;phone?:string}>({});
  const [accountError,setAccountError]=useState('');

  const [bookingTarget,setBookingTarget]=useState<MucDatPhong|null>(null),[receiptPhone,setReceiptPhone]=useState(''),[guestCount,setGuestCount]=useState(1);
  const [cartSnapshot,setCartSnapshot]=useState<{token:string;count:number}|null>(null),[cartOnly,setCartOnly]=useState(true);
  const [cartTarget,setCartTarget]=useState(""),[arrivalBusy,setArrivalBusy]=useState(""),[cartError,setCartError]=useState("");
  const [config, setConfig] = useState<Record<string, string>>(defaults),
    [branches, setBranches] = useState<Branch[]>([]),
    [branch, setBranch] = useState(""),
    [kind, setKind] = useState<"gio" | "ngay" | "dem">("ngay"),
    [start, setStart] = useState(ngayVietNam()),
    [end, setEnd] = useState(ngayVietNam()),
    [st, setSt] = useState("14:00"),
    [et, setEt] = useState("12:00"),
    [rooms, setRooms] = useState<Room[]>([]),
    [loading, setLoading] = useState(false),
    [error, setError] = useState(""),
    [searched, setSearched] = useState(false),
    [selected, setSelected] = useState<Room | null>(null),
    [receipt, setReceipt] = useState<Receipt | null>(null);
  const [token, setToken] = useState(""),
    [login, setLogin] = useState(false),
    [authError, setAuthError] = useState(""),
    [authBusy, setAuthBusy] = useState(false),
    [history, setHistory] = useState<BookingHistory[] | null>(null),
    [lightbox, setLightbox] = useState<string | null>(null);
  useEffect(()=>{
    if(!accountOpen || !token) return;
    let active=true;
    setAccount({});setAccountError('');
    void fetch('/api/xac-thuc/ho-so',{headers:{Authorization:'Bearer '+token}})
      .then(async response=>{if(!response.ok)throw Error('Không tải được thông tin tài khoản');return response.json()})
      .then(data=>{if(active)setAccount({name:data.ho_ten,email:data.email,phone:data.dien_thoai_tai_khoan||data.so_dien_thoai})})
      .catch(()=>{if(active)setAccountError('Không tải được thông tin tài khoản')});
    return ()=>{active=false};
  },[accountOpen,token]);
  const [home, setHome] = useState<NoiDungTrangChu | null>(null);
  const [homeError, setHomeError] = useState("");
  useEffect(() => {
    let active = true;
    khachApi<NoiDungTrangChu>("/trang-chu")
      .then((r) => {
        if (active) setHome(r);
      })
      .catch(() => {
        if (active)
          setHomeError(
            "Chưa tải được nội dung Trang chủ. Vui lòng tải lại trang.",
          );
      });
    return () => {
      active = false;
    };
  }, []);
  const [rememberGuest, setRememberGuest] = useState(true);
  const [registerGuest, setRegisterGuest] = useState(false);
  const [authNotice, setAuthNotice] = useState('');
  const saveGuestRefresh = (value: string) => {
    sessionStorage.removeItem('homestay_guest_refresh');
    localStorage.removeItem('homestay_guest_refresh');
    (rememberGuest ? localStorage : sessionStorage).setItem('homestay_guest_refresh', value);
  };
  const [authEmail, setAuthEmail] = useState(""),
    [authPassword, setAuthPassword] = useState("");
  useEffect(()=>{if(!login)setAuthPassword('');},[login]);
  const [ready, setReady] = useState(false);
  const serial = useRef(0),
    filterTimer = useRef<number | null>(null);
  const lastSearch = useRef<Record<string, string> | null>(null),
    modalRef = useRef<HTMLDivElement>(null);
  const interval = () => {
    const t = khoangThoiGianLich(
      kind === "dem" ? "qua-dem" : kind,
      start,
      end,
      kind === "gio" ? st : config[kind + "_tu"],
      kind === "gio" ? et : config[kind + "_den"],
    );
    if (
      !Number.isFinite(+t.start) ||
      !Number.isFinite(+t.end) ||
      t.start >= t.end ||
      +t.start < Date.now() - 60000
    )
      throw Error("Chọn ngày/giờ sắp tới và giờ trả sau giờ nhận.");
    return {
      bat_dau: t.start.toISOString(),
      ket_thuc: t.end.toISOString(),
      hinh_thuc_dat:
        kind === "gio"
          ? "Theo giờ"
          : kind === "ngay"
            ? "Theo ngày"
            : "Theo đêm",
    };
  };
  const applyKind = (next: "gio" | "ngay" | "dem", hours = config) => {
    if (ready && next === kind && hours === config) return;
    setKind(next);
    const t = goiYThoiGian(next, hours);
    setStart(t.day);
    setEnd(t.endDay);
    setSt(t.start);
    setEt(t.end);
    setSearched(false);
    setRooms([]);
  };
  useEffect(() => {
    let alive = true;
    khachApi<{ chi_nhanh: Branch[]; khung_gio: Record<string, string> }>(
      "/cau-hinh",
    )
      .then((r) => {
        if (alive) {
          setBranches(r.chi_nhanh);
          setConfig(r.khung_gio);
          applyKind("ngay", r.khung_gio);
          setReady(true);
        }
      })
      .catch((e) => {
        if (alive) setError(e.message);
      });
    return () => {
      alive = false;
    };
  }, []);
  useEffect(() => {
    let alive = true;
    const refresh = async () => {
      const storage = localStorage.getItem("homestay_guest_refresh") ? localStorage : sessionStorage;
      const saved = storage.getItem("homestay_guest_refresh");
      if (!saved) return;
      try {
        const r = await fetch("/api/xac-thuc/lam-moi", {
          method: "POST",
          headers: { "Content-Type": "application/json" },
          body: JSON.stringify({ refresh_token: saved }),
        });
        const j = await r.json();
        if (!r.ok) throw Error();
        if (
          alive &&
          storage.getItem("homestay_guest_refresh") === saved
        ) {
          setToken(j.access_token);
          storage.setItem("homestay_guest_refresh", j.refresh_token);
        }
      } catch {
        if (alive && storage.getItem("homestay_guest_refresh") === saved) {
          storage.removeItem("homestay_guest_refresh");
          setToken("");
        }
      }
    };
    void refresh();
    const timer = window.setInterval(() => void refresh(), 20 * 60000);
    return () => {
      alive = false;
      window.clearInterval(timer);
    };
  }, []);
  useEffect(() => {
    if (!selected && !login && history === null) return;
    const before = document.activeElement as HTMLElement;
    const old = document.body.style.overflow;
    document.body.style.overflow = "hidden";
    const key = (e: KeyboardEvent) => {
      if (document.querySelector(".lp-range-portal,.cg-portal,.anh-phong-noi"))
        return;
      if (e.key === "Escape" && !authBusy) {
        setSelected(null);
        setLogin(false);
        setHistory(null);
      }
      if (e.key === "Tab" && modalRef.current) {
        const nodes = Array.from(
          modalRef.current.querySelectorAll<HTMLElement>(
            "button:not(:disabled),input:not(:disabled),textarea:not(:disabled),select:not(:disabled)",
          ),
        );
        if (e.shiftKey && document.activeElement === nodes[0]) {
          e.preventDefault();
          nodes.at(-1)?.focus();
        } else if (!e.shiftKey && document.activeElement === nodes.at(-1)) {
          e.preventDefault();
          nodes[0]?.focus();
        }
      }
    };
    document.addEventListener("keydown", key);
    modalRef.current?.querySelector<HTMLElement>("button")?.focus();
    return () => {
      document.body.style.overflow = old;
      document.removeEventListener("keydown", key);
      before?.focus();
    };
  }, [selected, login, history, authBusy]);
  useEffect(()=>{serial.current++;setRooms([]);setSearched(false);setLoading(false);},[branch,kind,start,end,st,et,config]);
  useEffect(()=>{if(ready&&comboChon&&catalog.combo.find(c=>c.id===comboChon)?.so_gio_bao_gom)applyKind('gio');},[ready,comboChon,catalog.combo]);
  async function loadRooms(current: number) {
    setLoading(true);
    setError("");
    setRooms([]);
    try {
      const q = { ...interval(), chi_nhanh_id: branch };
      const data = await khachApi<Room[]>("/phong?" + new URLSearchParams(q));
      if (serial.current !== current) return;
      lastSearch.current = q;
      setRooms(data);
      setSearched(true);
      return data;
    } catch (e) {
      if (serial.current === current) setError((e as Error).message);
    } finally {
      if (serial.current === current) setLoading(false);
    }
  }
  async function search(e: React.FormEvent) {
    e.preventDefault();
    if (filterTimer.current !== null) window.clearTimeout(filterTimer.current);
    await loadRooms(++serial.current);
    requestAnimationFrame(()=>document.getElementById("ket-qua-phong")?.scrollIntoView({block:"start",behavior:giamChuyenDong()?"auto":"smooth"}));
  }
  function openRoom(room:Room){
    const fromSearch=!room.gia_tham_khao&&lastSearch.current&&(rooms.some(p=>p.id===room.id)||fullResults.some(p=>p.id===room.id));
    const q=new URLSearchParams();if(fromSearch)for(const k of ['bat_dau','ket_thuc','hinh_thuc_dat','chi_nhanh_id'])if(lastSearch.current?.[k])q.set(k,lastSearch.current[k]);
    denTrangKhach('/phong/'+encodeURIComponent(room.id)+(q.size?'?'+q.toString():''));
  }
  function choose(room:Room,comboId?:string){
    const fromSearch=!room.gia_tham_khao&&!!lastSearch.current&&(rooms.some(p=>p.id===room.id)||fullResults.some(p=>p.id===room.id));
    setReceipt(null);setBookingTarget({room:{...catalog.phong.find(p=>p.id===room.id),...room},seed:fromSearch?{...lastSearch.current!}:undefined,comboId});
  }
  async function auth(e: React.FormEvent) {
    e.preventDefault();
    setAuthBusy(true);
    setAuthError("");
    try {
      const response = await fetch('/api/xac-thuc/' + (registerGuest ? 'dang-ky' : 'dang-nhap'), {
        method: "POST",
        headers: { "Content-Type": "application/json" },
        body: JSON.stringify({ email: authEmail, matKhau: authPassword }),
      });
      const r = await response.json();
      if (!response.ok) throw Error(r.message || "Không đăng nhập được");
      if (registerGuest) {
        setAuthNotice(r.thong_bao || 'Kiểm tra email để xác nhận tài khoản.');
        setRegisterGuest(false);
        setAuthPassword('');
        return;
      }
      const own = await khachApi<BookingHistory[]>(
        "/don-cua-toi",
        "GET",
        undefined,
        r.access_token,
      );
      setToken(r.access_token);
      saveGuestRefresh(r.refresh_token);
      setAuthPassword("");
      setLogin(false);
      if ((!selected || receipt) && !bookingTarget) setHistory(own);
    } catch (e) {
      setAuthError((e as Error).message);
    } finally {
      setAuthBusy(false);
    }
  }
  async function myBookings(code = "") {
    if (!token) {
      setLogin(true);
      return;
    }
    setCartError("");
    try {
      const orders = await khachApi<BookingHistory[]>("/don-cua-toi", "GET", undefined, token);
      const target = orders.find(d => d.ma_dat_phong === code);
      setCartOnly(!target || donChuaHoanThanh(target));
      setCartTarget(target ? code : "");
      setSelected(null);
      setHistory(orders);
    } catch (e) {
      setError((e as Error).message);
    }
  }
  useEffect(() => {
    if (!cartTarget || !history) return;
    const timer = requestAnimationFrame(() => {
      const card = document.getElementById("cart-" + cartTarget);
      card?.focus({preventScroll:true});
      card?.scrollIntoView({block:"nearest"});
    });
    return () => cancelAnimationFrame(timer);
  }, [cartTarget, cartOnly, history === null]);
  const cartOpen = history !== null && !login;
  useEffect(() => {
    if (!cartOpen || !token) return;
    let active = true;
    const refresh = () => {
      if (document.hidden) return;
      void khachApi<BookingHistory[]>("/don-cua-toi", "GET", undefined, token)
        .then(orders => { if (active) setHistory(current => current === null ? null : orders); })
        .catch(() => undefined);
    };
    const timer = window.setInterval(refresh, 30000);
    return () => { active = false; window.clearInterval(timer); };
  }, [cartOpen, token]);
  async function confirmArrival(code: string) {
    setCartError("");
    setArrivalBusy(code);
    try {
      const result = await khachApi<{khach_xac_nhan_den_luc:string}>(
        "/don-cua-toi/" + encodeURIComponent(code) + "/xac-nhan-phong", "POST", undefined, token);
      setHistory(orders => orders?.map(d => d.ma_dat_phong === code
        ? {...d,...result,can_xac_nhan_den:false} : d) ?? null);
    } catch (e) {
      setCartError((e as Error).message);
    } finally {
      setArrivalBusy("");
    }
  }
  useEffect(()=>{
    if(!token){const update=()=>setCartSnapshot({token:'',count:docDonCucBo().filter(d=>donChuaHoanThanh(d)).length});update();const timer=setInterval(update,30000);return()=>clearInterval(timer);}
    let active=true;
    const refresh=()=>void khachApi<{so_don:number}>('/gio-hang/so-don','GET',undefined,token).then(r=>{if(active)setCartSnapshot({token,count:r.so_don});}).catch(()=>{if(active)setCartSnapshot(null);});
    refresh();const timer=setInterval(refresh,30000);window.addEventListener('focus',refresh);
    return()=>{active=false;clearInterval(timer);window.removeEventListener('focus',refresh);};
  },[token,receipt,history]);
  const cartCount=cartSnapshot?.token===token&&cartSnapshot.count>0?cartSnapshot.count:null;
  const pending=donChuaHoanThanh;
  const [navOpen, setNavOpen] = useState(false);
  const navRef = useRef<HTMLElement>(null);
  useEffect(() => {
    if (!navOpen) return;
    const outside = (e: MouseEvent) => { if (!navRef.current?.contains(e.target as Node)) setNavOpen(false); };
    const escape = (e: KeyboardEvent) => { if (e.key === 'Escape') setNavOpen(false); };
    document.addEventListener('mousedown', outside); document.addEventListener('keydown', escape);
    return () => { document.removeEventListener('mousedown', outside); document.removeEventListener('keydown', escape); };
  }, [navOpen]);
  useHieuUngCuon(!motion.reduced,page==='home',!!home);
  useParallaxTrangChu(page==='home'&&!!home&&!motion.reduced);
  useEffect(()=>{setNavOpen(false);setLightbox(null);setSelected(null);setComboDetail('');setBookingTarget(null);setFullError('');setComboChon(new URLSearchParams(location.search).get('combo')||'');setRoomIntent(new URLSearchParams(location.search).get('phong')||'');setBookingOpen(false);},[route]);
  const modal = selected || login || history !== null;
  const ui=layGiaoDien(home?.giao_dien);
  const heroPhotos:{url:string;ten:string;phongId?:string}[]=home?.hero?.bo_anh!==undefined?home.hero.bo_anh.flatMap(item=>{if('url' in item)return [{url:item.url,ten:ui.ten_web}];const room=catalog.phong.find(p=>p.id===item.phong_id),photo=room?.anh_chon?.find(p=>p.id===item.anh_id);return room&&photo?.url?[{url:photo.url,ten:room.ten_phong,phongId:room.id}]:[];}):[
    ...(home?.hero?.anh?[{url:home.hero.anh,ten:home.hero.tieu_de}]:[]),...(home?.hero?.album||[]).map(url=>({url,ten:ui.ten_web})),
    ...(!(home?.hero?.anh||home?.hero?.album?.length)?catalog.phong.flatMap(p=>p.anh.filter((url):url is string=>!!url).map(url=>({url,ten:p.ten_phong,phongId:p.id}))).slice(0,8):[])
  ];
  const detailId=(()=>{try{return decodeURIComponent(location.pathname.split('/')[2]||'');}catch{return '';}})();
  const detailBase=page==='chi-tiet'?catalog.phong.find(p=>p.id===detailId):undefined;
  const detailResult=fullResults.find(p=>p.id===detailId);
  const detailRoom=detailBase?{...detailBase,...detailResult,gia_tham_khao:!detailResult}:undefined;
  useEffect(()=>{document.title=(detailRoom?.ten_phong||(page==='phong'?'Phòng & Giá':page==='combo'?'Ưu đãi Combo':page==='ket-qua'?'Phòng trống':'Không gian dành cho bạn'))+' | '+ui.ten_web;},[page,detailRoom?.id,detailRoom?.ten_phong,ui.ten_web]);
  const lightboxRoom=lightbox?(detailRoom?.anh.includes(lightbox)?detailRoom:catalog.phong.find(p=>p.id===heroPhotos.find(a=>a.url===lightbox)?.phongId)||catalog.phong.find(p=>p.anh.includes(lightbox))):undefined;
  const rgb=[1,3,5].map(i=>parseInt(ui.mau_nhan.slice(i,i+2),16)/255).map(v=>v<=.04045?v/12.92:((v+.055)/1.055)**2.4);
  const buttonText=rgb[0]*.2126+rgb[1]*.7152+rgb[2]*.0722>.179?'#20142b':'#fff';
  return (
    <main className={"kh-site kh-cms-custom kh-page-"+page+" "+(ui.anh_ben_trai?"kh-hero-left":"")} style={{'--kh-font':'"Home Serif", Georgia, serif','--kh-bg':ui.mau_nen,'--kh-site-image':ui.anh_nen_chung?`url(${JSON.stringify(ui.anh_nen_chung)})`:'none','--kh-accent':ui.mau_nhan,'--kh-button-text':buttonText,'--kh-columns':ui.so_cot,'--kh-hero-image':home?.hero?.anh_nen?`url(${JSON.stringify(home.hero.anh_nen)})`:'none'} as CSSProperties}>

      <header className="kh-nav" ref={navRef}>
        <a className="kh-brand" href="/">
          <img src={charmyLogo} alt="Charmy Homestay" width={44} height={44} style={{objectFit:"contain", flexShrink:0}} /><span>{ui.ten_web}</span>
        </a>
        <button className="kh-nav-toggle" aria-label="Menu điều hướng" aria-expanded={navOpen} aria-controls="kh-navigation" onClick={()=>setNavOpen(!navOpen)}><BieuTuong ten={navOpen ? "close" : "menu"}/></button>
        <nav id="kh-navigation" aria-label="Điều hướng chính" className={navOpen ? "kh-nav-open" : ""} onClick={e=>{if((e.target as HTMLElement).closest("a"))setNavOpen(false)}}>

          <a href="/" aria-current={page==='home'?'page':undefined}>Trang chủ</a>
          {home?.hien_phong&&<a href="/phong-gia" aria-current={page==='phong'||page==='chi-tiet'?'page':undefined}>Phòng & Giá</a>}
          {home?.hien_phong&&home.hien_combo!==false&&<a href="/uu-dai-combo" aria-current={page==='combo'?'page':undefined}>Ưu đãi Combo</a>}
          {token&&<ThongBaoKhach token={token} onBooking={code=>void myBookings(code)}/>}
          <button className="kh-cart-link" onClick={()=>void myBookings()}><span className="kh-cart-icon"><BieuTuong ten="cart"/>{cartCount!==null&&<span className="kh-cart-count" aria-label={cartCount+' đơn chưa hoàn thành'}>{cartCount>99?'99+':cartCount}</span>}</span> Giỏ hàng</button>
          <details className="kh-account-menu" style={{position:'relative'}}>
            <summary aria-label="Tài khoản" style={{cursor:'pointer',listStyle:'none',border:'1px solid currentColor',borderRadius:'50%',width:42,height:42,display:'grid',placeItems:'center'}}>
              <svg width="21" height="21" viewBox="0 0 24 24" fill="none" stroke="currentColor" strokeWidth="1.6" aria-hidden="true"><circle cx="12" cy="8" r="3.5"/><path d="M5 21v-2a7 7 0 0 1 14 0v2"/></svg>
            </summary>
            <div className="kh-account-dropdown">
              {token ? <>
                <button type="button" onClick={e=>{e.currentTarget.closest('details')?.removeAttribute('open');setAccountOpen(true)}}>Thông tin tài khoản</button>
                <button type="button" onClick={e=>{e.currentTarget.closest('details')?.removeAttribute('open');setToken('');sessionStorage.removeItem('homestay_guest_refresh');localStorage.removeItem('homestay_guest_refresh');setCartSnapshot(null);setHistory(null);setReceipt(null);setSelected(null);setAccountOpen(false)}}>Đăng xuất</button>
              </> : <button type="button" onClick={e=>{e.currentTarget.closest('details')?.removeAttribute('open');setAuthError('');setRegisterGuest(false);setLogin(true)}}>Đăng nhập</button>}
            </div>
          </details>
        </nav>
      </header>
      {homeError && (
        <p role="alert" className="kh-error">
          {homeError}
        </p>
      )}
      {!home && !homeError && <p role="status">Đang tải…</p>}

      {(page==='phong'||page==='combo')&&<h1 className="kh-visually-hidden">{page==='phong'?'Phòng & Giá':'Ưu đãi Combo'}</h1>}
      {page==='home'&&home?.hero && (
        <section id="trang-dau" className="kh-hero kh-cms-hero" style={{"--kh-top-image":ui.anh_nen_chung||home.hero.anh_nen?`url(${JSON.stringify(ui.anh_nen_chung||home.hero.anh_nen)})`:"none"} as CSSProperties}>
          <div>
            <span className="kh-pill">{ui.khau_hieu}</span>
            <h1 className="kh-headline-lines">{home.hero.tieu_de.split(/\n|(?<=[.!?])\s+/).map((line,i)=><span key={i} className="kh-headline-mask"><span style={{animationDelay:(i*160)+'ms'}}>{line}</span></span>)}</h1>
            <p>{home.hero.noi_dung}</p>
            <a className="kh-hero-action" href="#dat-phong" onClick={()=>setBookingOpen(true)}>Khám phá kỳ nghỉ <span aria-hidden="true">↗</span></a>
          </div>
          {heroPhotos.length?<ThuVienAnhKhach noi anh={heroPhotos} onMo={setLightbox}/>:<a className="kh-stay-note" href="#dat-phong">Chọn lịch nghỉ và khám phá phòng →</a>}


        </section>
      )}
      {page==='home'&&home?.gioi_thieu && (
        <section id="gioi-thieu" className="kh-cms-intro" style={{backgroundImage:home.gioi_thieu.anh?`url(${JSON.stringify(home.gioi_thieu.anh)})`:"none"}}>
          <div>
            <h2>{home.gioi_thieu.tieu_de}</h2>
            <p>{home.gioi_thieu.noi_dung}</p>
          </div>
        </section>
      )}
      {page==='home'&&!!home?.the.length && (
        <section className="kh-cms-cards" aria-label="Khám phá Homestay">
          {home.the.map((x, i) => (
            <article key={i}>
              {x.anh && (
                <button
                  className="kh-cms-photo"
                  onClick={() => setLightbox(x.anh)}
                >
                  <img loading="lazy" src={x.anh} alt={x.tieu_de} />
                </button>
              )}
              <h2>{x.tieu_de}</h2>
              <p>{x.noi_dung}</p>
            </article>
          ))}
        </section>
      )}
      {home?.hien_phong && page==='home' && (
        <>
          <section id="dat-phong" className={"kh-booking-split "+(bookingOpen?"is-open":"")}><button type="button" className="kh-booking-toggle" aria-expanded={bookingOpen} aria-controls="kh-booking-panel" onClick={()=>setBookingOpen(!bookingOpen)}><BieuTuong ten="calendar"/>{ui.nhan_dat_don||"Đặt đơn"} <span aria-hidden="true">{bookingOpen?'−':'+'}</span></button><KhungDatDonChim title={ui.nhan_dat_don||"Đặt đơn"} description={ui.khau_hieu} open={bookingOpen} animate={!motion.reduced} duration={Math.round((ui.toc_do_mo_dat_don || 1600) * 0.8)}><section className="kh-search" aria-label="Tìm phòng trống">
            {roomIntent&&<p className="kh-combo-intent">Đang chọn {catalog.phong.find(p=>p.id===roomIntent)?.ten_phong||'phòng'} · Chọn lịch để kiểm tra phòng trống. <button type="button" onClick={()=>setRoomIntent('')}>Bỏ chọn</button></p>}
            {comboChon&&<p className="kh-combo-intent">Đang chọn {catalog.combo.find(c=>c.id===comboChon)?.ten_combo||'combo'} · Kiểm tra lịch để xem phòng áp dụng. <button type="button" onClick={()=>setComboChon('')}>Bỏ chọn</button></p>}
            <form onSubmit={search}>
              <div className="kh-search-field"><span>Hình thức đặt phòng</span><div className="kh-kinds" style={{"--kind-index":["gio","ngay","dem"].indexOf(kind)} as CSSProperties}><span className="kh-kind-indicator" aria-hidden="true"/>
              {(["gio", "ngay", "dem"] as const).map((v, i) => (
                <button
                  key={v}
                  type="button"
                  aria-label={["Theo giờ", "Theo ngày", "Qua đêm"][i]}
                  className={kind === v ? "active" : ""}
                  onClick={() => applyKind(v)}
                >
                  {["Giờ", "Ngày", "Đêm"][i]}
                </button>
              ))}
            </div></div>
              <label className="kh-search-field">
                <span>Chi nhánh</span>
                <select
                  value={branch}
                  onChange={(e) => {
                    setBranch(e.target.value);
                    setSearched(false);
                    setRooms([]);
                  }}
                >
                  <option value="">Tất cả chi nhánh</option>
                  {branches.map((b) => (
                    <option key={b.id} value={b.id}>
                      {b.ten_homestay}
                    </option>
                  ))}
                </select>
              </label>
              <div className="kh-search-field">
                <span>Khoảng ngày</span>
                <RangePicker
                  start={start}
                  end={end}
                  minDate={ngayVietNam()}
                  onChange={(a, b) => {
                    setStart(a);
                    setEnd(b);
                    setRooms([]);
                    setSearched(false);
                  }}
                  compact
                />
              </div>
              <div className={"kh-search-field " + (kind !== "gio" ? "kh-search-fixed-hours" : "")}>
                <span>
                  {kind === "gio" ? "Giờ nhận / trả" : "Khung giờ áp dụng"}
                </span>
                {kind === "gio" ? (
                  <ChonKhoangGio date={start} endDate={end} start={st} end={et} config={config} onChange={(day,last,a,b)=>{setStart(day);setEnd(last);setSt(a);setEt(b);setSearched(false);setRooms([]);}}/>
                ) : (
                  <div className="kh-clock-pair"><span>Nhận <strong>{config[kind+'_tu']}</strong></span><span>Trả <strong>{config[kind+'_den']}{config[kind+'_den']<=config[kind+'_tu']?' · hôm sau':''}</strong></span></div>
                )}
              </div>
              <button className="kh-primary" disabled={loading||!ready}>
                {loading ? "Đang tìm…" : "Tìm phòng phù hợp ↗"}
              </button>
            </form>
            <small>
              Giờ Việt Nam · Giá hiển thị cho toàn bộ khoảng đặt. Ngày cuối là
              ngày bắt đầu khung cuối.
            </small>
          </section>
          {error && (
            <p className="kh-error" role="alert">
              {error}
            </p>
          )}
          </KhungDatDonChim></section>
          {(searched||loading)&&<KetQuaTimPhong rooms={rooms.map(p=>({...catalog.phong.find(c=>c.id===p.id),...p}))} loading={loading} onXem={room=>openRoom(room)} onTatCa={()=>{const q=lastSearch.current;if(q)denTrangKhach('/ket-qua-phong?'+new URLSearchParams(q));}}/>}
        </>
      )}
      {page==='ket-qua'&&<section className="kh-full-results"><h1>Phòng trống theo chi nhánh</h1>{lastSearch.current&&<p className="kh-results-period">{lastSearch.current.hinh_thuc_dat} · {new Date(lastSearch.current.bat_dau).toLocaleString('vi-VN',{timeZone:'Asia/Ho_Chi_Minh'})} → {new Date(lastSearch.current.ket_thuc).toLocaleString('vi-VN',{timeZone:'Asia/Ho_Chi_Minh'})}</p>}{fullError&&<p role="alert" className="kh-error">{fullError}</p>}<KetQuaTimPhong rooms={fullResults.map(p=>({...catalog.phong.find(c=>c.id===p.id),...p}))} loading={fullLoading} full onXem={openRoom}/></section>}
      {page==='chi-tiet'&&(catalogError?<p role="alert" className="kh-error">{catalogError}</p>:!catalogLoaded?<p role="status">Đang tải thông tin phòng…</p>:detailRoom?<><ChiTietPhongKhach phong={detailRoom} phongKhac={catalog.phong.filter(p=>p.id!==detailRoom.id).sort((a,b)=>Number(b.homestay_id===detailRoom.homestay_id)-Number(a.homestay_id===detailRoom.homestay_id)).slice(0,4)} onXem={openRoom} dangKiemTra={fullLoading} onMo={setLightbox} onDat={()=>choose(detailRoom)}/>{fullError&&<p role="alert" className="kh-error">{fullError}</p>}{fullLoading&&<p role="status">Đang kiểm tra lại lịch và giá…</p>}</>:<section className="kh-room-not-found"><h1>Không tìm thấy phòng</h1><a href="/phong-gia">Xem các phòng khác →</a></section>)}
      {home?.hien_phong&&page!=='ket-qua'&&page!=='chi-tiet'&&<><div className="kh-catalog-error">{catalogError&&<p role="alert">{catalogError}</p>}</div><GioiThieuLuuTru hienCombo={home.hien_combo!==false} data={{...catalog,combo:home.hien_combo===false?[]:catalog.combo}} page={page} phongNoiBat={ui.phong_noi_bat} comboNoiBat={ui.combo_noi_bat} tieuDePhong={ui.tieu_de_phong} tieuDeCombo={ui.tieu_de_combo||'Combo ưu đãi'} onXem={openRoom} onCombo={id=>setComboDetail(id)}/></>}
      {page==='home'&&ui.hien_danh_gia!==false&&<DanhGiaTrangChu items={catalog.danh_gia} title={ui.tieu_de_danh_gia}/>}
      {home?.chan_trang&&<ChanTrangKhach data={home.chan_trang} name={ui.ten_web} branches={catalog.chi_nhanh} branch={branch} map={ui.hien_ban_do!==false} rooms={home.hien_phong} combos={home.hien_combo!==false}/>}

      <TroChuyen token={token || undefined} branch={branch} onNhapDatPhong={text => {
        const lich = lichTuTinNhan(text);
        if (!lich) return;
        const lastDay = config[lich.kind + '_den'] <= config[lich.kind + '_tu']
          ? new Date(new Date(lich.end + 'T12:00:00+07:00').getTime() - 86400000).toISOString().slice(0, 10) : lich.end;
        setStart(lich.start); setEnd(lastDay); setKind(lich.kind);
        if (lich.guests) setGuestCount(lich.guests);
      }} />
      {comboDetail&&catalog.combo.find(c=>c.id===comboDetail)&&<ChiTietComboKhach key={comboDetail} combo={catalog.combo.find(c=>c.id===comboDetail)!} phong={catalog.phong} onDong={()=>setComboDetail('')} onMo={setLightbox} onChon={(comboQuantity,roomId)=>{const item=catalog.combo.find(c=>c.id===comboDetail)!;const eligible=catalog.phong.filter(p=>item.pham_vi==='toan_he_thong'||item.pham_vi==='phong'&&item.phong_ids?.includes(p.id)||item.pham_vi==='chi_nhanh'&&!!p.homestay_id&&item.chi_nhanh_ids?.includes(p.homestay_id));setComboDetail('');setBookingTarget({comboId:item.id,comboQuantity,room:eligible.find(p=>p.id===roomId),roomIds:eligible.map(p=>p.id)});}}/>}
      {accountOpen && token && <div className="kh-modal" style={{position:'fixed',inset:0,zIndex:1200,display:'grid',placeItems:'center',padding:16,background:'#0007'}} onClick={e=>{if(e.target===e.currentTarget)setAccountOpen(false)}}>
        <section className="kh-dialog kh-account-dialog" role="dialog" aria-modal="true" aria-label="Thông tin tài khoản">
          <header><h2>Thông tin tài khoản</h2><button type="button" aria-label="Đóng" onClick={()=>setAccountOpen(false)}>×</button></header>
          <div className="kh-account-body">{accountError ? <p role="alert">{accountError}</p> : <>
            <dl>
              <dt>Họ tên</dt><dd>{account.name || 'Chưa cập nhật'}</dd>
              <dt>Số điện thoại</dt><dd>{account.phone || 'Chưa liên kết'}</dd>
              <dt>Email</dt><dd>{account.email || 'Chưa liên kết'}</dd>
            </dl>
          </>}</div>
        </section>
      </div>}
      {bookingTarget&&<DatPhongKhach target={bookingTarget} rooms={catalog.phong.length?catalog.phong:bookingTarget.room?[bookingTarget.room]:[]} config={config} token={token} hidden={login} guests={guestCount} onClose={()=>setBookingTarget(null)} onLogin={()=>setLogin(true)} onSaved={(result,room,phone)=>{if(!token)nhoDonCucBo(result);setHistory(null);setReceipt(result);setReceiptPhone(phone);setSelected(room);setBookingTarget(null);setRooms(items=>items.filter(p=>p.id!==room.id));}}/>}

      {modal &&
        createPortal(
          <div
            className="kh-shade"
            onMouseDown={(e) => {
              if (e.target === e.currentTarget && !authBusy) {
                setSelected(null);
                setLogin(false);
                setHistory(null);
              }
            }}
          >
            <section
              ref={modalRef}
              className={"kh-dialog " + (login ? "kh-login-simple" : selected ? "kh-booking-dialog" : "")}
              role="dialog"
              aria-modal="true"
              aria-labelledby="kh-dialog-title"
            >
              <header>
                <h2 id="kh-dialog-title" className={login ? "auth-visually-hidden" : undefined}>
                  {login
                    ? (registerGuest ? 'Tạo tài khoản' : 'Đăng nhập')
                    : history !== null
                      ? "Giỏ hàng"
                      : selected?.ten_phong}
                </h2>
                <button
                  aria-label="Đóng"
                  disabled={authBusy}
                  onClick={() => {
                    setSelected(null);
                    setLogin(false);
                    setHistory(null);
                  }}
                >
                  ×
                </button>
              </header>
              {login ? (
                <form className="kh-auth" onSubmit={auth}>
                  <img src={charmyLogo} alt="Charmy Homestay" width={96} height={96} style={{objectFit:"contain", display:"block", margin:"0 auto"}} />
                  {authNotice && <p role="status">{authNotice}</p>}
                      <label>
                        Email
                        <input
                          type="email"
                          autoComplete="username"
                          required
                          value={authEmail}
                          onChange={(e) => setAuthEmail(e.target.value)}
                        />
                      </label>
                      <label>
                        Mật khẩu
                        <input
                          type="password"
                          autoComplete={registerGuest ? "new-password" : "current-password"}
                          minLength={8}
                          maxLength={128}
                          required
                          value={authPassword}
                          onChange={(e) => setAuthPassword(e.target.value)}
                        />
                      </label>
                  {authError && (
                    <p className="kh-error" role="alert">
                      {authError}
                    </p>
                  )}
                  {!registerGuest && <label className="kh-auth-remember">
                    <input type="checkbox" checked={rememberGuest} onChange={e=>setRememberGuest(e.target.checked)}/>
                    <span>Ghi nhớ đăng nhập</span>
                  </label>}
                  <button className="kh-primary" disabled={authBusy}>
                    {authBusy
                      ? "Đang xử lý…"
                      : registerGuest ? 'Đăng ký' : 'Đăng nhập'}
                  </button>
                  <button type="button" className="kh-link" disabled={authBusy} onClick={() => {
                    setRegisterGuest(!registerGuest); setAuthError(''); setAuthNotice('');
                  }}>{registerGuest ? 'Quay lại đăng nhập' : 'Tạo tài khoản'}</button>
                </form>
              ) : history !== null ? (
                <div className="kh-history">
                  <div className="kh-book-tabs" aria-label="Lọc đơn trong giỏ hàng">
                    <button type="button" className={cartOnly?"active":""} aria-pressed={cartOnly} onClick={()=>setCartOnly(true)}>Đặt</button>
                    <button type="button" className={!cartOnly?"active":""} aria-pressed={!cartOnly} onClick={()=>setCartOnly(false)}>Đã hoàn thành</button>
                  </div>
                  {cartError && <p role="alert">{cartError}</p>}
                  {!history.some(d=>pending(d)===cartOnly)&&<p>{cartOnly?"Bạn chưa có đơn đang thực hiện.":"Chưa có đơn đã kết thúc."}</p>}
                  {history.filter(d=>pending(d)===cartOnly).map((d) => (
                    <article key={d.ma_dat_phong} id={"cart-"+d.ma_dat_phong} tabIndex={-1} className={cartTarget===d.ma_dat_phong?"kh-cart-target":undefined}>
                      <strong>
                        {d.ten_phong} · {d.ten_homestay}
                      </strong>
                      <span>{d.ma_dat_phong}</span>
                      <p>
                        {new Date(d.nhan_phong_luc).toLocaleString("vi-VN", {
                          timeZone: "Asia/Ho_Chi_Minh",
                        })}{" "}
                        →{" "}
                        {new Date(d.tra_phong_luc).toLocaleString("vi-VN", {
                          timeZone: "Asia/Ho_Chi_Minh",
                        })}
                      </p>
                      <b>{money(d.tong_tien)}</b>
                      <small>
                        {d.trang_thai} · {d.trang_thai_thanh_toan}
                      </small>
                      {(d.khach_xac_nhan_den_luc || (cartOnly && d.can_xac_nhan_den)) && (
                        <div className="kh-cart-actions">
                          {d.khach_xac_nhan_den_luc
                            ? <button type="button" className="kh-cart-arrival is-confirmed" disabled>Đã xác nhận nhận phòng</button>
                            : <button type="button" className="kh-primary kh-cart-arrival" disabled={!!arrivalBusy} onClick={()=>void confirmArrival(d.ma_dat_phong)}>{arrivalBusy===d.ma_dat_phong?"Đang xác nhận…":"Xác nhận đã nhận phòng"}</button>}
                        </div>
                      )}
                    </article>
                  ))}
                </div>
              ) : receipt ? (
                <div className="kh-receipt">
                  <span>✓</span>
                  <h3>Đã gửi yêu cầu đặt phòng</h3>
                  <p>
                    Mã đặt: <strong>{receipt.ma_dat_phong}</strong>
                  </p>
                  <p>
                    {money(receipt.tong_tien)} · {receipt.trang_thai}
                  </p>
                  {receipt.het_han_giu_cho && <p>
                    Phòng được giữ đến{" "}
                    {new Date(receipt.het_han_giu_cho).toLocaleTimeString("vi-VN", { timeZone: "Asia/Ho_Chi_Minh" })}.
                    Vui lòng nhắn nhân viên để được xác nhận trước thời điểm này.
                  </p>}
                  {receipt.thanh_toan_qr && <section aria-label="Chuyển khoản">
                    <img src={receipt.thanh_toan_qr.anh_png} alt="Mã QR chuyển khoản" width={220} height={220}/>
                    <p>Số tiền chuyển khoản <strong>{money(receipt.thanh_toan_qr.so_tien ?? receipt.tong_tien)}</strong></p>
                    <p>{receipt.thanh_toan_qr.ten_chu_tai_khoan} · {receipt.thanh_toan_qr.so_tai_khoan}</p>
                    <p>Nội dung chuyển khoản <strong>{receipt.thanh_toan_qr.noi_dung}</strong></p>
                    <p>Gửi lại ủy nhiệm chi cho bộ phận CSKH để tránh nhầm lẫn bạn nhé.</p>
                  </section>}
                  {token && Number(receipt.tong_tien) > 0 && !receipt.thanh_toan_qr &&
                    <p>Chưa có QR cho đơn này. Vui lòng liên hệ bộ phận CSKH để thanh toán.</p>}
                  <small>Chưa có giao dịch thanh toán nào được xác nhận.</small>
                  {!token && (
                    <button
                      className="kh-primary"
                      onClick={() => {
                        setLogin(true);
                      }}
                    >
                      Tham gia để lưu đơn của bạn
                    </button>
                  )}
                </div>
              ) : null}
            </section>
          </div>,
          document.body,
        )}
      {lightbox && (
        <AnhPhongNoi
          url={lightbox}
          images={lightboxRoom?.anh.filter((u):u is string=>!!u)||heroPhotos.map(p=>p.url)}
          onNavigate={setLightbox}
          title={lightboxRoom?.ten_phong||"Ảnh không gian lưu trú"}
          action={lightboxRoom&&page!=='chi-tiet'?{label:"Xem thông tin phòng",onClick:()=>{setLightbox(null);openRoom({...lightboxRoom,gia_tham_khao:lightboxRoom.gia_tham_khao??true});}}:undefined}
          label="Xem ảnh phòng hoặc combo"
          onClose={() => setLightbox(null)}
        />
      )}
    </main>
  );
}
