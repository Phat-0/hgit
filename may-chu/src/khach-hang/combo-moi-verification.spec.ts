import { test, expect, vi } from 'vitest';
import { TrangKhachService } from './trang-khach.service.js';
import { GIO_MAC_DINH } from '../quan-tri/khung-gio.js';

const date = new Date(Date.now() + 7 * 86400000).toISOString().slice(0, 10);
const local = (time: string) =>
  new Date(date + 'T' + time + ':00+07:00').toISOString();
const row = (units: number, gift: number, price: number | null = null) => ({
  id: 'a',
  ten_combo: 'Gói',
  gia_combo: 0,
  so_gio_bao_gom: null,
  hinh_thuc_dat: 'Theo giờ',
  cach_tinh: price === null ? 'gia_phong' : 'gia_co_dinh',
  so_don_vi: units,
  so_phut_tang: gift,
  gia_co_dinh: price,
  windows: [],
});
function fixture(rows: Record<string, ReturnType<typeof row>>) {
  const service = new TrangKhachService({ id: (id: string) => id } as never);
  Object.assign(service, {
    config: async () => GIO_MAC_DINH,
    free: vi.fn(async () => true),
    price: async () => 100,
  });
  const db = {
    query: async (sql: string, params?: string[]) =>
      sql.includes('LEFT JOIN public.combo_cach_tinh_gia')
        ? { rows: [rows[params![0]]], rowCount: 1 }
        : {
            rows: [
              {
                id: 'r',
                homestay_id: 'b',
                so_gio_toi_thieu: 1,
                cho_dat_theo_gio: true,
                cho_dat_theo_ngay: true,
                gia_phu_thu_gio: 20,
              },
            ],
            rowCount: 1,
          },
  };
  return (x: Record<string, unknown>) =>
    service['prepare'](db as never, { phong_id: 'r', ...x });
}
test('hai combo giờ nối tiếp, giờ tặng kéo dài checkout', async () => {
  const prepare = fixture({ a: row(2, 60), b: row(1, 0, 50) });
  const r = await prepare({
    bat_dau: local('14:00'),
    ket_thuc: local('16:00'),
    hinh_thuc_dat: 'Theo giờ',
    combo_ids: ['a', 'b'],
  });
  expect(r.end.toISOString()).toBe(local('18:00'));
  expect(r.tong_tien).toBe(150);
});
test('combo thứ hai vượt giờ đóng cửa', async () => {
  const prepare = fixture({ a: row(2, 60), b: row(2, 0, 50) });
  await expect(
    prepare({
      bat_dau: local('18:00'),
      ket_thuc: local('20:00'),
      hinh_thuc_dat: 'Theo giờ',
      combo_ids: ['a', 'b'],
    }),
  ).rejects.toThrow('Đã tới hạn');
});
test('combo ngày ghép giờ nhận sớm và trả muộn', async () => {
  const prepare = fixture({
    a: { ...row(1, 0, 80), hinh_thuc_dat: 'Theo ngày' },
    b: row(1, 0, 20),
    c: row(2, 0, 30),
  });
  const checkout = new Date(+new Date(local('12:00')) + 86400000);
  const r = await prepare({
    bat_dau: local('14:00'),
    ket_thuc: checkout.toISOString(),
    hinh_thuc_dat: 'Theo ngày',
    combo_ids: ['a', 'b', 'c'],
    combo_vi_tri: { b: 'som', c: 'muon' },
  });
  expect(r.start.toISOString()).toBe(local('13:00'));
  expect(+r.end).toBe(+checkout + 7200000);
  expect(r.tong_tien).toBe(130);
});
