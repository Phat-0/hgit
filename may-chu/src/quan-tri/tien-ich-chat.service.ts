import {
  BadRequestException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Client } from 'pg';
import { QuanTriService } from './quan-tri.service.js';
const UUID =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
@Injectable()
export class TienIchChatService {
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
  private id(id: string) {
    if (!UUID.test(id)) throw new BadRequestException('Mã không hợp lệ');
  }
  async templates(uid: string) {
    await this.admin.kiemTraTrang(uid, 'tin-nhan');
    const c = await this.db();
    try {
      return {
        mau: (
          await c.query(
            'SELECT m.*,h.ten_homestay FROM public.cau_tra_loi_mau m LEFT JOIN public.homestay h ON h.id=m.homestay_id ORDER BY thu_tu,id',
          )
        ).rows,
        chi_nhanh: (
          await c.query(
            'SELECT id,ten_homestay FROM public.homestay ORDER BY ten_homestay',
          )
        ).rows,
      };
    } finally {
      await c.end();
    }
  }
  async saveTemplate(uid: string, id: string | undefined, body: unknown) {
    await this.admin.kiemTraTrang(uid, 'tin-nhan');
    if (id) this.id(id);
    if (!body || typeof body !== 'object' || Array.isArray(body))
      throw new BadRequestException('Dữ liệu không hợp lệ');
    const b = body as Record<string, unknown>;
    if (
      Object.keys(b).some(
        (k) =>
          ![
            'tieu_de',
            'nhom',
            'noi_dung',
            'homestay_id',
            'hien',
            'thu_tu',
          ].includes(k),
      )
    )
      throw new BadRequestException('Trường không được phép');
    for (const [k, max] of [
      ['tieu_de', 120],
      ['nhom', 80],
      ['noi_dung', 4000],
    ] as const)
      if (typeof b[k] !== 'string' || !b[k].trim() || b[k].length > max)
        throw new BadRequestException(
          'Tiêu đề, nhóm hoặc nội dung không hợp lệ',
        );
    if (typeof b.hien !== 'boolean')
      throw new BadRequestException('Trạng thái không hợp lệ');
    if (
      b.thu_tu !== undefined &&
      (!Number.isInteger(b.thu_tu) ||
        Number(b.thu_tu) < 0 ||
        Number(b.thu_tu) > 1000000)
    )
      throw new BadRequestException('Thứ tự không hợp lệ');
    const branch = b.homestay_id ? String(b.homestay_id) : null;
    if (branch) this.id(branch);
    const c = await this.db();
    try {
      await c.query('BEGIN');
      await c.query('SELECT pg_advisory_xact_lock(20261112,5)');
      if (
        branch &&
        !(await c.query('SELECT 1 FROM public.homestay WHERE id=$1', [branch]))
          .rowCount
      )
        throw new BadRequestException('Chi nhánh không tồn tại');
      const p = [
        String(b.tieu_de).trim(),
        String(b.nhom).trim(),
        String(b.noi_dung).trim(),
        branch,
        b.hien,
        b.thu_tu ?? null,
      ];
      const r = id
        ? await c.query(
            'UPDATE public.cau_tra_loi_mau SET tieu_de=$1,nhom=$2,noi_dung=$3,homestay_id=$4,hien=$5,thu_tu=coalesce($6::int,thu_tu),ngay_cap_nhat=now() WHERE id=$7 RETURNING *',
            [...p, id],
          )
        : await c.query(
            'INSERT INTO public.cau_tra_loi_mau(tieu_de,nhom,noi_dung,homestay_id,hien,thu_tu) VALUES($1,$2,$3,$4,$5,coalesce($6::int,(SELECT coalesce(max(thu_tu)+1,0) FROM public.cau_tra_loi_mau))) RETURNING *',
            p,
          );
      if (!r.rowCount)
        throw new NotFoundException('Không tìm thấy câu trả lời');
      await c.query(
        "INSERT INTO public.nhat_ky_he_thong(nguoi_thuc_hien_id,hanh_dong,ten_bang,ban_ghi_id) VALUES($1,$2,'cau_tra_loi_mau',$3)",
        [uid, id ? 'Sửa câu trả lời mẫu' : 'Tạo câu trả lời mẫu', r.rows[0].id],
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
  async reorder(uid: string, body: unknown) {
    await this.admin.kiemTraTrang(uid, 'tin-nhan');
    const ids = (body as { ids?: unknown } | null)?.ids;
    if (
      !Array.isArray(ids) ||
      !ids.length ||
      ids.length > 500 ||
      new Set(ids).size !== ids.length ||
      ids.some((v) => typeof v !== 'string' || !UUID.test(v))
    )
      throw new BadRequestException('Danh sách thứ tự không hợp lệ');
    const c = await this.db();
    try {
      await c.query('BEGIN');
      await c.query('SELECT pg_advisory_xact_lock(20261112,5)');
      const rows = (
        await c.query(
          'SELECT id FROM public.cau_tra_loi_mau ORDER BY thu_tu,id FOR UPDATE',
        )
      ).rows;
      const chosen = new Set(ids);
      if (ids.some((id) => !rows.some((r) => r.id === id)))
        throw new NotFoundException('Mẫu đã thay đổi, hãy tải lại');
      let i = 0;
      const merged = rows.map((r) => (chosen.has(r.id) ? ids[i++] : r.id));
      await c.query(
        'UPDATE public.cau_tra_loi_mau m SET thu_tu=x.n::integer-1 FROM unnest($1::uuid[]) WITH ORDINALITY AS x(id,n) WHERE m.id=x.id',
        [merged],
      );
      await c.query(
        "INSERT INTO public.nhat_ky_he_thong(nguoi_thuc_hien_id,hanh_dong,ten_bang) VALUES($1,'Sắp xếp câu trả lời mẫu','cau_tra_loi_mau')",
        [uid],
      );
      await c.query('COMMIT');
      return { ok: true };
    } catch (e) {
      await c.query('ROLLBACK');
      throw e;
    } finally {
      await c.end();
    }
  }
  async deleteTemplate(uid: string, id: string) {
    await this.admin.kiemTraTrang(uid, 'tin-nhan');
    this.id(id);
    const c = await this.db();
    try {
      await c.query('BEGIN');
      await c.query('SELECT pg_advisory_xact_lock(20261112,5)');
      const r = await c.query(
        'DELETE FROM public.cau_tra_loi_mau WHERE id=$1 RETURNING id',
        [id],
      );
      if (!r.rowCount)
        throw new NotFoundException('Không tìm thấy câu trả lời');
      await c.query(
        "INSERT INTO public.nhat_ky_he_thong(nguoi_thuc_hien_id,hanh_dong,ten_bang,ban_ghi_id) VALUES($1,'Xóa câu trả lời mẫu','cau_tra_loi_mau',$2)",
        [uid, id],
      );
      await c.query('COMMIT');
      return { ok: true };
    } catch (e) {
      await c.query('ROLLBACK');
      throw e;
    } finally {
      await c.end();
    }
  }
  async notifications(uid: string, filter = '', offset = 0) {
    await this.admin.kiemTraTrang(uid, 'dat-phong|ve-sinh');
    if (
      !['', 'Đơn mới', 'Đơn hủy', 'Sắp trả phòng'].includes(filter) ||
      !Number.isInteger(offset) ||
      offset < 0 ||
      offset > 1000000
    )
      throw new BadRequestException('Bộ lọc không hợp lệ');
    const c = await this.db();
    try {
      const base =
        "nguoi_dung_id=$1 AND loai IN ('Đơn mới','Đơn hủy','Sắp trả phòng')";
      const list = await c.query(
        `SELECT n.*, CASE WHEN n.loai IN ('Đơn mới','Đơn hủy') THEN n.loai ELSE n.tieu_de END AS tieu_de,
          CASE WHEN n.loai IN ('Đơn mới','Đơn hủy') AND d.id IS NOT NULL THEN
          concat(p.ten_phong,' · ',d.ten_don,' · ',to_char(d.nhan_phong_luc AT TIME ZONE 'Asia/Ho_Chi_Minh','DD/MM HH24:MI'),
            ' – ',to_char(d.tra_phong_luc AT TIME ZONE 'Asia/Ho_Chi_Minh','DD/MM HH24:MI'))
          ELSE n.noi_dung END AS noi_dung
          FROM public.thong_bao n LEFT JOIN public.dat_phong d ON n.loai IN ('Đơn mới','Đơn hủy') AND d.id::text=n.du_lieu->>'dat_phong_id'
          LEFT JOIN public.phong p ON p.id=d.phong_id
          WHERE n.nguoi_dung_id=$1 AND n.loai IN ('Đơn mới','Đơn hủy','Sắp trả phòng')
            AND ($2='' OR n.loai=$2) ORDER BY n.ngay_tao DESC,n.id DESC LIMIT 40 OFFSET $3`,
        [uid, filter, offset],
      );
      const count = await c.query(
        "SELECT count(*) FILTER(WHERE da_doc_luc IS NULL)::int AS chua_doc,count(*) FILTER(WHERE $2='' OR loai=$2)::int AS tong_so FROM public.thong_bao WHERE " +
          base,
        [uid, filter],
      );
      const ids = list.rows
        .filter((n) => n.loai === 'Sắp trả phòng')
        .map((n) => String(n.du_lieu?.cong_viec_id || ''));
      const jobs = ids.length
        ? (
            await c.query(
              "SELECT v.id,v.trang_thai,p.ma_phong,p.ten_phong,coalesce(d.da_tra_phong_luc,d.tra_phong_luc,v.han_hoan_thanh) AS tra_phong_luc,d.trang_thai AS trang_thai_don,(d.trang_thai='Đã trả phòng' AND v.trang_thai NOT IN ('Hoàn thành','Đã hủy')) AS co_the_hoan_thanh FROM public.cong_viec_ve_sinh v JOIN public.phong p ON p.id=v.phong_id LEFT JOIN public.dat_phong d ON d.id=v.dat_phong_id WHERE v.id::text=ANY($1::text[]) AND EXISTS(SELECT 1 FROM public.nguoi_dung_vai_tro nv JOIN public.vai_tro r ON r.id=nv.vai_tro_id WHERE nv.nguoi_dung_id=$2 AND nv.ngay_thu_hoi IS NULL AND r.ma_vai_tro<>'Khách hàng')",
              [ids, uid],
            )
          ).rows
        : [];
      return {
        thong_bao: list.rows.map((n) =>
          n.loai === 'Sắp trả phòng'
            ? {
                ...n,
                ve_sinh:
                  jobs.find((v) => v.id === n.du_lieu?.cong_viec_id) || null,
              }
            : n,
        ),
        ...count.rows[0],
      };
    } finally {
      await c.end();
    }
  }
  async readNotification(uid: string, id?: string) {
    await this.admin.kiemTraTrang(uid, 'dat-phong|ve-sinh');
    if (id) this.id(id);
    const c = await this.db();
    try {
      const r = await c.query(
        "UPDATE public.thong_bao SET da_doc_luc=coalesce(da_doc_luc,now()) WHERE nguoi_dung_id=$1 AND loai IN ('Đơn mới','Đơn hủy','Sắp trả phòng') AND ($2::uuid IS NULL OR id=$2) RETURNING id",
        [uid, id || null],
      );
      if (id && !r.rowCount)
        throw new NotFoundException('Không tìm thấy thông báo');
      return { ok: true };
    } finally {
      await c.end();
    }
  }
}
