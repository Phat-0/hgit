import { docGioPhuThu, tinhTienPhuThu } from '../khach-hang/phu-thu-khach.js';
import { docSoLuongCombo } from '../khach-hang/so-luong-combo.js';
import { docChiTietDon } from './chi-tiet-don.sql.js';
import { traVoucher, luuVoucher } from './voucher.sql.js';
import { TRANG_THAI_PHONG } from './trang-thai-phong.sql.js';
import { soTienDaGhiNhan } from './thanh-toan-don.js';
import { COMBO_THEO_PHONG } from './combo.input.js';
import {
  BadRequestException,
  ConflictException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { Client } from 'pg';
import { QuanTriService } from './quan-tri.service.js';
import {
  kiemTraCauHinhGio,
  kiemTraThoiGianDat,
  type HinhThucDat,
} from './khung-gio.js';
const UUID =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[1-8][0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$/i;
@Injectable()
export class DonLichService {
  constructor(private readonly admin: QuanTriService) {}
  private async db() {
    const c = new Client({
      connectionString: process.env.DATABASE_URL,
      ssl: { rejectUnauthorized: true },
      connectionTimeoutMillis: 5000,
      query_timeout: 8000,
    });
    await c.connect();
    return c;
  }
  private id(value: string) {
    if (!UUID.test(value))
      throw new BadRequestException('Mã đơn hoặc phòng không hợp lệ');
  }
  private failure(e: unknown): never {
    const code = (e as { code?: string }).code;
    if (code === '23514')
      throw new BadRequestException(
        'Giá hoặc thông tin đơn không thỏa điều kiện dữ liệu',
      );
    if (['23P01', 'P0001', '40P01'].includes(code || ''))
      throw new ConflictException(
        'Phòng có lịch trùng, chưa cách đơn khác đủ 30 phút hoặc đang được cập nhật. Hãy chọn thời gian khác',
      );
    throw e;
  }
  async detail(uid: string, id: string) {
    await this.admin.kiemTraTrang(uid, 'lich|dat-phong|danh-gia|bao-cao');
    this.id(id);
    const c = await this.db();
    try {
      const result = await c.query(
        `SELECT d.*,xn.nguoi_xac_nhan_id,xn.xac_nhan_luc,COALESCE(xn.can_xac_nhan_lai,false) AS can_xac_nhan_lai,p.ten_phong,p.ma_phong,h.ten_homestay,
    COALESCE(NULLIF(NULLIF(btrim(d.ten_don),d.ma_dat_phong),''),NULLIF(btrim(n.ho_ten),''),'Chưa có tên khách') AS ten_khach,
    COALESCE(d.so_dien_thoai_dat,n.so_dien_thoai) AS so_dien_thoai,
    co.ten_combo,(SELECT k.ma_khuyen_mai FROM public.su_dung_khuyen_mai v JOIN public.khuyen_mai k ON k.id=v.khuyen_mai_id WHERE v.dat_phong_id=d.id LIMIT 1) AS ma_voucher FROM public.dat_phong d JOIN public.phong p ON p.id=d.phong_id
    JOIN public.homestay h ON h.id=d.homestay_id LEFT JOIN public.nguoi_dung n ON n.id=d.nguoi_dung_id
    LEFT JOIN public.combo co ON co.id=d.combo_id LEFT JOIN public.xac_nhan_dat_phong xn ON xn.dat_phong_id=d.id WHERE d.id=$1`,
        [id],
      );
      if (!result.rowCount) throw new NotFoundException('Không tìm thấy đơn');
      const history = await c.query(
        `SELECT j.id,j.ngay_tao,j.du_lieu_cu||jsonb_build_object('ten_phong',COALESCE(j.du_lieu_cu->>'ten_phong',p.ten_phong)) AS du_lieu_cu,j.du_lieu_moi||jsonb_build_object('ten_phong',COALESCE(j.du_lieu_moi->>'ten_phong',q.ten_phong)) AS du_lieu_moi FROM public.nhat_ky_don_dat_phong j LEFT JOIN public.phong p ON p.id::text=j.du_lieu_cu->>'phong_id' LEFT JOIN public.phong q ON q.id::text=j.du_lieu_moi->>'phong_id' WHERE j.dat_phong_id=$1 AND j.hanh_dong='sua_tu_lich' AND (j.du_lieu_cu->>'phong_id' IS DISTINCT FROM j.du_lieu_moi->>'phong_id' OR (j.du_lieu_cu->>'nhan_phong_luc')::timestamptz IS DISTINCT FROM (j.du_lieu_moi->>'nhan_phong_luc')::timestamptz OR (j.du_lieu_cu->>'tra_phong_luc')::timestamptz IS DISTINCT FROM (j.du_lieu_moi->>'tra_phong_luc')::timestamptz) ORDER BY j.ngay_tao DESC,j.id DESC LIMIT 20`,
        [id],
      );
      const d = await docChiTietDon(c, result.rows[0]);
      const saved = Array.isArray(d.cau_hinh_gia_chot?.combo_da_chon)
        ? d.cau_hinh_gia_chot.combo_da_chon
        : [];
      const ids = Array.isArray(d.cau_hinh_gia_chot?.combo_ids)
        ? d.cau_hinh_gia_chot.combo_ids
        : d.combo_id
          ? [d.combo_id]
          : [];
      const combos = saved.length
        ? saved
        : (
            await c.query(
              'SELECT id,ten_combo,gia_combo,so_gio_bao_gom FROM public.combo WHERE id=ANY($1::uuid[])',
              [ids],
            )
          ).rows;
      return { ...d, combo_da_chon: combos, thay_doi: history.rows };
    } finally {
      await c.end();
    }
  }
  async edit(uid: string, id: string, body: unknown) {
    await this.admin.kiemTraTrang(uid, 'lich|dat-phong');
    this.id(id);
    if (!body || typeof body !== 'object' || Array.isArray(body))
      throw new BadRequestException('Dữ liệu đơn không hợp lệ');
    const x = body as Record<string, unknown>,
      allowed = [
        'ma_voucher',
        'ten_khach',
        'ten_don',
        'phong_id',
        'hinh_thuc_dat',
        'nhan_phong_luc',
        'tra_phong_luc',
        'so_khach',
        'tien_phong',
        'so_dien_thoai',
        'ghi_chu',
        'combo_id',
        'combo_so_luong',
        'gio_nhan_som',
        'gio_tra_muon',
        'trang_thai_sua',
        'ly_do_sua_trang_thai',
        'trang_thai_thanh_toan',
        'tien_da_thanh_toan',
      ];
    if (Object.keys(x).some((k) => !allowed.includes(k)))
      throw new BadRequestException('Trường dữ liệu không được phép');
    const guestName = x.ten_khach ?? x.ten_don;
    const name = typeof guestName === 'string' ? guestName.trim() : '',
      room = String(x.phong_id || ''),
      kind = String(x.hinh_thuc_dat || '') as HinhThucDat;
    this.id(room);
    if (!name || name.length > 150)
      throw new BadRequestException(
        'Tên khách hàng phải có từ 1 đến 150 ký tự',
      );
    if (!['Theo giờ', 'Theo ngày', 'Theo đêm'].includes(kind))
      throw new BadRequestException('Hình thức đặt không hợp lệ');
    const start = new Date(String(x.nhan_phong_luc || '')),
      end = new Date(String(x.tra_phong_luc || '')),
      guests = Number(x.so_khach),
      amount = Number(x.tien_phong);
    const phone = String(x.so_dien_thoai || '').replace(/[\s().-]/g, ''),
      note = String(x.ghi_chu || '').trim();
    if (!/^\+?[0-9]{9,15}$/.test(phone))
      throw new BadRequestException('Số điện thoại phải có 9–15 chữ số');
    if (note.length > 2000)
      throw new BadRequestException('Ghi chú tối đa 2.000 ký tự');
    if (
      !Number.isFinite(start.getTime()) ||
      !Number.isFinite(end.getTime()) ||
      start >= end ||
      end.getTime() - start.getTime() > 31 * 86400000
    )
      throw new BadRequestException(
        'Khoảng thời gian không hợp lệ hoặc dài quá 31 ngày',
      );
    if (
      !Number.isSafeInteger(amount) ||
      amount < 0 ||
      amount > 1e12 ||
      !Number.isInteger(guests) ||
      guests < 1 ||
      guests > 100
    )
      throw new BadRequestException('Giá phòng hoặc số khách không hợp lệ');
    const c = await this.db();
    try {
      await c.query('BEGIN');
      const old = await c.query(
        'SELECT * FROM public.dat_phong WHERE id=$1 FOR UPDATE',
        [id],
      );
      if (!old.rowCount) throw new NotFoundException('Không tìm thấy đơn');
      const d = await docChiTietDon(c, old.rows[0]);
      if (
        ![
          'Chờ thanh toán',
          'Chờ xác nhận',
          'Đã xác nhận',
          'Đã nhận phòng',
          'Đã trả phòng',
          'Không nhận phòng',
        ].includes(d.trang_thai)
      )
        throw new ConflictException('Không sửa đơn đã hủy hoặc hết hạn');
      const target =
          x.trang_thai_sua === undefined
            ? d.trang_thai
            : String(x.trang_thai_sua),
        correction = target !== d.trang_thai;
      const reason = String(x.ly_do_sua_trang_thai || '').trim();
      if (
        ![
          'Chờ thanh toán',
          'Chờ xác nhận',
          'Đã xác nhận',
          'Đã nhận phòng',
          'Đã trả phòng',
          'Không nhận phòng',
        ].includes(target) ||
        (correction && (!reason || reason.length > 500))
      )
        throw new BadRequestException(
          'Đổi lại trạng thái cần lý do từ 1 đến 500 ký tự',
        );
      if (target === 'Chờ thanh toán' && !d.het_han_giu_cho)
        throw new BadRequestException(
          'Không thể đổi về Chờ thanh toán khi đơn không có hạn giữ chỗ',
        );
      const oldEarly = Number(d.cau_hinh_gia_chot?.gio_nhan_som ?? 0),
        oldLate = Number(d.cau_hinh_gia_chot?.gio_tra_muon ?? 0);
      const extra = docGioPhuThu(
        {
          gio_nhan_som:
            x.gio_nhan_som ?? (kind === d.hinh_thuc_dat ? oldEarly : 0),
          gio_tra_muon:
            x.gio_tra_muon ?? (kind === d.hinh_thuc_dat ? oldLate : 0),
        },
        kind,
        start,
        end,
      );
      const changedSchedule =
        room !== d.phong_id ||
        kind !== d.hinh_thuc_dat ||
        start.getTime() !== new Date(d.nhan_phong_luc).getTime() ||
        end.getTime() !== new Date(d.tra_phong_luc).getTime() ||
        extra.early !== oldEarly ||
        extra.late !== oldLate;
      if (changedSchedule && start.getTime() < Date.now() - 60000)
        throw new BadRequestException(
          'Không chuyển đơn sang giờ nhận phòng đã qua',
        );
      const rooms = await c.query(
        'SELECT p.*,' +
          TRANG_THAI_PHONG +
          ' AS trang_thai_hien_thi,l.suc_chua,h.trang_thai AS trang_thai_chi_nhanh FROM public.phong_co_cau_hinh p JOIN public.loai_phong l ON l.id=p.loai_phong_id JOIN public.homestay h ON h.id=p.homestay_id WHERE p.id=$1 FOR UPDATE OF p',
        [room],
      );
      if (!rooms.rowCount)
        throw new BadRequestException('Không tìm thấy phòng');
      const p = rooms.rows[0];
      if (guests > p.suc_chua)
        throw new BadRequestException('Số khách vượt sức chứa phòng');
      let savedHours = d.cau_hinh_gia_chot?.khung_gio;
      if (changedSchedule) {
        if ((p.trang_thai_hien_thi || p.trang_thai_van_hanh) !== 'Trống')
          throw new ConflictException(
            'Chỉ chuyển lịch đặt sang phòng đang trống',
          );
        const flag =
          kind === 'Theo giờ'
            ? 'cho_dat_theo_gio'
            : kind === 'Theo ngày'
              ? 'cho_dat_theo_ngay'
              : 'cho_dat_theo_dem';
        if (
          !p[flag] ||
          p.trang_thai_chi_nhanh !== 'Đang hoạt động' ||
          ['Bảo trì', 'Bị khóa'].includes(p.trang_thai_van_hanh)
        )
          throw new BadRequestException(
            'Phòng không nhận đặt theo hình thức này',
          );
        const config = await c.query(
          'SELECT khung_gio FROM public.cau_hinh_gio_dat_phong WHERE id=1 FOR SHARE',
        );
        savedHours = kiemTraCauHinhGio(config.rows[0]?.khung_gio);
        kiemTraThoiGianDat(
          kind,
          extra.coreStart,
          extra.coreEnd,
          savedHours,
          Number(p.so_gio_toi_thieu),
        );
      }
      const comboId = x.combo_id === undefined ? d.combo_id : x.combo_id;
      const quantity = docSoLuongCombo(
        x.combo_so_luong,
        comboId ? [String(comboId)] : [],
      )[String(comboId)];
      const previousCombo = d.combo_da_chon.find(
        (item: { id: string }) => item.id === comboId,
      );
      let selectedCombo = previousCombo;
      if (
        comboId &&
        (changedSchedule ||
          comboId !== d.combo_id ||
          (x.combo_so_luong !== undefined && !previousCombo))
      ) {
        this.id(String(comboId));
        const combo = await c.query(
          COMBO_THEO_PHONG.replace(
            'SELECT co.id',
            'SELECT co.id,co.ten_combo,co.gia_combo,co.so_gio_bao_gom',
          ) +
            " AND co.trang_thai='Đang bán' AND (co.bat_dau IS NULL OR co.bat_dau<=$4) AND (co.ket_thuc IS NULL OR co.ket_thuc>=$5) AND (co.so_gio_bao_gom IS NULL OR $6='Theo giờ') FOR SHARE OF co",
          [
            comboId,
            p.homestay_id,
            room,
            start.toISOString(),
            end.toISOString(),
            kind,
          ],
        );
        if (!combo.rowCount)
          throw new BadRequestException(
            'Combo của đơn không áp dụng cho phòng hoặc thời gian mới',
          );
        selectedCombo = previousCombo ?? combo.rows[0];
      }
      if (selectedCombo && x.combo_so_luong !== undefined) {
        if (selectedCombo.so_gio_bao_gom != null && quantity !== 1)
          throw new BadRequestException('Combo giờ chỉ được chọn một gói');
        selectedCombo = { ...selectedCombo, so_luong: quantity };
      }
      const storedComboIds = Array.isArray(d.cau_hinh_gia_chot?.combo_ids)
        ? d.cau_hinh_gia_chot.combo_ids
        : [];
      if (changedSchedule && comboId === d.combo_id)
        for (const extraId of storedComboIds.filter(
          (v: unknown) => typeof v === 'string' && v !== comboId,
        )) {
          this.id(extraId);
          const valid = await c.query(
            COMBO_THEO_PHONG +
              " AND co.trang_thai='Đang bán' AND (co.bat_dau IS NULL OR co.bat_dau<=$4) AND (co.ket_thuc IS NULL OR co.ket_thuc>=$5) AND (co.so_gio_bao_gom IS NULL OR $6='Theo giờ') FOR SHARE OF co",
            [
              extraId,
              p.homestay_id,
              room,
              start.toISOString(),
              end.toISOString(),
              kind,
            ],
          );
          if (!valid.rowCount)
            throw new BadRequestException(
              'Một combo dịch vụ của đơn không áp dụng cho lịch mới',
            );
        }
      const oldVoucher = (
        await c.query(
          'SELECT k.ma_khuyen_mai FROM public.su_dung_khuyen_mai s JOIN public.khuyen_mai k ON k.id=s.khuyen_mai_id WHERE s.dat_phong_id=$1',
          [id],
        )
      ).rows[0];
      const voucherChanged =
        x.ma_voucher !== undefined ||
        (!!oldVoucher &&
          (room !== d.phong_id || amount !== Number(d.tien_phong)));
      const voucher = voucherChanged
        ? await traVoucher(
            c,
            x.ma_voucher === undefined
              ? oldVoucher?.ma_khuyen_mai
              : x.ma_voucher,
            p.homestay_id,
            amount,
            id,
            true,
          )
        : undefined;
      if (voucherChanged) d.tien_giam = voucher?.tien_giam || 0;
      const payment =
        x.trang_thai_thanh_toan === undefined
          ? d.trang_thai_thanh_toan
          : String(x.trang_thai_thanh_toan);
      const received =
        x.tien_da_thanh_toan === undefined &&
        x.trang_thai_thanh_toan === undefined
          ? Number(d.tien_da_thanh_toan)
          : soTienDaGhiNhan(
              payment,
              x.tien_da_thanh_toan,
              amount - Number(d.tien_giam),
            );
      if (
        x.trang_thai_thanh_toan === undefined &&
        x.tien_da_thanh_toan === undefined &&
        payment === 'Đủ' &&
        received !== amount - Number(d.tien_giam)
      )
        throw new ConflictException(
          'Tổng tiền thay đổi; hãy kiểm tra và cập nhật lại trạng thái thanh toán trong form sửa',
        );
      const paid = await c.query(
        "SELECT COALESCE(sum(so_tien),0) AS tong FROM public.thanh_toan WHERE dat_phong_id=$1 AND trang_thai='Đã xác nhận'",
        [id],
      );
      if (
        amount - Number(d.tien_giam) <
        Math.max(received, Number(paid.rows[0]?.tong || 0))
      )
        throw new ConflictException(
          'Tổng tiền mới thấp hơn tiền đã thu; cần xử lý thanh toán trước',
        );
      if (received < Number(paid.rows[0]?.tong || 0))
        throw new ConflictException(
          'Không thể giảm tiền đã ghi nhận dưới giao dịch thực thu; xử lý hoàn tiền trước',
        );
      const oldRoom = await c.query(
        'SELECT ten_phong FROM public.phong WHERE id=$1',
        [d.phong_id],
      );
      const snapshot = {
        ...d.cau_hinh_gia_chot,
        tien_phong_chot: amount,
        nguoi_sua_id: uid,
        gia_moi_gio: p.gia_moi_gio,
        gia_moi_ngay: p.gia_moi_ngay,
        gia_moi_dem: p.gia_moi_dem,
        so_gio_toi_thieu: p.so_gio_toi_thieu,
        gia_phu_thu_gio: p.gia_phu_thu_gio,
        khung_gio: savedHours,
        ...(changedSchedule
          ? {
              gio_nhan_som: extra.early,
              gio_tra_muon: extra.late,
              tien_phu_thu: tinhTienPhuThu(
                extra.early,
                extra.late,
                p.gia_phu_thu_gio,
              ),
            }
          : {}),
      };
      if (comboId !== d.combo_id) {
        snapshot.combo_ids = comboId ? [comboId] : [];
        snapshot.combo_da_chon = selectedCombo
          ? [{ ...selectedCombo, so_luong: quantity }]
          : [];
      } else if (selectedCombo && x.combo_so_luong !== undefined) {
        snapshot.combo_da_chon = d.combo_da_chon.some(
          (item: { id: string }) => item.id === comboId,
        )
          ? d.combo_da_chon.map((item: { id: string }) =>
              item.id === comboId ? selectedCombo : item,
            )
          : [...d.combo_da_chon, selectedCombo];
      }
      const values = [id, name, guests, amount, phone, note, JSON.stringify(snapshot), comboId || null];
      const schedule = changedSchedule
        ? ',phong_id=$9,homestay_id=$10,hinh_thuc_dat=$11,nhan_phong_luc=$12,tra_phong_luc=$13'
        : '';
      if (changedSchedule) values.push(room, p.homestay_id, kind, start.toISOString(), end.toISOString());
      await c.query(
        `UPDATE public.dat_phong SET ten_don=$2,so_khach=$3,tien_phong=$4,so_dien_thoai_dat=$5,
        ghi_chu=$6,cau_hinh_gia_chot=$7::jsonb,combo_id=$8,ngay_cap_nhat=now()${schedule}
        WHERE id=$1`,
        values,
      );
      if (correction) {
        await c.query(
          `UPDATE public.dat_phong SET trang_thai=$2,trang_thai_thanh_toan=$3,tien_da_thanh_toan=$4,
          da_nhan_phong_luc=CASE WHEN $2 IN ('Đã nhận phòng','Đã trả phòng')
            THEN COALESCE(da_nhan_phong_luc,now()) ELSE NULL END,
          da_tra_phong_luc=CASE WHEN $2='Đã trả phòng'
            THEN COALESCE(da_tra_phong_luc,now()) ELSE NULL END WHERE id=$1`,
          [id, target, payment, received],
        );
      } else if (x.trang_thai_thanh_toan !== undefined || x.tien_da_thanh_toan !== undefined) {
        await c.query(
          'UPDATE public.dat_phong SET trang_thai_thanh_toan=$2,tien_da_thanh_toan=$3 WHERE id=$1',
          [id, payment, received],
        );
      }
      if (voucherChanged) await luuVoucher(c, id, voucher || null);
      await c.query(
        'INSERT INTO public.nhat_ky_don_dat_phong(dat_phong_id,nguoi_thuc_hien_id,hanh_dong,du_lieu_cu,du_lieu_moi) VALUES($1,$2,$3,$4::jsonb,$5::jsonb)',
        [
          id,
          uid,
          'sua_tu_lich',
          JSON.stringify({
            ten_khach: d.ten_don,
            ten_phong: oldRoom.rows[0]?.ten_phong,
            phong_id: d.phong_id,
            nhan_phong_luc: d.nhan_phong_luc,
            tra_phong_luc: d.tra_phong_luc,
            tien_phong: d.tien_phong,
            trang_thai: d.trang_thai,
            trang_thai_thanh_toan: d.trang_thai_thanh_toan,
            tien_da_thanh_toan: d.tien_da_thanh_toan,
          }),
          JSON.stringify({ ...x, ten_phong: p.ten_phong }),
        ],
      );
      await c.query('COMMIT');
      return { ok: true };
    } catch (e) {
      await c.query('ROLLBACK');
      this.failure(e);
    } finally {
      await c.end();
    }
  }
  async remove(uid: string, id: string) {
    await this.admin.kiemTraTrang(uid, 'lich|dat-phong');
    this.id(id);
    const c = await this.db();
    try {
      await c.query('BEGIN');
      const r = await c.query(
        'SELECT trang_thai FROM public.dat_phong WHERE id=$1 FOR UPDATE',
        [id],
      );
      if (!r.rowCount) throw new NotFoundException('Không tìm thấy đơn');
      const state = r.rows[0].trang_thai;
      if (!['Chờ thanh toán', 'Chờ xác nhận', 'Đã xác nhận'].includes(state))
        throw new ConflictException(
          'Không xóa khỏi lịch đơn đã nhận/trả phòng hoặc đã hủy',
        );
      await c.query(
        "UPDATE public.dat_phong SET trang_thai='Đã hủy',ngay_cap_nhat=now() WHERE id=$1",
        [id],
      );
      await c.query(
        'UPDATE public.xac_nhan_dat_phong SET can_xac_nhan_lai=false WHERE dat_phong_id=$1',
        [id],
      );
      await c.query(
        'INSERT INTO public.nhat_ky_don_dat_phong(dat_phong_id,nguoi_thuc_hien_id,hanh_dong,du_lieu_cu,du_lieu_moi) VALUES($1,$2,$3,$4::jsonb,$5::jsonb)',
        [
          id,
          uid,
          'xoa_khoi_lich',
          JSON.stringify({ trang_thai: state }),
          JSON.stringify({ trang_thai: 'Đã hủy' }),
        ],
      );
      await c.query('COMMIT');
      return { ok: true, trang_thai: 'Đã hủy' };
    } catch (e) {
      await c.query('ROLLBACK');
      this.failure(e);
    } finally {
      await c.end();
    }
  }
}
