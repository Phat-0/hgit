import 'dart:async';
import 'package:flutter/material.dart';
import '../dung_chung/api.dart';
import 'trang_chu/trang_khach.dart';
import 'tai_khoan/tai_khoan.dart';
import 'tro_chuyen/tro_chuyen.dart';
import '../quan_tri/trang_quan_tri.dart';

class KhungUngDung extends StatefulWidget {
  const KhungUngDung({super.key, required this.api, required this.scale, required this.onScale});
  final Api api;
  final double scale;
  final ValueChanged<double> onScale;
  @override
  State<KhungUngDung> createState() => _KhungUngDungState();
}

class _KhungUngDungState extends State<KhungUngDung> {
  int page = 0;
  final visited = <int>[0];
  Json? access;
  bool checkingAccess = true, adminMode = false;
  int? cartCount;
  Timer? cartRefresh, chatRefresh;
  int unreadChat = 0;
  bool chatHidden = false, chatOpen = false, chatLoading = false;
  Offset? chatPosition;

  @override
  void initState() {
    super.initState();
    loadAccess();
    refreshCart();
    refreshChat();
    chatRefresh = Timer.periodic(const Duration(seconds: 5), (_) => refreshChat());
    cartRefresh = Timer.periodic(const Duration(seconds: 30), (_) => refreshCart());
  }

  @override
  void dispose() {
    cartRefresh?.cancel();
    chatRefresh?.cancel();
    super.dispose();
  }

  Future<void> loadAccess() async {
    try {
      final result = await widget.api.request('/toi', admin: true);
      if (mounted && result is Map && result['duoc_phep'] == true) {
        setState(() {
          access = Map<String, dynamic>.from(result);
          adminMode = true;
        });
      }
    } catch (_) {
    } finally {
      if (mounted) setState(() => checkingAccess = false);
    }
  }

  Future<void> refreshCart() async {
    if (widget.api.token == null) return;
    try {
      final result = await widget.api.request('/gio-hang/so-don');
      if (mounted && result is Map && result['so_don'] is int) {
        setState(() => cartCount = result['so_don'] as int);
      }
    } catch (_) {}
  }

  Future<void> refreshChat() async {
    if (widget.api.token == null || chatLoading || adminMode) return;
    chatLoading = true;
    try {
      final result = await widget.api.request('/chat?don_gian=1');
      final count = result is Map ? (num.tryParse('${result['tong_chua_doc']}') ?? 0).toInt() : 0;
      if (mounted && count != unreadChat) setState(() => unreadChat = count);
    } catch (_) {
    } finally {
      chatLoading = false;
    }
  }

  Future<void> openChat() async {
    if (chatOpen) return;
    chatOpen = true;
    try {
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (context) => SizedBox(
          height: MediaQuery.sizeOf(context).height * .85,
          child: TroChuyen(api: widget.api),
        ),
      );
    } finally {
      chatOpen = false;
      if (mounted) await refreshChat();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (checkingAccess) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (adminMode && access != null) {
      return TrangQuanTri(
        api: widget.api,
        access: access!,
        onGuest: () => setState(() => adminMode = false),
      );
    }
    return Scaffold(
      body: LayoutBuilder(
        builder: (context, box) {
          final width = chatHidden ? 48.0 : 62.0;
          final maxX = (box.maxWidth - width - 8).clamp(0.0, double.infinity).toDouble();
          final maxY = (box.maxHeight - 76).clamp(0.0, double.infinity).toDouble();
          Offset clamp(Offset value) =>
              Offset(value.dx.clamp(0.0, maxX).toDouble(), value.dy.clamp(0.0, maxY).toDouble());
          final position = clamp(chatPosition ?? Offset(maxX, maxY));
          return Stack(
            children: [
              IndexedStack(
                index: visited.indexOf(page),
                children: [
                  for (final section in visited)
                    TickerMode(
                      key: ValueKey(section),
                      enabled: section == page,
                      child: section == 4
                          ? TaiKhoan(
                              api: widget.api,
                              active: page == section,
                              onChanged: refreshCart,
                            )
                          : TrangKhach(
                              api: widget.api,
                              scale: widget.scale,
                              onScale: widget.onScale,
                              section: section,
                              onBookingSaved: refreshCart,
                              adminAction: access == null
                                  ? null
                                  : () => setState(() => adminMode = true),
                            ),
                    ),
                ],
              ),
              Positioned(
                left: position.dx,
                top: position.dy,
                child: chatHidden
                    ? IconButton.filledTonal(
                        tooltip: 'Hiện chat',
                        onPressed: () => setState(() => chatHidden = false),
                        icon: Badge(
                          isLabelVisible: unreadChat > 0,
                          label: Text(unreadChat > 99 ? '99+' : '$unreadChat'),
                          child: const Icon(Icons.chat_bubble_outline, size: 17),
                        ),
                      )
                    : Padding(
                        padding: const EdgeInsets.only(top: 14, left: 6),
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            GestureDetector(
                              onPanUpdate: (event) =>
                                  setState(() => chatPosition = clamp(position + event.delta)),
                              child: FloatingActionButton(
                                heroTag: null,
                                tooltip: 'Mở tin nhắn',
                                onPressed: openChat,
                                child: Badge(
                                  isLabelVisible: unreadChat > 0,
                                  label: Text(unreadChat > 99 ? '99+' : '$unreadChat'),
                                  child: const Icon(Icons.chat_bubble_outline),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              child: SizedBox(
                                width: 25,
                                height: 25,
                                child: IconButton.filledTonal(
                                  padding: EdgeInsets.zero,
                                  tooltip: 'Thu gọn chat',
                                  iconSize: 15,
                                  onPressed: () => setState(() => chatHidden = true),
                                  icon: const Icon(Icons.remove),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          );
        },
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          decoration: const BoxDecoration(
            color: Color(0xff37261c),
            border: Border(top: BorderSide(color: Color(0xff775338))),
          ),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              for (var i = 0; i < 5; i++)
                Expanded(
                  child: Semantics(
                    selected: page == i,
                    button: true,
                    child: InkWell(
                      onTap: () {
                        setState(() {
                          page = i;
                          if (!visited.contains(i)) visited.add(i);
                        });
                        refreshCart();
                      },
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 260),
                              padding: EdgeInsets.all(i == 2 ? 13 : 8),
                              decoration: BoxDecoration(
                                color: i == 2
                                    ? const Color(0xffe9bd80)
                                    : page == i
                                    ? const Color(0xff67482f)
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                              ),
                              child: Badge(
                                isLabelVisible: i == 4 && cartCount != null,
                                label: Text((cartCount ?? 0) > 99 ? '99+' : '${cartCount ?? 0}'),
                                child: Icon(
                                  [
                                    Icons.home_outlined,
                                    Icons.bed_outlined,
                                    Icons.add_circle_outline,
                                    Icons.redeem,
                                    Icons.shopping_bag_outlined,
                                  ][i],
                                  size: i == 2 ? 32 : 25,
                                  color: i == 2 ? const Color(0xff251a15) : const Color(0xffe9bd80),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              ['Trang chủ', 'Phòng', 'Đặt phòng', 'Combo', 'Giỏ hàng'][i],
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 11),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
