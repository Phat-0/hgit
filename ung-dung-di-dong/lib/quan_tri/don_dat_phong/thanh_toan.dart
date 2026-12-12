import 'package:flutter/material.dart';
import '../../dung_chung/api.dart';

class ThanhToanQuanTri extends StatefulWidget {
  const ThanhToanQuanTri({super.key, required this.api, required this.onGuest});
  final Api api;
  final VoidCallback onGuest;

  @override
  State<ThanhToanQuanTri> createState() => _ThanhToanQuanTriState();
}

class _ThanhToanQuanTriState extends State<ThanhToanQuanTri> {
  static const banks = {
    '970436': 'Vietcombank',
    '970418': 'BIDV',
    '970415': 'VietinBank',
    '970405': 'Agribank',
    '970422': 'MB',
    '970407': 'Techcombank',
    '970416': 'ACB',
    '970432': 'VPBank',
    '970403': 'Sacombank',
    '970423': 'TPBank',
    '970437': 'HDBank',
    '970448': 'OCB',
  };
  late Future<dynamic> data = widget.api.request('/thanh-toan', admin: true);
  bool saving = false;

  Future<void> edit(List<Json> branches, [Json? row]) async {
    final form = GlobalKey<FormState>();
    final initial = row ?? <String, dynamic>{};
    var bank = label(initial, 'ngan_hang');
    var name = label(initial, 'ten_chu_tai_khoan');
    var number = label(initial, 'so_tai_khoan');
    final selected = <String>{if (row != null) label(row, 'homestay_id')};
    final save = await showDialog<bool>(
      context: context,
      builder: (dialog) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: Text(
            row == null ? 'Thêm thanh toán mới' : 'Cấu hình thanh toán',
          ),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: banks.containsKey(bank) ? bank : null,
                  decoration: const InputDecoration(labelText: 'Ngân hàng'),
                  isExpanded: true,
                  items: [
                    for (final item in banks.entries)
                      DropdownMenuItem(
                        value: item.key,
                        child: Text(item.value),
                      ),
                  ],
                  onChanged: (value) => bank = value ?? '',
                  validator: (value) => value == null ? 'Chọn ngân hàng' : null,
                ),
                const SizedBox(height: 8),
                TextFormField(
                  initialValue: name,
                  maxLength: 70,
                  decoration: const InputDecoration(
                    labelText: 'Tên chủ tài khoản',
                  ),
                  onChanged: (value) => name = value.trim(),
                  validator: (_) =>
                      name.length < 2 ? 'Nhập tên chủ tài khoản' : null,
                ),
                TextFormField(
                  initialValue: number,
                  maxLength: 25,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Số tài khoản'),
                  onChanged: (value) => number = value.trim(),
                  validator: (_) => RegExp(r'^[0-9]{5,25}$').hasMatch(number)
                      ? null
                      : 'Nhập từ 5 đến 25 chữ số',
                ),
                const ListTile(title: Text('Chi nhánh áp dụng')),
                for (final branch in branches)
                  CheckboxListTile(
                    title: Text(label(branch, 'ten_homestay')),
                    value: selected.contains(branch['homestay_id']),
                    onChanged: (value) => update(() {
                      final id = label(branch, 'homestay_id');
                      if (value == true) {
                        selected.add(id);
                      } else {
                        selected.remove(id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              child: const Text('Hủy'),
            ),
            FilledButton(
              onPressed: selected.isEmpty
                  ? null
                  : () {
                      if (form.currentState?.validate() == true)
                        Navigator.pop(dialog, true);
                    },
              child: const Text('Lưu thanh toán'),
            ),
          ],
        ),
      ),
    );
    if (save != true || !mounted) return;
    setState(() => saving = true);
    try {
      await widget.api.request(
        '/thanh-toan',
        admin: true,
        method: 'PUT',
        body: {
          'ngan_hang': bank,
          'ten_chu_tai_khoan': name,
          'so_tai_khoan': number,
          'chi_nhanh': selected.toList(),
        },
      );
      if (mounted)
        setState(() => data = widget.api.request('/thanh-toan', admin: true));
    } catch (error) {
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Thanh toán'),
      actions: [
        IconButton(
          tooltip: 'Giao diện khách',
          onPressed: widget.onGuest,
          icon: const Icon(Icons.swap_horiz),
        ),
      ],
    ),
    body: FutureBuilder<dynamic>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
        if (!snapshot.hasData)
          return const Center(child: CircularProgressIndicator());
        final branches = rows(snapshot.data);
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            FilledButton.icon(
              onPressed: saving || branches.isEmpty
                  ? null
                  : () => edit(branches),
              icon: const Icon(Icons.add),
              label: const Text('Thêm thanh toán mới'),
            ),
            for (final row in branches)
              ListTile(
                title: Text(label(row, 'ten_homestay')),
                subtitle: Text(
                  row['ngan_hang'] == null
                      ? 'Chưa cấu hình'
                      : '${banks[row['ngan_hang']] ?? row['ngan_hang']} · ${row['ten_chu_tai_khoan']} · ${row['so_tai_khoan']}',
                ),
                trailing: IconButton(
                  tooltip: 'Cấu hình',
                  icon: const Icon(Icons.edit_outlined),
                  onPressed: saving ? null : () => edit(branches, row),
                ),
              ),
          ],
        );
      },
    ),
  );
}
