import { randomUUID } from 'node:crypto';
import { docTepChat, type ChatFile } from '../khach-hang/chat-tep.js';
import { moDb } from '../quan-tri/van-hanh.db.js';
import { isIP } from 'node:net';
import { GioiHanTruyCapService } from './gioi-han.service.js';
import { chuanHoaSoDienThoai } from './so-dien-thoai.js';
import {
  BadRequestException,
  Injectable,
  ServiceUnavailableException,
  UnauthorizedException,
} from '@nestjs/common';
import { createClient, type SupabaseClient } from '@supabase/supabase-js';

@Injectable()
export class XacThucService {
  private readonly supabase: SupabaseClient;

  constructor(private readonly limiter: GioiHanTruyCapService) {
    const url = process.env.SUPABASE_URL;
    const key = process.env.SUPABASE_ANON_KEY;
    if (!url || !key) {
      throw new Error('Thiếu SUPABASE_URL hoặc SUPABASE_ANON_KEY');
    }
    this.supabase = createClient(url, key, {
      auth: {
        persistSession: false,
        autoRefreshToken: false,
        detectSessionInUrl: false,
      },
    });
  }

  async dangKy(email: string, matKhau: string) {
    const { data, error } = await this.supabase.auth.signUp({
      email,
      password: matKhau,
    });
    if (error) {
      if (error.status === 429)
        throw new ServiceUnavailableException('Vui lòng thử lại sau');
      throw new BadRequestException(
        'Không thể đăng ký. Hãy kiểm tra email và mật khẩu',
      );
    }
    return {
      thong_bao: 'Nếu đăng ký hợp lệ, hãy kiểm tra email để xác nhận tài khoản',
      can_xac_nhan_email: !data.session,
    };
  }

  async guiOtpDienThoai(phone: string) {
    phone = chuanHoaSoDienThoai(phone);
    await this.limiter.limit(phone, 'otp-phone', 3, 600);
    const { error } = await this.supabase.auth.signInWithOtp({
      phone,
      options: { shouldCreateUser: true },
    });
    if (error)
      throw new BadRequestException(
        'Không gửi được OTP. Kiểm tra cấu hình Phone Auth/SMS và số điện thoại',
      );
    return {
      thong_bao: 'Nếu số điện thoại hợp lệ, mã OTP sẽ được gửi đến số này',
    };
  }

  async xacMinhOtpDienThoai(phone: string, otp: string) {
    phone = chuanHoaSoDienThoai(phone);
    await this.limiter.limit(phone, 'verify-phone', 10, 600);
    const { data, error } = await this.supabase.auth.verifyOtp({
      phone,
      token: otp,
      type: 'sms',
    });
    if (error || !data.session || !data.user)
      throw new UnauthorizedException('Mã OTP không đúng hoặc đã hết hạn');
    return {
      access_token: data.session.access_token,
      refresh_token: data.session.refresh_token,
      expires_in: data.session.expires_in,
      nguoi_dung: { id: data.user.id, phone: data.user.phone },
    };
  }

  async dangNhap(email: string, matKhau: string, ip?: string, device?: string) {
    const { data, error } = await this.supabase.auth.signInWithPassword({
      email,
      password: matKhau,
    });
    if (error || !data.session) {
      await this.ghiDangNhap(null, 'Thất bại', ip, device);
      throw new UnauthorizedException(
        'Email hoặc mật khẩu không đúng, hoặc tài khoản chưa được xác nhận',
      );
    }
    await this.ghiDangNhap(data.user.id, 'Thành công', ip, device);
    return {
      access_token: data.session.access_token,
      refresh_token: data.session.refresh_token,
      expires_in: data.session.expires_in,
      token_type: data.session.token_type,
      nguoi_dung: { id: data.user.id, email: data.user.email },
    };
  }

  async lamMoi(refreshToken: string) {
    const { data, error } = await this.supabase.auth.refreshSession({
      refresh_token: refreshToken,
    });
    if (error || !data.session || !data.user)
      throw new UnauthorizedException('Phiên đăng nhập đã hết hạn');
    return {
      access_token: data.session.access_token,
      refresh_token: data.session.refresh_token,
      expires_in: data.session.expires_in,
      nguoi_dung: { id: data.user.id, email: data.user.email },
    };
  }

  async hoSo(id: string) {
    const db = await moDb();
    try {
      const result = await db.query(
        "SELECT ho_ten, so_dien_thoai, anh_dai_dien FROM public.nguoi_dung WHERE id=$1 AND trang_thai='Đang hoạt động'",
        [id],
      );
      return this.kyAnhHoSo(result.rows[0] ?? {});
    } finally {
      await db.end();
    }
  }

  async suaHoSo(id: string, body: unknown) {
    const data = body as Record<string, unknown> | null;
    const name = typeof data?.ho_ten === 'string' ? data.ho_ten.trim() : '';
    if (name.length < 2 || name.length > 150)
      throw new BadRequestException('Họ tên cần từ 2 đến 150 ký tự');
    const phone = data?.so_dien_thoai
      ? chuanHoaSoDienThoai(data.so_dien_thoai)
      : null;
    const image =
      typeof data?.anh_dai_dien === 'string' ? data.anh_dai_dien.trim() : '';
    if (image) {
      let url: URL;
      try {
        url = new URL(image);
      } catch {
        throw new BadRequestException('Đường dẫn ảnh không hợp lệ');
      }
      if (
        url.protocol !== 'https:' ||
        url.username ||
        url.password ||
        image.length > 2048
      )
        throw new BadRequestException(
          'Ảnh đại diện cần đường dẫn HTTPS hợp lệ',
        );
    }
    const db = await moDb();
    try {
      const result = await db.query(
        "UPDATE public.nguoi_dung SET ho_ten=$2, so_dien_thoai=$3, anh_dai_dien=CASE WHEN $5::boolean THEN $4 ELSE anh_dai_dien END, ngay_cap_nhat=now() WHERE id=$1 AND trang_thai='Đang hoạt động' RETURNING ho_ten, so_dien_thoai, anh_dai_dien",
        [
          id,
          name,
          phone,
          image || null,
          Object.hasOwn(data ?? {}, 'anh_dai_dien'),
        ],
      );
      if (!result.rowCount)
        throw new BadRequestException('Chưa tìm thấy hồ sơ đang hoạt động');
      return this.kyAnhHoSo(result.rows[0]);
    } catch (error) {
      if ((error as { code?: string }).code === '23505')
        throw new BadRequestException('Số liên hệ đã được sử dụng');
      throw error;
    } finally {
      await db.end();
    }
  }

  private khoAnhHoSo() {
    const url = process.env.SUPABASE_URL;
    const key = process.env.SUPABASE_SERVICE_ROLE_KEY;
    if (!url || !key)
      throw new ServiceUnavailableException('Máy chủ chưa cấu hình lưu ảnh');
    return createClient(url, key, {
      auth: { persistSession: false, autoRefreshToken: false },
    }).storage.from('anh-phong');
  }

  private async kyAnhHoSo(row: Record<string, unknown>) {
    const value = row.anh_dai_dien;
    if (typeof value !== 'string' || !value.startsWith('storage://ho-so/'))
      return row;
    const result = await this.khoAnhHoSo().createSignedUrl(
      value.slice(10),
      3600,
    );
    return { ...row, anh_dai_dien: result.data?.signedUrl ?? null };
  }

  async taiAnhHoSo(id: string, file?: ChatFile) {
    const image = docTepChat(file);
    if (!image.image || !file || file.size > 5 * 1024 * 1024)
      throw new BadRequestException('Chọn ảnh JPG, PNG hoặc WebP tối đa 5 MB');
    const storage = this.khoAnhHoSo();
    const prefix = `ho-so/${id}/`;
    const key = prefix + randomUUID() + '.' + image.ext;
    const db = await moDb();
    let uploaded = false,
      saved = false,
      former: string | undefined;
    try {
      await db.query('BEGIN');
      const profile = (
        await db.query(
          "SELECT anh_dai_dien FROM public.nguoi_dung WHERE id=$1 AND trang_thai='Đang hoạt động' FOR UPDATE",
          [id],
        )
      ).rows[0];
      if (!profile)
        throw new BadRequestException('Chưa tìm thấy hồ sơ đang hoạt động');
      former = profile.anh_dai_dien;
      const result = await storage.upload(key, file.buffer, {
        contentType: image.mime,
        upsert: false,
      });
      if (result.error)
        throw new ServiceUnavailableException('Không lưu được ảnh hồ sơ');
      uploaded = true;
      await db.query(
        'UPDATE public.nguoi_dung SET anh_dai_dien=$2,ngay_cap_nhat=now() WHERE id=$1',
        [id, 'storage://' + key],
      );
      await db.query('COMMIT');
      saved = true;
    } catch (error) {
      await db.query('ROLLBACK').catch(() => {});
      throw error;
    } finally {
      await db.end();
      if (uploaded && !saved) await storage.remove([key]).catch(() => {});
    }
    if (former?.startsWith('storage://' + prefix))
      await storage.remove([former.slice(10)]).catch(() => {});
    return this.kyAnhHoSo({ anh_dai_dien: 'storage://' + key });
  }

  async xacMinhToken(token: string) {
    const { data, error } = await this.supabase.auth.getUser(token);
    if (error || !data.user)
      throw new UnauthorizedException('Phiên đăng nhập không hợp lệ');
    return {
      id: data.user.id,
      email: data.user.email,
      phone: data.user.phone,
      phone_verified: !!data.user.phone_confirmed_at,
    };
  }
  private async ghiDangNhap(
    uid: string | null,
    result: string,
    ip?: string,
    device?: string,
  ) {
    try {
      const c = await moDb();
      try {
        if (uid)
          await c.query(
            'INSERT INTO public.nguoi_dung(id,ho_ten) VALUES($1,$2) ON CONFLICT(id) DO NOTHING',
            [uid, 'Khách ' + uid.slice(0, 6)],
          );
        await c.query(
          'INSERT INTO public.lich_su_dang_nhap(nguoi_dung_id,ket_qua,dia_chi_ip,thiet_bi) VALUES($1,$2,$3,$4)',
          [
            uid,
            result,
            ip && isIP(ip) ? ip : null,
            String(device || '').slice(0, 500),
          ],
        );
      } finally {
        await c.end();
      }
    } catch {}
  }
}
