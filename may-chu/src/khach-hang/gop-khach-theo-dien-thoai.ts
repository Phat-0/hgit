import { ConflictException } from '@nestjs/common';
import type { KhachDb } from './ket-noi.service.js';

export function bienTheSoDienThoai(phone: string) {
  const numbers = [phone, phone.slice(1)];
  if (/^\+84\d{9}$/.test(phone)) numbers.push('0' + phone.slice(3));
  return numbers;
}

// Call within a transaction so the check and the write share the same lock.
export async function khoaSoDienThoaiChuaSuDung(
  db: Pick<KhachDb, 'query'>,
  phone: string,
  userId: string | null = null,
) {
  await db.query('SELECT pg_advisory_xact_lock(hashtext($1))', ['khach:' + phone]);
  const taken = await db.query(
    `SELECT 1 FROM public.nguoi_dung n
     WHERE n.id IS DISTINCT FROM $2::uuid
       AND regexp_replace(n.so_dien_thoai,'[[:space:]().-]','','g')=ANY($1::text[])
     UNION ALL
     SELECT 1 FROM auth.users a
     WHERE a.id IS DISTINCT FROM $2::uuid AND a.deleted_at IS NULL AND (
       (a.phone_confirmed_at IS NOT NULL AND a.phone=ANY($1::text[]))
       OR (a.raw_user_meta_data->>'so_dien_thoai_lien_he'=ANY($1::text[])
         AND NOT EXISTS (
           SELECT 1 FROM public.lich_su_dang_nhap l
           WHERE l.nguoi_dung_id=a.id AND l.ket_qua='Thành công'
         ))
     )
     LIMIT 1`,
    [bienTheSoDienThoai(phone), userId],
  );
  if (taken.rowCount) throw new ConflictException('Số điện thoại đã được sử dụng');
}

// Caller holds the phone advisory lock in the same transaction.
export async function gopKhachTheoDienThoai(
  db: Pick<KhachDb, 'query'>,
  userId: string,
  phone: string,
  actorId = userId,
) {
  const phones = bienTheSoDienThoai(phone);
  const key = 'u:' + userId;
  const guestProfiles = await db.query<{ id: string }>(
    `SELECT id FROM public.ho_so_khach_hang
     WHERE nguoi_dung_id IS NULL AND (
       regexp_replace(substr(khach_khoa,3),'[[:space:]().-]','','g')=ANY($1::text[])
         AND khach_khoa LIKE 'p:%'
       OR regexp_replace(thong_tin_bo_sung->>'so_dien_thoai','[[:space:]().-]','','g')=ANY($1::text[])
       OR khach_khoa IN (
         SELECT 'o:'||d.id::text FROM public.dat_phong d
         WHERE (d.nguoi_dung_id IS NULL OR d.nguoi_dung_id=$2)
           AND regexp_replace(d.so_dien_thoai_dat,'[[:space:]().-]','','g')=ANY($1::text[])
       )
     )
     ORDER BY ngay_cap_nhat DESC, id FOR UPDATE`,
    [phones, userId],
  );
  if (guestProfiles.rows.length) {
    const account = await db.query<{ id: string }>(
      'SELECT id FROM public.ho_so_khach_hang WHERE nguoi_dung_id=$1 OR khach_khoa=$2 FOR UPDATE',
      [userId, key],
    );
    const target = account.rows[0]?.id ?? guestProfiles.rows[0].id;
    await db.query(
      'UPDATE public.ho_so_khach_hang SET nguoi_dung_id=$1,khach_khoa=$2 WHERE id=$3',
      [userId, key, target],
    );
    for (const { id } of guestProfiles.rows) {
      if (id === target) continue;
      await db.query(
        `UPDATE public.ho_so_khach_hang t
         SET thong_tin_bo_sung=g.thong_tin_bo_sung || t.thong_tin_bo_sung,
             ngan_sach_du_kien=coalesce(t.ngan_sach_du_kien,g.ngan_sach_du_kien),
             so_khach_uu_tien=coalesce(t.so_khach_uu_tien,g.so_khach_uu_tien),
             ngay_cap_nhat=now()
         FROM public.ho_so_khach_hang g WHERE t.id=$1 AND g.id=$2`,
        [target, id],
      );
      await db.query(
        `INSERT INTO public.so_thich_khach_hang(ho_so_id,ten_thuoc_tinh,gia_tri,nguon,ngay_tao)
         SELECT $1,ten_thuoc_tinh,gia_tri,nguon,ngay_tao FROM public.so_thich_khach_hang WHERE ho_so_id=$2
         ON CONFLICT(ho_so_id,ten_thuoc_tinh,gia_tri) DO NOTHING`,
        [target, id],
      );
      await db.query('DELETE FROM public.ho_so_khach_hang WHERE id=$1', [id]);
    }
  }
  await db.query(
    `WITH claimed AS (
       UPDATE public.dat_phong SET nguoi_dung_id=$1,ngay_cap_nhat=now()
       WHERE nguoi_dung_id IS NULL
         AND regexp_replace(so_dien_thoai_dat,'[[:space:]().-]','','g')=ANY($2::text[])
       RETURNING id
     )
     INSERT INTO public.nhat_ky_don_dat_phong(dat_phong_id,nguoi_thuc_hien_id,hanh_dong)
     SELECT id,$3,'gan_don_vao_tai_khoan' FROM claimed`,
    [userId, phones, actorId],
  );
}
