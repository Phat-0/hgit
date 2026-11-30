import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api.dart';

class NutThongBao extends StatelessWidget {
  const NutThongBao({super.key, required this.api, this.onBooking});
  final ValueChanged<String>? onBooking;
  final Api api;

  Future<void> open(BuildContext context) async {
    final prefs = await SharedPreferences.getInstance();
    if (!context.mounted) return;
    if (!(prefs.getBool('hien_thong_bao') ?? true)) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Thông báo đang tắt trong Hồ sơ')));
      return;
    }
    final data = api.request('/thong-bao');
    final pageContext = context;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FutureBuilder<dynamic>(
          future: data,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text(thongBaoLoi(snapshot.error)));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final items = rows(snapshot.data);
            return ListView(
              children: [
                const ListTile(title: Text('Thông báo')),
                if (items.isEmpty) const ListTile(title: Text('Chưa có thông báo')),
                for (final item in items)
                  ListTile(
                    leading: Icon(
                      item['da_doc_luc'] == null
                          ? Icons.notifications_active_outlined
                          : Icons.notifications_none,
                    ),
                    title: Text(
                      item['tieu_de'] == 'Đã xác nhận nhận phòng'
                          ? 'Đã đến nhận phòng'
                          : label(item, 'tieu_de'),
                    ),
                    subtitle: Text(label(item, 'noi_dung')),
                    onTap: () async {
                      try {
                        await api.request('/thong-bao/${item['id']}/doc', method: 'PUT');
                        if (context.mounted) {
                          Navigator.pop(context);
                          final payload = item['du_lieu'];
                          if (payload is Map &&
                              payload['ma_voucher'] is String &&
                              pageContext.mounted) {
                            final detail = payload['voucher'];
                            final code = payload['ma_voucher'];
                            await showDialog<void>(
                              context: pageContext,
                              builder: (dialogContext) => AlertDialog(
                                scrollable: true,
                                title: Text(label(item, 'tieu_de')),
                                content: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    SelectableText('Mã: $code'),
                                    if (detail is Map) ...[
                                      Text(
                                        "Mức giảm: ${detail['gia_tri']}${detail['loai_giam'] == 'Phần trăm' ? '%' : ' ₫'}",
                                      ),
                                      Text("Đơn tối thiểu: ${detail['don_toi_thieu'] ?? 0} ₫"),
                                      if (detail['giam_toi_da'] != null)
                                        Text("Giảm tối đa: ${detail['giam_toi_da']} ₫"),
                                      Text("Chi nhánh: ${detail['chi_nhanh'] ?? 'Toàn hệ thống'}"),
                                      Text(
                                        "Thời hạn: ${voucherTime(detail['bat_dau'])} – ${voucherTime(detail['ket_thuc'])}",
                                      ),
                                      Text(
                                        "Giới hạn lượt: ${detail['gioi_han_su_dung'] ?? 'Không giới hạn'}",
                                      ),
                                    ],
                                  ],
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(dialogContext),
                                    child: const Text('Đóng'),
                                  ),
                                ],
                              ),
                            );
                          } else {
                            final id = payload is Map
                                ? payload['dat_phong_id'] ?? payload['ma_dat_phong']
                                : null;
                            if (id is String && id.isNotEmpty) onBooking?.call(id);
                          }
                        }
                      } catch (error) {
                        if (context.mounted)
                          ScaffoldMessenger.of(
                            context,
                          ).showSnackBar(SnackBar(content: Text(thongBaoLoi(error))));
                      }
                    },
                  ),
              ],
            );
          },
        ),
      ),
    );
  }

  String voucherTime(dynamic raw) {
    final date = DateTime.tryParse('$raw')?.toUtc().add(const Duration(hours: 7));
    if (date == null) return '—';
    String two(int n) => n.toString().padLeft(2, '0');
    return '${two(date.hour)}:${two(date.minute)} ${two(date.day)}/${two(date.month)}/${date.year}';
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Thông báo',
    icon: const Icon(Icons.notifications_none),
    onPressed: () => open(context),
  );
}

void thongBaoGiuaTrang(BuildContext context, String message) {
  final overlay = Overlay.of(context, rootOverlay: true);
  final entry = OverlayEntry(builder: (context) => IgnorePointer(
    child: SafeArea(child: Center(child: Padding(
      padding: const EdgeInsets.all(24),
      child: Material(
        color: Theme.of(context).colorScheme.inverseSurface,
        borderRadius: BorderRadius.circular(14),
        elevation: 6,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          child: Semantics(liveRegion: true, child: Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: Theme.of(context).colorScheme.onInverseSurface),
          )),
        ),
      ),
    ))),
  ));
  overlay.insert(entry);
  Future<void>.delayed(const Duration(seconds: 2), () {
    entry.remove();
    entry.dispose();
  });
}
