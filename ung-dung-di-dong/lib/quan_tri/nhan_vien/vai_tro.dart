import 'package:flutter/material.dart';
import '../../dung_chung/api.dart';

class VaiTroPage extends StatefulWidget {
  const VaiTroPage({super.key, required this.api});
  final Api api;
  @override
  State<VaiTroPage> createState() => _VaiTroPageState();
}

class _VaiTroPageState extends State<VaiTroPage> {
  late Future<dynamic> catalog = widget.api.request('/vai-tro', admin: true);
  bool busy = false;
  static const names = {
    'tong-quan': 'Tổng quan',
    'lich': 'Lịch',
    'chi-nhanh': 'Chi nhánh',
    'phong': 'Phòng',
    'loai-phong': 'Loại phòng',
    'goi-combo': 'Combo và Voucher',
    'dat-phong': 'Đơn đặt phòng',
    'trang-chu': 'Trang chủ',
    'danh-gia': 'Đánh giá',
    'tin-nhan': 'Tin nhắn',
    've-sinh': 'Vệ sinh',
    'bao-cao': 'Báo cáo thống kê',
    'khach-hang': 'Khách hàng',
    'chatbot': 'Chatbot',
    'lich-su': 'Lịch sử',
  };

  Future<void> edit(List<String> pages, [Json? role]) async {
    var name = label(role ?? {}, 'ma_vai_tro');
    final selected = (role?['quyen_trang'] as List? ?? []).whereType<String>().toSet();
    final system = role?['he_thong'] == true;
    final payload = await showDialog<Json>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(role == null ? 'Vai trò mới' : 'Sửa quyền vai trò'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: name,
                enabled: !system,
                maxLength: 100,
                decoration: const InputDecoration(labelText: 'Tên vai trò'),
                onChanged: (value) => update(() => name = value.trim()),
              ),
              for (final page in pages)
                CheckboxListTile(
                  title: Text(names[page] ?? page),
                  value: selected.contains(page),
                  onChanged: (checked) => update(() {
                    if (checked == true) {
                      selected.add(page);
                    } else {
                      selected.remove(page);
                    }
                  }),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(
              onPressed: name.length < 2
                  ? null
                  : () => Navigator.pop(context, {'ten': name, 'trang': selected.toList()}),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || payload == null) return;
    setState(() => busy = true);
    try {
      await widget.api.request(
        role == null ? '/vai-tro' : '/vai-tro/${role['id']}',
        admin: true,
        method: role == null ? 'POST' : 'PUT',
        body: payload,
      );
      if (mounted) setState(() => catalog = widget.api.request('/vai-tro', admin: true));
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<dynamic>(
    future: catalog,
    builder: (context, snapshot) {
      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
      if (snapshot.data is! Map) return const Center(child: CircularProgressIndicator());
      final data = snapshot.data as Map;
      final pages = (data['trang'] as List? ?? []).whereType<String>().toList();
      return ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton.filled(
              tooltip: 'Thêm vai trò',
              onPressed: busy ? null : () => edit(pages),
              icon: const Icon(Icons.add),
            ),
          ),
          for (final item in rows(data['vai_tro']))
            Card(
              child: ListTile(
                title: Text(label(item, 'ma_vai_tro')),
                subtitle: Text(
                  (item['quyen_trang'] as List? ?? [])
                      .whereType<String>()
                      .map((id) => names[id] ?? id)
                      .join(', '),
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: busy ? null : () => edit(pages, item),
              ),
            ),
        ],
      );
    },
  );
}
