import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../dung_chung/api.dart';
import '../../dung_chung/gio_nua_tieng.dart';

class SuaDon extends StatefulWidget {
  const SuaDon({
    super.key,
    required this.api,
    this.order,
    this.room,
    this.initialStart,
    this.initialEnd,
    this.calendar,
  });
  final Api api;
  final Json? order, room, calendar;
  final DateTime? initialStart, initialEnd;

  @override
  State<SuaDon> createState() => _SuaDonState();
}

class _SuaDonState extends State<SuaDon> {
  static const route = '/lich-phong/don-dat-phong';
  static const kinds = {'Theo giờ': 'gio', 'Theo ngày': 'ngay', 'Theo đêm': 'dem'};
  late final options = widget.api.request('$route/tuy-chon', admin: true);
  late final name = TextEditingController(text: label(widget.order ?? {}, 'ten_khach'));
  late final phone = TextEditingController(text: label(widget.order ?? {}, 'so_dien_thoai'));
  late final guests = TextEditingController(text: label(widget.order ?? {}, 'so_khach', '1'));
  late final price = TextEditingController(
    text: formatPrice(num.tryParse(label(widget.order ?? {}, 'tien_phong', '0'))?.toInt() ?? 0),
  );
  late final note = TextEditingController(text: label(widget.order ?? {}, 'ghi_chu'));
  late String? roomId = (widget.order?['phong_id'] ?? widget.room?['id']) as String?;
  late String kind = label(
    widget.order ?? {},
    'hinh_thuc_dat',
    widget.initialEnd == null ? 'Theo giờ' : 'Theo ngày',
  );
  late DateTime start =
      fromServer(widget.order?['nhan_phong_luc'])?.add(Duration(hours: earlyHours)) ??
      widget.initialStart ??
      nextSlot(vnNow());
  late DateTime end =
      fromServer(widget.order?['tra_phong_luc'])?.subtract(Duration(hours: lateHours)) ??
      widget.initialEnd ??
      start.add(const Duration(hours: 2));
  final key = const Uuid().v4();
  bool busy = false;
  String? error;
  bool locked = false;
  bool comboTab = false;
  final reason = TextEditingController(text: 'Khóa lịch');
  final paid = TextEditingController(text: '0');
  String roomState = 'Bị khóa', payment = 'Chưa thanh toán';
  late int earlyHours = bookingExtra('gio_nhan_som');
  late int lateHours = bookingExtra('gio_tra_muon');
  String? branchId, comboId;
  String? checkedSlot;
  Future<dynamic>? slotCheck;
  String voucher = '';
  bool fixedPrice = false;

  int bookingExtra(String key) {
    final snapshot = widget.order?['cau_hinh_gia_chot'];
    return snapshot is Map ? int.tryParse('${snapshot[key]}') ?? 0 : 0;
  }

  bool get hasSurcharge => !locked && kind != 'Theo giờ';
  DateTime get actualStart => hasSurcharge ? start.subtract(Duration(hours: earlyHours)) : start;
  DateTime get actualEnd => hasSurcharge ? end.add(Duration(hours: lateHours)) : end;

  static DateTime nextSlot(DateTime value) =>
      DateTime.utc(value.year, value.month, value.day, value.hour, (value.minute / 30).ceil() * 30);
  int? priceValue(String value) => int.tryParse(value.replaceAll('.', ''));
  String formatPrice(int value) => NumberFormat.decimalPattern('vi_VN').format(value);

  static DateTime vnNow() => DateTime.now().toUtc().add(const Duration(hours: 7));
  static DateTime? fromServer(dynamic value) =>
      DateTime.tryParse('$value')?.toUtc().add(const Duration(hours: 7));
  static DateTime toServer(DateTime value) => DateTime.utc(
    value.year,
    value.month,
    value.day,
    value.hour,
    value.minute,
  ).subtract(const Duration(hours: 7));

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    guests.dispose();
    price.dispose();
    note.dispose();
    reason.dispose();
    paid.dispose();
    super.dispose();
  }

  DateTime get selectedLastDay {
    final crossesMidnight = kind != 'Theo giờ' &&
        end.hour * 60 + end.minute <= start.hour * 60 + start.minute;
    return DateUtils.dateOnly(crossesMidnight ? end.subtract(const Duration(days: 1)) : end);
  }

  List<DateTime> bookingSlots(dynamic config, int minimum, bool first) {
    if (!locked && config is! Map) return [];
    return mocGioDatPhong(
      config: locked ? const {'gio_tu': '00:00', 'gio_den': '00:00'} : config as Map,
      start: start,
      end: end,
      first: first,
      minimum: locked ? 1 : minimum,
      notBefore: widget.order == null && !locked ? vnNow() : null,
    );
  }

  void alignHourlySlots(dynamic config, int minimum) {
    final starts = bookingSlots(config, minimum, true);
    if (starts.isNotEmpty && !starts.contains(start)) start = starts.first;
    final finishes = bookingSlots(config, minimum, false);
    if (finishes.isNotEmpty && !finishes.contains(end)) end = finishes.first;
  }

  Future<void> pickDates(dynamic config, int minimum) async {
    DateTime? first;
    final dates = await showDialog<DateTimeRange>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => Dialog(
          child: SizedBox(
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SizedBox(height: 16),
                  Text(first == null
                      ? 'Chọn ngày bắt đầu'
                      : 'Đã chọn ${DateFormat('dd/MM/yyyy').format(first!)}. Chọn ngày cuối.'),
                  CalendarDatePicker(
                    initialDate: DateUtils.dateOnly(start),
                    firstDate: DateTime(2020),
                    lastDate: DateTime(2040),
                    onDateChanged: (date) {
                      final selected = first;
                      if (selected == null) {
                        update(() => first = date);
                      } else {
                        Navigator.pop(context, DateTimeRange(
                          start: date.isBefore(selected) ? date : selected,
                          end: date.isBefore(selected) ? selected : date,
                        ));
                      }
                    },
                  ),
                  if (first != null)
                    TextButton(
                      onPressed: () => Navigator.pop(context, DateTimeRange(start: first!, end: first!)),
                      child: const Text('Chỉ chọn ngày này'),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    if (!mounted || dates == null) return;
    setState(() {
      fixedPrice = false;
      start = DateTime.utc(
        dates.start.year, dates.start.month, dates.start.day, start.hour, start.minute,
      );
      end = DateTime.utc(dates.end.year, dates.end.month, dates.end.day, end.hour, end.minute);
      if (!locked && kind != 'Theo giờ') {
        updateKind(kind, config);
      } else {
        alignHourlySlots(config, minimum);
      }
    });
  }

  void updateKind(String value, dynamic config) {
    final prefix = value == 'Theo ngày' ? 'ngay' : 'dem';
    if (value != 'Theo giờ' && config is Map) {
      DateTime at(DateTime date, String key, int fallback) {
        final clock = '${config[key] ?? ''}'.split(':');
        return DateTime.utc(
          date.year,
          date.month,
          date.day,
          int.tryParse(clock.first) ?? fallback,
          int.tryParse(clock.last) ?? 0,
        );
      }

      start = at(start, '${prefix}_tu', value == 'Theo ngày' ? 14 : 20);
      end = at(end, '${prefix}_den', value == 'Theo ngày' ? 12 : 8);
      if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
    }
    kind = value;
    fixedPrice = false;
  }

  int estimate(Json room, dynamic config, Json combo) {
    if (!end.isAfter(start)) return 0;
    final duration = end.difference(start).inMinutes / 60;
    final extra = num.tryParse(label(room, 'gia_phu_thu_gio')) ?? 0;
    final comboPrice = num.tryParse(label(combo, 'gia_combo')) ?? 0;
    final included = int.tryParse(label(combo, 'so_gio_bao_gom'));
    if (kind == 'Theo giờ') {
      final minimum = (int.tryParse(label(room, 'so_gio_toi_thieu')) ?? 1).clamp(1, 9999);
      final rate = num.tryParse(label(room, 'gia_moi_gio')) ?? 0;
      return ((included == null ? rate + comboPrice : comboPrice) +
              (duration.ceil() - (included ?? minimum)).clamp(0, double.infinity) * extra)
          .round();
    }
    final prefix = kind == 'Theo ngày' ? 'ngay' : 'dem';
    double clock(String key, double fallback) {
      final parts = (config is Map ? '${config[key] ?? ''}' : '').split(':');
      return parts.length == 2
          ? (int.tryParse(parts.first) ?? 0).toDouble() + (int.tryParse(parts.last) ?? 0) / 60
          : fallback;
    }

    final window =
        (clock('${prefix}_den', prefix == 'ngay' ? 12 : 8) -
            clock('${prefix}_tu', prefix == 'ngay' ? 14 : 20) +
            24) %
        24;
    final blocks = (duration / 24).ceil();
    final rate =
        num.tryParse(label(room, kind == 'Theo ngày' ? 'gia_moi_ngay' : 'gia_moi_dem')) ?? 0;
    final surcharge =
        (duration - (blocks - 1) * 24 - (window == 0 ? 24 : window))
            .clamp(0, double.infinity)
            .ceil() *
        extra;
    return (blocks * rate +
            surcharge +
            comboPrice +
            (hasSurcharge ? (earlyHours + lateHours) * extra : 0))
        .round();
  }

  Future<void> lookupGuest() async {
    final number = phone.text.trim();
    if (!RegExp(r'^\+?[0-9]{9,15}$').hasMatch(number)) {
      setState(() => error = 'Nhập số điện thoại hợp lệ trước khi tìm khách.');
      return;
    }
    try {
      final result = await widget.api.request(
        '/lich-phong/khach-theo-sdt?so_dien_thoai=${Uri.encodeQueryComponent(number)}',
        admin: true,
      );
      if (!mounted || number != phone.text.trim()) return;
      setState(() {
        if (result is Map && result['found'] == true && result['guest'] is Map) {
          name.text = label(Map<String, dynamic>.from(result['guest']), 'ho_ten');
          error = null;
        } else {
          error = 'Số điện thoại chưa có tài khoản.';
        }
      });
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    }
  }

  Future<void> saveLock(int amount) async {
    await widget.api.request(
      '/lich-phong/khoa',
      admin: true,
      method: 'POST',
      body: {
        'phong_id': roomId,
        'bat_dau': toServer(start).toIso8601String(),
        'ket_thuc': toServer(end).toIso8601String(),
        'loai_khoa': kind == 'Theo đêm' ? 'qua-dem' : kinds[kind],
        'co_dinh': kind == 'Theo ngày',
        'ly_do': reason.text.trim(),
        'ten_khach': name.text.trim(),
        'so_dien_thoai': phone.text.trim(),
        'ghi_chu': note.text.trim(),
        'gia_ghi_nhan': amount,
        'trang_thai_phong': roomState,
        'trang_thai_thanh_toan': payment,
      },
    );
  }

  Future<void> save() async {
    if (busy) return;
    final count = int.tryParse(guests.text);
    final amount = priceValue(price.text);
    final validPhone = RegExp(r'^\+?[0-9]{9,15}$').hasMatch(phone.text.trim());
    final validDetails = locked
        ? reason.text.trim().isNotEmpty && (phone.text.trim().isEmpty || validPhone)
        : name.text.trim().isNotEmpty && validPhone && count != null && count > 0;
    if (!validDetails ||
        roomId == null ||
        kinds[kind] == null ||
        amount == null ||
        amount < 0 ||
        !end.isAfter(start)) {
      setState(() => error = 'Kiểm tra phòng, thông tin khách, giá và giờ nhận/trả.');
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final order = widget.order;
      if (locked) {
        await saveLock(amount);
        if (mounted) Navigator.pop(context, true);
        return;
      }
      final query = Uri(
        queryParameters: {
          'phong_id': roomId!,
          'bat_dau': toServer(actualStart).toIso8601String(),
          'ket_thuc': toServer(actualEnd).toIso8601String(),
          if (order != null) 'don_id': '${order['id']}',
        },
      ).query;
      final available = await widget.api.request(
        '/lich-phong/kiem-tra-khung-gio?$query',
        admin: true,
      );
      if (available is Map && available['kha_dung'] == false) {
        if (mounted)
          setState(() => error = 'Giờ không khả dụng. Hãy chọn lại phòng hoặc thời gian.');
        return;
      }
      await widget.api.request(
        order == null ? route : '$route/${order['id']}',
        admin: true,
        method: order == null ? 'POST' : 'PUT',
        body: {
          'phong_id': roomId,
          'hinh_thuc_dat': kind,
          'ten_khach': name.text.trim(),
          'so_dien_thoai': phone.text.trim(),
          'nhan_phong_luc': toServer(actualStart).toIso8601String(),
          'tra_phong_luc': toServer(actualEnd).toIso8601String(),
          'gio_nhan_som': hasSurcharge ? earlyHours : 0,
          'gio_tra_muon': hasSurcharge ? lateHours : 0,
          'so_khach': count,
          'tien_phong': amount,
          'ghi_chu': note.text.trim(),
          if (order == null) ...{
            'khoa_yeu_cau': key,
            'trang_thai_thanh_toan': payment,
            if (payment == 'Cọc') 'tien_da_thanh_toan': int.tryParse(paid.text) ?? 0,
            if (comboId != null) 'combo_id': comboId,
            if (voucher.trim().isNotEmpty) 'ma_voucher': voucher.trim(),
          },
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) setState(() => error = '$e');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final popup = widget.calendar != null;
    final content = FutureBuilder<dynamic>(
      future: options,
      builder: (context, snapshot) {
        final data = snapshot.data;
        if (snapshot.hasError && !popup) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData && !popup) return const Center(child: CircularProgressIndicator());
        final rooms = <dynamic, Json>{
          for (final room in rows(widget.calendar?['phong'])) room['id']: room,
          for (final room in rows(data is Map ? data['rooms'] : null)) room['id']: room,
          if (widget.room != null &&
              !rows(widget.calendar?['phong']).any((row) => row['id'] == widget.room!['id']))
            widget.room!['id']: widget.room!,
        };
        final room = rooms[roomId] ?? <String, dynamic>{};
        final branches = {
          for (final item in rows(data is Map ? data['chi_nhanh'] : null))
            label(item, 'id'):
                label(item, 'ten_homestay') +
                (item['trang_thai'] == 'Đang hoạt động' ? '' : ' · ${label(item, 'trang_thai')}'),
          for (final item in rooms.values)
            if (label(item, 'homestay_id').isNotEmpty)
              label(item, 'homestay_id'): label(item, 'ten_homestay'),
        };
        final branch = branchId ?? label(room, 'homestay_id');
        final shown = rooms.values.where((item) => branch.isEmpty || item['homestay_id'] == branch);
        final config = (data is Map ? data['cau_hinh_gio'] : null) ??
            widget.calendar?['cau_hinh_gio'];
        final slot = !locked && roomId != null && actualEnd.isAfter(actualStart)
            ? Uri(
                queryParameters: {
                  'phong_id': roomId!,
                  'bat_dau': toServer(actualStart).toIso8601String(),
                  'ket_thuc': toServer(actualEnd).toIso8601String(),
                  if (widget.order != null) 'don_id': '${widget.order!['id']}',
                },
              ).query
            : null;
        if (slot != checkedSlot) {
          checkedSlot = slot;
          slotCheck = slot == null
              ? null
              : widget.api.request('/lich-phong/kiem-tra-khung-gio?$slot', admin: true);
        }
        final display = widget.calendar?['hien_thi'];
        final lockStates = display is Map && display['trang_thai_phong'] is List
            ? (display['trang_thai_phong'] as List).whereType<String>().toSet()
            : {'Bị khóa', 'Bảo trì', 'Đang dọn', 'Trống', 'Đang sử dụng'};
        final payments = locked && display is Map && display['trang_thai_thanh_toan'] is List
            ? (display['trang_thai_thanh_toan'] as List).whereType<String>().toSet()
            : {'Chưa thanh toán', 'Cọc', 'Đủ'};
        final combos = rows(data is Map ? data['combos'] : null).where((item) {
          if (roomId == null || (kind != 'Theo giờ' && item['so_gio_bao_gom'] != null))
            return false;
          final begins = fromServer(item['bat_dau']), ends = fromServer(item['ket_thuc']);
          if ((begins != null && actualStart.isBefore(begins)) ||
              (ends != null && actualEnd.isAfter(ends)))
            return false;
          final roomIds = item['phong_ids'], branchIds = item['chi_nhanh_ids'];
          return (roomIds is List && roomIds.contains(roomId)) ||
              (branchIds is List && branchIds.contains(branch)) ||
              ((roomIds is! List || roomIds.isEmpty) &&
                  (branchIds is! List || branchIds.isEmpty) &&
                  (item['homestay_id'] == null || item['homestay_id'] == branch));
        }).toList();
        final selectedCombo = combos.firstWhere((item) => item['id'] == comboId, orElse: () => {});
        final originalPrice = estimate(room, config, locked ? {} : selectedCombo);
        if (!fixedPrice &&
            !busy &&
            (widget.order == null ||
                earlyHours != bookingExtra('gio_nhan_som') ||
                lateHours != bookingExtra('gio_tra_muon'))) {
          final suggested = formatPrice(originalPrice);
          if (price.text != suggested) price.text = suggested;
        }
        final discount = (originalPrice - (priceValue(price.text) ?? originalPrice)).clamp(
          0,
          originalPrice,
        );
        if (selectedCombo.isEmpty && data != null) comboId = null;
        const gap = SizedBox(height: 10);
        final minimum = (int.tryParse(label(room, 'so_gio_toi_thieu')) ?? 1).clamp(1, 744).toInt();
        Widget clock(bool first) => ChonGioDoc(
          label: first ? 'Giờ nhận' : 'Giờ trả',
          selected: first ? start : end,
          slots: bookingSlots(config, minimum, first),
          refreshSlots: () => bookingSlots(config, minimum, first),
          onChanged: busy ? null : (value) => setState(() {
            fixedPrice = false;
            if (first) {
              start = value;
              final finishes = bookingSlots(config, minimum, false);
              if (finishes.isNotEmpty && !finishes.contains(end)) end = finishes.first;
            } else {
              end = value;
            }
          }),
        );
        Widget tabs() => SegmentedButton<bool>(
          segments: const [
            ButtonSegment(value: false, label: Text('Thông tin đơn')),
            ButtonSegment(value: true, label: Text('Combo'), icon: Icon(Icons.redeem_outlined)),
          ],
          selected: {comboTab},
          onSelectionChanged: busy ? null : (value) => setState(() => comboTab = value.single),
        );
        if (comboTab && !locked)
          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              if (popup)
                Align(
                  alignment: Alignment.centerRight,
                  child: IconButton(
                    tooltip: 'Đóng',
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ),
              tabs(),
              gap,
              ListTile(
                title: const Text('Không chọn combo'),
                trailing: comboId == null ? const Icon(Icons.check) : null,
                onTap: () => setState(() {
                  comboId = null;
                  fixedPrice = false;
                }),
              ),
              if (combos.isEmpty) const ListTile(title: Text('Chưa có combo phù hợp')),
              for (final item in combos)
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.redeem_outlined),
                    title: Text(label(item, 'ten_combo')),
                    subtitle: Text(
                      '${formatPrice(num.tryParse(label(item, 'gia_combo'))?.toInt() ?? 0)} đ',
                    ),
                    trailing: item['id'] == comboId ? const Icon(Icons.check) : null,
                    onTap: () => setState(() {
                      comboId = label(item, 'id');
                      fixedPrice = false;
                    }),
                  ),
                ),
            ],
          );
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (popup) ...[
              Row(
                children: [
                  Expanded(
                    child: Text(
                      label(room, 'ten_phong', 'Lịch phòng'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Đóng',
                    onPressed: busy ? null : () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('Tạo đơn'),
                    icon: Icon(Icons.event_available),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('Tạo lịch'),
                    icon: Icon(Icons.lock_outline),
                  ),
                ],
                selected: {locked},
                onSelectionChanged: busy
                    ? null
                    : (selected) => setState(() {
                        locked = selected.single;
                        payment = 'Chưa thanh toán';
                        error = null;
                      }),
              ),
              gap,
            ],
            if (!locked && widget.order == null) ...[
              tabs(),
              gap,
              if (selectedCombo.isNotEmpty) Text('Đã chọn: ${label(selectedCombo, 'ten_combo')}'),
              gap,
            ],
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey(branch),
                    initialValue: branches.containsKey(branch) ? branch : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Chi nhánh'),
                    items: [
                      for (final entry in branches.entries)
                        DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                    ],
                    onChanged: busy
                        ? null
                        : (value) => setState(() {
                            branchId = value;
                            roomId = null;
                            comboId = null;
                            fixedPrice = false;
                          }),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    key: ValueKey((branch, roomId)),
                    initialValue: roomId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Phòng'),
                    items: [
                      for (final item in shown)
                        DropdownMenuItem(
                          value: label(item, 'id'),
                          child: Text(label(item, 'ten_phong', label(item, 'ma_phong'))),
                        ),
                      if (roomId != null && !shown.any((item) => item['id'] == roomId))
                        DropdownMenuItem(
                          value: roomId,
                          child: Text(label(widget.order ?? {}, 'ten_phong', 'Phòng hiện tại')),
                        ),
                    ],
                    onChanged: busy
                        ? null
                        : (value) => setState(() {
                            roomId = value;
                            comboId = null;
                            fixedPrice = false;
                          }),
                  ),
                ),
              ],
            ),
            if (branch.isNotEmpty && shown.isEmpty)
              const Padding(
                padding: EdgeInsets.only(top: 8),
                child: Text('Chi nhánh này chưa có phòng đủ điều kiện đặt.'),
              ),
            gap,
            DropdownButtonFormField<String>(
              initialValue: kinds.containsKey(kind) ? kind : 'Theo giờ',
              decoration: const InputDecoration(labelText: 'Hình thức đặt'),
              items: [
                for (final value in kinds.keys) DropdownMenuItem(value: value, child: Text(value)),
              ],
              onChanged: busy
                  ? null
                  : (value) {
                      if (value == null || value == kind) return;
                      setState(() {
                        final last = selectedLastDay;
                        end = DateTime.utc(last.year, last.month, last.day, end.hour, end.minute);
                        updateKind(value, config);
                        if (value == 'Theo giờ') alignHourlySlots(config, minimum);
                      });
                    },
            ),
            gap,
            OutlinedButton.icon(
              onPressed: busy ? null : () => pickDates(config, minimum),
              icon: const Icon(Icons.date_range),
              label: Text(DateUtils.isSameDay(start, selectedLastDay)
                  ? DateFormat('dd/MM/yyyy').format(start)
                  : '${DateFormat('dd/MM/yyyy').format(start)} – ${DateFormat('dd/MM/yyyy').format(selectedLastDay)}'),
            ),
            gap,
            if (kind == 'Theo giờ' || locked) ...[
              clock(true),
              clock(false),
            ],
            Padding(
              padding: const EdgeInsets.only(top: 4, bottom: 8),
              child: Text(
                'Nhận: ${DateFormat('dd/MM/yyyy HH:mm').format(actualStart)}'
                '  ·  Trả: ${DateFormat('dd/MM/yyyy HH:mm').format(actualEnd)}',
              ),
            ),
            if (hasSurcharge) ...[
              gap,
              Row(
                children: [
                  for (final first in [true, false])
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: DropdownButtonFormField<int>(
                          initialValue: first ? earlyHours : lateHours,
                          isExpanded: true,
                          decoration: InputDecoration(
                            labelText: first ? 'Nhận sớm (giờ)' : 'Trả muộn (giờ)',
                          ),
                          items: [
                            for (var hour = 0; hour <= 12; hour++)
                              DropdownMenuItem(value: hour, child: Text('$hour')),
                          ],
                          onChanged: busy
                              ? null
                              : (value) => setState(() {
                                  if (first) {
                                    earlyHours = value ?? 0;
                                  } else {
                                    lateHours = value ?? 0;
                                  }
                                  fixedPrice = false;
                                }),
                        ),
                      ),
                    ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Text(
                  'Phụ thu: ${formatPrice((num.tryParse(label(room, 'gia_phu_thu_gio')) ?? 0).toInt() * (earlyHours + lateHours))} đ · ${DateFormat('dd/MM HH:mm').format(actualStart)} → ${DateFormat('dd/MM HH:mm').format(actualEnd)}',
                ),
              ),
            ],
            gap,
            if (slot != null)
              FutureBuilder<dynamic>(
                key: ValueKey(slot),
                future: slotCheck,
                builder: (context, snapshot) {
                  final row = snapshot.data;
                  final available = row is Map && row['kha_dung'] == true;
                  final message = snapshot.hasError
                      ? 'Chưa kiểm tra được lịch'
                      : row is! Map
                      ? 'Đang kiểm tra lịch…'
                      : available
                      ? 'Còn trống trong khoảng đã chọn'
                      : 'Không trống trong khoảng đã chọn';
                  return ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(
                      available ? Icons.event_available_outlined : Icons.event_note_outlined,
                    ),
                    title: Text(message),
                  );
                },
              ),
            if (locked) ...[
              TextField(
                controller: reason,
                decoration: const InputDecoration(labelText: 'Lý do khóa'),
              ),
              gap,
              DropdownButtonFormField<String>(
                initialValue: lockStates.contains(roomState) ? roomState : null,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Trạng thái phòng'),
                items: [
                  for (final value in lockStates)
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: busy ? null : (value) => roomState = value ?? roomState,
              ),
              gap,
            ],
            for (final pair in [
              [('Tên khách', name, TextInputType.name), ('Điện thoại', phone, TextInputType.phone)],
              if (!locked) [('Số khách', guests, TextInputType.number)],
              [(locked ? 'Giá ghi nhận (đ)' : 'Giá chốt (đ)', price, TextInputType.number)],
            ])
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    for (final field in pair)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: TextField(
                            controller: field.$2,
                            onChanged: field.$2 == price
                                ? (value) {
                                    final parsed = int.tryParse(
                                      value.replaceAll(RegExp(r'[^0-9]'), ''),
                                    );
                                    final text = parsed == null ? '' : formatPrice(parsed);
                                    if (price.text != text)
                                      price.value = TextEditingValue(
                                        text: text,
                                        selection: TextSelection.collapsed(offset: text.length),
                                      );
                                    setState(() => fixedPrice = true);
                                  }
                                : null,
                            enabled: !busy,
                            keyboardType: field.$3,
                            decoration: InputDecoration(labelText: field.$1),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 18),
            TextField(
              controller: note,
              enabled: !busy,
              minLines: 2,
              maxLines: 4,
              decoration: const InputDecoration(labelText: 'Ghi chú', alignLabelWithHint: true),
            ),
            gap,
            if (fixedPrice && originalPrice > 0)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Wrap(
                  spacing: 18,
                  children: [
                    Text('Giá tổng: ${formatPrice(originalPrice)} đ'),
                    Text('Giảm: ${formatPrice(discount.toInt())} đ'),
                  ],
                ),
              ),
            if (popup)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: busy ? null : lookupGuest,
                  icon: const Icon(Icons.person_search_outlined),
                  label: const Text('Tìm khách theo điện thoại'),
                ),
              ),
            if (widget.order == null) ...[
              DropdownButtonFormField<String>(
                key: ValueKey((locked, 'payment')),
                initialValue: payment,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Thanh toán'),
                items: [
                  for (final value in payments) DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: busy ? null : (value) => setState(() => payment = value ?? payment),
              ),
              if (!locked && payment == 'Cọc') ...[
                gap,
                TextField(
                  controller: paid,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Số tiền đã cọc'),
                ),
              ],
              if (!locked) ...[
                gap,
                TextFormField(
                  initialValue: voucher,
                  onChanged: (value) => voucher = value,
                  decoration: const InputDecoration(labelText: 'Mã voucher'),
                ),
              ],
            ],
            gap,
            if (error != null)
              Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
            FilledButton(
              onPressed: busy
                  ? null
                  : () {
                      if (widget.order == null && !locked && kind == 'Theo giờ' &&
                          (!bookingSlots(config, minimum, true).contains(start) ||
                              !bookingSlots(config, minimum, false).contains(end))) {
                        setState(() => error = 'Chọn giờ nhận và trả trong khung giờ quy định.');
                        return;
                      }
                      save();
                    },
              child: Text(
                busy
                    ? 'Đang lưu…'
                    : locked
                    ? 'Lưu lịch khóa'
                    : 'Lưu đơn',
              ),
            ),
          ],
        );
      },
    );
    return popup
        ? Dialog(
            backgroundColor: const Color(0xfffaf8fb),
            child: SizedBox(
              width: 540,
              height: MediaQuery.sizeOf(context).height * .84,
              child: content,
            ),
          )
        : Scaffold(
            backgroundColor: Colors.white,
            appBar: AppBar(
              backgroundColor: Colors.white,
              title: Text(widget.order == null ? 'Thêm đơn' : 'Sửa đơn'),
            ),
            body: content,
          );
  }
}
