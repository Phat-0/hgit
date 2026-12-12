import { docSoLuongCombo } from './so-luong-combo.js';
import { nhanKhoa, xongKhoa } from '../quan-tri/khoa-yeu-cau.sql.js';
import { traVoucher, luuVoucher } from '../quan-tri/voucher.sql.js';

import {
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
  NotFoundException,
  UnauthorizedException,
} from '@nestjs/common';
import { createClient } from '@supabase/supabase-js';
import { randomUUID } from 'node:crypto';
import { maQrThanhToan } from './ma-qr-thanh-toan.js';
import { KetNoiKhachService, type KhachDb } from './ket-noi.service.js';
import { bienTheSoDienThoai, gopKhachTheoDienThoai } from './gop-khach-theo-dien-thoai.js';
import { chuanHoaSoDienThoai, tinhGiaKhach } from './tien-phong.js';
import {
  choPhepDatDemTruoc,
  kiemTraCauHinhGio,
  kiemTraThoiGianDat,
  type HinhThucDat,
} from '../quan-tri/khung-gio.js';
import { docGioPhuThu, tinhTienGioNgoaiCombo, tinhTienPhuThu } from './phu-thu-khach.js';
import { COMBO_THEO_PHONG } from '../quan-tri/combo.input.js';
const DANG_SU_DUNG = `(EXISTS(SELECT 1 FROM public.dat_phong d WHERE d.phong_id=p.id
  AND d.trang_thai IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng')
  AND (d.trang_thai NOT IN ('Chờ thanh toán','Chờ xác nhận') OR d.het_han_giu_cho IS NULL OR d.het_han_giu_cho>now())
  AND d.nhan_phong_luc<=now() AND d.tra_phong_luc>now())
  OR EXISTS(SELECT 1 FROM public.chan_lich_phong k WHERE k.phong_id=p.id AND k.bat_dau<=now() AND k.ket_thuc>now()))`;
// Kiểm tra lịch đặt và khoảng đệm theo khung giờ yêu cầu, thay vì trạng thái phòng tức thời.
const ROOM = `SELECT p.*,${DANG_SU_DUNG} AS dang_su_dung,h.ten_homestay,h.dia_chi,h.tinh_thanh,l.ten_loai,coalesce(to_jsonb(p)->>'mo_ta',to_jsonb(l)->>'mo_ta') AS mo_ta,l.suc_chua,l.dien_tich_m2 FROM public.phong_co_cau_hinh p JOIN public.homestay h ON h.id=p.homestay_id JOIN public.loai_phong l ON l.id=p.loai_phong_id WHERE h.trang_thai='Đang hoạt động' AND p.trang_thai_van_hanh NOT IN ('Bảo trì','Bị khóa') AND ($2::timestamptz>now()+interval '30 minutes' OR p.trang_thai_van_hanh='Trống')`;
@Injectable()
export class TrangKhachService {
  constructor(private readonly conn: KetNoiKhachService) {}
  private timer?: ReturnType<typeof setInterval>;
  private expiring = false;
  private readonly logger = new Logger('GiuPhongKhach');
  onModuleInit() {
    this.timer = setInterval(() => void this.maintainBookings(), 30000);
    this.timer.unref();
  }
  onModuleDestroy() {
    if (this.timer) clearInterval(this.timer);
  }
  private async maintainBookings() {
    if (this.expiring) return;
    this.expiring = true;
    let c: KhachDb | undefined;
    try {
      c = await this.conn.db();
      await this.expire(c);
      await this.remindArrivals(c);
    } catch {
      this.logger.warn(
        'Không cập nhật được đơn hết hạn hoặc thông báo xác nhận phòng',
      );
    } finally {
      await c?.end();
      this.expiring = false;
    }
  }
  private async remindArrivals(c: KhachDb) {
    await c.query('BEGIN');
    try {
      const { rows } = await c.query(
        "SELECT pg_try_advisory_xact_lock(hashtextextended('xac-nhan-phong',0)) AS acquired",
      );
      if (rows[0].acquired) {
        await c.query(`INSERT INTO public.thong_bao(nguoi_dung_id,tieu_de,noi_dung,loai,du_lieu)
          SELECT d.nguoi_dung_id,'Xác nhận bạn đã nhận phòng',
            concat(p.ten_phong,' · ',to_char(d.nhan_phong_luc AT TIME ZONE 'Asia/Ho_Chi_Minh','DD/MM HH24:MI'),
              ' – ',to_char(d.tra_phong_luc AT TIME ZONE 'Asia/Ho_Chi_Minh','DD/MM HH24:MI')),
            'Xác nhận phòng',jsonb_build_object('ma_dat_phong',d.ma_dat_phong)
          FROM public.dat_phong d JOIN public.phong p ON p.id=d.phong_id
          WHERE d.nguoi_dung_id IS NOT NULL
            AND d.trang_thai IN ('Đã xác nhận','Đã nhận phòng')
            AND d.nhan_phong_luc+interval '15 minutes'<=now()
            AND d.tra_phong_luc+interval '2 hours'>now() AND d.da_tra_phong_luc IS NULL
            AND d.khach_xac_nhan_den_luc IS NULL
            AND NOT EXISTS (SELECT 1 FROM public.thong_bao n WHERE n.nguoi_dung_id=d.nguoi_dung_id
              AND n.loai='Xác nhận phòng' AND n.du_lieu->>'ma_dat_phong'=d.ma_dat_phong)`);
        await c.query(`INSERT INTO public.thong_bao(nguoi_dung_id,tieu_de,noi_dung,loai,du_lieu)
          SELECT d.nguoi_dung_id,
            CASE WHEN d.cau_hinh_gia_chot->>'can_xac_nhan_ban_dau'='true' THEN 'Đơn đã được xác nhận' ELSE 'Đặt phòng thành công' END,
            concat(p.ten_phong,' · ',d.ten_don,' · ',to_char(d.nhan_phong_luc AT TIME ZONE 'Asia/Ho_Chi_Minh','DD/MM HH24:MI'),
              ' – ',to_char(d.tra_phong_luc AT TIME ZONE 'Asia/Ho_Chi_Minh','DD/MM HH24:MI')),
            'Đơn đã xác nhận',jsonb_build_object('ma_dat_phong',d.ma_dat_phong)
          FROM public.dat_phong d JOIN public.phong p ON p.id=d.phong_id
          WHERE d.nguoi_dung_id IS NOT NULL AND d.trang_thai IN ('Đã xác nhận','Đã nhận phòng')
            AND d.da_tra_phong_luc IS NULL AND d.tra_phong_luc+interval '2 hours'>now()
            AND NOT EXISTS (SELECT 1 FROM public.thong_bao n WHERE n.nguoi_dung_id=d.nguoi_dung_id
              AND n.loai='Đơn đã xác nhận' AND n.du_lieu->>'ma_dat_phong'=d.ma_dat_phong)`);
      }
      await c.query('COMMIT');
    } catch (error) {
      await c.query('ROLLBACK');
      throw error;
    }
  }
  private async expire(c: KhachDb) {
    await c.query(
      `WITH expired AS(UPDATE public.dat_phong SET trang_thai='Hết hạn',ngay_cap_nhat=now() WHERE nguon_dat='khach' AND trang_thai='Chờ xác nhận' AND het_han_giu_cho<=now() RETURNING id) INSERT INTO public.nhat_ky_don_dat_phong(dat_phong_id,hanh_dong,du_lieu_moi) SELECT id,'het_han_giu_cho','{"trang_thai":"Hết hạn"}'::jsonb FROM expired`,
    );
  }
  private async config(c: KhachDb) {
    return kiemTraCauHinhGio(
      (
        await c.query(
          'SELECT khung_gio FROM public.cau_hinh_gio_dat_phong WHERE id=1',
        )
      ).rows[0]?.khung_gio,
    );
  }
  private interval(x: Record<string, unknown>) {
    const start = new Date(String(x.bat_dau || '')),
      end = new Date(String(x.ket_thuc || '')),
      kind = String(x.hinh_thuc_dat || '') as HinhThucDat;
    const now = Date.now();
    const previousNight = choPhepDatDemTruoc(kind, start, end, now);
    if (
      !['Theo giờ', 'Theo ngày', 'Theo đêm'].includes(kind) ||
      !Number.isFinite(+start) ||
      !Number.isFinite(+end) ||
      start >= end ||
      +end - +start > 31 * 86400000 ||
      (+start < now - 60000 && !previousNight) ||
      (kind === 'Theo đêm' && +end <= now) ||
      +start > now + 180 * 86400000
    )
      throw new BadRequestException(
        'Chọn thời gian tương lai hợp lệ, tối đa 31 ngày mỗi đơn và trong 180 ngày tới',
      );
    return { start, end, kind };
  }
  private async image(key: string | null, bucket = 'anh-phong') {
    if (!key) return null;
    if (key.startsWith('https://')) return key;
    const url = process.env.SUPABASE_URL,
      secret = process.env.SUPABASE_SERVICE_ROLE_KEY;
    if (!url || !secret) return null;
    const { data, error } = await createClient(url, secret, {
      auth: { persistSession: false },
    })
      .storage.from(bucket)
      .createSignedUrl(key.replace(/^storage:\/\//, ''), 3600);
    return error ? null : data.signedUrl;
  }
  async catalog() {
    const c = await this.conn.db();
    try {
      const roomRows =
        await c.query(`SELECT p.id,p.homestay_id,p.ten_phong,p.ma_phong,p.gia_moi_gio,p.gia_moi_ngay,p.gia_moi_dem,p.gia_phu_thu_gio,p.so_gio_toi_thieu,p.cho_dat_theo_gio,p.cho_dat_theo_ngay,p.cho_dat_theo_dem,h.ten_homestay,h.dia_chi,h.tinh_thanh,l.ten_loai,coalesce(to_jsonb(p)->>'mo_ta',to_jsonb(l)->>'mo_ta') AS mo_ta,l.suc_chua,l.dien_tich_m2,
        ${DANG_SU_DUNG} AS dang_su_dung,
        (SELECT count(*)::int FROM public.dat_phong d WHERE d.phong_id=p.id AND d.trang_thai IN ('Đã xác nhận','Đã nhận phòng','Đã trả phòng')) AS luot_dat
        FROM public.phong_co_cau_hinh p JOIN public.homestay h ON h.id=p.homestay_id JOIN public.loai_phong l ON l.id=p.loai_phong_id WHERE h.trang_thai='Đang hoạt động' ORDER BY h.ten_homestay,p.ma_phong LIMIT 200`);
      const photos = await c.query(
        'SELECT id,phong_id,duong_dan FROM public.hinh_anh_phong WHERE phong_id=ANY($1::uuid[]) ORDER BY la_anh_dai_dien DESC,thu_tu,id',
        [roomRows.rows.map((p) => p.id)],
      );
      const comboRows = await c.query(
        `SELECT id,ten_combo,mo_ta,gia_combo,so_gio_bao_gom,bat_dau,ket_thuc,pham_vi,
        (SELECT g.hinh_thuc_dat FROM public.combo_cach_tinh_gia g WHERE g.combo_id=combo.id) AS kieu_combo,
        (SELECT g.cach_tinh FROM public.combo_cach_tinh_gia g WHERE g.combo_id=combo.id) AS cach_tinh_combo,
        (SELECT g.gia_co_dinh FROM public.combo_cach_tinh_gia g WHERE g.combo_id=combo.id) AS gia_co_dinh_combo,(SELECT count(*)::int FROM public.dat_phong d WHERE (EXISTS(SELECT 1 FROM public.chi_tiet_dat_phong ct WHERE ct.dat_phong_id=d.id AND ct.combo_id=combo.id)) AND d.trang_thai IN ('Đã xác nhận','Đã nhận phòng','Đã trả phòng')) AS luot_dat,ARRAY(SELECT homestay_id FROM public.pham_vi_combo WHERE homestay_id IS NOT NULL AND combo_id=combo.id) AS chi_nhanh_ids,ARRAY(SELECT phong_id FROM public.pham_vi_combo WHERE phong_id IS NOT NULL AND combo_id=combo.id) AS phong_ids,anh_combo,anh_dai_dien FROM public.combo WHERE trang_thai='Đang bán' AND (ket_thuc IS NULL OR ket_thuc>now()) ORDER BY ten_combo LIMIT 100`,
      );
      const reviews = await c.query(
        `SELECT dg.id,dg.so_sao,dg.noi_dung,dg.ngay_tao,split_part(trim(n.ho_ten),' ',1)||' · Khách lưu trú' AS ten_khach,p.ten_phong,h.ten_homestay FROM public.danh_gia dg JOIN public.nguoi_dung n ON n.id=dg.nguoi_dung_id JOIN public.dat_phong d ON d.id=dg.dat_phong_id JOIN public.phong p ON p.id=d.phong_id JOIN public.homestay h ON h.id=d.homestay_id WHERE dg.trang_thai='Hiển thị' AND h.trang_thai='Đang hoạt động' ORDER BY dg.ngay_tao DESC LIMIT 20`,
      );
      const summary = (
        await c.query(
          "SELECT (SELECT count(*)::int FROM public.homestay WHERE trang_thai='Đang hoạt động') AS so_homestay,(SELECT count(*)::int FROM public.phong p JOIN public.homestay h ON h.id=p.homestay_id WHERE h.trang_thai='Đang hoạt động') AS so_phong,(SELECT coalesce(sum(so_khach),0)::bigint FROM public.dat_phong WHERE trang_thai IN ('Đã nhận phòng','Đã trả phòng')) AS luot_khach",
        )
      ).rows[0];
      const branches = await c.query(
        "SELECT id,ten_homestay,dia_chi,tinh_thanh,vi_do,kinh_do FROM public.homestay WHERE trang_thai='Đang hoạt động' ORDER BY ten_homestay",
      );
      return {
        thong_ke: {
          so_homestay: Number(summary?.so_homestay) || 0,
          so_phong: Number(summary?.so_phong) || 0,
          luot_khach: Number(summary?.luot_khach) || 0,
        },
        phong: await Promise.all(
          roomRows.rows.map(async (p) => {
            const selectedPhotos = await Promise.all(
              photos.rows
                .filter((a) => a.phong_id === p.id)
                .slice(0, 16)
                .map(async (a) => ({
                  id: a.id,
                  url: await this.image(a.duong_dan),
                })),
            );
            return {
              ...p,
              anh_chon: selectedPhotos,
              tien_nghi: [],
              tien_phong: Number(p.gia_moi_ngay),
              anh: selectedPhotos.map((a) => a.url),
            };
          }),
        ),
        combo: await Promise.all(
          comboRows.rows.map(async (p) => ({
            id: p.id,
            luot_dat: p.luot_dat,
            ten_combo: p.ten_combo,
            mo_ta: p.mo_ta,
            gia_combo: p.gia_combo,
            so_gio_bao_gom: p.so_gio_bao_gom,
            kieu_combo: p.kieu_combo,
            cach_tinh_combo: p.cach_tinh_combo,
            gia_co_dinh_combo: p.gia_co_dinh_combo,
            bat_dau: p.bat_dau,
            ket_thuc: p.ket_thuc,
            pham_vi: p.pham_vi,
            chi_nhanh_ids: p.chi_nhanh_ids,
            phong_ids: p.phong_ids,
            anh: await Promise.all(
              (p.anh_combo?.length
                ? p.anh_combo
                : p.anh_dai_dien
                  ? [p.anh_dai_dien]
                  : []
              )
                .slice(0, 8)
                .map((a: string) => this.image(a, 'anh-combo')),
            ),
          })),
        ),
        danh_gia: reviews.rows,
        chi_nhanh: branches.rows,
      };
    } finally {
      await c.end();
    }
  }
  async options() {
    const c = await this.conn.db();
    try {
      return {
        chi_nhanh: (
          await c.query(
            "SELECT id,ten_homestay,tinh_thanh FROM public.homestay WHERE trang_thai='Đang hoạt động' ORDER BY ten_homestay",
          )
        ).rows,
        khung_gio: await this.config(c),
      };
    } finally {
      await c.end();
    }
  }
  private async free(c: KhachDb, id: string, start: Date, end: Date) {
    const r = await c.query(
      `SELECT EXISTS(SELECT 1 FROM public.dat_phong WHERE phong_id=$1 AND trang_thai IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng','Đã trả phòng') AND nhan_phong_luc<$3::timestamptz+interval '30 minutes' AND (CASE WHEN trang_thai='Đã trả phòng' THEN coalesce(da_tra_phong_luc,tra_phong_luc) ELSE tra_phong_luc END)>$2::timestamptz-interval '30 minutes' UNION ALL SELECT 1 FROM public.chan_lich_phong WHERE phong_id=$1 AND bat_dau<$3 AND ket_thuc>$2) AS busy`,
      [id, start.toISOString(), end.toISOString()],
    );
    return !r.rows[0].busy;
  }
  async currentRooms() {
    const data = await this.catalog();
    const c = await this.conn.db();
    try {
      const config = await this.config(c);
      const start = new Date(Math.ceil(Date.now() / 1800000) * 1800000);
      const result = [];
      for (const p of data.phong) {
        if (!p.cho_dat_theo_gio) continue;
        const end = new Date(
          +start + Math.max(1, Number(p.so_gio_toi_thieu) || 1) * 3600000,
        );
        try {
          kiemTraThoiGianDat(
            'Theo giờ',
            start,
            end,
            config,
            Number(p.so_gio_toi_thieu),
          );
        } catch {
          continue;
        }
        if (await this.free(c, p.id, start, end)) result.push(p);
      }
      return result;
    } finally {
      await c.end();
    }
  }
  async rooms(x: Record<string, unknown>) {
    const { start, end, kind } = this.interval(x),
      branch = String(x.chi_nhanh_id || '');
    if (branch) this.conn.id(branch);
    const c = await this.conn.db();
    try {
      await this.expire(c);
      const config = await this.config(c);
      const rows = await c.query(
        ROOM +
          ` AND ($1::uuid IS NULL OR p.homestay_id=$1) AND NOT EXISTS(SELECT 1 FROM public.dat_phong d WHERE d.phong_id=p.id AND d.trang_thai IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng','Đã trả phòng') AND d.nhan_phong_luc<$3::timestamptz+interval '30 minutes' AND (CASE WHEN d.trang_thai='Đã trả phòng' THEN coalesce(d.da_tra_phong_luc,d.tra_phong_luc) ELSE d.tra_phong_luc END)>$2::timestamptz-interval '30 minutes') AND NOT EXISTS(SELECT 1 FROM public.chan_lich_phong cl WHERE cl.phong_id=p.id AND cl.bat_dau<$3 AND cl.ket_thuc>$2) ORDER BY h.ten_homestay,p.ma_phong LIMIT 200`,
        [branch || null, start.toISOString(), end.toISOString()],
      );
      const valid = rows.rows.filter((p) => {
        try {
          kiemTraThoiGianDat(
            kind,
            start,
            end,
            config,
            Number(p.so_gio_toi_thieu),
          );
          return p[
            kind === 'Theo giờ'
              ? 'cho_dat_theo_gio'
              : kind === 'Theo ngày'
                ? 'cho_dat_theo_ngay'
                : 'cho_dat_theo_dem'
          ];
        } catch {
          return false;
        }
      });
      const ids = valid.map((p) => p.id);
      if (!ids.length) return [];
      const rules = await c.query(
        'SELECT * FROM public.gia_lich_phong WHERE phong_id=ANY($1::uuid[]) AND bat_dau<$3 AND ket_thuc>$2',
        [ids, start.toISOString(), end.toISOString()],
      );
      const photos = await c.query(
        'SELECT id,phong_id,duong_dan FROM public.hinh_anh_phong WHERE phong_id=ANY($1::uuid[]) ORDER BY la_anh_dai_dien DESC,thu_tu,id',
        [ids],
      );
      return await Promise.all(
        valid.map(async (p) => ({
          id: p.id,
          homestay_id: p.homestay_id,
          ten_phong: p.ten_phong,
          ma_phong: p.ma_phong,
          ten_homestay: p.ten_homestay,
          dia_chi: p.dia_chi,
          tinh_thanh: p.tinh_thanh,
          ten_loai: p.ten_loai,
          mo_ta: p.mo_ta,
          suc_chua: p.suc_chua,
          dien_tich_m2: p.dien_tich_m2,
          tien_nghi: [],
          gia_moi_gio: p.gia_moi_gio,
          gia_moi_ngay: p.gia_moi_ngay,
          gia_moi_dem: p.gia_moi_dem,
          tien_phong: tinhGiaKhach(
            p,
            start,
            end,
            kind,
            rules.rows.filter((r) => r.phong_id === p.id),
          ),
          anh: await Promise.all(
            photos.rows
              .filter((r) => r.phong_id === p.id)
              .slice(0, 8)
              .map((r) => this.image(r.duong_dan)),
          ),
        })),
      );
    } finally {
      await c.end();
    }
  }
  private async price(
    c: KhachDb,
    p: Record<string, any>,
    start: Date,
    end: Date,
    kind: HinhThucDat,
    combo?: any,
  ) {
    const rules = await c.query(
      'SELECT * FROM public.gia_lich_phong WHERE phong_id=$1 AND bat_dau<$3 AND ket_thuc>$2',
      [p.id, start.toISOString(), end.toISOString()],
    );
    return tinhGiaKhach(p as any, start, end, kind, rules.rows, combo);
  }
  private async prepare(c: KhachDb, x: Record<string, unknown>, lock = false) {
    const interval = this.interval(x);
    let { start, end } = interval;
    const { kind } = interval;
    const id = this.conn.id(String(x.phong_id || ''));
    const r = await c.query(
      ROOM + ' AND p.id=$1' + (lock ? ' FOR UPDATE OF p' : ''),
      [id, start.toISOString()],
    );
    if (!r.rowCount) throw new NotFoundException('Phòng không còn mở bán');
    const p = r.rows[0],
      config = await this.config(c);
    const extra = docGioPhuThu(x, kind, start, end);
    kiemTraThoiGianDat(
      kind,
      extra.coreStart,
      extra.coreEnd,
      config,
      Number(p.so_gio_toi_thieu),
    );
    if (
      !p[
        kind === 'Theo giờ'
          ? 'cho_dat_theo_gio'
          : kind === 'Theo ngày'
            ? 'cho_dat_theo_ngay'
            : 'cho_dat_theo_dem'
      ]
    )
      throw new BadRequestException('Phòng không nhận kiểu đặt này');
    const rawIds =
      x.combo_ids === undefined
        ? x.combo_id
          ? [x.combo_id]
          : []
        : x.combo_ids;
    if (
      !Array.isArray(rawIds) ||
      rawIds.length > 10 ||
      rawIds.some((v) => typeof v !== 'string') ||
      new Set(rawIds).size !== rawIds.length
    )
      throw new BadRequestException(
        'Danh sách combo không hợp lệ, tối đa 10 combo khác nhau',
      );
    const comboIds = rawIds.map((v) => this.conn.id(String(v)));
    if (x.combo_id && String(x.combo_id) !== comboIds[0])
      throw new BadRequestException('Combo chính không khớp danh sách');
    const quantities = docSoLuongCombo(x.combo_so_luong, comboIds);
    const selectedCombos: {
      id: string;
      ten_combo: string;
      gia_combo: number;
      so_gio_bao_gom: number | null;
      so_luong: number;
    }[] = [];
    const placement = x.combo_vi_tri as Record<string, unknown> | undefined;
    const minute = 60000;
    let cursor = extra.coreStart,
      before = extra.coreStart,
      after = extra.coreEnd;
    let giftAfter = 0,
      total = 0;
    let coComboGio = false;
    for (const id of comboIds) {
      const found = await c.query(
        COMBO_THEO_PHONG + " AND co.trang_thai='Đang bán' FOR SHARE OF co",
        [id, p.homestay_id, p.id],
      );
      if (!found.rowCount)
        throw new BadRequestException('Combo không áp dụng cho phòng này');
      const co = (
        await c.query(
          `SELECT co.id,co.ten_combo,co.gia_combo,co.so_gio_bao_gom,co.bat_dau,co.ket_thuc,g.hinh_thuc_dat,g.cach_tinh,g.so_don_vi,g.so_phut_tang,g.gia_co_dinh,
        COALESCE((SELECT jsonb_agg(k) FROM public.combo_khung_ap_dung k WHERE k.combo_id=co.id),'[]'::jsonb) AS windows
        FROM public.combo co LEFT JOIN public.combo_cach_tinh_gia g ON g.combo_id=co.id WHERE co.id=$1`,
          [id],
        )
      ).rows[0];
      const item = {
        id,
        ten_combo: co.ten_combo,
        gia_combo: Number(co.gia_combo),
        so_gio_bao_gom: co.so_gio_bao_gom,
        so_luong: quantities[id],
      };
      selectedCombos.push(item);
      let accepted = 0;
      const expired = () =>
        new BadRequestException({
          code: 'COMBO_HET_HAN:' + id + ':' + accepted,
          message: 'Đã tới hạn áp dụng của combo: ' + co.ten_combo,
        });
      const check = (from: Date, to: Date) => {
        const local = new Date(+from + 420 * minute);
        const time = local.getUTCHours() * 60 + local.getUTCMinutes();
        if (
          (co.bat_dau && from < new Date(co.bat_dau)) ||
          (co.ket_thuc && to > new Date(co.ket_thuc)) ||
          (co.windows.length &&
            !co.windows.some(
              (w: { thu_iso: number; tu_phut: number; den_phut: number }) =>
                w.thu_iso === (local.getUTCDay() || 7) &&
                time >= w.tu_phut &&
                time < w.den_phut,
            ))
        )
          throw expired();
      };
      if (!co.hinh_thuc_dat && item.so_gio_bao_gom == null) {
        check(start, end);
        total += item.gia_combo * item.so_luong;
        continue;
      }
      if (!co.hinh_thuc_dat && kind !== 'Theo giờ') throw expired();
      const mode = co.hinh_thuc_dat || 'Theo giờ';
      const hours = mode === 'Theo giờ',
        extraHours = hours && kind !== 'Theo giờ';
      if (!hours && mode !== kind) throw expired();
      const prices: number[] = [];
      for (let repeat = 0; repeat < item.so_luong; repeat++) {
        const paid = Number(co.so_don_vi ?? item.so_gio_bao_gom) * 60,
          gift = Number(co.so_phut_tang ?? 0);
        let from = cursor,
          paidEnd: Date,
          to: Date;
        if (extraHours) {
          const side = placement?.[id] ?? 'muon';
          if (side === 'som') {
            to = before;
            from = new Date(+to - (paid + gift) * minute);
            paidEnd = new Date(+from + paid * minute);
            before = from;
          } else if (side === 'muon') {
            from = after;
            paidEnd = new Date(+from + paid * minute);
            to = new Date(+paidEnd + gift * minute);
            after = to;
          } else throw new BadRequestException('Vị trí combo không hợp lệ');
        } else if (hours) {
          paidEnd = new Date(+from + paid * minute);
          to = new Date(+paidEnd + gift * minute);
          try {
            kiemTraThoiGianDat(
              kind,
              extra.coreStart,
              new Date(Math.max(+end, +to)),
              config,
              Number(p.so_gio_toi_thieu),
            );
          } catch {
            throw expired();
          }
          coComboGio = true;
          cursor = to;
        } else {
          const days = Math.ceil((+extra.coreEnd - +from) / 86400000);
          const units = Number(co.so_don_vi);
          if (units > days || (gift && units !== days)) throw expired();
          paidEnd =
            units === days ? extra.coreEnd : new Date(+from + units * 86400000);
          to = new Date(+paidEnd + gift * minute);
          cursor = paidEnd;
          giftAfter += gift;
        }
        check(from, to);
        accepted++;
        prices.push(
          !co.hinh_thuc_dat
            ? item.gia_combo
            : co.cach_tinh === 'gia_co_dinh'
              ? Number(co.gia_co_dinh)
              : extraHours
                ? tinhTienPhuThu(paid / 60, 0, p.gia_phu_thu_gio)
                : await this.price(c, p, from, paidEnd, mode),
        );
      }
      const subtotal = prices.reduce((sum, price) => sum + price, 0);
      Object.assign(item, {
        gia_combo: prices[0],
        thanh_tien: subtotal,
        gia_tung_goi: prices,
      });
      total += subtotal;
    }
    const coveredEarly = (+extra.coreStart - +before) / 3600000,
      coveredLate = (+after - +extra.coreEnd) / 3600000;
    if (before < start) start = before;
    if (kind === 'Theo giờ' && cursor > end) end = cursor;
    if (kind !== 'Theo giờ')
      end = new Date(Math.max(+end, +after) + giftAfter * minute);
    if (+start < +interval.start && start < new Date())
      throw new BadRequestException('Giờ nhận phòng đã qua');
    if (+end - +start > 31 * 86400000)
      throw new BadRequestException('Khoảng đặt tối đa 31 ngày');
    if (!(await this.free(c, id, start, end)))
      throw new ConflictException({
        code: 'PHONG_KHONG_KHA_DUNG',
        message:
          'Phòng vừa được đặt hoặc chưa đủ khoảng cách 30 phút. Hãy chọn thời gian khác',
      });
    const remaining = kind === 'Theo giờ' ? end : extra.coreEnd;
    const baseAmount =
      total +
      (!coComboGio && cursor < remaining
        ? await this.price(c, p, cursor, remaining, kind)
        : 0);
    const surcharge = coComboGio
      ? tinhTienGioNgoaiCombo(cursor, end, p.gia_phu_thu_gio)
      : tinhTienPhuThu(
          Math.max(0, extra.early - coveredEarly),
          Math.max(0, extra.late - coveredLate),
          p.gia_phu_thu_gio,
        );
    if (
      !Number.isSafeInteger(baseAmount + surcharge) ||
      baseAmount + surcharge > 1e12
    )
      throw new BadRequestException('Tổng tiền không hợp lệ');
    const voucher = await traVoucher(
      c,
      x.ma_voucher,
      p.homestay_id,
      baseAmount + surcharge,
      undefined,
      lock,
    );
    return {
      voucher,
      tong_tien: baseAmount + surcharge - (voucher?.tien_giam || 0),
      extra,
      baseAmount,
      surcharge,
      comboIds,
      selectedCombos,
      p,
      start,
      end,
      kind,
      config,
      amount: baseAmount + surcharge,
    };
  }
  async quote(x: Record<string, unknown>) {
    const c = await this.conn.db();
    try {
      await this.expire(c);
      const q = await this.prepare(c, x);
      return {
        tong_tien: q.tong_tien,
        tien_giam: q.voucher?.tien_giam || 0,
        combo_da_chon: q.selectedCombos,
        tien_phong: q.amount,
        gia_co_ban: q.baseAmount,
        tien_phu_thu: q.surcharge,
        nhan_phong_luc: q.start.toISOString(),
        tra_phong_luc: q.end.toISOString(),
        don_vi: 'VND',
      };
    } finally {
      await c.end();
    }
  }
  async featuredCombos(x: Record<string, unknown>) {
    const { start, end, kind } = this.interval(x);
    const branch = x.chi_nhanh_id ? this.conn.id(String(x.chi_nhanh_id)) : null;
    const c = await this.conn.db();
    try {
      const rows = await c.query(
        `SELECT co.id,co.ten_combo,co.mo_ta,co.gia_combo,co.so_gio_bao_gom,co.pham_vi,co.anh_combo,co.anh_dai_dien,
        g.hinh_thuc_dat AS kieu_combo,g.cach_tinh AS cach_tinh_combo,g.gia_co_dinh AS gia_co_dinh_combo,
        ARRAY(SELECT homestay_id FROM public.pham_vi_combo WHERE homestay_id IS NOT NULL AND combo_id=co.id) AS chi_nhanh_ids,
        ARRAY(SELECT phong_id FROM public.pham_vi_combo WHERE phong_id IS NOT NULL AND combo_id=co.id) AS phong_ids
        FROM public.combo co LEFT JOIN public.combo_cach_tinh_gia g ON g.combo_id=co.id
        WHERE co.trang_thai='Đang bán'
        AND (co.bat_dau IS NULL OR co.bat_dau<=$1) AND (co.ket_thuc IS NULL OR co.ket_thuc>=$2)
        AND ((g.hinh_thuc_dat IS NULL AND (co.so_gio_bao_gom IS NULL OR $3='Theo giờ'))
          OR g.hinh_thuc_dat=$3)
        AND ($4::uuid IS NULL OR co.pham_vi='toan_he_thong'
          OR co.pham_vi='chi_nhanh' AND EXISTS(SELECT 1 FROM public.pham_vi_combo cc WHERE cc.combo_id=co.id AND cc.homestay_id=$4)
          OR co.pham_vi='phong' AND EXISTS(SELECT 1 FROM public.pham_vi_combo cp JOIN public.phong p ON p.id=cp.phong_id WHERE cp.combo_id=co.id AND p.homestay_id=$4))
        ORDER BY co.ten_combo LIMIT 60`,
        [start.toISOString(), end.toISOString(), kind, branch],
      );
      return await Promise.all(
        rows.rows.map(async (co) => ({
          id: co.id,
          ten_combo: co.ten_combo,
          mo_ta: co.mo_ta,
          gia_combo: co.gia_combo,
          so_gio_bao_gom: co.so_gio_bao_gom,
          kieu_combo: co.kieu_combo,
          cach_tinh_combo: co.cach_tinh_combo,
          gia_co_dinh_combo: co.gia_co_dinh_combo,
          pham_vi: co.pham_vi,
          chi_nhanh_ids: co.chi_nhanh_ids,
          phong_ids: co.phong_ids,
          anh: await Promise.all(
            (co.anh_combo?.length
              ? co.anh_combo
              : co.anh_dai_dien
                ? [co.anh_dai_dien]
                : []
            )
              .slice(0, 8)
              .map((key: string) => this.image(key, 'anh-combo')),
          ),
        })),
      );
    } finally {
      await c.end();
    }
  }
  async combos(x: Record<string, unknown>) {
    const c = await this.conn.db();
    try {
      const { p, start, end, kind, extra, surcharge } = await this.prepare(c, {
        ...x,
        ma_voucher: '',
        combo_id: null,
        combo_ids: [],
        combo_so_luong: {},
      });
      const r = await c.query(
        `SELECT co.*,g.hinh_thuc_dat AS kieu_combo,g.cach_tinh AS cach_tinh_combo,g.so_don_vi AS so_don_vi_combo,g.gia_co_dinh AS gia_co_dinh_combo,ARRAY(SELECT homestay_id FROM public.pham_vi_combo WHERE homestay_id IS NOT NULL AND combo_id=co.id) AS chi_nhanh_ids FROM public.combo co LEFT JOIN public.combo_cach_tinh_gia g ON g.combo_id=co.id WHERE co.trang_thai='Đang bán' AND (g.hinh_thuc_dat IS NOT NULL OR ((co.bat_dau IS NULL OR co.bat_dau<=$2) AND (co.ket_thuc IS NULL OR co.ket_thuc>=$3))) AND ((g.hinh_thuc_dat IS NULL AND (co.so_gio_bao_gom IS NULL OR $4='Theo giờ')) OR g.hinh_thuc_dat IN ($4,'Theo giờ')) AND (co.pham_vi='toan_he_thong' OR co.pham_vi='chi_nhanh' AND EXISTS(SELECT 1 FROM public.pham_vi_combo cc WHERE cc.combo_id=co.id AND cc.homestay_id=$5) OR co.pham_vi='phong' AND EXISTS(SELECT 1 FROM public.pham_vi_combo cp WHERE cp.combo_id=co.id AND cp.phong_id=$1)) ORDER BY co.ten_combo`,
        [p.id, start.toISOString(), end.toISOString(), kind, p.homestay_id],
      );
      return await Promise.all(
        r.rows.map(async (co) => ({
          id: co.id,
          ten_combo: co.ten_combo,
          mo_ta: co.mo_ta,
          gia_combo: co.gia_combo,
          so_gio_bao_gom: co.so_gio_bao_gom,
          kieu_combo: co.kieu_combo,
          cach_tinh_combo: co.cach_tinh_combo,
          gia_co_dinh_combo: co.gia_co_dinh_combo,
          so_don_vi_combo: co.so_don_vi_combo,
          bat_dau: co.bat_dau,
          ket_thuc: co.ket_thuc,
          trang_thai: co.trang_thai,
          tong_gia:
            (await this.price(c, p, extra.coreStart, extra.coreEnd, kind, co)) +
            surcharge,
          anh: await Promise.all(
            (co.anh_combo?.length
              ? co.anh_combo
              : co.anh_dai_dien
                ? [co.anh_dai_dien]
                : []
            ).map((key: string) => this.image(key, 'anh-combo')),
          ),
        })),
      );
    } finally {
      await c.end();
    }
  }
  async create(
    x: Record<string, unknown>,
    authorization?: string,
    authenticatedApp = false,
  ) {
    const user = await this.conn.identity(authorization),
      name = String(x.ten_khach || '').trim(),
      guests = Number(x.so_khach),
      note = String(x.ghi_chu || '').trim(),
      requestId = this.conn.id(String(x.khoa_yeu_cau || ''));
    if (!name) throw new BadRequestException('Vui lòng nhập tên khách hàng.');
    if (name.length < 2 || name.length > 150)
      throw new BadRequestException('Tên khách hàng phải có từ 2 đến 150 ký tự.');
    if (
      note.length > 2000 ||
      !Number.isInteger(guests) ||
      guests < 1
    )
      throw new BadRequestException('Số khách hoặc ghi chú không hợp lệ');
    if (!user && (authenticatedApp || authorization)) throw new UnauthorizedException();
    const c = await this.conn.db();
    try {
      await this.expire(c);
      await c.query('BEGIN');
      await c.query('SELECT pg_advisory_xact_lock(hashtext($1))', [requestId]);
      const profile = user ? await c.query<{ so_dien_thoai: string | null }>(
        'SELECT so_dien_thoai FROM public.nguoi_dung WHERE id=$1',
        [user.id],
      ) : null;
      const profilePhone =
        profile?.rows[0]?.so_dien_thoai ||
        (user?.phone_verified ? user.phone : null);
      if (user && !profilePhone)
        throw new BadRequestException(
          'Cập nhật số điện thoại trong thông tin tài khoản trước khi đặt.',
        );
      const phone = chuanHoaSoDienThoai(profilePhone ?? String(x.so_dien_thoai ?? ''));
      const idem = await nhanKhoa(c, user?.id ?? null, phone, requestId, {
        ...x,
        so_dien_thoai: phone,
      });
      if (idem.ket_qua) {
        await c.query('COMMIT');
        return idem.ket_qua;
      }
      const old = user ? await c.query(
        'SELECT ma_dat_phong,tong_tien,trang_thai,het_han_giu_cho FROM public.dat_phong WHERE khoa_yeu_cau=$1 AND nguoi_dung_id=$2',
        [requestId, user.id],
      ) : null;
      if (old?.rowCount) {
        await xongKhoa(c, idem.id, old.rows[0]);
        await c.query('COMMIT');
        return old.rows[0];
      }
      const q = await this.prepare(c, x, true);
      if (guests > q.p.suc_chua)
        throw new BadRequestException('Số khách vượt sức chứa phòng');
      const result = await c.query(
        `INSERT INTO public.dat_phong(ma_dat_phong,ten_don,nguoi_dung_id,homestay_id,phong_id,hinh_thuc_dat,nhan_phong_luc,tra_phong_luc,so_khach,trang_thai,tien_phong,het_han_giu_cho,ghi_chu,so_dien_thoai_dat,nguon_dat,combo_id,cau_hinh_gia_chot,khoa_yeu_cau) VALUES($1,$2,$3,$4,$5,$6,$7,$8,$9,CASE WHEN $16::boolean THEN 'Đã xác nhận' ELSE 'Chờ xác nhận' END,$10,CASE WHEN $16::boolean THEN NULL ELSE now()+interval '15 minutes' END,$11,$12,'khach',$13,$14::jsonb,$15) RETURNING id,ma_dat_phong,tong_tien,trang_thai,het_han_giu_cho`,
        [
          'DP' + randomUUID().replaceAll('-', '').toUpperCase(),
          name,
          user?.id ?? null,
          q.p.homestay_id,
          q.p.id,
          q.kind,
          q.start.toISOString(),
          q.end.toISOString(),
          guests,
          q.amount,
          note,
          phone,
          q.comboIds[0] || null,
          JSON.stringify({
            combo_ids: q.comboIds,
            combo_da_chon: q.selectedCombos,
            khung_gio: q.config,
            gio_nhan_som: q.extra.early,
            gio_tra_muon: q.extra.late,
            gia_co_ban: q.baseAmount,
            tien_phu_thu: q.surcharge,
            tien_phong_chot: q.amount,
            gia_moi_gio: q.p.gia_moi_gio,
            gia_moi_ngay: q.p.gia_moi_ngay,
            gia_moi_dem: q.p.gia_moi_dem,
            gia_phu_thu_gio: q.p.gia_phu_thu_gio,
            so_gio_toi_thieu: q.p.so_gio_toi_thieu,
          }),
          requestId,
          Boolean(user),
        ],
      );
      if (q.voucher) await luuVoucher(c, result.rows[0].id, q.voucher);
      const saved = (
        await c.query(
          `SELECT ma_dat_phong,tong_tien,trang_thai,het_han_giu_cho,hinh_thuc_dat,
            nhan_phong_luc,tra_phong_luc,cau_hinh_gia_chot->'combo_da_chon' AS combo_da_chon
           FROM public.dat_phong WHERE id=$1`,
          [result.rows[0].id],
        )
      ).rows[0];
      if (user && Number(saved.tong_tien) > 0) {
        const recipient = (
          await c.query(
            `SELECT t.ngan_hang,t.so_tai_khoan,t.ten_chu_tai_khoan,p.ten_phong
           FROM public.tai_khoan_nhan_tien t
           JOIN public.phong p ON p.homestay_id=t.homestay_id
           WHERE p.id=$1`,
            [q.p.id],
          )
        ).rows[0];
        if (recipient)
          saved.thanh_toan_qr = await maQrThanhToan(
            recipient,
            name,
            Number(saved.tong_tien),
          );
      }
      await xongKhoa(c, idem.id, saved);
      await c.query('COMMIT');
      return saved;
    } catch (e) {
      await c.query('ROLLBACK');
      if (['23P01', '23505', 'P0001'].includes((e as any).code))
        throw new ConflictException({
          code: 'PHONG_KHONG_KHA_DUNG',
          message: 'Phòng vừa được đặt. Hãy tìm lại lịch trống',
        });
      throw e;
    } finally {
      await c.end();
    }
  }
  private async claimGuestBookings(
    c: KhachDb,
    user: { id: string; phone?: string | null; phone_verified?: boolean },
  ) {
    if (!user.phone || !user.phone_verified) return;
    const phone = chuanHoaSoDienThoai(user.phone);
    await c.query('BEGIN');
    try {
      await c.query('SELECT pg_advisory_xact_lock(hashtext($1))', ['khach:' + phone]);
      const other = await c.query(
        "SELECT 1 FROM public.nguoi_dung WHERE id<>$1 AND regexp_replace(so_dien_thoai,'[[:space:]().-]','','g')=ANY($2::text[]) LIMIT 1",
        [user.id, bienTheSoDienThoai(phone)],
      );
      if (!other.rowCount) await gopKhachTheoDienThoai(c, user.id, phone);
      await c.query('COMMIT');
    } catch (error) {
      await c.query('ROLLBACK');
      throw error;
    }
  }
  async cartCount(authorization?: string) {
    const user = await this.conn.identity(authorization);
    if (!user) throw new UnauthorizedException();
    const c = await this.conn.db();
    try {
      await this.claimGuestBookings(c, user);
      const result = await c.query(
        `SELECT count(*)::int AS so_don FROM public.dat_phong WHERE nguoi_dung_id=$1 AND trang_thai IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận','Đã nhận phòng') AND da_tra_phong_luc IS NULL AND (trang_thai NOT IN ('Chờ thanh toán','Chờ xác nhận') OR het_han_giu_cho IS NULL OR het_han_giu_cho>now())`,
        [user.id],
      );
      return { so_don: result.rows[0].so_don };
    } finally {
      await c.end();
    }
  }
  async confirmArrival(code: string, authorization?: string) {
    const user = await this.conn.identity(authorization);
    if (!user) throw new UnauthorizedException();
    const c = await this.conn.db();
    try {
      const result = await c.query(
        `UPDATE public.dat_phong
        SET khach_xac_nhan_den_luc=coalesce(khach_xac_nhan_den_luc,now())
        WHERE ma_dat_phong=$1 AND nguoi_dung_id=$2 AND trang_thai IN ('Đã xác nhận','Đã nhận phòng')
          AND nhan_phong_luc+interval '15 minutes'<=now()
          AND tra_phong_luc+interval '2 hours'>now() AND da_tra_phong_luc IS NULL
        RETURNING khach_xac_nhan_den_luc`,
        [code, user.id],
      );
      if (!result.rowCount)
        throw new NotFoundException('Đơn không còn xác nhận phòng được');
      return result.rows[0];
    } finally {
      await c.end();
    }
  }
  async changeOwnBooking(
    code: string,
    input: Record<string, unknown>,
    authorization?: string,
  ) {
    const user = await this.conn.identity(authorization);
    if (!user) throw new UnauthorizedException();
    if (input.huy !== true || Object.keys(input).some((key) => key !== 'huy'))
      throw new BadRequestException('Giỏ hàng chỉ hỗ trợ hủy đơn');
    const c = await this.conn.db();
    try {
      const changed = await c.query(
        `WITH original AS (
        SELECT id,trang_thai FROM public.dat_phong
        WHERE ma_dat_phong=$1 AND nguoi_dung_id=$2
          AND trang_thai IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận')
          AND nhan_phong_luc>now()+interval '15 minutes' AND da_nhan_phong_luc IS NULL AND da_tra_phong_luc IS NULL
          AND (trang_thai NOT IN ('Chờ thanh toán','Chờ xác nhận') OR het_han_giu_cho IS NULL OR het_han_giu_cho>now())
          AND trang_thai_thanh_toan='Chưa thanh toán' AND COALESCE(tien_da_thanh_toan,0)=0
        FOR UPDATE
      ), changed AS (
        UPDATE public.dat_phong d SET trang_thai='Đã hủy', ngay_cap_nhat=now()
        FROM original o WHERE d.id=o.id
        RETURNING d.id,d.trang_thai,d.ghi_chu,o.trang_thai AS trang_thai_cu
      ), disable_confirmation AS (
        UPDATE public.xac_nhan_dat_phong SET can_xac_nhan_lai=false
        WHERE dat_phong_id IN (SELECT id FROM changed)
      ), audit AS (
        INSERT INTO public.nhat_ky_don_dat_phong(dat_phong_id,nguoi_thuc_hien_id,hanh_dong,du_lieu_cu,du_lieu_moi)
        SELECT id,$2,'khach_huy_don',
          jsonb_build_object('trang_thai',trang_thai_cu),jsonb_build_object('trang_thai',trang_thai) FROM changed
      ) SELECT trang_thai,ghi_chu FROM changed`,
        [code, user.id],
      );
      if (!changed.rowCount)
        throw new NotFoundException(
          'Chỉ hủy được đơn chưa thanh toán trước giờ nhận phòng 15 phút.',
        );
      return changed.rows[0];
    } finally {
      await c.end();
    }
  }
  async review(
    code: string,
    body: Record<string, unknown>,
    authorization?: string,
  ) {
    const user = await this.conn.identity(authorization);
    if (!user) throw new UnauthorizedException();
    const stars = body?.so_sao;
    const message =
      typeof body?.noi_dung === 'string' ? body.noi_dung.trim() : '';
    if (
      typeof stars !== 'number' ||
      !Number.isInteger(stars) ||
      stars < 1 ||
      stars > 5 ||
      message.length > 2000
    )
      throw new BadRequestException(
        'Chọn từ 1 đến 5 sao và nhập tối đa 2.000 ký tự',
      );
    const c = await this.conn.db();
    try {
      await c.query('BEGIN');
      const order = (
        await c.query(
          "SELECT id FROM public.dat_phong WHERE ma_dat_phong=$1 AND nguoi_dung_id=$2 AND trang_thai='Đã trả phòng' FOR UPDATE",
          [code, user.id],
        )
      ).rows[0];
      if (!order)
        throw new NotFoundException('Không tìm thấy đơn đã hoàn thành của bạn');
      const previous = await c.query(
        'SELECT id FROM public.danh_gia WHERE dat_phong_id=$1 AND nguoi_dung_id=$2',
        [order.id, user.id],
      );
      if (previous.rowCount)
        throw new ConflictException('Bạn đã đánh giá đơn này');
      await c.query(
        'INSERT INTO public.danh_gia(dat_phong_id,nguoi_dung_id,so_sao,noi_dung) VALUES($1,$2,$3,$4)',
        [order.id, user.id, stars, message || null],
      );
      await c.query('COMMIT');
      return { so_sao: stars };
    } catch (error) {
      await c.query('ROLLBACK');
      throw error;
    } finally {
      await c.end();
    }
  }
  async bookingPaymentQr(code: string, authorization?: string) {
    const user = await this.conn.identity(authorization);
    if (!user) throw new UnauthorizedException();
    const c = await this.conn.db();
    try {
      const result = await c.query(
        `SELECT t.ngan_hang,t.so_tai_khoan,t.ten_chu_tai_khoan,p.ten_phong,d.ten_don,
                d.tong_tien-COALESCE(d.tien_da_thanh_toan,0) AS con_lai
         FROM public.dat_phong d
         JOIN public.phong p ON p.id=d.phong_id
         JOIN public.tai_khoan_nhan_tien t ON t.homestay_id=d.homestay_id
         WHERE d.ma_dat_phong=$1 AND d.nguoi_dung_id=$2
           AND d.trang_thai IN ('Đã xác nhận','Đã nhận phòng')
           AND d.da_tra_phong_luc IS NULL
           AND d.trang_thai_thanh_toan IS DISTINCT FROM 'Đủ'`,
        [code, user.id],
      );
      const payment = result.rows[0];
      return payment
        ? (await maQrThanhToan(payment, payment.ten_don, Number(payment.con_lai))) ?? null
        : null;
    } finally {
      await c.end();
    }
  }

  async history(authorization?: string) {
    const user = await this.conn.identity(authorization);
    if (!user) throw new UnauthorizedException();
    const c = await this.conn.db();
    try {
      await this.expire(c);
      await c.query('BEGIN');
      await this.claimGuestBookings(c, user);
      const r = await c.query(
        `SELECT (SELECT dg.so_sao FROM public.danh_gia dg WHERE dg.dat_phong_id=d.id AND dg.nguoi_dung_id=$1 ORDER BY dg.ngay_tao DESC LIMIT 1) AS diem_danh_gia,d.tien_giam,d.ma_dat_phong,d.ten_don,d.nhan_phong_luc,d.tra_phong_luc,d.trang_thai,d.tong_tien,d.tien_da_thanh_toan,d.trang_thai_thanh_toan,d.het_han_giu_cho,d.khach_xac_nhan_den_luc,d.da_tra_phong_luc,d.ghi_chu,d.hinh_thuc_dat,
          COALESCE(
            CASE WHEN jsonb_typeof(d.cau_hinh_gia_chot->'combo_da_chon')='array'
              THEN NULLIF(d.cau_hinh_gia_chot->'combo_da_chon','[]'::jsonb)
            END,
            (SELECT jsonb_agg(
              jsonb_build_object('ten_combo',ct.ten_muc_chot,'so_luong',ct.so_luong)
              ORDER BY ct.thu_tu,ct.id
            ) FROM public.chi_tiet_dat_phong ct
            WHERE ct.dat_phong_id=d.id AND ct.loai_muc='combo'),
            CASE WHEN co.id IS NOT NULL
              THEN jsonb_build_array(jsonb_build_object('ten_combo',co.ten_combo,'so_luong',1))
            END,
            '[]'::jsonb
          ) AS combo_da_chon,
          (d.nhan_phong_luc>now()+interval '15 minutes' AND d.da_nhan_phong_luc IS NULL AND d.da_tra_phong_luc IS NULL AND d.trang_thai IN ('Chờ thanh toán','Chờ xác nhận','Đã xác nhận')) AS co_the_sua,
          (d.trang_thai_thanh_toan='Chưa thanh toán' AND COALESCE(d.tien_da_thanh_toan,0)=0) AS chua_thanh_toan,
          (d.trang_thai IN ('Đã xác nhận','Đã nhận phòng') AND d.khach_xac_nhan_den_luc IS NULL
           AND d.nhan_phong_luc+interval '15 minutes'<=now()
           AND d.tra_phong_luc+interval '2 hours'>now() AND d.da_tra_phong_luc IS NULL) AS can_xac_nhan_den,
          p.ten_phong,h.ten_homestay FROM public.dat_phong d JOIN public.phong p ON p.id=d.phong_id JOIN public.homestay h ON h.id=d.homestay_id LEFT JOIN public.combo co ON co.id=d.combo_id WHERE d.nguoi_dung_id=$1 ORDER BY d.ngay_tao DESC LIMIT 200`,
        [user.id],
      );
      await c.query('COMMIT');
      return r.rows;
    } catch (e) {
      await c.query('ROLLBACK');
      throw e;
    } finally {
      await c.end();
    }
  }
}
