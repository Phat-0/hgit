import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Client } from 'pg';
import { QuanTriService } from './quan-tri.service.js';
const UUID =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
@Injectable()
export class LoaiPhongService {
  constructor(private readonly admin: QuanTriService) {}
  private async db(uid?: string) {
    const c = new Client({
      connectionString: process.env.DATABASE_URL,
      ssl: { rejectUnauthorized: true },
      connectionTimeoutMillis: 5000,
      query_timeout: 8000,
    });
    await c.connect();
    if (uid)
      await c.query("SELECT set_config('app.nguoi_thuc_hien_id',$1,false)", [
        uid,
      ]);
    return c;
  }
  private input(body: unknown) {
    if (!body || typeof body !== 'object' || Array.isArray(body))
      throw new BadRequestException('Dữ liệu không hợp lệ');
    const x = body as Record<string, unknown>;
    const homestay_id = String(x.homestay_id ?? ''),
      ten_loai = typeof x.ten_loai === 'string' ? x.ten_loai.trim() : '';
    const suc_chua = Number(x.suc_chua),
      dien_tich_m2 =
        x.dien_tich_m2 === '' ||
        x.dien_tich_m2 === null ||
        x.dien_tich_m2 === undefined
          ? null
          : Number(x.dien_tich_m2);
    if (
      !UUID.test(homestay_id) ||
      !ten_loai ||
      ten_loai.length > 150 ||
      !Number.isInteger(suc_chua) ||
      suc_chua < 1 ||
      suc_chua > 100 ||
      (dien_tich_m2 !== null &&
        (!Number.isFinite(dien_tich_m2) || dien_tich_m2 <= 0))
    )
      throw new BadRequestException('Thông tin loại phòng không hợp lệ');
    return { homestay_id, ten_loai, suc_chua, dien_tich_m2 };
  }
  private failure(e: unknown): never {
    const code = (e as { code?: string })?.code;
    if (code === '23505')
      throw new ConflictException('Tên loại phòng đã tồn tại trong chi nhánh');
    if (code === '23503')
      throw new BadRequestException(
        'Chi nhánh không hợp lệ hoặc loại phòng đã có phòng liên kết',
      );
    throw e;
  }
  async list(uid: string, branch = '') {
    await this.admin.kiemTraTrang(uid, 'loai-phong');
    if (branch && !UUID.test(branch))
      throw new BadRequestException('Chi nhánh không hợp lệ');
    const c = await this.db(uid);
    try {
      const r = await c.query(
        'SELECT l.*,h.ten_homestay,(SELECT count(*)::int FROM public.phong p WHERE p.loai_phong_id=l.id) AS so_phong FROM public.loai_phong l JOIN public.homestay h ON h.id=l.homestay_id WHERE ($1::uuid IS NULL OR l.homestay_id=$1) ORDER BY h.ten_homestay,l.ten_loai',
        [branch || null],
      );
      return r.rows;
    } finally {
      await c.end();
    }
  }
  async create(uid: string, body: unknown) {
    await this.admin.kiemTraTrang(uid, 'loai-phong');
    const x = this.input(body),
      c = await this.db(uid);
    try {
      const r = await c.query(
        'INSERT INTO public.loai_phong(homestay_id,ten_loai,suc_chua,dien_tich_m2) VALUES($1,$2,$3,$4) RETURNING *',
        Object.values(x),
      );
      return r.rows[0];
    } catch (e) {
      this.failure(e);
    } finally {
      await c.end();
    }
  }
  async update(uid: string, id: string, body: unknown) {
    await this.admin.kiemTraTrang(uid, 'loai-phong');
    if (!UUID.test(id)) throw new BadRequestException('ID không hợp lệ');
    const x = this.input(body),
      c = await this.db(uid);
    try {
      const r = await c.query(
        'UPDATE public.loai_phong SET homestay_id=$2,ten_loai=$3,suc_chua=$4,dien_tich_m2=$5 WHERE id=$1 RETURNING *',
        [id, ...Object.values(x)],
      );
      if (!r.rowCount) throw new NotFoundException('Không tìm thấy loại phòng');
      return r.rows[0];
    } catch (e) {
      this.failure(e);
    } finally {
      await c.end();
    }
  }
  async remove(uid: string, id: string) {
    await this.admin.kiemTraTrang(uid, 'loai-phong');
    if (!UUID.test(id)) throw new BadRequestException('ID không hợp lệ');
    const c = await this.db(uid);
    try {
      const r = await c.query(
        'DELETE FROM public.loai_phong WHERE id=$1 RETURNING id',
        [id],
      );
      if (!r.rowCount) throw new NotFoundException('Không tìm thấy loại phòng');
      return { id };
    } catch (e) {
      this.failure(e);
    } finally {
      await c.end();
    }
  }
}
