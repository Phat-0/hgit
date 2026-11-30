import { toDataURL } from 'qrcode';

function tlv(tag: string, value: string) {
  return tag + String(value.length).padStart(2, '0') + value;
}

function crc16(value: string) {
  let crc = 0xffff;
  for (const byte of Buffer.from(value, 'ascii')) {
    crc ^= byte << 8;
    for (let i = 0; i < 8; i++) {
      crc = ((crc << 1) ^ (crc & 0x8000 ? 0x1021 : 0)) & 0xffff;
    }
  }
  return crc.toString(16).toUpperCase().padStart(4, '0');
}

export function noiDungChuyenKhoan(tenDat: string, tenPhong: string) {
  const toAscii = (value: string) => value.normalize('NFD')
    .replace(/[\u0300-\u036f]/g, '').replace(/đ/g, 'd').replace(/Đ/g, 'D')
    .replace(/[^a-zA-Z0-9 ]/g, ' ').replace(/\s+/g, ' ').trim();
  return [toAscii(tenDat).slice(0, 12).trim(), toAscii(tenPhong).slice(0, 12).trim()].filter(Boolean).join(' ');
}

export function payloadVietQr(bank: string, account: string, amount: number, description: string) {
  const beneficiary = tlv('00', bank) + tlv('01', account);
  const bankTransfer = tlv('00', 'A000000727') + tlv('01', beneficiary) + tlv('02', 'QRIBFTTA');
  const payload = tlv('00', '01') + tlv('01', '12') + tlv('38', bankTransfer) +
    tlv('53', '704') + tlv('54', String(amount)) + tlv('58', 'VN') +
    (description ? tlv('62', tlv('08', description)) : '') + '6304';
  return payload + crc16(payload);
}

export async function maQrThanhToan(
  payment: { ngan_hang: string; so_tai_khoan: string; ten_chu_tai_khoan: string; ten_phong: string },
  name: string,
  amount: number,
) {
  if (!Number.isSafeInteger(amount) || amount <= 0) return undefined;
  const description = noiDungChuyenKhoan(name, payment.ten_phong);
  return {
    anh_png: await toDataURL(payloadVietQr(payment.ngan_hang, payment.so_tai_khoan, amount, description), { width: 280, margin: 4 }),
    ngan_hang: payment.ngan_hang,
    so_tien: amount,
    ten_chu_tai_khoan: payment.ten_chu_tai_khoan,
    so_tai_khoan: payment.so_tai_khoan,
    noi_dung: description,
  };
}
