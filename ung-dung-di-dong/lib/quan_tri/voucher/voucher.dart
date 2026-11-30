import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../dung_chung/api.dart';
import '../../khach/trang_chu/trang_khach.dart' show money;

class VoucherPage extends StatefulWidget {
  const VoucherPage({super.key, required this.api});
  final Api api;
  @override
  State<VoucherPage> createState() => _VoucherPageState();
}

class _VoucherPageState extends State<VoucherPage> {
  late Future<dynamic> data = widget.api.request('/voucher', admin: true);
  bool busy = false;

  Future<void> edit(Json catalog, [Json? item]) async {
    final source = item ?? <String, dynamic>{};
    const labels = {
      'ma_khuyen_mai': 'Mã voucher',
      'ten_khuyen_mai': 'Tên voucher',
      'gia_tri': 'Giá trị giảm',
      'giam_toi_da': 'Giảm tối đa',
      'don_toi_thieu': 'Đơn tối thiểu',
      'gioi_han_su_dung': 'Giới hạn sử dụng',
    };
    final values = {
      for (final key in labels.keys) key: label(source, key, key == 'don_toi_thieu' ? '0' : ''),
    };
    var kind = label(source, 'loai_giam', 'Phần trăm');
    if (kind == 'Số tiền' && item != null)
      values['gia_tri'] = ((num.tryParse(values['gia_tri']!) ?? 0) / 1000).toString().replaceFirst(
        RegExp(r'\.0$'),
        '',
      );
    var state = label(source, 'trang_thai', 'Đang hoạt động');
    var branch = label(source, 'homestay_id');
    var start = DateTime.tryParse(label(source, 'bat_dau'))?.toLocal() ?? DateTime.now();
    var end =
        DateTime.tryParse(label(source, 'ket_thuc'))?.toLocal() ??
        start.add(const Duration(days: 30));
    final form = GlobalKey<FormState>();
    final saved = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(item == null ? 'Thêm voucher' : 'Sửa voucher'),
          scrollable: true,
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Kiểu giảm'),
                  items: [
                    for (final value in ['Phần trăm', 'Số tiền'])
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (value) => update(() {
                    kind = value ?? kind;
                    values['gia_tri'] = '';
                    values['giam_toi_da'] = '';
                  }),
                ),
                for (final pair in [
                  ['ma_khuyen_mai', 'ten_khuyen_mai'],
                  ['gia_tri', if (kind == 'Phần trăm') 'giam_toi_da'],
                  ['don_toi_thieu', 'gioi_han_su_dung'],
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 5),
                    child: Row(
                      children: [
                        for (final key in pair)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 3),
                              child: TextFormField(
                                key: ValueKey((key, kind)),
                                initialValue: values[key],
                                decoration: InputDecoration(
                                  labelText: key == 'gia_tri' && kind == 'Số tiền'
                                      ? 'Số tiền giảm'
                                      : labels[key],
                                  suffixText: key == 'gia_tri'
                                      ? (kind == 'Phần trăm' ? '%' : '.000 đ')
                                      : null,
                                ),
                                keyboardType: key.endsWith('mai')
                                    ? TextInputType.text
                                    : TextInputType.number,
                                validator: (value) {
                                  if (key.endsWith('mai'))
                                    return (value ?? '').trim().isEmpty ? 'Bắt buộc' : null;
                                  final number = key == 'gia_tri' && kind == 'Số tiền'
                                      ? double.tryParse(value ?? '')
                                      : int.tryParse(value ?? '');
                                  if (key == 'gia_tri' &&
                                      (number == null ||
                                          !number.isFinite ||
                                          number <= 0 ||
                                          (kind == 'Phần trăm' && number > 100) ||
                                          number > 1000000000))
                                    return 'Giá trị không hợp lệ';
                                  return null;
                                },
                                onChanged: (value) => values[key] = value.trim(),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: branch,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Chi nhánh'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Toàn hệ thống')),
                    for (final row in rows(catalog['chi_nhanh']))
                      DropdownMenuItem(
                        value: label(row, 'id'),
                        child: Text(label(row, 'ten_homestay'), overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (value) => branch = value ?? '',
                ),
                DropdownButtonFormField<String>(
                  initialValue: state,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: [
                    for (final value in {'Đang hoạt động', 'Tạm ngưng', state})
                      DropdownMenuItem(value: value, child: Text(value)),
                  ],
                  onChanged: (value) => state = value ?? state,
                ),
                for (final first in [true, false])
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(first ? 'Bắt đầu' : 'Kết thúc'),
                    subtitle: Text(DateFormat('dd/MM/yyyy HH:mm').format(first ? start : end)),
                    onTap: () async {
                      final current = first ? start : end;
                      final date = await showDatePicker(
                        context: context,
                        initialDate: current,
                        firstDate: DateTime(2020),
                        lastDate: DateTime(2100),
                      );
                      if (!context.mounted || date == null) return;
                      final time = await showTimePicker(
                        context: context,
                        initialTime: TimeOfDay.fromDateTime(current),
                      );
                      if (context.mounted && time != null)
                        update(() {
                          final value = DateTime(
                            date.year,
                            date.month,
                            date.day,
                            time.hour,
                            time.minute,
                          );
                          if (first) {
                            start = value;
                          } else {
                            end = value;
                          }
                        });
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(
              onPressed: () {
                if (form.currentState?.validate() == true) Navigator.pop(context, true);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || saved != true) return;
    setState(() => busy = true);
    try {
      await widget.api.request(
        item == null ? '/voucher' : '/voucher/${item['id']}',
        admin: true,
        method: item == null ? 'POST' : 'PUT',
        body: {
          ...values,
          'gia_tri': kind == 'Số tiền'
              ? (double.parse(values['gia_tri']!) * 1000).round()
              : int.parse(values['gia_tri']!),
          'giam_toi_da': kind == 'Phần trăm' ? values['giam_toi_da'] : null,
          'loai_giam': kind,
          'trang_thai': state,
          'homestay_id': branch,
          'bat_dau': start.toUtc().toIso8601String(),
          'ket_thuc': end.toUtc().toIso8601String(),
        },
      );
      if (mounted) setState(() => data = widget.api.request('/voucher', admin: true));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: data,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      if (snapshot.data is! Map) return const Center(child: CircularProgressIndicator());
      final catalog = Map<String, dynamic>.from(snapshot.data as Map);
      final vouchers = rows(catalog['voucher']);
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton.filled(
              tooltip: 'Thêm voucher',
              onPressed: busy ? null : () => edit(catalog),
              icon: const Icon(Icons.add),
            ),
          ),
          if (vouchers.isEmpty) const Text('Chưa có voucher.'),
          for (final row in vouchers)
            Card(
              child: ListTile(
                title: Text(label(row, 'ten_khuyen_mai')),
                subtitle: Text(
                  '${label(row, 'ma_khuyen_mai')} · ${row['loai_giam'] == 'Phần trăm' ? "${row['gia_tri']}%" : money(row['gia_tri'])}\n${label(row, 'trang_thai')}',
                ),
                trailing: IconButton(
                  tooltip: 'Sửa voucher',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: busy ? null : () => edit(catalog, row),
                ),
              ),
            ),
        ],
      );
    },
  );
}
