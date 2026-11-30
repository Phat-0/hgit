import {
  BadRequestException,
  ConflictException,
  Injectable,
  ServiceUnavailableException,
} from '@nestjs/common';
import { Client } from 'pg';
import { createClient } from '@supabase/supabase-js';
import { randomUUID } from 'node:crypto';
import { QuanTriService } from './quan-tri.service.js';
export type KhoiTrangChu = {
  hien: boolean;
  tieu_de: string;
  noi_dung: string;
  anh: string;
  anh_nen?: string;
  album?: string[];
  bo_anh?: ({ url: string } | { phong_id: string; anh_id: string })[];
  tieu_de_lien_ket?: string;
  tieu_de_ket_noi?: string;
  noi_dung_ket_noi?: string;
  nhan_nut?: string;
  zalo?: string;
  website?: string;
  facebook?: string;
  instagram?: string;
  tiktok?: string;
  chinh_sach?: string;
  bao_mat?: string;
  faq?: string;
  ban_quyen?: string;
  loi_ich_1?: string;
  loi_ich_2?: string;
  loi_ich_3?: string;
  dia_chi?: string;
  dien_thoai?: string;
  email?: string;
};
export type CauHinhTrangChu = {
  giao_dien?: {
    nhan_dat_don?: string;
    toc_do_mo_dat_don?: number;
    tieu_de_thong_ke?: string;
    tieu_de_danh_gia?: string;
    hien_thong_ke?: boolean;
    hien_hoat_anh?: boolean;
    ten_web: string;
    khau_hieu: string;
    tieu_de_phong: string;
    tieu_de_combo?: string;
    mau_nen: string;
    hien_nen_logo?: boolean;
    mau_nen_logo?: string;
    anh_nen_chung?: string;
    font_chu?: string;
    chu_nhan_dau_trang?: string;
    phong_noi_bat?: string[];
    combo_noi_bat?: string[];
    hien_danh_gia?: boolean;
    hien_ban_do?: boolean;
    mau_nhan: string;
    so_cot: number;
    anh_ben_trai: boolean;
  };
  hero: KhoiTrangChu;
  gioi_thieu: KhoiTrangChu;
  the: KhoiTrangChu[];
  hien_phong: boolean;
  hien_combo?: boolean;
  chan_trang: KhoiTrangChu;
};
export const MAC_DINH_TRANG_CHU: CauHinhTrangChu = {
  hero: {
    hien: true,
    tieu_de: 'Đổi không gian. Chạm cảm hứng.',
    noi_dung:
      'Một buổi hẹn, một đêm nghỉ, một chuyến đi. Chọn thời gian của bạn, tìm căn phòng vừa ý.',
    anh: '',
  },
  gioi_thieu: {
    hien: false,
    tieu_de: 'Một khoảng riêng dành cho bạn',
    noi_dung: '',
    anh: '',
  },
  the: [],
  hien_phong: true,
  chan_trang: {
    hien: true,
    tieu_de: 'HomeStay',
    noi_dung: 'Đặt phòng theo giờ, theo ngày hoặc qua đêm.',
    anh: '',
  },
};
@Injectable()
export class TrangChuService {
  constructor(private readonly admin: QuanTriService) {}
  private async db() {
    const c = new Client({
      connectionString: process.env.DATABASE_URL,
      ssl: { rejectUnauthorized: true },
      connectionTimeoutMillis: 5000,
      query_timeout: 8000,
    });
    await c.connect();
    return c;
  }
  private validate(raw: unknown): CauHinhTrangChu {
    if (!raw || typeof raw !== 'object' || Array.isArray(raw))
      throw new BadRequestException('Cấu hình không hợp lệ');
    const x = raw as Record<string, unknown>;
    if (
      Object.keys(x).some(
        (k) =>
          ![
            'hero',
            'gioi_thieu',
            'the',
            'hien_phong',
            'chan_trang',
            'giao_dien',
            'hien_combo',
          ].includes(k),
      ) ||
      (x.hien_combo !== undefined && typeof x.hien_combo !== 'boolean') ||
      typeof x.hien_phong !== 'boolean' ||
      !Array.isArray(x.the) ||
      x.the.length > 8
    )
      throw new BadRequestException(
        'Cấu hình hoặc số thẻ không hợp lệ (tối đa 8)',
      );
    const imageUrl = (value: unknown): string => {
      if (typeof value !== 'string' || value.length > 2048)
        throw new BadRequestException('Ảnh không hợp lệ');
      const prefix =
        (process.env.SUPABASE_URL || '').replace(/\/$/, '') +
        '/storage/v1/object/public/anh-trang-chu/';
      if (
        value &&
        (!value.startsWith('https://') ||
          !value.startsWith(prefix) ||
          !/^\w[\w/-]*\.(jpg|png|webp)$/.test(value.slice(prefix.length)))
      )
        throw new BadRequestException(
          'Chỉ dùng ảnh tải lên thư viện Trang chủ',
        );
      return value;
    };
    const block = (
      v: unknown,
      role: 'hero' | 'footer' | 'other' = 'other',
    ): KhoiTrangChu => {
      if (!v || typeof v !== 'object' || Array.isArray(v))
        throw new BadRequestException('Khối nội dung không hợp lệ');
      const b = v as Record<string, unknown>;
      if (
        Object.keys(b).some(
          (k) =>
            ![
              'hien',
              'tieu_de',
              'noi_dung',
              'anh',
              ...(role === 'hero' ? ['anh_nen', 'album', 'bo_anh'] : []),
              ...(role === 'footer'
                ? [
                    'anh_nen',
                    'dia_chi',
                    'dien_thoai',
                    'email',
                    'tieu_de_lien_ket',
                    'tieu_de_ket_noi',
                    'noi_dung_ket_noi',
                    'nhan_nut',
                    'zalo',
                    'website',
                    'facebook',
                    'instagram',
                    'tiktok',
                    'chinh_sach',
                    'bao_mat',
                    'faq',
                    'ban_quyen',
                    'loi_ich_1',
                    'loi_ich_2',
                    'loi_ich_3',
                  ]
                : []),
            ].includes(k),
        ) ||
        typeof b.hien !== 'boolean' ||
        typeof b.tieu_de !== 'string' ||
        b.tieu_de.trim().length > 180 ||
        typeof b.noi_dung !== 'string' ||
        b.noi_dung.length > 4000 ||
        typeof b.anh !== 'string'
      )
        throw new BadRequestException(
          'Tiêu đề tối đa 180 ký tự, nội dung tối đa 4.000 ký tự',
        );
      if (b.hien && !b.tieu_de.trim())
        throw new BadRequestException('Khối đang hiển thị cần tiêu đề');
      imageUrl(b.anh);
      const extra: Partial<KhoiTrangChu> = {};
      if (role === 'hero') {
        if (b.anh_nen !== undefined) extra.anh_nen = imageUrl(b.anh_nen);
        if (b.bo_anh !== undefined) {
          if (!Array.isArray(b.bo_anh) || b.bo_anh.length > 12)
            throw new BadRequestException('Bộ ảnh tối đa 12 ảnh');
          const uuid = (v: unknown) =>
            typeof v === 'string' &&
            /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
              v,
            );
          extra.bo_anh = b.bo_anh.map((item) => {
            if (!item || typeof item !== 'object' || Array.isArray(item))
              throw new BadRequestException('Ảnh không hợp lệ');
            const v = item as Record<string, unknown>;
            if (
              Object.keys(v).length === 1 &&
              typeof v.url === 'string' &&
              v.url
            )
              return { url: imageUrl(v.url) };
            if (
              Object.keys(v).length === 2 &&
              uuid(v.phong_id) &&
              uuid(v.anh_id)
            )
              return {
                phong_id: v.phong_id as string,
                anh_id: v.anh_id as string,
              };
            throw new BadRequestException('Chọn đúng phòng và ảnh phòng');
          });
        }
        if (b.album !== undefined) {
          if (!Array.isArray(b.album) || b.album.length > 8)
            throw new BadRequestException('Bộ ảnh nổi tối đa 8 ảnh');
          extra.album = [...new Set(b.album.map(imageUrl))].filter(Boolean);
        }
      }
      if (role === 'footer') {
        if (b.anh_nen !== undefined) extra.anh_nen = imageUrl(b.anh_nen);
        for (const key of [
          'tieu_de_lien_ket',
          'tieu_de_ket_noi',
          'noi_dung_ket_noi',
          'nhan_nut',
          'zalo',
          'website',
          'facebook',
          'instagram',
          'tiktok',
          'chinh_sach',
          'bao_mat',
          'faq',
          'ban_quyen',
          'loi_ich_1',
          'loi_ich_2',
          'loi_ich_3',
        ] as const)
          if (b[key] !== undefined) {
            if (typeof b[key] !== 'string' || (b[key] as string).length > 500)
              throw new BadRequestException(
                'Thông tin footer tối đa 500 ký tự',
              );
            extra[key] = (b[key] as string).trim();
          }
        for (const key of [
          'zalo',
          'website',
          'facebook',
          'instagram',
          'tiktok',
          'chinh_sach',
          'bao_mat',
          'faq',
        ] as const)
          if (extra[key]) {
            try {
              const url = new URL(extra[key]!);
              if (url.protocol !== 'https:' || url.username || url.password)
                throw Error();
            } catch {
              throw new BadRequestException(
                'Liên kết footer phải là HTTPS hợp lệ',
              );
            }
          }
        for (const key of ['dia_chi', 'dien_thoai', 'email'] as const)
          if (b[key] !== undefined) {
            if (typeof b[key] !== 'string' || (b[key] as string).length > 500)
              throw new BadRequestException('Thông tin liên hệ không hợp lệ');
            extra[key] = (b[key] as string).trim();
          }
        if (extra.dien_thoai && !/^[+\d ().-]{3,30}$/.test(extra.dien_thoai))
          throw new BadRequestException('Số liên hệ không hợp lệ');
        if (
          extra.email &&
          !/^[^\s<>@]+@[^\s<>@]+\.[^\s<>@]+$/.test(extra.email)
        )
          throw new BadRequestException('Email liên hệ không hợp lệ');
      }
      return {
        ...extra,
        hien: b.hien,
        tieu_de: b.tieu_de.trim(),
        noi_dung: b.noi_dung.trim(),
        anh: b.anh,
      };
    };
    const ui = x.giao_dien as Record<string, unknown> | undefined;
    if (
      ui &&
      (typeof ui !== 'object' ||
        Array.isArray(ui) ||
        Object.keys(ui).some(
          (k) =>
            ![
              'nhan_dat_don',
              'toc_do_mo_dat_don',
              'tieu_de_thong_ke',
              'tieu_de_danh_gia',
              'hien_thong_ke',
              'hien_hoat_anh',
              'ten_web',
              'khau_hieu',
              'tieu_de_phong',
              'mau_nen',
              'mau_nhan',
              'hien_nen_logo',
              'mau_nen_logo',
              'so_cot',
              'anh_ben_trai',
              'tieu_de_combo',
              'anh_nen_chung',
              'font_chu',
              'chu_nhan_dau_trang',
              'phong_noi_bat',
              'combo_noi_bat',
              'hien_danh_gia',
              'hien_ban_do',
            ].includes(k),
        ) ||
        ['ten_web', 'khau_hieu', 'tieu_de_phong'].some(
          (k) =>
            typeof ui[k] !== 'string' ||
            !(ui[k] as string).trim() ||
            (ui[k] as string).length > 150,
        ) ||
        (ui.tieu_de_combo !== undefined &&
          (typeof ui.tieu_de_combo !== 'string' ||
            ui.tieu_de_combo.length > 150)) ||
        !/^#[0-9a-f]{6}$/i.test(String(ui.mau_nen)) ||
        !/^#[0-9a-f]{6}$/i.test(String(ui.mau_nhan)) ||
        ![2, 3, 4].includes(Number(ui.so_cot)) ||
        typeof ui.anh_ben_trai !== 'boolean')
    )
      throw new BadRequestException(
        'Thiết lập giao diện trang chủ không hợp lệ',
      );
    if (ui?.anh_nen_chung !== undefined) imageUrl(ui.anh_nen_chung);
    if (ui) {
      if (
        ui.mau_nen_logo !== undefined &&
        (typeof ui.mau_nen_logo !== 'string' ||
          !/^#[0-9a-f]{6}$/i.test(ui.mau_nen_logo))
      )
        throw new BadRequestException('Màu nền logo không hợp lệ');
      if (
        ui.hien_nen_logo !== undefined &&
        typeof ui.hien_nen_logo !== 'boolean'
      )
        throw new BadRequestException('Thiết lập nền logo không hợp lệ');
      for (const k of ['nhan_dat_don', 'tieu_de_thong_ke', 'tieu_de_danh_gia'])
        if (
          ui[k] !== undefined &&
          (typeof ui[k] !== 'string' ||
            !(ui[k] as string).trim() ||
            (ui[k] as string).length > 150)
        )
          throw new BadRequestException('Nhãn trang chủ tối đa 150 ký tự');
      for (const k of ['hien_thong_ke', 'hien_hoat_anh'])
        if (ui[k] !== undefined && typeof ui[k] !== 'boolean')
          throw new BadRequestException('Thiết lập hoạt ảnh không hợp lệ');
      if (
        ui.toc_do_mo_dat_don !== undefined &&
        (!Number.isInteger(ui.toc_do_mo_dat_don) ||
          Number(ui.toc_do_mo_dat_don) < 300 ||
          Number(ui.toc_do_mo_dat_don) > 1600)
      )
        throw new BadRequestException('Tốc độ mở từ 300 đến 1600 ms');
      if (
        ui.chu_nhan_dau_trang !== undefined &&
        (typeof ui.chu_nhan_dau_trang !== 'string' ||
          ui.chu_nhan_dau_trang.length > 80)
      )
        throw new BadRequestException('Chữ nhấn tối đa 80 ký tự');
      if (
        ui.font_chu !== undefined &&
        !['georgia', 'system', 'palatino', 'tahoma'].includes(
          String(ui.font_chu),
        )
      )
        throw new BadRequestException('Font chữ không hợp lệ');
      for (const key of ['phong_noi_bat', 'combo_noi_bat'])
        if (
          ui[key] !== undefined &&
          (!Array.isArray(ui[key]) ||
            (ui[key] as unknown[]).length > 20 ||
            (ui[key] as unknown[]).some(
              (v) =>
                typeof v !== 'string' ||
                !/^[0-9a-f]{8}-[0-9a-f]{4}-[1-5][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i.test(
                  v,
                ),
            ))
        )
          throw new BadRequestException('Danh sách nổi bật không hợp lệ');
      for (const key of ['hien_danh_gia', 'hien_ban_do'])
        if (ui[key] !== undefined && typeof ui[key] !== 'boolean')
          throw new BadRequestException('Thiết lập hiển thị không hợp lệ');
    }
    return {
      ...(ui
        ? { giao_dien: ui as NonNullable<CauHinhTrangChu['giao_dien']> }
        : {}),
      hero: block(x.hero, 'hero'),
      gioi_thieu: block(x.gioi_thieu),
      the: x.the.map((v) => block(v)),
      hien_phong: x.hien_phong,
      chan_trang: block(x.chan_trang, 'footer'),
      ...(x.hien_combo === undefined
        ? {}
        : { hien_combo: x.hien_combo as boolean }),
    };
  }
  async read(uid?: string) {
    if (uid) await this.admin.kiemTraTrang(uid, 'trang-chu');
    const c = await this.db();
    try {
      const r = await c.query(
        'SELECT ban_nhap,da_xuat_ban,phien_ban,xuat_ban_luc FROM public.cau_hinh_trang_chu WHERE id=1',
      );
      const row = r.rows[0];
      if (!row)
        throw new ServiceUnavailableException(
          'Chưa đồng bộ cấu hình Trang chủ',
        );
      if (uid) return row;
      const data = row.da_xuat_ban as CauHinhTrangChu;
      return {
        ...data,
        hero: data.hero.hien ? data.hero : null,
        gioi_thieu: data.gioi_thieu.hien ? data.gioi_thieu : null,
        the: data.the.filter((b) => b.hien),
        chan_trang: data.chan_trang.hien ? data.chan_trang : null,
      };
    } finally {
      await c.end();
    }
  }
  async save(uid: string, body: unknown) {
    await this.admin.kiemTraTrang(uid, 'trang-chu');
    if (!body || typeof body !== 'object' || Array.isArray(body))
      throw new BadRequestException('Dữ liệu không hợp lệ');
    const b = body as Record<string, unknown>;
    if (
      Object.keys(b).some(
        (k) => !['cau_hinh', 'phien_ban', 'xuat_ban'].includes(k),
      ) ||
      !Number.isInteger(b.phien_ban) ||
      typeof b.xuat_ban !== 'boolean'
    )
      throw new BadRequestException('Thiếu phiên bản cấu hình');
    const data = this.validate(b.cau_hinh);
    const c = await this.db();
    try {
      await c.query('BEGIN');
      const r = await c.query(
        `UPDATE public.cau_hinh_trang_chu SET ban_nhap=$1::jsonb,da_xuat_ban=CASE WHEN $2 THEN $1::jsonb ELSE da_xuat_ban END,xuat_ban_luc=CASE WHEN $2 THEN now() ELSE xuat_ban_luc END,phien_ban=phien_ban+1,nguoi_sua_id=$3,ngay_cap_nhat=now() WHERE id=1 AND phien_ban=$4 RETURNING *`,
        [JSON.stringify(data), b.xuat_ban, uid, b.phien_ban],
      );
      if (!r.rowCount)
        throw new ConflictException(
          'Cấu hình đã đổi ở phiên khác. Tải lại trước khi lưu',
        );
      await c.query(
        "INSERT INTO public.nhat_ky_he_thong(nguoi_thuc_hien_id,hanh_dong,ten_bang,du_lieu_thay_doi) VALUES($1,$2,'cau_hinh_trang_chu',$3::jsonb)",
        [
          uid,
          b.xuat_ban ? 'Xuất bản Trang chủ' : 'Lưu nháp Trang chủ',
          JSON.stringify({ phien_ban: r.rows[0].phien_ban }),
        ],
      );
      await c.query('COMMIT');
      return r.rows[0];
    } catch (e) {
      await c.query('ROLLBACK');
      throw e;
    } finally {
      await c.end();
    }
  }
  async upload(
    uid: string,
    file?: { buffer: Buffer; size: number; mimetype: string },
  ) {
    await this.admin.kiemTraTrang(uid, 'trang-chu');
    if (!file || file.size > 5242880 || !file.size)
      throw new BadRequestException('Chọn ảnh tối đa 5 MB');
    const b = file.buffer;
    const ext =
      file.mimetype === 'image/jpeg' &&
      b[0] === 255 &&
      b[1] === 216 &&
      b[2] === 255
        ? 'jpg'
        : file.mimetype === 'image/png' &&
            b
              .subarray(0, 8)
              .equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]))
          ? 'png'
          : file.mimetype === 'image/webp' &&
              b.subarray(0, 4).toString() === 'RIFF' &&
              b.subarray(8, 12).toString() === 'WEBP'
            ? 'webp'
            : null;
    if (!ext)
      throw new BadRequestException(
        'Chỉ nhận ảnh JPEG, PNG hoặc WebP đúng định dạng',
      );
    const url = process.env.SUPABASE_URL,
      key = process.env.SUPABASE_SERVICE_ROLE_KEY;
    if (!url || !key)
      throw new ServiceUnavailableException(
        'Chưa cấu hình Storage tại máy chủ',
      );
    const storage = createClient(url, key, {
      auth: { persistSession: false, autoRefreshToken: false },
    }).storage.from('anh-trang-chu');
    const path = randomUUID() + '.' + ext;
    const r = await storage.upload(path, b, {
      contentType: file.mimetype,
      upsert: false,
    });
    if (r.error)
      throw new ServiceUnavailableException('Không tải được ảnh Trang chủ');
    return { url: storage.getPublicUrl(path).data.publicUrl };
  }
}
