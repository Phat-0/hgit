import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../dung_chung/api.dart';

class HoSo extends StatefulWidget {
  const HoSo({super.key, required this.api});
  final Api api;
  @override
  State<HoSo> createState() => _HoSoState();
}

class _HoSoState extends State<HoSo> {
  final name = TextEditingController();
  final phone = TextEditingController();
  String image = '', email = '', accountPhone = '';
  bool busy = true, loaded = false, notices = true;
  String? feedback;

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final result = await widget.api.request('/ho-so', auth: true);
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      name.text = label(result, 'ho_ten');
      phone.text = label(result, 'so_dien_thoai');
      image = label(result, 'anh_dai_dien');
      email = label(result, 'email');
      accountPhone = label(result, 'dien_thoai_tai_khoan');
      setState(() {
        loaded = true;
        notices = prefs.getBool('hien_thong_bao') ?? true;
        feedback = null;
      });
    } catch (error) {
      if (mounted) setState(() => feedback = thongBaoLoi(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      await widget.api.request(
        '/ho-so',
        auth: true,
        method: 'PUT',
        body: {'ho_ten': name.text.trim(), 'so_dien_thoai': phone.text.trim()},
      );
      if (mounted) setState(() => feedback = 'Đã lưu hồ sơ');
    } catch (error) {
      if (mounted) setState(() => feedback = thongBaoLoi(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> pickImage() async {
    setState(() {
      busy = true;
      feedback = null;
    });
    try {
      const formats = {
        'jpg': 'image/jpeg',
        'jpeg': 'image/jpeg',
        'png': 'image/png',
        'webp': 'image/webp',
      };
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: formats.keys.toList(),
        withData: true,
      );
      final file = result?.files.single;
      if (!mounted || file == null) return;
      final mime = formats[file.extension?.toLowerCase()];
      final bytes = file.bytes;
      if (mime == null || bytes == null || file.size > 5 * 1024 * 1024)
        throw const FormatException('Chọn ảnh JPG, PNG hoặc WebP tối đa 5 MB');
      final saved = await widget.api.uploadFile('/ho-so/anh', bytes, file.name, mime, auth: true);
      if (mounted)
        setState(() {
          image = label(saved, 'anh_dai_dien');
          feedback = 'Đã lưu ảnh đại diện';
        });
    } catch (error) {
      if (mounted) setState(() => feedback = thongBaoLoi(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final url = Uri.tryParse(image);
    return AlertDialog(
      scrollable: true,
      title: const Text('Hồ sơ'),
      content: SizedBox(
        width: 420,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (busy) const LinearProgressIndicator(),
            if (loaded) ...[
              Center(
                child: ClipOval(
                  child: SizedBox(
                    width: 88,
                    height: 88,
                    child: url?.scheme == 'https'
                        ? Image.network(
                            image,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Icon(Icons.person_outline, size: 44),
                          )
                        : const Icon(Icons.person_outline, size: 44),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: busy ? null : pickImage,
                icon: const Icon(Icons.photo_library_outlined),
                label: const Text('Chọn ảnh từ thiết bị'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: name,
                enabled: !busy,
                decoration: const InputDecoration(labelText: 'Họ tên'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: phone,
                enabled: !busy,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(labelText: 'Số điện thoại liên hệ'),
              ),
              const SizedBox(height: 8),
              const Divider(),
              Text('Thông tin tài khoản', style: Theme.of(context).textTheme.titleMedium),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Số điện thoại tài khoản'),
                subtitle: Text(accountPhone.isEmpty ? 'Chưa liên kết' : accountPhone),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Email tài khoản'),
                subtitle: Text(email.isEmpty ? 'Chưa liên kết' : email),
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: busy ? null : save, child: const Text('Lưu hồ sơ')),
              SwitchListTile(
                title: const Text('Hiện thông báo trong app'),
                value: notices,
                onChanged: (value) async {
                  setState(() => notices = value);
                  await (await SharedPreferences.getInstance()).setBool('hien_thong_bao', value);
                },
              ),
            ],
            if (feedback != null) Padding(padding: const EdgeInsets.all(8), child: Text(feedback!)),
            OutlinedButton.icon(
              onPressed: () {
                Navigator.of(context).pop();
                widget.api.token = null;
              },
              label: const Text('Đăng xuất'),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Đóng')),
      ],
    );
  }
}
