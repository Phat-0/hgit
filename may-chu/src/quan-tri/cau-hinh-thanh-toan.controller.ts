import { BadRequestException, Body, Controller, Get, Put, Req, UseGuards } from '@nestjs/common';
import type { Request } from 'express';
import { SupabaseAuthGuard } from '../xac-thuc/supabase-auth.guard.js';
import { QuanTriService } from './quan-tri.service.js';
import { maId, moDb } from './van-hanh.db.js';

type AdminRequest = Request & { nguoiDung: { id: string } };

@Controller('quan-tri/thanh-toan')
@UseGuards(SupabaseAuthGuard)
export class CauHinhThanhToanController {
  constructor(private readonly admin: QuanTriService) {}

  @Get()
  async list(@Req() request: AdminRequest) {
    await this.admin.kiemTraQuanTri(request.nguoiDung.id);
    const db = await moDb();
    try {
      return (await db.query(`
        SELECT h.id AS homestay_id,h.ten_homestay,t.ngan_hang,t.ten_chu_tai_khoan,t.so_tai_khoan
        FROM public.homestay h LEFT JOIN public.tai_khoan_nhan_tien t ON t.homestay_id=h.id
        ORDER BY h.ten_homestay,h.id`)).rows;
    } finally {
      await db.end();
    }
  }

  @Put()
  async save(@Req() request: AdminRequest, @Body() data?: Record<string, unknown>) {
    await this.admin.kiemTraQuanTri(request.nguoiDung.id);
    const bank = String(data?.ngan_hang ?? '').trim();
    const name = typeof data?.ten_chu_tai_khoan === 'string' ? data.ten_chu_tai_khoan.trim() : '';
    const number = typeof data?.so_tai_khoan === 'string' ? data.so_tai_khoan.trim() : '';
    const rawBranches = data?.chi_nhanh;
    if (!/^[0-9]{6}$/.test(bank) || name.length < 2 || name.length > 70 ||
        !/^[0-9]{5,25}$/.test(number) || !Array.isArray(rawBranches) ||
        rawBranches.length < 1 || rawBranches.length > 100)
      throw new BadRequestException('Kiểm tra ngân hàng, tên chủ tài khoản, số tài khoản và chi nhánh');
    const branches = [...new Set(rawBranches.map(id => maId(id)))];
    const db = await moDb();
    try {
      const valid = await db.query('SELECT id FROM public.homestay WHERE id=ANY($1::uuid[])', [branches]);
      if (valid.rowCount !== branches.length) throw new BadRequestException('Chi nhánh không tồn tại');
      await db.query(`
        INSERT INTO public.tai_khoan_nhan_tien(homestay_id,ngan_hang,ten_chu_tai_khoan,so_tai_khoan)
        SELECT id,$2,$3,$4 FROM unnest($1::uuid[]) AS id
        ON CONFLICT(homestay_id) DO UPDATE SET ngan_hang=EXCLUDED.ngan_hang,
          ten_chu_tai_khoan=EXCLUDED.ten_chu_tai_khoan,so_tai_khoan=EXCLUDED.so_tai_khoan
      `, [branches,bank,name,number]);
      return { da_luu: branches.length };
    } finally {
      await db.end();
    }
  }
}

