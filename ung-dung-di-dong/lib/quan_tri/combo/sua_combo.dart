import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../dung_chung/api.dart';
import '../../khach/trang_chu/trang_khach.dart' show photo;

const comboScopes = {
  'toan_he_thong': 'Toàn hệ thống',
  'chi_nhanh': 'Chi nhánh đã chọn',
  'phong': 'Phòng đã chọn',
};

class SuaCombo extends StatefulWidget {
  const SuaCombo({super.key, required this.api, required this.catalog, this.combo});
  final Api api;
  final Json catalog;
  final Json? combo;
  @override
  State<SuaCombo> createState() => _SuaComboState();
}

class _SuaComboState extends State<SuaCombo> {
  static const formats = {
    'jpg': 'image/jpeg',
    'jpeg': 'image/jpeg',
    'png': 'image/png',
    'webp': 'image/webp',
  };
  final form = GlobalKey<FormState>();
  late final Json source = widget.combo ?? {};
  late final kept = rows(source['anh']).toList();
  final added = <PlatformFile>[];
  late final branches = (source['chi_nhanh_ids'] as List? ?? []).whereType<String>().toSet();
  late final rooms = (source['phong_ids'] as List? ?? []).whereType<String>().toSet();
  late String scope = label(source, 'pham_vi', 'toan_he_thong');
  late String status = label(source, 'trang_thai', 'Đang bán');
  late String name = label(source, 'ten_combo'), description = label(source, 'mo_ta');
  late String price = label(source, 'gia_combo'),
      hours = label(pricing, 'so_don_vi', label(source, 'so_gio_bao_gom'));
  late final Json pricing = source['cau_hinh_gia'] is Map
      ? Map<String, dynamic>.from(source['cau_hinh_gia'])
      : {};
  late bool hourly = pricing.isNotEmpty || source['so_gio_bao_gom'] != null;
  late String kind = label(pricing, 'hinh_thuc_dat', 'Theo giờ');
  late String mode = label(pricing, 'cach_tinh', 'gia_co_dinh');
  late String gift = label(pricing, 'so_phut_tang', '0');
  late final windows = rows(
    pricing['khung_ap_dung'],
  ).map((row) => Map<String, dynamic>.of(row)).toList();
  String timeLabel(int minute) =>
      '${(minute ~/ 60).toString().padLeft(2, '0')}:${(minute % 60).toString().padLeft(2, '0')}';
  late DateTime start = DateTime.tryParse(label(source, 'bat_dau'))?.toLocal() ?? DateTime.now();
  late DateTime end =
      DateTime.tryParse(label(source, 'ket_thuc'))?.toLocal() ??
      start.add(const Duration(days: 30));
  bool busy = false;
  String? error;

  Future<void> images() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: formats.keys.toList(),
        allowMultiple: true,
        withData: true,
      );
      if (!mounted || result == null) return;
      if (kept.length + added.length + result.files.length > 8 ||
          result.files.any(
            (file) =>
                file.bytes == null ||
                !formats.containsKey(file.extension?.toLowerCase()) ||
                file.size > 5242880,
          )) {
        setState(() => error = 'Chọn tối đa 8 ảnh JPG, PNG hoặc WebP, mỗi ảnh không quá 5 MB.');
        return;
      }
      setState(() {
        added.addAll(result.files);
        error = null;
      });
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    }
  }

  Future<void> pick(bool beginning) async {
    final initial = beginning ? start : end;
    final date = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (!mounted || date == null) return;
    final clock = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(initial),
    );
    if (!mounted || clock == null) return;
    final value = DateTime(date.year, date.month, date.day, clock.hour, clock.minute);
    setState(() {
      if (beginning) {
        start = value;
      } else {
        end = value;
      }
    });
  }

  Future<void> save() async {
    if (busy || form.currentState?.validate() != true) return;
    if (kept.isEmpty && added.isEmpty ||
        !end.isAfter(start) ||
        scope == 'chi_nhanh' && branches.isEmpty ||
        scope == 'phong' && rooms.isEmpty) {
      setState(
        () => error =
            'Chọn ảnh, thời gian kết thúc sau bắt đầu và đủ chi nhánh hoặc phòng theo phạm vi.',
      );
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await widget.api.saveCombo(
        widget.combo?['id'] as String?,
        {
          'ten_combo': name,
          'mo_ta': description,
          'gia_combo': hourly && mode == 'gia_phong' ? 0 : int.parse(price),
          'so_gio_bao_gom': null,
          'cau_hinh_gia': hourly
              ? {
                  'hinh_thuc_dat': kind,
                  'cach_tinh': mode,
                  'so_don_vi': int.parse(hours),
                  'so_phut_tang': mode == 'gia_phong' ? int.parse(gift) : 0,
                  'gia_co_dinh': mode == 'gia_co_dinh' ? int.parse(price) : null,
                  'khung_ap_dung': windows,
                }
              : null,
          'trang_thai': status,
          'pham_vi': scope,
          'chi_nhanh_ids': scope == 'chi_nhanh' ? branches.toList() : [],
          'phong_ids': scope == 'phong' ? rooms.toList() : [],
          'bat_dau': start.toUtc().toIso8601String(),
          'ket_thuc': end.toUtc().toIso8601String(),
          'giu_anh': [for (final image in kept) image['key']],
        },
        [
          for (final file in added)
            (file.name, formats[file.extension!.toLowerCase()]!, file.bytes!),
        ],
      );
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted)
        setState(() {
          busy = false;
          error = '$exception';
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final applies = scope == 'phong' ? rooms : branches;
    final options = rows(widget.catalog[scope == 'phong' ? 'phong' : 'chi_nhanh']);
    Widget imageTile(Widget image, VoidCallback remove) => SizedBox(
      width: 88,
      height: 74,
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(borderRadius: BorderRadius.circular(10), child: image),
          Positioned(
            right: 0,
            top: 0,
            child: IconButton.filledTonal(
              tooltip: 'Bỏ ảnh',
              onPressed: busy ? null : remove,
              icon: const Icon(Icons.close, size: 15),
            ),
          ),
        ],
      ),
    );
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.combo == null ? 'Tạo combo' : 'Sửa combo')),
        body: Form(
          key: form,
          child: ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Text('Ảnh combo', style: theme.textTheme.titleMedium),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final image in kept)
                    imageTile(photo(label(image, 'url')), () => setState(() => kept.remove(image))),
                  for (final file in added)
                    imageTile(
                      Image.memory(file.bytes!, fit: BoxFit.cover),
                      () => setState(() => added.remove(file)),
                    ),
                  OutlinedButton.icon(
                    onPressed: busy ? null : images,
                    icon: const Icon(Icons.add_a_photo_outlined),
                    label: Text('Ảnh (${kept.length + added.length}/8)'),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              TextFormField(
                initialValue: name,
                maxLength: 150,
                decoration: const InputDecoration(labelText: 'Tên combo'),
                onChanged: (value) => name = value.trim(),
                validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên combo' : null,
              ),
              DropdownButtonFormField<bool>(
                initialValue: hourly,
                decoration: const InputDecoration(labelText: 'Loại combo'),
                items: const [
                  DropdownMenuItem(value: false, child: Text('Dịch vụ')),
                  DropdownMenuItem(value: true, child: Text('Lưu trú')),
                ],
                onChanged: busy ? null : (value) => setState(() => hourly = value ?? false),
              ),
              const SizedBox(height: 10),
              if (!hourly || mode == 'gia_co_dinh')
                TextFormField(
                  initialValue: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Giá combo (đ)'),
                  onChanged: (value) => price = value.trim(),
                  validator: (value) {
                    final n = int.tryParse(value ?? '');
                    return n == null || n < 0 || n > 1000000000000 ? 'Nhập giá hợp lệ' : null;
                  },
                ),
              if (hourly) ...[
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  decoration: const InputDecoration(labelText: 'Hình thức đặt'),
                  items: [
                    for (final value in ['Theo giờ', 'Theo ngày', 'Theo đêm'])
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: busy ? null : (value) => setState(() => kind = value ?? kind),
                ),
                DropdownButtonFormField<String>(
                  initialValue: mode,
                  decoration: const InputDecoration(labelText: 'Cách tính giá'),
                  items: const [
                    DropdownMenuItem(value: 'gia_co_dinh', child: Text('Điều chỉnh')),
                    DropdownMenuItem(value: 'gia_phong', child: Text('Giá phòng')),
                  ],
                  onChanged: busy ? null : (value) => setState(() => mode = value ?? mode),
                ),
                if (mode == 'gia_phong')
                  TextFormField(
                    initialValue: gift,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Phút tặng (bước 30 phút)'),
                    onChanged: (value) => gift = value.trim(),
                    validator: (value) {
                      final n = int.tryParse(value ?? '');
                      return n == null || n < 0 || n > 1440 || n % 30 != 0
                          ? 'Nhập 0–1440 phút, theo bước 30 phút'
                          : null;
                    },
                  ),
                TextFormField(
                  initialValue: hours,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: kind == 'Theo giờ'
                        ? 'Số giờ'
                        : kind == 'Theo ngày'
                        ? 'Số ngày'
                        : 'Số đêm',
                  ),
                  onChanged: (value) => hours = value.trim(),
                  validator: (value) {
                    final n = int.tryParse(value ?? '');
                    return n == null || n < 1 || n > 168 ? 'Nhập từ 1 đến 168' : null;
                  },
                ),
                for (final slot in windows)
                  Padding(
                    key: ObjectKey(slot),
                    padding: const EdgeInsets.only(top: 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<int>(
                            isExpanded: true,
                            initialValue: slot['thu_iso'] as int,
                            decoration: const InputDecoration(labelText: 'Thứ'),
                            items: [
                              for (var day = 1; day <= 7; day++)
                                DropdownMenuItem(
                                  value: day,
                                  child: Text(day == 7 ? 'CN' : 'Thứ ${day + 1}'),
                                ),
                            ],
                            onChanged: busy
                                ? null
                                : (value) {
                                    if (value != null) slot['thu_iso'] = value;
                                  },
                          ),
                        ),
                        for (final field in ['tu_phut', 'den_phut'])
                          Expanded(
                            child: DropdownButtonFormField<int>(
                              isExpanded: true,
                              initialValue: slot[field] as int,
                              decoration: InputDecoration(
                                labelText: field == 'tu_phut' ? 'Từ' : 'Đến',
                              ),
                              items: [
                                for (
                                  var m = field == 'tu_phut' ? 0 : 30;
                                  m <= (field == 'tu_phut' ? 1410 : 1440);
                                  m += 30
                                )
                                  DropdownMenuItem(value: m, child: Text(timeLabel(m))),
                              ],
                              onChanged: busy
                                  ? null
                                  : (value) {
                                      if (value != null) slot[field] = value;
                                    },
                            ),
                          ),
                        IconButton(
                          tooltip: 'Xóa khung',
                          onPressed: busy ? null : () => setState(() => windows.remove(slot)),
                          icon: const Icon(Icons.close),
                        ),
                      ],
                    ),
                  ),
                TextButton.icon(
                  onPressed: busy
                      ? null
                      : () => setState(
                          () => windows.add({'thu_iso': 1, 'tu_phut': 0, 'den_phut': 1440}),
                        ),
                  icon: const Icon(Icons.add),
                  label: const Text('Thêm khung áp dụng'),
                ),
              ],
              const SizedBox(height: 10),
              DropdownButtonFormField<String>(
                initialValue: scope,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Phạm vi áp dụng'),
                items: [
                  for (final item in comboScopes.entries)
                    DropdownMenuItem(value: item.key, child: Text(item.value)),
                ],
                onChanged: busy ? null : (value) => setState(() => scope = value ?? scope),
              ),
              if (scope != 'toan_he_thong')
                ExpansionTile(
                  title: Text(
                    'Đã chọn ${applies.length} ${scope == 'phong' ? 'phòng' : 'chi nhánh'}',
                  ),
                  initiallyExpanded: applies.isEmpty,
                  children: [
                    for (final option in options)
                      CheckboxListTile(
                        value: applies.contains(option['id']),
                        title: Text(
                          scope == 'phong'
                              ? label(option, 'ten_phong', label(option, 'ma_phong'))
                              : label(option, 'ten_homestay'),
                        ),
                        subtitle: scope == 'phong' ? Text(label(option, 'ten_homestay')) : null,
                        onChanged: busy
                            ? null
                            : (checked) => setState(() {
                                final id = label(option, 'id');
                                if (checked == true) {
                                  applies.add(id);
                                } else {
                                  applies.remove(id);
                                }
                              }),
                      ),
                  ],
                ),
              for (final first in [true, false])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(first ? 'Bắt đầu áp dụng' : 'Kết thúc áp dụng'),
                  subtitle: Text(DateFormat('dd/MM/yyyy · HH:mm').format(first ? start : end)),
                  onTap: busy ? null : () => pick(first),
                ),
              DropdownButtonFormField<String>(
                initialValue: status,
                isExpanded: true,
                decoration: const InputDecoration(labelText: 'Trạng thái'),
                items: [
                  for (final value in {'Đang bán', 'Tạm ngưng', status})
                    DropdownMenuItem(value: value, child: Text(value)),
                ],
                onChanged: busy ? null : (value) => status = value ?? status,
              ),
              const SizedBox(height: 10),
              TextFormField(
                initialValue: description,
                maxLines: 3,
                maxLength: 5000,
                decoration: const InputDecoration(labelText: 'Mô tả'),
                onChanged: (value) => description = value.trim(),
              ),
              if (error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(error!, style: TextStyle(color: theme.colorScheme.error)),
                ),
              FilledButton.icon(
                onPressed: busy ? null : save,
                icon: const Icon(Icons.check),
                label: Text(busy ? 'Đang lưu…' : 'Lưu combo'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
