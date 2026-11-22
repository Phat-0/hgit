import { EventEmitter } from 'node:events';
import type { Server as HttpServer } from 'node:http';
import { Server } from 'socket.io';

const events = new EventEmitter();
export function baoTinMoi(id: string) {
  events.emit('tin-moi', id);
}

export function ganChatThoiGianThuc(
  http: HttpServer,
  authorize: (id: string, token: string | undefined, guest: string | undefined, ip: string) => Promise<void>,
) {
  const io = new Server(http, { path: '/api/chat-socket', transports: ['websocket'], maxHttpBufferSize: 16_384 });
  io.use((socket, next) => {
    const { hoi_thoai, token, guest } = socket.handshake.auth;
    if (typeof hoi_thoai !== 'string' || (typeof token !== 'string' && typeof guest !== 'string')) {
      next(new Error('Thiếu thông tin hội thoại'));
      return;
    }
    void authorize(hoi_thoai, typeof token === 'string' ? token : undefined,
      typeof guest === 'string' ? guest : undefined, socket.handshake.address).then(() => {
      socket.data.thread = hoi_thoai;
      next();
    }, () => next(new Error('Không có quyền truy cập hội thoại')));
  });
  io.on('connection', socket => { void socket.join(socket.data.thread); });
  const publish = (id: string) => io.to(id).emit('tin-moi');
  events.on('tin-moi', publish);
  http.once('close', () => {
    events.off('tin-moi', publish);
    io.disconnectSockets(true);
  });
  return io;
}
