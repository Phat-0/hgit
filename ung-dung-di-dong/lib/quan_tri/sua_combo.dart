import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../dung_chung/api.dart';
import '../khach/trang_khach.dart' show photo;

const comboScopes = {'toan_he_thong': 'Toàn hệ thống', 'chi_nhanh': 'Chi nhánh đã chọn', 'phong': 'Phòng đã chọn'};

class SuaCombo extends StatefulWidget {
  const SuaCombo({super.key, required this.api, required this.catalog, this.combo});
  final Api api;
  final Json catalog;
  final Json? combo;
  @override
  State<SuaCombo> createState() => _SuaComboState();
}

class _SuaComboState extends State<SuaCombo> {
  static const formats = {'jpg': 'image/jpeg', 'jpeg': 'image/jpeg', 'png': 'image/png', 'webp': 'image/webp'};
  final form = GlobalKey<FormState>();
  late final Json source = widget.combo ?? {};
  late final kept = rows(source['anh']).toList();
  final added = <PlatformFile>[];
  late final branches = (source['chi_nhanh_ids'] as List? ?? []).whereType<String>().toSet();
  late final rooms = (source['phong_ids'] as List? ?? []).whereType<String>().toSet();
  late String scope = label(source, 'pham_vi', 'toan_he_thong');
  late String status = label(source, 'trang_thai', 'Đang bán');
  late String name = label(source, 'ten_combo'), description = label(source, 'mo_ta');
  late String price = label(source, 'gia_combo'), hours = label(source, 'so_gio_bao_gom');
  late bool hourly = source['so_gio_bao_gom'] != null;
  late DateTime start = DateTime.tryParse(label(source, 'bat_dau'))?.toLocal() ?? DateTime.now();
  late DateTime end = DateTime.tryParse(label(source, 'ket_thuc'))?.toLocal() ?? start.add(const Duration(days: 30));
  bool busy = false;
  String? error;

  Future<void> images() async {
    try {
      final result = await FilePicker.platform.pickFiles(type: FileType.custom, allowedExtensions: formats.keys.toList(),
        allowMultiple: true, withData: true);
      if (!mounted || result == null) return;
      if (kept.length + added.length + result.files.length > 8 ||
          result.files.any((file) => file.bytes == null || !formats.containsKey(file.extension?.toLowerCase()) || file.size > 5242880)) {
        setState(() => error = 'Chọn tối đa 8 ảnh JPG, PNG hoặc WebP, mỗi ảnh không quá 5 MB.');
        return;
      }
      setState(() { added.addAll(result.files); error = null; });
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    }
  }

  Future<void> pick(bool beginning) async {
    final initial = beginning ? start : end;
    final date = await showDatePicker(context: context, initialDate: initial,
      firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (!mounted || date == null) return;
    final clock = await showTimePicker(context: context, initialTime: TimeOfDay.fromDateTime(initial));
    if (!mounted || clock == null) return;
    final value = DateTime(date.year, date.month, date.day, clock.hour, clock.minute);
    setState(() { if (beginning) { start = value; } else { end = value; } });
  }

  Future<void> save() async {
    if (busy || form.currentState?.validate() != true) return;
    if (kept.isEmpty && added.isEmpty || !end.isAfter(start) ||
        scope == 'chi_nhanh' && branches.isEmpty || scope == 'phong' && rooms.isEmpty) {
      setState(() => error = 'Chọn ảnh, thời gian kết thúc sau bắt đầu và đủ chi nhánh hoặc phòng theo phạm vi.');
      return;
    }
    setState(() { busy = true; error = null; });
    try {
      await widget.api.saveCombo(widget.combo?['id'] as String?, {
        'ten_combo': name, 'mo_ta': description, 'gia_combo': int.parse(price),
        'so_gio_bao_gom': hourly ? int.parse(hours) : null,
        'trang_thai': status, 'pham_vi': scope,
        'chi_nhanh_ids': scope == 'chi_nhanh' ? branches.toList() : [],
        'phong_ids': scope == 'phong' ? rooms.toList() : [],
        'bat_dau': start.toUtc().toIso8601String(), 'ket_thuc': end.toUtc().toIso8601String(),
        'giu_anh': [for (final image in kept) image['key']],
      }, [for (final file in added) (file.name, formats[file.extension!.toLowerCase()]!, file.bytes!)]);
      if (mounted) Navigator.pop(context, true);
    } catch (exception) {
      if (mounted) setState(() { busy = false; error = '$exception'; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final applies = scope == 'phong' ? rooms : branches;
    final options = rows(widget.catalog[scope == 'phong' ? 'phong' : 'chi_nhanh']);
    Widget imageTile(Widget image, VoidCallback remove) => SizedBox(width: 88, height: 74,
      child: Stack(fit: StackFit.expand, children: [
        ClipRRect(borderRadius: BorderRadius.circular(10), child: image),
        Positioned(right: 0, top: 0, child: IconButton.filledTonal(
          tooltip: 'Bỏ ảnh', onPressed: busy ? null : remove, icon: const Icon(Icons.close, size: 15))),
      ]));
    return PopScope(canPop: !busy, child: Scaffold(
      appBar: AppBar(title: Text(widget.combo == null ? 'Tạo combo' : 'Sửa combo')),
      body: Form(key: form, child: ListView(padding: const EdgeInsets.all(16), children: [
        Text('Ảnh combo', style: theme.textTheme.titleMedium),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final image in kept)
            imageTile(photo(label(image, 'url')), () => setState(() => kept.remove(image))),
          for (final file in added)
            imageTile(Image.memory(file.bytes!, fit: BoxFit.cover), () => setState(() => added.remove(file))),
          OutlinedButton.icon(onPressed: busy ? null : images, icon: const Icon(Icons.add_a_photo_outlined),
            label: Text('Ảnh (${kept.length + added.length}/8)')),
        ]),
        const SizedBox(height: 18),
        TextFormField(initialValue: name, maxLength: 150, decoration: const InputDecoration(labelText: 'Tên combo'),
          onChanged: (value) => name = value.trim(), validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên combo' : null),
        DropdownButtonFormField<bool>(initialValue: hourly, decoration: const InputDecoration(labelText: 'Loại combo'),
          items: const [DropdownMenuItem(value: false, child: Text('Dịch vụ')), DropdownMenuItem(value: true, child: Text('Theo giờ'))],
          onChanged: busy ? null : (value) => setState(() => hourly = value ?? false)),
        const SizedBox(height: 10),
        TextFormField(initialValue: price, keyboardType: TextInputType.number,
          decoration: const InputDecoration(labelText: 'Giá combo (đ)'), onChanged: (value) => price = value.trim(),
          validator: (value) { final n = int.tryParse(value ?? ''); return n == null || n < 0 || n > 1000000000000 ? 'Nhập giá hợp lệ' : null; }),
        if (hourly) ...[
          const SizedBox(height: 10),
          TextFormField(initialValue: hours, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: 'Số giờ bao gồm'),
            onChanged: (value) => hours = value.trim(),
            validator: (value) { final n = int.tryParse(value ?? ''); return n == null || n < 1 || n > 744 ? 'Nhập từ 1 đến 744 giờ' : null; }),
        ],
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(initialValue: scope, isExpanded: true, decoration: const InputDecoration(labelText: 'Phạm vi áp dụng'),
          items: [for (final item in comboScopes.entries) DropdownMenuItem(value: item.key, child: Text(item.value))],
          onChanged: busy ? null : (value) => setState(() => scope = value ?? scope)),
        if (scope != 'toan_he_thong')
          ExpansionTile(title: Text('Đã chọn ${applies.length} ${scope == 'phong' ? 'phòng' : 'chi nhánh'}'),
            initiallyExpanded: applies.isEmpty,
            children: [for (final option in options) CheckboxListTile(
              value: applies.contains(option['id']),
              title: Text(scope == 'phong' ? label(option, 'ten_phong', label(option, 'ma_phong')) : label(option, 'ten_homestay')),
              subtitle: scope == 'phong' ? Text(label(option, 'ten_homestay')) : null,
              onChanged: busy ? null : (checked) => setState(() {
                final id = label(option, 'id');
                if (checked == true) { applies.add(id); } else { applies.remove(id); }
              }))]),
        for (final first in [true, false])
          ListTile(contentPadding: EdgeInsets.zero, leading: const Icon(Icons.calendar_today_outlined),
            title: Text(first ? 'Bắt đầu áp dụng' : 'Kết thúc áp dụng'),
            subtitle: Text(DateFormat('dd/MM/yyyy · HH:mm').format(first ? start : end)),
            onTap: busy ? null : () => pick(first)),
        DropdownButtonFormField<String>(initialValue: status, isExpanded: true, decoration: const InputDecoration(labelText: 'Trạng thái'),
          items: [for (final value in {'Đang bán', 'Tạm ngưng', status}) DropdownMenuItem(value: value, child: Text(value))],
          onChanged: busy ? null : (value) => status = value ?? status),
        const SizedBox(height: 10),
        TextFormField(initialValue: description, maxLines: 3, maxLength: 5000,
          decoration: const InputDecoration(labelText: 'Mô tả'), onChanged: (value) => description = value.trim()),
        if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 10),
          child: Text(error!, style: TextStyle(color: theme.colorScheme.error))),
        FilledButton.icon(onPressed: busy ? null : save, icon: const Icon(Icons.check),
          label: Text(busy ? 'Đang lưu…' : 'Lưu combo')),
      ])),
    ));
  }
}
