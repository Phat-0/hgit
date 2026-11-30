import { HienThiLichService } from './hien-thi-lich.service.js';
import {
  Body,
  Controller,
  Delete,
  Get,
  Param,
  Patch,
  Post,
  Query,
  Req,
  UseGuards,
} from '@nestjs/common';
import type { Request } from 'express';
import { SupabaseAuthGuard } from '../xac-thuc/supabase-auth.guard.js';
import { LichPhongService } from './lich-phong.service.js';
type Auth = Request & { nguoiDung: { id: string } };
@Controller('quan-tri/lich-phong')
@UseGuards(SupabaseAuthGuard)
export class LichPhongController {
  constructor(
    private readonly service: LichPhongService,
    private readonly display: HienThiLichService,
  ) {}
  @Get('hien-thi') displaySettings(@Req() r: Auth) {
    return this.display.read(r.nguoiDung.id);
  }
  @Patch('hien-thi') saveDisplay(@Req() r: Auth, @Body() b: unknown) {
    return this.display.save(r.nguoiDung.id, b);
  }
  @Get() calendar(
    @Req() r: Auth,
    @Query('homestay_id') branch: string,
    @Query('bat_dau') a: string,
    @Query('ket_thuc') b: string,
  ) {
    return this.service.calendar(r.nguoiDung.id, branch || '', a, b);
  }
  @Get('cau-hinh-gio') hourSettings(@Req() r: Auth) {
    return this.service.hourSettings(r.nguoiDung.id);
  }
  @Patch('cau-hinh-gio') saveHourSettings(@Req() r: Auth, @Body() b: unknown) {
    return this.service.saveHourSettings(r.nguoiDung.id, b);
  }
  @Get('kiem-tra-khung-gio') availability(
    @Req() r: Auth,
    @Query('phong_id') room: string,
    @Query('bat_dau') start: string,
    @Query('ket_thuc') end: string,
    @Query('don_id') order = '',
  ) {
    return this.service.bookingAvailability(
      r.nguoiDung.id,
      room,
      start,
      end,
      order,
    );
  }
  @Get('don-dat-phong/thong-ke') bookingCounts(
    @Req() r: Auth,
    @Query('tim_kiem') search: string,
  ) {
    return this.service.bookingCounts(r.nguoiDung.id, search || '');
  }
  @Get('don-dat-phong/tuy-chon') bookingOptions(@Req() r: Auth) {
    return this.service.bookingOptions(r.nguoiDung.id);
  }
  @Post('don-dat-phong') createBooking(@Req() r: Auth, @Body() b: unknown) {
    return this.service.createBooking(r.nguoiDung.id, b);
  }
  @Patch('don-dat-phong/:id') updateBooking(
    @Req() r: Auth,
    @Param('id') id: string,
    @Body() b: unknown,
  ) {
    return this.service.updateBooking(r.nguoiDung.id, id, b);
  }
  @Get('don-dat-phong') bookingList(
    @Req() r: Auth,
    @Query('trang_thai') status: string,
    @Query('tim_kiem') search: string,
  ) {
    return this.service.bookingList(r.nguoiDung.id, status || '', search || '');
  }
  @Get('khach-theo-sdt') guestByPhone(
    @Req() r: Auth,
    @Query('so_dien_thoai') phone: string,
  ) {
    return this.service.findGuest(r.nguoiDung.id, phone || '');
  }
  @Post('khoa') block(@Req() r: Auth, @Body() b: unknown) {
    return this.service.block(r.nguoiDung.id, b);
  }
  @Patch('khoa/:id') editBlock(
    @Req() r: Auth,
    @Param('id') id: string,
    @Body() b: unknown,
  ) {
    return this.service.editBlock(r.nguoiDung.id, id, b);
  }
  @Delete('khoa/:id') unblock(@Req() r: Auth, @Param('id') id: string) {
    return this.service.unblock(r.nguoiDung.id, id);
  }
  @Post('gia') savePrice(@Req() r: Auth, @Body() b: unknown) {
    return this.service.saveScheduledPrice(r.nguoiDung.id, b);
  }
  @Delete('gia/:id') removePrice(@Req() r: Auth, @Param('id') id: string) {
    return this.service.removeScheduledPrice(r.nguoiDung.id, id);
  }
  @Patch('phong/:id/gia-co-ban') basePrices(
    @Req() r: Auth,
    @Param('id') id: string,
    @Body() b: unknown,
  ) {
    return this.service.updateBasePrices(r.nguoiDung.id, id, b);
  }
}
