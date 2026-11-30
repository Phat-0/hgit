import 'package:flutter/material.dart';
import '../dung_chung/api.dart';
import 'charmy_logo.dart';

class TaiKhoan extends StatefulWidget {
  const TaiKhoan({super.key, required this.api});
  final Api api;
  @override
  State<TaiKhoan> createState() => _TaiKhoanState();
}
class _TaiKhoanState extends State<TaiKhoan> with SingleTickerProviderStateMixin {
  late final AnimationController motion = AnimationController(vsync: this, duration: const Duration(seconds: 16))..repeat(reverse: true);
  final email = TextEditingController(), password = TextEditingController();
  bool remember = true, registering = false;
  String? notice;
  bool busy = false;
  String? error;
  Future<dynamic>? orders;
  @override
  void initState() { super.initState(); if (widget.api.token != null) orders = widget.api.request('/don-cua-toi'); }
  @override
  void dispose() { motion.dispose(); email.dispose(); password.dispose(); super.dispose(); }
  @override
  void didChangeDependencies() { super.didChangeDependencies(); if(MediaQuery.of(context).disableAnimations) { motion.stop(); } else if(!motion.isAnimating) { motion.repeat(reverse: true); } }
  Future<void> action() async {
    if (busy) return;
    setState(() { busy = true; error = null; });
    try {
      final session = await widget.api.request(registering ? '/dang-ky' : '/dang-nhap', auth: true,
        body: {'email': email.text.trim(), 'matKhau': password.text});
      if (registering) {
        if (mounted) setState(() {
          registering = false;
          notice = label(session, 'thong_bao');
          password.clear();
        });
        return;
      }
      await widget.api.signIn(Map<String, dynamic>.from(session as Map), remember: remember);
      if (mounted) setState(() => orders = widget.api.request('/don-cua-toi'));
    } catch (e) { if (mounted) setState(() => error = '$e'); }
    finally { if (mounted) setState(() => busy = false); }
  }
  @override
  Widget build(BuildContext context) => Scaffold(appBar: AppBar(title: const Text('Tài khoản'), actions: [if (widget.api.token != null) IconButton(tooltip: 'Đăng xuất', icon: const Icon(Icons.logout), onPressed: () { widget.api.token = null; widget.api.guest = null; setState(() { orders = null; }); })]), body: Stack(children: [Positioned.fill(child: AnimatedBuilder(animation: motion, builder: (context, _) => DecoratedBox(decoration: BoxDecoration(gradient: RadialGradient(center: Alignment(-1 + motion.value * 2, -.5 + motion.value), radius: 1.4, colors: const [Color(0xff513925), Color(0xff191410)]))))), Align(alignment: Alignment.topCenter, child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 480), child: SingleChildScrollView(padding: const EdgeInsets.all(24), child: widget.api.token == null ? Card(color: const Color(0xff261e18), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: const BorderSide(color: Color(0xff715333))), child: Padding(padding: const EdgeInsets.all(22), child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Center(child: Image.memory(charmyLogo, width: 144, height: 144, fit: BoxFit.contain, semanticLabel: 'Charmy Homestay')), const SizedBox(height: 16), Text(registering ? 'Tạo tài khoản' : 'Đăng nhập', textAlign: TextAlign.center, style: Theme.of(context).textTheme.headlineSmall), const SizedBox(height: 24), TextField(controller: email, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email')), const SizedBox(height: 12), TextField(controller: password, obscureText: true, decoration: const InputDecoration(labelText: 'Mật khẩu')), const SizedBox(height: 16), if (notice != null) Text(notice!), if (!registering) CheckboxListTile(controlAffinity: ListTileControlAffinity.leading, contentPadding: EdgeInsets.zero, title: const Text('Ghi nhớ đăng nhập'), value: remember, onChanged: busy ? null : (value) => setState(() => remember = value ?? false)), if (error != null) Padding(padding: const EdgeInsets.symmetric(vertical: 16), child: Text(error!)), const SizedBox(height: 16), FilledButton(onPressed: busy ? null : action, child: Text(busy ? 'Vui lòng chờ…' : registering ? 'Đăng ký' : 'Đăng nhập')), TextButton(onPressed: busy ? null : () => setState(() {
      registering = !registering;

      error = null;
      notice = null;
    }), child: Text(registering ? 'Quay lại đăng nhập' : 'Tạo tài khoản'))]))) : FutureBuilder<dynamic>(future: orders, builder: (context, snapshot) {
      if (snapshot.hasError) return Column(children: [Text('${snapshot.error}'), TextButton(onPressed: () => setState(() => orders = widget.api.request('/don-cua-toi')), child: const Text('Thử lại'))]);
      if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
      final value = snapshot.data;
      final list = rows(value is Map ? value['don'] ?? value['don_dat_phong'] : value);
      return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [Text('Đơn của tôi', style: Theme.of(context).textTheme.titleLarge), const SizedBox(height: 16), if (list.isEmpty) const Text('Chưa có đơn đặt phòng.'), ...list.map((d) => Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label(d, 'ma_dat_phong'), style: Theme.of(context).textTheme.titleMedium), Text(label(d, 'ten_phong')), Text(label(d, 'trang_thai')), Text('${label(d, 'nhan_phong_luc')} → ${label(d, 'tra_phong_luc')}')]))))]);
    }))))]));
}
