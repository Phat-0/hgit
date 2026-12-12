import { FileInterceptor } from '@nestjs/platform-express';
import type { ChatFile } from './chat-tep.js';
import { KhachExceptionFilter } from './khach-exception.filter.js';
import {
  Body,
  Controller,
  Get,
  Param,
  Post,
  Patch,
  Query,
  Req,
  UseFilters,
  UploadedFile,
  UseInterceptors,
} from '@nestjs/common';
import type { Request } from 'express';
import { TrangKhachService } from './trang-khach.service.js';
import { KetNoiKhachService } from './ket-noi.service.js';
import { ChatService } from './chat.service.js';
@Controller('khach')
@UseFilters(KhachExceptionFilter)
export class KhachHangController {
  constructor(
    private readonly rooms: TrangKhachService,
    private readonly chat: ChatService,
    private readonly conn: KetNoiKhachService,
  ) {}
  @Get('cau-hinh') async options(@Req() r: Request) {
    await this.conn.limit(r.ip || 'unknown', 'options', 120);
    return this.rooms.options();
  }
  @Get('gioi-thieu') async catalog(@Req() r:Request){await this.conn.limit(r.ip||'unknown','catalog',60);return this.rooms.catalog();}
  @Get('phong-trong-hien-tai') async currentRooms(@Req() r: Request) {
    await this.conn.limit(r.ip || 'unknown', 'current-rooms', 30);
    return this.rooms.currentRooms();
  }
  @Get('phong') async search(
    @Req() r: Request,
    @Query() q: Record<string, unknown>,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'search', 60);
    return this.rooms.rooms(q);
  }
  @Post('bao-gia') async quote(
    @Req() r: Request,
    @Body() x: Record<string, unknown>,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'quote', 60);
    return this.rooms.quote(x || {});
  }
  @Get('combo-noi-bat') async featuredCombos(@Req() r: Request, @Query() q: Record<string, unknown>) {
    await this.conn.limit(r.ip || 'unknown', 'featured-combos', 60);
    return this.rooms.featuredCombos(q);
  }
  @Post('combo') async combos(
    @Req() r: Request,
    @Body() x: Record<string, unknown>,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'combo', 60);
    return this.rooms.combos(x || {});
  }
  @Post('dat-phong') async create(
    @Req() r: Request,
    @Body() x: Record<string, unknown>,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'book', 3, 600);
    return this.rooms.create(x || {}, r.headers.authorization);
  }
  @Post('app/dat-phong') async createApp(@Req() r: Request, @Body() x: Record<string, unknown>) {
    await this.conn.limit(r.ip || 'unknown', 'book-app', 3, 600);
    return this.rooms.create(x || {}, r.headers.authorization, true);
  }
  @Get('gio-hang/so-don') async cartCount(@Req() r:Request) {
    await this.conn.limit(r.ip||'unknown','cart-count',60);
    return this.rooms.cartCount(r.headers.authorization);
  }
  @Post('don-cua-toi/:ma/xac-nhan-phong')
  async confirmArrival(@Req() r: Request, @Param('ma') code: string) {
    await this.conn.limit(r.ip || 'unknown', 'booking-arrival', 30);
    return this.rooms.confirmArrival(code, r.headers.authorization);
  }
  @Patch('don-cua-toi/:ma')
  async changeOwnBooking(@Req() r: Request, @Param('ma') code: string, @Body() x: Record<string, unknown>) {
    await this.conn.limit(r.ip || 'unknown', 'booking-change', 20);
    return this.rooms.changeOwnBooking(code, x || {}, r.headers.authorization);
  }
  @Post('don-cua-toi/:ma/danh-gia')
  async review(@Req() r: Request, @Param('ma') code: string, @Body() body: Record<string, unknown>) {
    await this.conn.limit(r.ip || 'unknown','booking-review',20);
    return this.rooms.review(code,body,r.headers.authorization);
  }
  @Get('don-cua-toi/:ma/qr-thanh-toan')
  async bookingPaymentQr(@Req() r: Request, @Param('ma') code: string) {
    await this.conn.limit(r.ip || 'unknown', 'booking-payment-qr', 30);
    return this.rooms.bookingPaymentQr(code, r.headers.authorization);
  }
  @Get('don-cua-toi') async history(@Req() r: Request) {
    await this.conn.limit(r.ip || 'unknown', 'history', 60);
    return this.rooms.history(r.headers.authorization);
  }
  @Post('chat') async start(
    @Req() r: Request,
    @Body() x: Record<string, unknown>,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatstart', 10, 600);
    return this.chat.start(
      x || {},
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
  @Get('chat/noi-bo') async internalPeople(@Req() r: Request) {
    await this.conn.limit(r.ip || 'unknown', 'chat-internal-people', 30);
    return this.chat.internalPeople(r.headers.authorization);
  }
  @Get('chat/nguoi-dung') async people(
    @Req() r: Request,
    @Query('tim') q = '',
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatpeople', 20);
    return this.chat.people(q, r.headers.authorization);
  }
  @Post('chat/:id/da-doc') async read(
    @Req() r: Request,
    @Param('id') id: string,
    @Body() body: { tin_nhan_id?: string },
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatseen', 100);
    return this.chat.read(
      id,
      String(body?.tin_nhan_id || ''),
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
  @Get('chat') async list(
    @Req() r: Request,
    @Query('tim') q = '',
    @Query('bo_qua') offset = '0',
    @Query('don_gian') simple = '0',
    @Query('noi_bo') internal = '0',
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatlist', 60);
    return this.chat.list(
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
      q,
      Number(offset),
      simple === '1',
      internal === '1',
    );
  }
  @Get('chat/:id/tin-nhan') async messages(
    @Req() r: Request,
    @Param('id') id: string,
    @Query('truoc') before?: string,
    @Query('den') around?: string,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatread', 100);
    return this.chat.messages(
      id,
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
      before,
      around,
    );
  }
  @Post('chat/:id/ai') async aiMode(@Req() r:Request,@Param('id') id:string,@Body() b:Record<string,unknown>){
    await this.conn.limit(r.ip||'unknown','chat-ai-mode',30);
    return this.chat.aiMode(id,b?.che_do,r.headers.authorization,r.headers['x-guest-chat'] as string);
  }
  @Post('chat/:id/tep')
  @UseInterceptors(
    FileInterceptor('file', {
      limits: { fileSize: 20971520, files: 1, fields: 2, fieldSize: 20000 },
    }),
  )
  async upload(
    @Req() r: Request,
    @Param('id') id: string,
    @Body() x: Record<string, unknown>,
    @UploadedFile() file?: ChatFile,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatfile', 10);
    return this.chat.upload(
      id,
      x,
      file,
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
  @Get('chat/:id/tep') async files(
    @Req() r: Request,
    @Param('id') id: string,
    @Query('loai') kind = 'anh',
    @Query('tim') q = '',
    @Query('bo_qua') off = '0',
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatfiles', 60);
    return this.chat.files(
      id,
      kind,
      q,
      Number(off),
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
  @Get('chat/:id/tim') async searchChat(
    @Req() r: Request,
    @Param('id') id: string,
    @Query('tim') q = '',
    @Query('bo_qua') off = '0',
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatsearch', 60);
    return this.chat.searchMessages(
      id,
      q,
      Number(off),
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
  @Get('chat/:id/cau-tra-loi') async replies(
    @Req() r: Request,
    @Param('id') id: string,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatreplies', 60);
    return this.chat.replies(
      id,
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
  @Post('chat/:id/tin-nhan') async send(
    @Req() r: Request,
    @Param('id') id: string,
    @Body() x: Record<string, unknown>,
  ) {
    await this.conn.limit(r.ip || 'unknown', 'chatsend', 30);
    return this.chat.send(
      id,
      x || {},
      r.headers.authorization,
      r.headers['x-guest-chat'] as string,
    );
  }
}
