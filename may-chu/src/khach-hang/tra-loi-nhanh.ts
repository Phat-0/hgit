// Replies for common navigation questions when the conversation has no assigned staff.
// These replies use only the current message and do not call an external model.
export function traLoiNhanh(message: string): string | undefined {
  const text = message.toLocaleLowerCase('vi').normalize('NFD')
    .replace(/\p{Mark}/gu, '').replace(/đ/g, 'd').replace(/[^a-z0-9]+/g, ' ').trim();
  if (/^(?:xin chao|chao|hello|hi)(?: (?:ad|admin|shop|ban|a|chi|em))?$/.test(text)) {
    return 'HomeStay xin chào! Bạn cần xem phòng trống, giá phòng hay combo?';
  }
  if (/\b(?:phong trong|con phong|dat phong nhu the nao|cach dat phong)\b/.test(text)) {
    return 'Bạn vào mục Đặt phòng, chọn ngày và giờ nhận/trả rồi kiểm tra phòng trống và giá trước khi gửi đơn.';
  }
  if (/\b(?:xem gia phong|bang gia|gia phong bao nhieu)\b/.test(text)) {
    return 'Bạn có thể xem giá tham khảo tại mục Phòng & giá. Tổng tiền hiển thị trên form đặt phòng sau khi chọn thời gian và combo.';
  }
  if (/\b(?:xem combo|co combo nao|combo gi)\b/.test(text)) {
    return 'Bạn vào mục Combo để xem ưu đãi. Khi đặt phòng, form sẽ hiển thị những combo áp dụng cho phòng và thời gian đã chọn.';
  }
  return undefined;
}
