import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import '../../dung_chung/api.dart';
import '../../dung_chung/thong_bao.dart';
import '../charmy_logo.dart';

class TaiKhoan extends StatefulWidget {
  const TaiKhoan({super.key, required this.api, this.active = true, this.onChanged});
  final Api api;
  final bool active;
  final VoidCallback? onChanged;
  @override
  State<TaiKhoan> createState() => _TaiKhoanState();
}

class _TaiKhoanState extends State<TaiKhoan> with SingleTickerProviderStateMixin {
  late final AnimationController motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  )..repeat(reverse: true);
  final email = TextEditingController(), password = TextEditingController();
  final signupPhone = TextEditingController();
  bool remember = true, registering = false;
  String? notice;
  bool busy = false;
  String? error;
  Future<dynamic>? orders;
  int orderTab = 0, orderPage = 0;
  bool orderBusy = false;
  Timer? cancelClock;
  bool canCancel(Json d) {
    final checkIn = DateTime.tryParse('${d['nhan_phong_luc']}');
    return d['co_the_sua'] == true &&
        d['chua_thanh_toan'] == true &&
        checkIn != null &&
        DateTime.now().isBefore(checkIn.subtract(const Duration(minutes: 15)));
  }

  @override
  void didUpdateWidget(covariant TaiKhoan oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.active && !oldWidget.active && widget.api.token != null)
      orders = widget.api.request('/don-cua-toi');
  }

  static int orderGroup(Json d) {
    final raw = label(d, 'trang_thai');
    final deadline = DateTime.tryParse('${d['het_han_giu_cho']}');
    if (['Đã hủy', 'Hết hạn'].contains(raw) ||
        (raw == 'Chờ xác nhận' && deadline != null && !deadline.isAfter(DateTime.now())))
      return 2;
    return raw == 'Đã trả phòng' || d['da_tra_phong_luc'] != null ? 1 : 0;
  }

  String orderTime(dynamic value) {
    final date = DateTime.tryParse('$value')?.toUtc().add(const Duration(hours: 7));
    if (date == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.hour)}:${two(date.minute)} ${two(date.day)}/${two(date.month)}';
  }

  Future<void> orderAction(Json d, String suffix, String method, Json body, String success) async {
    if (orderBusy) return;
    setState(() => orderBusy = true);
    final code = label(d, 'ma_dat_phong');
    Object? failure;
    try {
      await widget.api.request(
        '/don-cua-toi/${Uri.encodeComponent(code)}$suffix',
        method: method,
        body: body,
      );
    } catch (e) {
      failure = e;
    }
    final updated = widget.api.request('/don-cua-toi');
    try {
      if (failure != null) {
        final latest = await updated;
        final order = rows(latest is Map ? latest['don'] ?? latest['don_dat_phong'] : latest)
            .where((row) => label(row, 'ma_dat_phong') == code)
            .firstOrNull;
        if (order != null &&
            (body['huy'] == true && order['trang_thai'] == 'Đã hủy' ||
                suffix == '/xac-nhan-phong' && order['khach_xac_nhan_den_luc'] != null)) {
          failure = null;
        }
      }
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      orders = updated;
      orderBusy = false;
      if (failure == null && body['huy'] == true) {
        orderTab = 2;
        orderPage = 0;
      }
    });
    if (failure == null) {
      thongBaoGiuaTrang(context, success);
      widget.onChanged?.call();
      return;
    }
    final fallback = body['huy'] == true
        ? 'Chưa xác nhận được kết quả hủy đơn.'
        : suffix == '/xac-nhan-phong'
            ? 'Chưa xác nhận được việc nhận phòng.'
            : 'Chưa lưu được đánh giá. Vui lòng thử lại.';
    thongBaoGiuaTrang(context, thongBaoLoi(failure, fallback: fallback));
  }

  Future<void> showOrderDetails(Json order) async {
    final combos = rows(order['combo_da_chon']);
    final remaining = (num.tryParse('${order['tong_tien']}') ?? 0) -
        (num.tryParse('${order['tien_da_thanh_toan']}') ?? 0);
    final qr = orderGroup(order) == 0 &&
        ['Đã xác nhận', 'Đã nhận phòng'].contains(order['trang_thai']) &&
        order['trang_thai_thanh_toan'] != 'Đủ' && remaining > 0
        ? widget.api.request('/don-cua-toi/${Uri.encodeComponent(label(order, 'ma_dat_phong'))}/qr-thanh-toan')
        : null;
    final cancelRequested = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(label(order, 'ten_phong')),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(label(order, 'ma_dat_phong')),
            Text(label(order, 'hinh_thuc_dat')),
            Text("Nhận phòng: ${orderTime(order['nhan_phong_luc'])}"),
            Text("Trả phòng: ${orderTime(order['tra_phong_luc'])}"),
            if (combos.isNotEmpty) ...[
              const SizedBox(height: 12),
              const Text('Combo đã dùng'),
              for (final combo in combos)
                Text("${label(combo, 'ten_combo')} ×${combo['so_luong'] ?? 1}"),
            ],
            const SizedBox(height: 12),
            Text("Tổng tiền: ${order['tong_tien'] ?? 0} ₫"),
            if (qr != null)
              FutureBuilder<dynamic>(
                future: qr,
                builder: (context, snapshot) {
                  if (snapshot.hasError) return const Text('Chưa tải được QR chuyển khoản.');
                  if (snapshot.connectionState != ConnectionState.done)
                    return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Đang tải mã QR…'));
                  final payment = snapshot.data;
                  if (payment is! Map) return const Text('Chi nhánh chưa có QR cho đơn này.');
                  final image = payment['anh_png'];
                  if (image is! String || !image.startsWith('data:image/png;base64,')) {
                    return const Text('Chưa tải được QR chuyển khoản.');
                  }
                  return Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('QR chuyển khoản · ${label(order, 'ten_homestay')}'),
                        Image.memory(base64Decode(image.substring(image.indexOf(',') + 1)),
                          width: 180, height: 180, semanticLabel: 'QR chuyển khoản'),
                        Text("${payment['so_tien']} ₫ · ${payment['ten_chu_tai_khoan']}"),
                        Text("${payment['so_tai_khoan']} · ${payment['noi_dung']}"),
                      ],
                    ),
                  );
                },
              ),
            if (orderGroup(order) == 0) ...[
              const SizedBox(height: 12),
              TextButton(
                onPressed: orderBusy || !canCancel(order)
                    ? null
                    : () => Navigator.pop(context, true),
                child: const Text('Hủy đơn'),
              ),
              Text(
                'Được hủy trước giờ check-in 15 phút.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Đóng'),
          ),
        ],
      ),
    );
    if (cancelRequested == true && mounted && canCancel(order)) {
      await cancelOrder(order);
    }
  }

  Future<void> cancelOrder(Json d) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hủy đơn?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Giữ đơn')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Xác nhận hủy')),
        ],
      ),
    );
    if (confirmed == true && mounted && canCancel(d))
      await orderAction(d, '', 'PATCH', {'huy': true}, 'Đã hủy đơn');
  }

  Future<void> reviewOrder(Json d) async {
    var stars = 0;
    var message = '';
    final result = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          scrollable: true,
          title: const Text('Đánh giá kỳ nghỉ'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                children: [
                  for (var n = 1; n <= 5; n++)
                    IconButton(
                      tooltip: '$n sao',
                      color: Colors.amber,
                      onPressed: () => update(() => stars = n),
                      icon: Icon(n <= stars ? Icons.star : Icons.star_border),
                    ),
                ],
              ),
              TextField(
                maxLength: 2000,
                maxLines: 3,
                decoration: const InputDecoration(),
                onChanged: (value) => message = value,
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Đóng')),
            FilledButton(
              onPressed: stars == 0 ? null : () => Navigator.pop(c, true),
              child: const Text('Gửi đánh giá'),
            ),
          ],
        ),
      ),
    );
    if (result == true && mounted)
      await orderAction(d, '/danh-gia', 'POST', {
        'so_sao': stars,
        'noi_dung': message,
      }, 'Đã gửi đánh giá');
  }

  @override
  void initState() {
    super.initState();
    if (widget.api.token != null) orders = widget.api.request('/don-cua-toi');
    cancelClock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && widget.active && orderTab == 0) setState(() {});
    });
  }

  @override
  void dispose() {
    cancelClock?.cancel();
    motion.dispose();
    email.dispose();
    password.dispose();
    signupPhone.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.of(context).disableAnimations) {
      motion.stop();
    } else if (!motion.isAnimating) {
      motion.repeat(reverse: true);
    }
  }

  Future<void> action() async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final session = await widget.api.request(
        registering ? '/dang-ky' : '/dang-nhap',
        auth: true,
        body: {
          'email': email.text.trim(),
          'matKhau': password.text,
          if (registering) 'so_dien_thoai': signupPhone.text.trim(),
        },
      );
      if (registering) {
        if (mounted)
          setState(() {
            registering = false;
            notice = label(session, 'thong_bao');
            password.clear();
            signupPhone.clear();
          });
        return;
      }
      await widget.api.signIn(Map<String, dynamic>.from(session as Map), remember: remember);
      if (mounted) setState(() => orders = widget.api.request('/don-cua-toi'));
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Tài khoản'),
      actions: [
        if (widget.api.token != null)
          IconButton(
            tooltip: 'Đăng xuất',
            icon: const Icon(Icons.logout),
            onPressed: () {
              widget.api.token = null;
              widget.api.guest = null;
              setState(() {
                orders = null;
              });
            },
          ),
      ],
    ),
    body: Stack(
      children: [
        Positioned.fill(
          child: AnimatedBuilder(
            animation: motion,
            builder: (context, _) => DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment(-1 + motion.value * 2, -.5 + motion.value),
                  radius: 1.4,
                  colors: const [Color(0xff513925), Color(0xff191410)],
                ),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 480),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: widget.api.token == null
                  ? Card(
                      color: const Color(0xff261e18),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                        side: const BorderSide(color: Color(0xff715333)),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.all(22),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Image.memory(
                                charmyLogo,
                                width: 144,
                                height: 144,
                                fit: BoxFit.contain,
                                semanticLabel: 'Charmy Homestay',
                              ),
                            ),
                            const SizedBox(height: 16),
                            Text(
                              registering ? 'Tạo tài khoản' : 'Đăng nhập',
                              textAlign: TextAlign.center,
                              style: Theme.of(context).textTheme.headlineSmall,
                            ),
                            const SizedBox(height: 24),
                            TextField(
                              controller: email,
                              keyboardType: TextInputType.emailAddress,
                              decoration: const InputDecoration(labelText: 'Email'),
                            ),
                            const SizedBox(height: 12),
                            if (registering) ...[
                              TextField(
                                controller: signupPhone,
                                keyboardType: TextInputType.phone,
                                autofillHints: const [AutofillHints.telephoneNumber],
                                decoration: const InputDecoration(labelText: 'Số điện thoại'),
                              ),
                              const SizedBox(height: 12),
                            ],
                            TextField(
                              controller: password,
                              obscureText: true,
                              decoration: const InputDecoration(labelText: 'Mật khẩu'),
                            ),
                            const SizedBox(height: 16),
                            if (notice != null) Text(notice!),
                            if (!registering)
                              CheckboxListTile(
                                controlAffinity: ListTileControlAffinity.leading,
                                contentPadding: EdgeInsets.zero,
                                title: const Text('Ghi nhớ đăng nhập'),
                                value: remember,
                                onChanged: busy
                                    ? null
                                    : (value) => setState(() => remember = value ?? false),
                              ),
                            if (error != null)
                              Padding(
                                padding: const EdgeInsets.symmetric(vertical: 16),
                                child: Text(error!),
                              ),
                            const SizedBox(height: 16),
                            FilledButton(
                              onPressed: busy ? null : action,
                              child: Text(
                                busy
                                    ? 'Vui lòng chờ…'
                                    : registering
                                    ? 'Đăng ký'
                                    : 'Đăng nhập',
                              ),
                            ),
                            TextButton(
                              onPressed: busy
                                  ? null
                                  : () => setState(() {
                                      registering = !registering;

                                      error = null;
                                      notice = null;
                                    }),
                              child: Text(registering ? 'Quay lại đăng nhập' : 'Tạo tài khoản'),
                            ),
                          ],
                        ),
                      ),
                    )
                  : FutureBuilder<dynamic>(
                      future: orders,
                      builder: (context, snapshot) {
                        if (snapshot.hasError)
                          return Column(
                            children: [
                              Text(thongBaoLoi(snapshot.error)),
                              TextButton(
                                onPressed: () =>
                                    setState(() => orders = widget.api.request('/don-cua-toi')),
                                child: const Text('Thử lại'),
                              ),
                            ],
                          );
                        if (!snapshot.hasData)
                          return const Center(child: CircularProgressIndicator());
                        final value = snapshot.data;
                        final list = rows(
                          value is Map ? value['don'] ?? value['don_dat_phong'] : value,
                        );
                        const tabs = ['Đơn đặt', 'Đã hoàn thành', 'Đơn hủy'];
                        final selected = list.where((d) => orderGroup(d) == orderTab).toList();
                        final pages = selected.isEmpty ? 1 : (selected.length + 5) ~/ 6;
                        final page = orderPage < pages ? orderPage : pages - 1;
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Wrap(
                              spacing: 8,
                              children: [
                                for (var i = 0; i < tabs.length; i++)
                                  ChoiceChip(
                                    label: Text(tabs[i]),
                                    selected: orderTab == i,
                                    onSelected: (_) => setState(() {
                                      orderTab = i;
                                      orderPage = 0;
                                    }),
                                  ),
                              ],
                            ),
                            if (selected.isEmpty) const Text('Chưa có đơn trong mục này.'),
                            for (final d in selected.skip(page * 6).take(6))
                              Card(
                                child: Padding(
                                  padding: const EdgeInsets.all(14),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        label(d, 'ten_phong'),
                                        style: Theme.of(context).textTheme.titleMedium,
                                      ),
                                      Text(
                                        "${label(d, 'ma_dat_phong')} · ${label(d, 'trang_thai')}",
                                      ),
                                      Text(
                                        [
                                          if (d['hinh_thuc_dat'] != null) label(d, 'hinh_thuc_dat'),
                                          "${orderTime(d['nhan_phong_luc'])} – ${orderTime(d['tra_phong_luc'])}",
                                        ].join(' · '),
                                      ),
                                      Text(
                                        "Tổng tiền: ${d['tong_tien'] ?? 0} ₫ · ${label(d, 'trang_thai_thanh_toan')}",
                                      ),
                                      if ((num.tryParse('${d['tien_giam']}') ?? 0) > 0)
                                        Text("Đã giảm: ${d['tien_giam']} ₫"),
                                      Wrap(
                                        spacing: 8,
                                        children: [
                                          TextButton(
                                            onPressed: () => showOrderDetails(d),
                                            child: const Text('Chi tiết'),
                                          ),
                                          if (d['can_xac_nhan_den'] == true)
                                            TextButton(
                                              onPressed: orderBusy
                                                  ? null
                                                  : () => orderAction(
                                                      d,
                                                      '/xac-nhan-phong',
                                                      'POST',
                                                      {},
                                                      'Đã đến nhận phòng',
                                                    ),
                                              child: const Text('Báo đã đến nhận phòng'),
                                            ),
                                          if (orderTab == 0)
                                            TextButton(
                                              onPressed: orderBusy || !canCancel(d)
                                                  ? null
                                                  : () => cancelOrder(d),
                                              child: const Text('Hủy đơn'),
                                            ),
                                          if (orderTab == 1 && d['diem_danh_gia'] == null)
                                            TextButton.icon(
                                              onPressed: orderBusy ? null : () => reviewOrder(d),
                                              icon: const Icon(Icons.star_outline),
                                              label: const Text('Đánh giá'),
                                            ),
                                          if (d['diem_danh_gia'] != null)
                                            Text("★ ${d['diem_danh_gia']}"),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            if (pages > 1)
                              Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  IconButton(
                                    tooltip: 'Trang trước',
                                    onPressed: page == 0
                                        ? null
                                        : () => setState(() => orderPage = page - 1),
                                    icon: const Icon(Icons.chevron_left),
                                  ),
                                  Text('${page + 1} / $pages'),
                                  IconButton(
                                    tooltip: 'Trang sau',
                                    onPressed: page + 1 >= pages
                                        ? null
                                        : () => setState(() => orderPage = page + 1),
                                    icon: const Icon(Icons.chevron_right),
                                  ),
                                ],
                              ),
                          ],
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    ),
  );
}