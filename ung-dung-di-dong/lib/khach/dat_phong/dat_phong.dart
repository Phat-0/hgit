import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import '../../dung_chung/api.dart';
import '../../dung_chung/thong_bao.dart';
import '../../dung_chung/gio_nua_tieng.dart';
import '../trang_chu/trang_khach.dart';

class DatPhong extends StatefulWidget {
  const DatPhong({
    super.key,
    required this.api,
    required this.room,
    this.initialCombo,
    this.initialQuantity = 1,
    this.embedded = false,
    this.onSaved,
    this.initialKind,
    this.initialStart,
    this.initialEnd,
  });
  final Api api;
  final bool embedded;
  final VoidCallback? onSaved;
  final Json room;
  final String? initialKind;
  final DateTime? initialStart, initialEnd;
  final Json? initialCombo;
  final int initialQuantity;
  @override
  State<DatPhong> createState() => _DatPhongState();
}

class _DatPhongState extends State<DatPhong> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController(),
      phone = TextEditingController(),
      note = TextEditingController(),
      voucher = TextEditingController();
  static const vietnamOffset = Duration(hours: 7);
  static DateTime vietnamNow() => DateTime.now().toUtc().add(vietnamOffset);
  static DateTime dateOnly(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  final quantities = <String, int>{};
  Future<List<Json>>? comboOptions;
  String comboType = '';
  int bookingTab = 0;
  final comboPlacement = <String, String>{};
  Iterable<String> get selectedCombos => quantities.keys;
  bool unavailable = false;
  double early = 0, lateHours = 0;
  int guests = 1;
  String? kind;
  DateTime start = vietnamNow().add(const Duration(minutes: 30));
  DateTime end = vietnamNow().add(const Duration(hours: 3));
  Json? config, quote;
  String? error;
  bool busy = false;
  int revision = 0;
  String? requestKey;
  Timer? debounce;
  @override
  void initState() {
    super.initState();
    load();
    loadContact();
  }

  Future<void> loadContact() async {
    if (widget.api.token == null) return;
    try {
      final profile = await widget.api.request('/ho-so', auth: true);
      if (!mounted || profile is! Map) return;
      if (name.text.isEmpty) name.text = '${profile['ho_ten'] ?? ''}';
      if (phone.text.isEmpty) {
        phone.text = '${profile['so_dien_thoai'] ?? profile['dien_thoai_tai_khoan'] ?? ''}';
      }
    } catch (_) {}
  }

  Future<void> load() async {
    try {
      final result = await widget.api.request('/cau-hinh');
      if (!mounted) return;
      setState(() => config = Map<String, dynamic>.from(result));
      final defaultKind = widget.room['cho_dat_theo_gio'] != false
          ? 'Theo giờ'
          : widget.room['cho_dat_theo_dem'] != false
          ? 'Theo đêm'
          : 'Theo ngày';
      selectKind(widget.initialKind ?? defaultKind);
      if (widget.initialStart != null && widget.initialEnd != null) {
        start = widget.initialStart!;
        end = widget.initialEnd!;
        changed();
      }
      if (widget.initialCombo != null) {
        final id = label(widget.initialCombo!, 'id');
        quantities[id] = widget.initialQuantity;
        changed();
      }
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    }
  }

  @override
  void dispose() {
    debounce?.cancel();
    name.dispose();
    phone.dispose();
    note.dispose();
    voucher.dispose();
    super.dispose();
  }

  Json payload() => {
    'phong_id': widget.room['id'],
    'bat_dau': start
        .subtract(Duration(minutes: (early * 60).round()))
        .subtract(vietnamOffset)
        .toIso8601String(),
    'ket_thuc': end
        .add(Duration(minutes: (lateHours * 60).round()))
        .subtract(vietnamOffset)
        .toIso8601String(),
    'hinh_thuc_dat': kind,
    'combo_ids': selectedCombos.toList(),
    'combo_so_luong': {...quantities},
    'combo_vi_tri': {
      for (final id in selectedCombos)
        if (comboPlacement.containsKey(id)) id: comboPlacement[id],
    },
    'ma_voucher': voucher.text.trim(),
    'gio_nhan_som': early,
    'gio_tra_muon': lateHours,
  };
  String vietNamTime(dynamic value) {
    final date = DateTime.tryParse('$value')?.toUtc().add(const Duration(hours: 7));
    if (date == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.hour)}:${two(date.minute)} · ${two(date.day)}/${two(date.month)}';
  }

  void changed({String? notice}) {
    requestKey = null;
    final current = ++revision;
    debounce?.cancel();
    setState(() {
      quote = null;
      error = notice;
      unavailable = false;
    });
    if (kind == null || !end.isAfter(start)) return;
    debounce = Timer(const Duration(milliseconds: 350), () async {
      try {
        final value = await widget.api.request('/bao-gia', body: payload());
        if (mounted && current == revision)
          setState(() => quote = Map<String, dynamic>.from(value));
      } catch (e) {
        if (!mounted || current != revision) return;
        final code = e is ApiError ? e.code : null;
        if (code != null && code.startsWith('COMBO_HET_HAN:')) {
          final parts = code.split(':');
          if (parts.length >= 2 && quantities.containsKey(parts[1])) {
            final id = parts[1];
            final allowed = parts.length > 2 ? int.tryParse(parts[2]) ?? 0 : 0;
            if (allowed > 0 && allowed < quantities[id]!) {
              quantities[id] = allowed;
            } else {
              quantities.remove(id);
              comboPlacement.remove(id);
            }
            changed(notice: thongBaoLoi(e));
            return;
          }
        }
        setState(() {
          final invalidPeriod = e is ApiError && e.status == 400 &&
              (e.message.startsWith('Chọn thời gian tương lai hợp lệ') ||
                  e.message == 'Khoảng đặt tối đa 31 ngày');
          error = invalidPeriod ? null : thongBaoLoi(e);
          unavailable = e is ApiError && e.phongKhongKhaDung;
        });
      }
    });
  }

  void selectKind(String value) {
    final hours = config?['khung_gio'] is Map ? config!['khung_gio'] as Map : <String, dynamic>{};
    DateTime timeAt(DateTime day, dynamic raw, int fallback) {
      final parts = '${raw ?? '$fallback:00'}'.split(':');
      return DateTime.utc(
        day.year,
        day.month,
        day.day,
        int.tryParse(parts[0]) ?? fallback,
        parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0,
      );
    }

    setState(() {
      kind = value;
      early = 0;
      lateHours = 0;
      quantities.clear();
      comboPlacement.clear();
      if (value == 'Theo giờ') {
        final now = vietnamNow();
        start = DateTime.utc(now.year, now.month, now.day, now.hour, ((now.minute ~/ 30) + 1) * 30);
        final starts = hoursFor(true);
        if (starts.isNotEmpty && !starts.contains(start)) start = starts.first;
        end = start.add(Duration(hours: int.tryParse('${widget.room['so_gio_toi_thieu']}') ?? 2));
        final finishes = hoursFor(false);
        if (finishes.isNotEmpty && !finishes.contains(end)) end = finishes.first;
      } else {
        final night = value == 'Theo đêm';
        start = timeAt(start, hours[night ? 'dem_tu' : 'ngay_tu'], night ? 21 : 14);
        if (start.isBefore(vietnamNow())) start = start.add(const Duration(days: 1));
        end = timeAt(start, hours[night ? 'dem_den' : 'ngay_den'], night ? 8 : 12);
        if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
      }
    });
    changed();
  }

  DateTime get selectedLastDay {
    final crossesMidnight = (kind == 'Theo ngày' || kind == 'Theo đêm') &&
        end.hour * 60 + end.minute <= start.hour * 60 + start.minute;
    return dateOnly(crossesMidnight ? end.subtract(const Duration(days: 1)) : end);
  }

  DateTime get displayedCheckout {
    final quotedEnd = DateTime.tryParse('${quote?['tra_phong_luc']}');
    return quotedEnd?.toUtc().add(vietnamOffset) ?? end;
  }

  List<DateTime> hoursFor(bool first) => mocGioDatPhong(
    config: config?['khung_gio'] as Map? ?? const {},
    start: start,
    end: first ? end : displayedCheckout,
    first: first,
    minimum: (int.tryParse('${widget.room['so_gio_toi_thieu']}') ?? 1).clamp(1, 744).toInt(),
    notBefore: vietnamNow(),
  );

  void setTime(bool first, DateTime value) {
    setState(() {
      if (!first) {
        end = value;
        return;
      }
      start = value;
      if (end.isBefore(start)) end = start;
      final finishes = hoursFor(false);
      if (finishes.isNotEmpty && !finishes.contains(end)) end = finishes.first;
    });
    changed();
  }

  Future<void> chooseDates() async {
    if (busy) return;
    final current = vietnamNow();
    final today = dateOnly(current);
    final first = kind == 'Theo đêm' && current.hour < 6
        ? today.subtract(const Duration(days: 1))
        : today;
    final lastDate = today.add(const Duration(days: 180));
    final a = dateOnly(start), b = selectedLastDay;
    final dates = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: lastDate,
      initialDateRange: !a.isBefore(first) && !b.isBefore(a) && !b.isAfter(lastDate)
          ? DateTimeRange(start: a, end: b)
          : null,
    );
    if (!mounted || dates == null) return;
    setState(() {
      start = DateTime.utc(
        dates.start.year,
        dates.start.month,
        dates.start.day,
        start.hour,
        start.minute,
      );
      end = DateTime.utc(dates.end.year, dates.end.month, dates.end.day, end.hour, end.minute);
      if (kind != 'Theo giờ') {
        if (!end.isAfter(start)) end = end.add(const Duration(days: 1));
        return;
      }
      final choices = hoursFor(true);
      if (choices.isNotEmpty && !choices.contains(start)) start = choices.first;
      final finishes = hoursFor(false);
      if (finishes.isNotEmpty && !finishes.contains(end)) end = finishes.first;
    });
    changed();
  }

  void openComboTab() {
    if (bookingTab == 1) return;
    setState(() {
      bookingTab = 1;
      comboOptions = loadComboOptions();
    });
  }

  Future<List<Json>> loadComboOptions() async =>
      rows(await widget.api.request('/combo', body: payload()));

  String typeOfCombo(Json combo) {
    final type = combo['kieu_combo'];
    if (type is String && type.isNotEmpty) return type;
    return combo['so_gio_bao_gom'] != null ? 'Theo giờ' : 'Dịch vụ';
  }

  Widget comboPicker() => FutureBuilder<List<Json>>(
    future: comboOptions,
    builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Center(child: CircularProgressIndicator());
      }
      if (snapshot.hasError) {
        return TextButton(
          onPressed: () => setState(() => comboOptions = loadComboOptions()),
          child: const Text('Tải lại danh sách combo'),
        );
      }
      final options = snapshot.data ?? [];
      if (options.isEmpty) return const Text('Chưa có combo phù hợp.');
      final types = options.map(nhanLoaiCombo).toSet();
      final selectedType = types.contains(comboType) ? comboType : '';
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          DropdownButtonFormField<String>(
            key: ValueKey(selectedType),
            initialValue: selectedType,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Loại combo'),
            items: [
              const DropdownMenuItem(value: '', child: Text('Tất cả')),
              for (final type in types) DropdownMenuItem(value: type, child: Text(type)),
            ],
            onChanged: (value) => setState(() => comboType = value ?? ''),
          ),
          const SizedBox(height: 12),
          for (final option in options)
            if (selectedType.isEmpty || nhanLoaiCombo(option) == selectedType)
              comboOption(option),
        ],
      );
    },
  );

  Widget comboOption(Json option) {
    final id = label(option, 'id');
    final count = quantities[id] ?? 0;
    final dynamicPrice = option['kieu_combo'] != null &&
        option['cach_tinh_combo'] != 'gia_co_dinh';
    var price = dynamicPrice
        ? 'Theo giá phòng'
        : money(option['gia_co_dinh_combo'] ?? option['gia_combo']);
    if (dynamicPrice) {
      for (final item in rows(quote?['combo_da_chon'])) {
        if (item['id'] == id && item['thanh_tien'] != null) {
          price = money(item['thanh_tien']);
          if (count > 1) price += ' / $count gói';
          break;
        }
      }
    }

    void changeQuantity(int next) {
      if (next == 0) {
        quantities.remove(id);
        comboPlacement.remove(id);
      } else {
        quantities[id] = next;
      }
      changed();
    }

    return Card(
      child: Column(
        children: [
          ListTile(
            title: Text(label(option, 'ten_combo')),
            subtitle: Text('${nhanLoaiCombo(option)} · $price'),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: 'Giảm số lượng',
                  onPressed: busy || count == 0 ? null : () => changeQuantity(count - 1),
                  icon: const Icon(Icons.remove),
                ),
                Text('$count'),
                IconButton(
                  tooltip: 'Tăng số lượng',
                  onPressed: busy || count >= 20 || (count == 0 && quantities.length >= 10)
                      ? null : () => changeQuantity(count + 1),
                  icon: const Icon(Icons.add),
                ),
              ],
            ),
          ),
          if (count > 0 && kind != 'Theo giờ' && typeOfCombo(option) == 'Theo giờ')
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: DropdownButtonFormField<String>(
                initialValue: comboPlacement[id] ?? 'muon',
                decoration: const InputDecoration(labelText: 'Áp dụng vào'),
                items: const [
                  DropdownMenuItem(value: 'som', child: Text('Nhận sớm')),
                  DropdownMenuItem(value: 'muon', child: Text('Trả muộn')),
                ],
                onChanged: busy ? null : (value) {
                  if (value == null) return;
                  comboPlacement[id] = value;
                  changed();
                },
              ),
            ),
        ],
      ),
    );
  }

  Future<void> showConflict() => showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Giờ không khả dụng'),
      content: const Text('Lịch của bạn đã được đặt, xin vui lòng chọn lại.'),
      actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng'))],
    ),
  );

  Future<void> submit() async {
    if (unavailable) {
      await showConflict();
      return;
    }
    if (busy || !form.currentState!.validate() || quote == null || kind == null) return;
    if (widget.api.token == null) return;
    if (kind == 'Theo giờ' && !hoursFor(true).contains(start)) {
      changed(notice: 'Giờ nhận phòng đã qua hoặc không còn phù hợp. Vui lòng chọn lại.');
      return;
    }
    requestKey ??= const Uuid().v4();
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.request(
        '/app/dat-phong',
        body: {
          ...payload(),
          'ten_khach': name.text.trim(),
          'so_khach': guests,
          'ghi_chu': note.text.trim(),
          'khoa_yeu_cau': requestKey,
        },
      );
      if (!mounted) return;
      thongBaoGiuaTrang(context, 'Đặt đơn thành công');
      if (mounted) {
        widget.onSaved?.call();
        if (!widget.embedded) Navigator.pop(context, true);
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        error = thongBaoLoi(e);
        unavailable = e is ApiError && e.phongKhongKhaDung;
      });
      if (unavailable) await showConflict();
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _extraHoursField({
    required Key key,
    required String title,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(title),
        const SizedBox(height: 6),
        DropdownButtonFormField<int>(
          initialValue: value.toInt(),
          isExpanded: true,
          decoration: const InputDecoration(border: OutlineInputBorder()),
          items: [
            for (var hour = 0; hour <= 12; hour++)
              DropdownMenuItem(value: hour, child: Text('$hour giờ')),
          ],
          onChanged: busy ? null : (hour) {
            onChanged((hour ?? 0).toDouble());
            changed();
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      automaticallyImplyLeading: !widget.embedded,
      title: const Text('Đặt phòng'),
      actions: [
        if (unavailable)
          const Padding(
            padding: EdgeInsets.all(12),
            child: Tooltip(
              message: 'Phòng không thể đặt',
              child: Icon(Icons.event_busy, color: Colors.orange),
            ),
          ),
      ],
    ),
    body: Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 760),
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, 20, 20, MediaQuery.viewInsetsOf(context).bottom + 24),
          child: Form(
            key: form,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  label(widget.room, 'ten_phong'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (unavailable)
                  const Text('Giờ không khả dụng', style: TextStyle(color: Colors.orange)),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 8,
                  children: [
                    ChoiceChip(
                      label: const Text('Phòng'),
                      selected: bookingTab == 0,
                      onSelected: busy ? null : (_) => setState(() => bookingTab = 0),
                    ),
                    ChoiceChip(
                      label: const Text('Combo'),
                      selected: bookingTab == 1,
                      onSelected: busy || config == null ? null : (_) => openComboTab(),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                if (bookingTab == 1) comboPicker(),
                Offstage(
                  offstage: bookingTab != 0,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      TextFormField(
                        controller: name,
                        enabled: !busy,
                        decoration: const InputDecoration(labelText: 'Họ tên'),
                        validator: (value) {
                          final length = value?.trim().length ?? 0;
                          if (length == 0) return 'Vui lòng nhập tên khách hàng.';
                          if (length < 2 || length > 150) {
                            return 'Tên khách hàng phải có từ 2 đến 150 ký tự.';
                          }
                          return null;
                        },
                        onChanged: (_) => requestKey = null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: phone,
                        enabled: !busy,
                        readOnly: true,
                        keyboardType: TextInputType.phone,
                        decoration: const InputDecoration(labelText: 'Số điện thoại'),
                        validator: (v) =>
                            RegExp(r'^(0|\+84|84)[0-9]{9}$').hasMatch((v ?? '').replaceAll(' ', ''))
                            ? null
                            : 'Cập nhật số điện thoại trong Hồ sơ trước khi đặt',
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final entry in [
                            ('Theo giờ', 'Giờ', 'cho_dat_theo_gio'),
                            ('Theo đêm', 'Đêm', 'cho_dat_theo_dem'),
                            ('Theo ngày', 'Ngày', 'cho_dat_theo_ngay'),
                          ])
                            if (widget.room[entry.$3] != false)
                              ChoiceChip(
                                label: Text(entry.$2),
                                selected: kind == entry.$1,
                                onSelected: busy || config == null
                                    ? null
                                    : (_) => selectKind(entry.$1),
                              ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        onPressed: busy || kind == null ? null : chooseDates,
                        icon: const Icon(Icons.date_range),
                        label: Text(
                          dateOnly(start) == selectedLastDay
                              ? DateFormat('dd/MM/yyyy').format(start)
                              : '${DateFormat('dd/MM/yyyy').format(start)} – ${DateFormat('dd/MM/yyyy').format(selectedLastDay)}',
                          textAlign: TextAlign.center,
                        ),
                      ),
                      if (kind == 'Theo ngày' || kind == 'Theo đêm')
                        Padding(
                          padding: const EdgeInsets.only(top: 4, bottom: 10),
                          child: Text(
                            'Nhận: ${DateFormat('dd/MM/yyyy HH:mm').format(start.subtract(Duration(minutes: (early * 60).round())))}'
                            '  ·  Trả: ${DateFormat('dd/MM/yyyy HH:mm').format(quote == null
                                ? end.add(Duration(minutes: (lateHours * 60).round()))
                                : displayedCheckout)}',
                          ),
                        ),
                      if (kind == 'Theo giờ') ...[
                        ChonGioDoc(
                          label: 'Giờ nhận',
                          showDate: false,
                          selected: start,
                          slots: hoursFor(true),
                          refreshSlots: () => hoursFor(true),
                          onChanged: busy ? null : (value) => setTime(true, value),
                        ),
                        ChonGioDoc(
                          label: 'Giờ trả',
                          showDate: false,
                          selected: displayedCheckout,
                          slots: hoursFor(false),
                          refreshSlots: () => hoursFor(false),
                          onChanged: busy ? null : (value) => setTime(false, value),
                        ),
                      ],
                      if (kind != null) ...[
                        if (kind != 'Theo giờ') ...[
                          _extraHoursField(
                            key: ValueKey('extra-$kind-early'),
                            title: 'Nhận sớm (giờ)',
                            value: early,
                            onChanged: (value) => early = value,
                          ),
                          const SizedBox(height: 16),
                          _extraHoursField(
                            key: ValueKey('extra-$kind-late'),
                            title: 'Trả muộn (giờ)',
                            value: lateHours,
                            onChanged: (value) => lateHours = value,
                          ),
                        ],
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: voucher,
                          enabled: !busy,
                          decoration: const InputDecoration(labelText: 'Voucher'),
                          onChanged: (_) => changed(),
                        ),
                        const SizedBox(height: 12),
                        DropdownButtonFormField<int>(
                          initialValue: guests,
                          decoration: const InputDecoration(labelText: 'Số khách'),
                          items: [
                            for (
                              var n = 1;
                              n <= (int.tryParse('${widget.room['suc_chua']}') ?? 2);
                              n++
                            )
                              DropdownMenuItem(value: n, child: Text('$n khách')),
                          ],
                          onChanged: busy
                              ? null
                              : (v) {
                                  setState(() => guests = v ?? 1);
                                  requestKey = null;
                                },
                        ),
                      ],
                      const SizedBox(height: 18),
                      TextFormField(
                        controller: note,
                        enabled: !busy,
                        maxLines: 3,
                        maxLength: 2000,
                        decoration: const InputDecoration(labelText: 'Ghi chú'),
                        onChanged: (_) => requestKey = null,
                      ),
                      const SizedBox(height: 16),
                    ],
                  ),
                ),
                if (error != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Text(
                      error!,
                      style: TextStyle(color: Theme.of(context).colorScheme.error),
                    ),
                  ),
                if (quote != null)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Tiền phòng: ${money(quote!['tien_phong'])}'),
                          if ((num.tryParse('${quote!['tien_phu_thu']}') ?? 0) > 0)
                            Text('Phụ thu: ${money(quote!['tien_phu_thu'])}'),
                          if ((num.tryParse('${quote!['tien_giam']}') ?? 0) > 0)
                            Text('Đã giảm: ${money(quote!['tien_giam'])}'),
                          if (quote!['nhan_phong_luc'] != null)
                            Text('Nhận phòng: ${vietNamTime(quote!['nhan_phong_luc'])}'),
                          if (quote!['tra_phong_luc'] != null)
                            Text('Trả phòng: ${vietNamTime(quote!['tra_phong_luc'])}'),
                          const Divider(),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xffe9bd80),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Text(
                              'Tổng thanh toán · ${money(quote!['tong_tien'])}',
                              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                color: const Color(0xff291a12),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
                if (bookingTab == 0)
                  FilledButton(
                    onPressed: busy || (quote == null && !unavailable) ? null : submit,
                    child: Padding(
                      padding: const EdgeInsets.all(8),
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : const Text('Gửi yêu cầu đặt phòng'),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}