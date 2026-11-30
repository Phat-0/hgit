import { describe, expect, it } from 'vitest';
import { traLoiNhanh } from './tra-loi-nhanh.js';
describe('Trả lời hướng dẫn từ nội dung tin nhắn', () => {
  it('nhận diện câu hỏi có dấu về phòng trống', () => {
    expect(traLoiNhanh('Còn phòng không?')).toContain('chọn ngày và giờ');
  });
  it('không trả lời thay nhân viên về tệp hoặc giao dịch', () => {
    expect(traLoiNhanh('Xem giúp ảnh chuyển khoản')).toBeUndefined();
  });
});
