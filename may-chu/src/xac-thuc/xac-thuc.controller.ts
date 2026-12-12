import { FileInterceptor } from '@nestjs/platform-express';
import type { ChatFile } from '../khach-hang/chat-tep.js';
import {GioiHanTruyCapService} from './gioi-han.service.js';
import { BadRequestException, Body, Controller, Get, Post, Put, Req, UploadedFile, UseGuards, UseInterceptors } from '@nestjs/common';
import type { Request } from 'express';
import { SupabaseAuthGuard } from './supabase-auth.guard.js';
import { XacThucService } from './xac-thuc.service.js';

function kiemTraDuLieu(body: unknown): { email: string; matKhau: string } {
  if (!body || typeof body !== 'object') throw new BadRequestException('Dữ liệu không hợp lệ');
  const input = body as Record<string, unknown>;
  if (typeof input.email !== 'string' || typeof input.matKhau !== 'string') {
    throw new BadRequestException('Email và mật khẩu phải là chuỗi');
  }
  const email = input.email.trim();
  const matKhau = input.matKhau;
  if (email.length > 254 || !/^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email)) {
    throw new BadRequestException('Email không hợp lệ');
  }
  if (matKhau.length < 8 || matKhau.length > 128) {
    throw new BadRequestException('Mật khẩu phải có từ 8 đến 128 ký tự');
  }
  return { email, matKhau };
}

@Controller('xac-thuc')
export class XacThucController {
  constructor(private readonly xacThucService: XacThucService,private readonly limiter:GioiHanTruyCapService) {}

  @Post('dang-ky')
  dangKy(@Body() body: unknown) {
    const { email, matKhau } = kiemTraDuLieu(body);
    return this.xacThucService.dangKy(email, matKhau, (body as { so_dien_thoai?: unknown }).so_dien_thoai);
  }


  @UseGuards(SupabaseAuthGuard)
  @Post('ho-so/dien-thoai')
  setupPhone(@Req() req: Request, @Body('so_dien_thoai') phone: unknown, @Body('otp') otp: unknown) {
    const token = req.headers.authorization!.replace(/^Bearer\s+/i, '');
    return this.xacThucService.xacNhanDienThoaiHoSo(token, phone, otp);
  }

  @Post('dang-nhap')
  async dangNhap(@Req() req:Request,@Body() body: unknown) {
    await this.limiter.limit(req.ip||'unknown','email-login',30,300);
    const { email, matKhau } = kiemTraDuLieu(body);
    return this.xacThucService.dangNhap(email, matKhau, req.ip, req.headers['user-agent']);
  }

  @Post('lam-moi')
  lamMoi(@Body() body:unknown) {
    const refresh=(body as {refresh_token?:unknown}|null)?.refresh_token;
    if(typeof refresh!=='string'||refresh.length<10||refresh.length>4096)throw new BadRequestException('Refresh token không hợp lệ');
    return this.xacThucService.lamMoi(refresh);
  }

  @UseGuards(SupabaseAuthGuard)
  @Get('ho-so')
  async profile(@Req() request: Request & { nguoiDung: {id:string; email?:string; phone?:string} }) {
    const {id, email, phone} = request.nguoiDung;
    const profile = await this.xacThucService.hoSo(id);
    return {...profile, email: email || null, dien_thoai_tai_khoan: phone || null};
  }

  @UseGuards(SupabaseAuthGuard)
  @Post('ho-so/anh')
  @UseInterceptors(FileInterceptor('file', {limits: {fileSize: 5 * 1024 * 1024, files: 1}}))
  uploadAvatar(@Req() request: Request & { nguoiDung: {id:string} }, @UploadedFile() file?: ChatFile) {
    return this.xacThucService.taiAnhHoSo(request.nguoiDung.id, file);
  }

  @UseGuards(SupabaseAuthGuard)
  @Put('ho-so')
  updateProfile(@Req() request: Request & { nguoiDung: {id:string} }, @Body() body: unknown) {
    return this.xacThucService.suaHoSo(request.nguoiDung.id, body);
  }

  @UseGuards(SupabaseAuthGuard)
  @Get('toi')
  thongTin(@Req() request: Request & { nguoiDung?: { id: string; email?: string } }) {
    return { nguoi_dung: request.nguoiDung };
  }
}
