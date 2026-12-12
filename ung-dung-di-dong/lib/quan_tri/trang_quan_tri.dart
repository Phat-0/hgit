import 'dart:async';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../dung_chung/api.dart';
import '../khach/tro_chuyen/tro_chuyen.dart';
import '../khach/charmy_logo.dart';
import '../khach/trang_chu/trang_khach.dart' show laComboLuuTru, money, nhanLoaiCombo, photo;
import '../khach/tai_khoan/ho_so.dart';
import '../dung_chung/thong_bao.dart';
import 'don_dat_phong/sua_don.dart';
import 'don_dat_phong/thanh_toan.dart';
import 'combo/sua_combo.dart';
import 'voucher/voucher.dart';
import 'nhan_vien/vai_tro.dart';
import 'lich/lich_ngay.dart';
import 'lich/mau_lich.dart';
import 'chi_nhanh/dia_gioi.dart';
import 'chi_nhanh/ghim_chi_nhanh.dart';
import 'package:latlong2/latlong.dart';

class _NhomHoTro extends StatefulWidget {
  const _NhomHoTro({
    required this.api,
    required this.thread,
    required this.open,
    required this.formatTime,
  });
  final String Function(dynamic) formatTime;
  final Api api;
  final Json thread;
  final VoidCallback open;

  @override
  State<_NhomHoTro> createState() => _NhomHoTroState();
}

class _NhomHoTroState extends State<_NhomHoTro> {
  Future<dynamic>? messages;

  @override
  Widget build(BuildContext context) {
    final thread = widget.thread;
    return ExpansionTile(
      leading: const Icon(Icons.layers_outlined),
      title: Text(label(thread, 'ten_hien_thi')),
      subtitle: Text("${label(thread, 'chua_doc')} tin chưa đọc"),
      onExpansionChanged: (expanded) {
        if (expanded && messages == null) {
          setState(() => messages = widget.api.request("/chat/${label(thread, 'id')}/tin-nhan"));
        }
      },
      children: [
        FutureBuilder<dynamic>(
          future: messages,
          builder: (_, snapshot) {
            if (snapshot.hasError) return ListTile(title: Text('${snapshot.error}'));
            if (!snapshot.hasData) return const CircularProgressIndicator();
            final data = snapshot.data;
            final count = int.tryParse(label(thread, 'chua_doc')) ?? 0;
            final incoming = rows(
              data is Map ? data['tin_nhan'] : data,
            ).reversed.where((message) => message['cua_toi'] != true).take(count);
            return Column(
              children: [
                for (final message in incoming)
                  ListTile(
                    title: Text(label(message, 'ten_nguoi_gui')),
                    subtitle: Text(
                      label(message, 'noi_dung', 'Tệp đính kèm'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    trailing: Text(widget.formatTime(message['ngay_gui'])),
                    onTap: widget.open,
                  ),
              ],
            );
          },
        ),
        TextButton(onPressed: widget.open, child: const Text('Mở cuộc trò chuyện')),
      ],
    );
  }
}

class TrangQuanTri extends StatefulWidget {
  const TrangQuanTri({super.key, required this.api, required this.access, required this.onGuest});
  final Api api;
  final Json access;
  final VoidCallback onGuest;
  @override
  State<TrangQuanTri> createState() => _TrangQuanTriState();
}

class _TrangQuanTriState extends State<TrangQuanTri> {
  static const modules = <String, (String, String, IconData)>{
    'tong-quan': ('Tổng quan', '/tong-quan-moi', Icons.dashboard_outlined),
    'lich': ('Lịch phòng', '/lich-phong', Icons.calendar_month),
    've-sinh': ('Vệ sinh', '/ve-sinh', Icons.cleaning_services),
    'tin-nhan': ('Tin nhắn', '/chat', Icons.chat_bubble_outline),
    'dat-phong': ('Đơn đặt phòng', '/lich-phong/don-dat-phong', Icons.receipt_long),
    'thanh-toan': ('Thanh toán', '/thanh-toan', Icons.payments_outlined),
    'chi-nhanh': ('Chi nhánh', '/chi-nhanh', Icons.location_on_outlined),
    'phong': ('Phòng', '/phong', Icons.bed_outlined),
    'loai-phong': ('Loại phòng', '/loai-phong', Icons.meeting_room_outlined),
    'goi-combo': ('Combo', '/combo', Icons.redeem),
    'khach-hang': ('Khách hàng', '/khach-hang', Icons.people_outline),
    'nhan-vien': ('Nhân viên', '/nhan-vien', Icons.badge_outlined),
    'lich-su': ('Lịch sử', '/lich-su', Icons.history),
    'danh-gia': ('Đánh giá', '/danh-gia', Icons.star_outline),
    'trang-chu': ('Trang chủ', '/trang-chu', Icons.home_outlined),
    'chatbot': ('Chatbot', '/chatbot', Icons.auto_awesome),
  };
  String? selected, noticeBooking;
  int noticeRevision = 0;
  bool calendarFullScreen = false;

  @override
  Widget build(BuildContext context) {
    final pages = (widget.access['trang'] as List? ?? [])
        .whereType<String>()
        .where(modules.containsKey)
        .toSet()
        .toList();
    final current = pages.contains(selected) ? selected : pages.firstOrNull;
    final module = modules[current];
    if (current == null || module == null) {
      return Scaffold(
        appBar: AppBar(
          title: Image.memory(
            charmyLogo,
            width: 46,
            height: 46,
            fit: BoxFit.contain,
            semanticLabel: 'Charmy Homestay',
          ),
          actions: [
            IconButton(
              onPressed: widget.onGuest,
              tooltip: 'Giao diện khách',
              icon: const Icon(Icons.swap_horiz),
            ),
          ],
        ),
        body: const Center(child: Text('Chưa có mục được phân công.')),
      );
    }
    return Theme(
      data: ThemeData.light(useMaterial3: true).copyWith(
        scaffoldBackgroundColor: Colors.white,
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff685690)),
      ),
      child: Scaffold(
        body: SafeArea(
          left: calendarFullScreen,
          right: calendarFullScreen,
          top: calendarFullScreen,
          bottom: calendarFullScreen,
          child: current == 'thanh-toan'
              ? ThanhToanQuanTri(api: widget.api, onGuest: widget.onGuest)
              : DuLieuQuanTri(
                  key: ValueKey((current, noticeRevision)),
                  api: widget.api,
                  bookingId: current == 'dat-phong' ? noticeBooking : null,
                  onBooking: pages.contains('dat-phong')
                      ? (id) => setState(() {
                          selected = 'dat-phong';
                          noticeBooking = id;
                          noticeRevision++;
                        })
                      : null,
                  name: module.$1,
                  path: module.$2,
                  type: current,
                  onGuest: widget.onGuest,
                  canChat: pages.contains('tin-nhan'),
                  fullScreen: calendarFullScreen,
                  onFullScreen: () => setState(() => calendarFullScreen = !calendarFullScreen),
                ),
        ),
        bottomNavigationBar: calendarFullScreen
            ? null
            : SafeArea(
                child: Material(
                  color: Theme.of(context).colorScheme.surfaceContainer,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.all(8),
                    child: Row(
                      children: [
                        for (final key in pages)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: ChoiceChip(
                              avatar: Icon(modules[key]!.$3, size: 18),
                              label: Text(modules[key]!.$1),
                              selected: current == key,
                              onSelected: (_) => setState(() => selected = key),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class DuLieuQuanTri extends StatefulWidget {
  const DuLieuQuanTri({
    super.key,
    required this.api,
    required this.name,
    required this.path,
    required this.type,
    this.onGuest,
    this.canChat = false,
    this.fullScreen = false,
    this.onFullScreen,
    this.onBooking,
    this.bookingId,
  });
  final Api api;
  final String name, path, type;
  final VoidCallback? onGuest;
  final bool canChat, fullScreen;
  final VoidCallback? onFullScreen;
  final ValueChanged<String>? onBooking;
  final String? bookingId;
  @override
  State<DuLieuQuanTri> createState() => _DuLieuQuanTriState();
}

class _DuLieuQuanTriState extends State<DuLieuQuanTri> {
  late Future<dynamic> result;
  String cleaningTab = 'Chưa hoàn thành';
  bool busy = false;
  String comboKind = '', comboBranch = '';
  DateTimeRange? comboDates;
  bool voucherTab = false, rolesTab = false;
  Future<dynamic>? orderCounts;
  String conversationSearch = '',
      orderSearch = '',
      orderStatus = 'Đã xác nhận',
      rowSearch = '',
      rowType = '';
  DateTime day = DateUtils.dateOnly(DateTime.now().toUtc().add(const Duration(hours: 7)));
  late DateTime? lastDay = DateUtils.addDaysToDate(day, 6);
  Timer? cleaningRefresh;
  int? homeVersion;
  String cleaningBranch = '';
  bool internalChat = false;
  Future<void> openInternalDirectory() async {
    final directory = widget.api.request('/chat/noi-bo');
    final person = await showModalBottomSheet<Json>(
      context: context,
      showDragHandle: true,
      builder: (sheet) => SafeArea(
        child: FutureBuilder<dynamic>(
          future: directory,
          builder: (_, snapshot) {
            if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final data = snapshot.data;
            final people = rows(data is Map ? data['nguoi_dung'] : data);
            return ListView(
              children: [
                const ListTile(title: Text('Danh bạ nhân viên')),
                if (people.isEmpty) const ListTile(title: Text('Chưa có nhân viên khác')),
                for (final entry in people)
                  ListTile(
                    leading: const Icon(Icons.person_outline),
                    title: Text(label(entry, 'ten_hien_thi')),
                    onTap: () => Navigator.pop(sheet, entry),
                  ),
              ],
            );
          },
        ),
      ),
    );
    if (!mounted || person == null) return;
    try {
      final data = await widget.api.request(
        '/chat',
        method: 'POST',
        body: {'nguoi_nhan_id': label(person, 'id')},
      );
      if (!mounted || data is! Map || data['id'] == null) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        builder: (_) => FractionallySizedBox(
          heightFactor: .85,
          child: TroChuyen(
            api: widget.api,
            threadId: '${data['id']}',
            title: label(person, 'ten_hien_thi'),
          ),
        ),
      );
      if (mounted) setState(load);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Widget supportMessageTile(Json thread, VoidCallback open) => ListTile(
    title: Text(label(thread, 'ten_hien_thi')),
    subtitle: Text(
      '${label(thread, 'tin_cuoi')}\n${time(thread['tin_cuoi_luc'])}',
      maxLines: 3,
      overflow: TextOverflow.ellipsis,
    ),
    trailing: Text(label(thread, 'chua_doc')),
    onTap: open,
  );

  Widget supportMessageGroup(Json thread, VoidCallback open) =>
      _NhomHoTro(api: widget.api, thread: thread, open: open, formatTime: time);

  Future<void> openSupport() async {
    final future = widget.api.request('/chat');
    final selected = await showModalBottomSheet<Json>(
      context: context,
      showDragHandle: true,
      builder: (context) => SafeArea(
        child: FutureBuilder<dynamic>(
          future: future,
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
            if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
            final data = snapshot.data;
            final threads = rows(data is Map ? data['hoi_thoai'] : data).where(
              (row) => row['noi_bo'] == true && (int.tryParse(label(row, 'chua_doc')) ?? 0) > 0,
            );
            return ListView(
              children: [
                const ListTile(title: Text('Hỗ trợ · Tin nhắn nội bộ')),
                if (threads.isEmpty)
                  const ListTile(title: Text('Không có tin nhắn nội bộ chưa đọc')),
                for (final row in threads)
                  if ((int.tryParse(label(row, 'chua_doc')) ?? 0) < 5)
                    supportMessageTile(row, () => Navigator.pop(context, row))
                  else
                    supportMessageGroup(row, () => Navigator.pop(context, row)),
              ],
            );
          },
        ),
      ),
    );
    if (!mounted || selected == null) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: .85,
        child: TroChuyen(
          api: widget.api,
          threadId: label(selected, 'id'),
          title: label(selected, 'ten_hien_thi'),
        ),
      ),
    );
  }

  @override
  void initState() {
    super.initState();
    load();
    if (widget.type == 'dat-phong' && widget.bookingId != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) openBooking({'id': widget.bookingId});
      });
    }
    if (['ve-sinh', 'lich', 'tong-quan'].contains(widget.type))
      cleaningRefresh = Timer.periodic(Duration(seconds: widget.type == 'tong-quan' ? 60 : 30), (_) {
        if (mounted && !busy) setState(load);
      });
  }

  @override
  void dispose() {
    cleaningRefresh?.cancel();
    super.dispose();
  }

  void load() {
    var path = widget.path;
    if (widget.type == 'lich') {
      final a = DateTime.utc(day.year, day.month, day.day).subtract(const Duration(hours: 7));
      final end = lastDay ?? day;
      final b = DateTime.utc(end.year, end.month, end.day + 2).subtract(const Duration(hours: 7));
      path +=
          '?bat_dau=${Uri.encodeComponent(a.toUtc().toIso8601String())}&ket_thuc=${Uri.encodeComponent(b.toUtc().toIso8601String())}';
    }
    if (widget.type == 'phong' || widget.type == 'chi-nhanh') {
      path = Uri(path: path, queryParameters: {'tim': rowSearch, 'gioi_han': '100'}).toString();
    }
    if (widget.type == 'dat-phong') {
      path = Uri(
        path: path,
        queryParameters: {'tim_kiem': orderSearch, 'trang_thai': orderStatus},
      ).toString();
      orderCounts = widget.api.request(
        '/lich-phong/don-dat-phong/thong-ke?tim_kiem=${Uri.encodeQueryComponent(orderSearch)}',
        admin: true,
      );
    }
    if (widget.type == 'tin-nhan') {
      path = Uri(path: path, queryParameters: {'tim': conversationSearch.trim()}).toString();
    }
    result = widget.type == 'lich'
        ? loadCalendar(path)
        : widget.api.request(path, admin: widget.type != 'tin-nhan');
  }

  Future<Json> loadCalendar(String path) async {
    Future<dynamic> optional(String suffix) async {
      try {
        return await widget.api.request('/lich-phong/$suffix', admin: true);
      } on ApiError catch (_) {
        return null;
      }
    }

    final data = await Future.wait([
      widget.api.request(path, admin: true),
      optional('cau-hinh-gio'),
      optional('hien-thi'),
    ]);
    return {...Map<String, dynamic>.from(data[0]), 'cau_hinh_gio': data[1], 'hien_thi': data[2]};
  }

  Future<void> pickCalendarRange() async {
    DateTime? first;
    final range = await showDialog<DateTimeRange>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(first == null ? 'Chọn ngày bắt đầu' : 'Chọn ngày kết thúc'),
          content: SizedBox(
            width: 345,
            height: 320,
            child: CalendarDatePicker(
              initialDate: day,
              firstDate: DateTime(2020),
              lastDate: DateTime(2040),
              onDateChanged: (date) {
                if (first == null) {
                  update(() => first = date);
                  return;
                }
                final start = first!;
                Navigator.pop(
                  context,
                  DateTimeRange(
                    start: date.isBefore(start) ? date : start,
                    end: date.isBefore(start) ? start : date,
                  ),
                );
              },
            ),
          ),
          actions: [
            if (first != null)
              TextButton(
                onPressed: () => Navigator.pop(context, DateTimeRange(start: first!, end: first!)),
                child: const Text('Chỉ ngày này'),
              ),
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          ],
        ),
      ),
    );
    if (range == null || !mounted) return;
    final start = DateTime.utc(range.start.year, range.start.month, range.start.day);
    final end = DateTime.utc(range.end.year, range.end.month, range.end.day);
    if (end.difference(start).inDays >= 31) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chọn tối đa 31 ngày.')));
      return;
    }
    setState(() {
      day = range.start;
      lastDay = range.end;
      load();
    });
  }

  Future<void> openRoomPrices(Json calendar, Json room) async {
    final action = await showModalBottomSheet<String>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(title: Text(label(room, 'ten_phong', label(room, 'ma_phong')))),
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: const Text('Giá mặc định'),
              onTap: () => Navigator.pop(context, 'base'),
            ),
            ListTile(
              leading: const Icon(Icons.date_range),
              title: const Text('Lịch giá'),
              onTap: () => Navigator.pop(context, 'schedule'),
            ),
          ],
        ),
      ),
    );
    if (!mounted) return;
    if (action == 'base') await editCalendarPrices(room);
    if (action == 'schedule')
      await scheduledPrices({
        'phong': [room],
        'gia': rows(calendar['gia']).where((rule) => rule['phong_id'] == room['id']).toList(),
      });
  }

  Future<void> finish(Json task) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('Hoàn thành vệ sinh?'),
        content: Text('Phòng ${task['ma_phong']}'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Quay lại')),
          FilledButton(onPressed: () => Navigator.pop(c, true), child: const Text('Hoàn thành')),
        ],
      ),
    );
    if (ok != true || !mounted || busy) return;
    setState(() => busy = true);
    try {
      await widget.api.request(
        '/ve-sinh/${task['id']}',
        admin: true,
        method: 'PUT',
        body: {'hanh_dong': 'hoan-thanh'},
      );
      if (mounted) setState(load);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> editLock(Json room, Json? existing, int? minute, DateTime date) async {
    final initial = DateTime.utc(
      date.year,
      date.month,
      date.day,
    ).add(Duration(minutes: minute ?? 0)).subtract(const Duration(hours: 7));
    var start = DateTime.tryParse(label(existing ?? {}, 'bat_dau')) ?? initial;
    var finish =
        DateTime.tryParse(label(existing ?? {}, 'ket_thuc')) ?? start.add(const Duration(hours: 1));
    String reason = label(existing ?? {}, 'ly_do');
    String format(DateTime value) =>
        DateFormat('HH:mm').format(value.toUtc().add(const Duration(hours: 7)));
    String from = format(start), to = format(finish);
    final calendar = await result;
    if (!mounted) return;
    final config = calendar is Map ? calendar['cau_hinh_gio'] : null;
    var kind = label(existing ?? {}, 'loai_khoa', 'gio');
    if (existing != null && kind != 'gio' && to.compareTo(from) <= 0) {
      finish = finish.subtract(const Duration(days: 1));
    }
    var hourMode = 'khoang';
    const vn = Duration(hours: 7);
    String configured(String key, String fallback) =>
        config is Map ? (config[key] as String? ?? fallback) : fallback;
    final options = [
      for (var h = 0; h < 24; h++)
        for (final m in ['00', '30']) '${h.toString().padLeft(2, '0')}:$m',
    ];
    final action = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(existing == null ? 'Khóa lịch · ${label(room, 'ma_phong')}' : 'Sửa lịch khóa'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                initialValue: reason,
                onChanged: (value) => reason = value,
                decoration: const InputDecoration(labelText: 'Lý do'),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String>(
                initialValue: kind,
                decoration: const InputDecoration(labelText: 'Loại đặt'),
                items: const [
                  DropdownMenuItem(value: 'gio', child: Text('Theo giờ')),
                  DropdownMenuItem(value: 'ngay', child: Text('Theo ngày')),
                  DropdownMenuItem(value: 'qua-dem', child: Text('Qua đêm')),
                ],
                onChanged: (value) => update(() => kind = value ?? 'gio'),
              ),
              TextButton.icon(
                icon: const Icon(Icons.date_range_outlined),
                label: Text(
                  '${DateFormat('dd/MM').format(start.toUtc().add(vn))} – '
                  '${DateFormat('dd/MM').format(finish.toUtc().add(vn))}',
                ),
                onPressed: () async {
                  final now = DateUtils.dateOnly(DateTime.now().toUtc().add(vn));
                  final first = DateUtils.dateOnly(start.toUtc().add(vn));
                  final last = DateUtils.dateOnly(finish.toUtc().add(vn));
                  final range = await showDateRangePicker(
                    context: context,
                    firstDate: now,
                    lastDate: now.add(const Duration(days: 730)),
                    initialDateRange: first.isBefore(now) || last.isAfter(now.add(const Duration(days: 730)))
                        ? null : DateTimeRange(start: first, end: last),
                  );
                  if (range != null && context.mounted) update(() {
                    start = DateTime.utc(range.start.year, range.start.month, range.start.day).subtract(vn);
                    finish = DateTime.utc(range.end.year, range.end.month, range.end.day).subtract(vn);
                  });
                },
              ),
              if (kind == 'gio' && existing == null)
                DropdownButtonFormField<String>(
                  initialValue: hourMode,
                  decoration: const InputDecoration(labelText: 'Theo kiểu'),
                  items: const [
                    DropdownMenuItem(value: 'chu-ky', child: Text('Theo khung')),
                    DropdownMenuItem(value: 'khoang', child: Text('Theo khoảng')),
                  ],
                  onChanged: (value) => update(() => hourMode = value ?? 'khoang'),
                ),
              if (kind == 'gio')
                Row(
                  children: [
                    for (final first in [true, false])
                      Expanded(
                        child: DropdownButtonFormField<String>(
                          isExpanded: true,
                          initialValue: first ? from : to,
                          decoration: InputDecoration(labelText: first ? 'Từ giờ' : 'Đến giờ'),
                          items: [
                            for (final v in ({...options, first ? from : to}.toList()..sort()))
                              DropdownMenuItem(value: v, child: Text(v)),
                          ],
                          onChanged: (v) => update(() {
                            if (v == null) return;
                            if (first) { from = v; } else { to = v; }
                          }),
                        ),
                      ),
                  ],
                )
              else
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Text(kind == 'ngay'
                      ? "${configured('ngay_tu', '14:00')} – ${configured('ngay_den', '12:00')}"
                      : "${configured('dem_tu', '20:00')} – ${configured('dem_den', '08:00')}"),
                ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
            if (existing != null)
              TextButton(onPressed: () => Navigator.pop(context, 'DELETE'), child: const Text('Mở khóa')),
            FilledButton(
              onPressed: () => Navigator.pop(context, existing == null ? 'POST' : 'PATCH'),
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || action == null) return;
    final path = existing == null ? '/lich-phong/khoa' : '/lich-phong/khoa/${existing['id']}';
    if (action == 'DELETE') {
      final confirmed = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Mở khóa lịch?'),
          content: Text(label(room, 'ma_phong')),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Mở khóa'),
            ),
          ],
        ),
      );
      if (!mounted || confirmed != true) return;
    }
    try {
      Json? body;
      if (action != 'DELETE') {
        DateTime clock(DateTime base, String field) {
          if (!RegExp(r'^(?:[01][0-9]|2[0-3]):[0-5][0-9]$').hasMatch(field.trim()))
            throw const FormatException('Nhập giờ đúng dạng HH:mm');
          final zone = base.toUtc().add(const Duration(hours: 7));
          final clock = field.trim().split(':').map(int.parse).toList();
          return DateTime.utc(
            zone.year,
            zone.month,
            zone.day,
            clock[0],
            clock[1],
          ).subtract(const Duration(hours: 7));
        }

        final startTime = kind == 'gio' ? from : kind == 'ngay'
            ? configured('ngay_tu', '14:00') : configured('dem_tu', '20:00');
        final endTime = kind == 'gio' ? to : kind == 'ngay'
            ? configured('ngay_den', '12:00') : configured('dem_den', '08:00');
        if (kind == 'gio' && hourMode == 'chu-ky' && endTime.compareTo(startTime) <= 0)
          throw const FormatException('Giờ kết thúc theo khung phải sau giờ bắt đầu trong ngày');
        final a = clock(start, startTime);
        final b = clock(finish, endTime).add(
          Duration(days: kind != 'gio' && endTime.compareTo(startTime) <= 0 ? 1 : 0),
        );
        if (!b.isAfter(a) || reason.trim().isEmpty)
          throw const FormatException('Nhập lý do và giờ kết thúc sau giờ bắt đầu');
        body = {
          'phong_id': room['id'],
          'bat_dau': a.toIso8601String(),
          'ket_thuc': b.toIso8601String(),
          'ly_do': reason.trim(),
          'loai_khoa': kind,
          if (existing == null && kind == 'gio') 'che_do_gio': hourMode,
          'co_dinh': kind == 'ngay',
          'ghi_chu': existing?['ghi_chu'] ?? '',
          'ten_khach': existing?['ten_khach'] ?? '',
          'so_dien_thoai': existing?['so_dien_thoai'] ?? '',
          'gia_ghi_nhan': num.tryParse(label(existing ?? {}, 'gia_ghi_nhan')) ?? 0,
          'trang_thai_phong': existing?['trang_thai_phong'] ?? 'Bị khóa',
          'trang_thai_thanh_toan': existing?['trang_thai_thanh_toan'] ?? 'Không làm mặc định',
        };
      }
      await widget.api.request(path, admin: true, method: action, body: body);
      if (mounted) setState(load);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> editCalendarDisplay(Json calendar) async {
    final display = calendar['hien_thi'];
    if (display is! Map) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Chưa tải được thiết lập hiển thị.')));
      return;
    }
    const palette = [
      '#78c4df',
      '#eac577',
      '#e994a2',
      '#c0a3e0',
      '#f8d394',
      '#b6a3ef',
      '#91d4b2',
      '#f5d0de',
      '#f6a9bc',
      '#e57373',
      '#f5d4bf',
      '#ffb74d',
      '#fff0b5',
      '#c5e7bc',
      '#90cfab',
      '#26a69a',
      '#b8e3eb',
      '#90caf9',
      '#789be3',
      '#d6c5f4',
      '#b59bd8',
      '#9575cd',
      '#ffffff',
      '#cbd5e1',
      '#475569',
      '#172033',
    ];
    Color fromHex(String value) =>
        Color(0xff000000 | (int.tryParse(value.replaceFirst('#', ''), radix: 16) ?? 0xd6c5f4));
    const groups = {'mau_phong': 'Trạng thái phòng', 'mau_thanh_toan': 'Trạng thái thanh toán'};
    final colors = {
      for (final key in groups.keys)
        key: <String, dynamic>{
          ...calendarColors[key]!,
          if (display[key] is Map) ...Map<String, dynamic>.from(display[key]),
        },
    };
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: const Text('Màu trạng thái lịch'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final group in groups.entries) ...[
                Text(group.value, style: Theme.of(context).textTheme.titleSmall),
                for (final color in colors[group.key]!.entries)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(color.key),
                    trailing: IconButton(
                      tooltip: 'Chọn màu ${color.key}',
                      icon: Icon(Icons.circle, color: fromHex('${color.value}')),
                      onPressed: () async {
                        final selected = await showDialog<String>(
                          context: context,
                          builder: (context) => AlertDialog(
                            title: Text(color.key),
                            content: Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: [
                                for (final hex in palette)
                                  IconButton(
                                    tooltip: hex,
                                    onPressed: () => Navigator.pop(context, hex),
                                    icon: Icon(
                                      hex == color.value ? Icons.check_circle : Icons.circle,
                                      color: fromHex(hex),
                                      size: 32,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (context.mounted && selected != null)
                          update(() => colors[group.key]![color.key] = selected);
                      },
                    ),
                  ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Lưu')),
          ],
        ),
      ),
    );
    if (!mounted || save != true) return;
    await mutateBranch('/hien-thi', 'PATCH', {
      'phien_ban': display['phien_ban'],
      'trang_thai': display['trang_thai'],
      'mau': {
        ...(display['mau'] is Map
            ? Map<String, dynamic>.from(display['mau'])
            : <String, dynamic>{}),
        ...colors['mau_phong']!,
      },
      ...colors,
    });
  }

  Future<void> editHours() async {
    const suffix = '/cau-hinh-gio';
    const fields = {
      'gio_tu': 'Theo giờ · bắt đầu',
      'gio_den': 'Theo giờ · kết thúc',
      'ngay_tu': 'Theo ngày · nhận phòng',
      'ngay_den': 'Theo ngày · trả phòng',
      'dem_tu': 'Qua đêm · nhận phòng',
      'dem_den': 'Qua đêm · trả phòng',
    };
    try {
      final data = await widget.api.request('/lich-phong$suffix', admin: true);
      if (!mounted) return;
      final values = <String, dynamic>{for (final key in fields.keys) key: data[key]};
      final slots = [
        for (var hour = 0; hour < 24; hour++)
          for (final minute in ['00', '30']) '${hour.toString().padLeft(2, '0')}:$minute',
      ];
      final save = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          scrollable: true,
          title: const Text('Khung giờ đặt phòng'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final (prefix, title) in [
                ('gio', 'Theo giờ'),
                ('ngay', 'Theo ngày'),
                ('dem', 'Qua đêm'),
              ]) ...[
                Align(alignment: Alignment.centerLeft, child: Text(title)),
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Row(
                    children: [
                      for (final (suffix, title) in [('tu', 'Từ'), ('den', 'Đến')])
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            child: DropdownButtonFormField<String>(
                              initialValue: values['${prefix}_$suffix'] as String,
                              decoration: InputDecoration(labelText: title),
                              isExpanded: true,
                              items: [
                                for (final time in slots)
                                  DropdownMenuItem(value: time, child: Text(time)),
                              ],
                              onChanged: (value) => values['${prefix}_$suffix'] = value,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Lưu')),
          ],
        ),
      );
      if (mounted && save == true) await mutateBranch(suffix, 'PATCH', values);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> scheduledPrices(Json calendar) async {
    final rooms = rows(calendar['phong']);
    final prices = rows(calendar['gia']);
    if (rooms.isEmpty) return;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (context) => FractionallySizedBox(
        heightFactor: .78,
        child: Scaffold(
          appBar: AppBar(
            title: const Text('Lịch giá'),
            actions: [
              IconButton(
                tooltip: 'Thêm lịch giá',
                icon: const Icon(Icons.add),
                onPressed: () {
                  Navigator.pop(context);
                  createScheduledPrice(rooms);
                },
              ),
            ],
          ),
          body: ListView(
            children: [
              if (prices.isEmpty)
                const ListTile(title: Text('Chưa có lịch giá trong khoảng đang xem')),
              for (final price in prices)
                ListTile(
                  title: Text(label(price, 'ten', 'Lịch giá')),
                  subtitle: Text(
                    '${label(rooms.firstWhere((room) => room['id'] == price['phong_id'], orElse: () => {}), 'ma_phong')} · ${money(price['gia'])}\n${time(price['bat_dau'])} – ${time(price['ket_thuc'])}',
                  ),
                  trailing: IconButton(
                    tooltip: 'Xóa lịch giá',
                    icon: const Icon(Icons.delete_outline),
                    onPressed: () {
                      Navigator.pop(context);
                      deleteScheduledPrice(price);
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> deleteScheduledPrice(Json price) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa lịch giá?'),
        content: Text(label(price, 'ten', 'Lịch giá')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );
    if (mounted && confirmed == true) await mutateBranch("/gia/${price['id']}", 'DELETE');
  }

  Future<void> createScheduledPrice(List<Json> rooms) async {
    final form = GlobalKey<FormState>();
    var room = label(rooms.first, 'id'), kind = 'ngay', name = '';
    var range = DateTimeRange(start: day, end: lastDay ?? day);
    var amount = 0;
    int? surcharge;
    final weekdays = <int>{};
    const dayLabels = ['CN', 'T2', 'T3', 'T4', 'T5', 'T6', 'T7'];
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: const Text('Thêm lịch giá'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  initialValue: room,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Phòng'),
                  items: [
                    for (final item in rooms)
                      DropdownMenuItem(
                        value: label(item, 'id'),
                        child: Text(label(item, 'ma_phong')),
                      ),
                  ],
                  onChanged: (value) => room = value ?? room,
                ),
                DropdownButtonFormField<String>(
                  initialValue: kind,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Loại giá'),
                  items: const [
                    DropdownMenuItem(value: 'ngay', child: Text('Theo ngày')),
                    DropdownMenuItem(value: 'gio', child: Text('Theo giờ')),
                    DropdownMenuItem(value: 'qua-dem', child: Text('Qua đêm')),
                  ],
                  onChanged: (value) => kind = value ?? kind,
                ),
                TextFormField(
                  maxLength: 120,
                  decoration: const InputDecoration(labelText: 'Tên lịch giá'),
                  onChanged: (value) => name = value.trim(),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.date_range),
                  label: Text(
                    '${DateFormat('dd/MM/yyyy').format(range.start)} – ${DateFormat('dd/MM/yyyy').format(range.end)}',
                  ),
                  onPressed: () async {
                    final chosen = await showDateRangePicker(
                      context: context,
                      firstDate: DateTime(2020),
                      lastDate: DateTime(2040),
                      initialDateRange: range,
                    );
                    if (chosen != null && context.mounted) update(() => range = chosen);
                  },
                ),
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Text('Ngày áp dụng · bỏ trống để áp dụng hằng ngày'),
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    for (var i = 0; i < dayLabels.length; i++)
                      FilterChip(
                        label: Text(dayLabels[i]),
                        selected: weekdays.contains(i),
                        onSelected: (selected) => update(() {
                          if (selected) {
                            weekdays.add(i);
                          } else {
                            weekdays.remove(i);
                          }
                        }),
                      ),
                  ],
                ),
                for (final optional in [false, true])
                  TextFormField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: optional ? 'Phụ thu mỗi giờ' : 'Giá'),
                    validator: (value) {
                      if (optional && (value ?? '').trim().isEmpty) return null;
                      final number = int.tryParse((value ?? '').trim());
                      return number == null || number < 0 || number > 1000000000000
                          ? 'Nhập số nguyên không âm'
                          : null;
                    },
                    onSaved: (value) {
                      final number = int.tryParse((value ?? '').trim());
                      if (optional) {
                        surcharge = number;
                      } else {
                        amount = number!;
                      }
                    },
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(
              onPressed: () {
                if (form.currentState?.validate() != true) return;
                form.currentState!.save();
                Navigator.pop(context, true);
              },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || save != true) return;
    String boundary(DateTime date, int extra) => DateTime.utc(
      date.year,
      date.month,
      date.day + extra,
    ).subtract(const Duration(hours: 7)).toIso8601String();
    await mutateBranch('/gia', 'POST', {
      'phong_id': room,
      'loai_gia': kind,
      'ten': name,
      'gia': amount,
      'phu_thu_gio': surcharge,
      'bat_dau': boundary(range.start, 0),
      'ket_thuc': boundary(range.end, 1),
      if (weekdays.isNotEmpty) 'thu_trong_tuan': weekdays.toList()..sort(),
    });
  }

  Future<void> editCalendarPrices(Json room) async {
    const names = {
      'gia_moi_gio': 'Giá giờ',
      'gia_moi_ngay': 'Giá ngày',
      'gia_moi_dem': 'Giá đêm',
      'gia_phu_thu_gio': 'Phụ thu mỗi giờ',
    };
    final prices = <String, int>{};
    final form = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text('Giá cơ bản · ${label(room, 'ma_phong')}'),
        content: Form(
          key: form,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (final entry in names.entries)
                TextFormField(
                  initialValue: (room[entry.key] ?? 0).toString(),
                  decoration: InputDecoration(labelText: entry.value),
                  keyboardType: TextInputType.number,
                  validator: (value) {
                    final number = int.tryParse((value ?? '').trim());
                    return number == null || number < 0 || number > 1000000000000
                        ? 'Nhập số nguyên không âm'
                        : null;
                  },
                  onSaved: (value) => prices[entry.key] = int.parse(value!.trim()),
                ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              if (form.currentState?.validate() != true) return;
              form.currentState!.save();
              Navigator.pop(context, true);
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (mounted && save == true)
      await mutateBranch('/phong/${room['id']}/gia-co-ban', 'PATCH', prices);
  }

  Future<void> createFromCalendar(Json calendar, Json room, DateTime start, DateTime? end) async {
    final saved = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (_) => SuaDon(
        api: widget.api,
        room: room,
        initialStart: start,
        initialEnd: end,
        calendar: calendar,
      ),
    );
    if (mounted && saved == true) setState(load);
  }

  Future<void> editBooking([Json? order]) async {
    final saved = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (_) => SuaDon(api: widget.api, order: order),
      ),
    );
    if (mounted && saved == true) setState(load);
  }

  Future<void> changeBooking(Json order, String action, String title) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Xác nhận $title'),
        content: Text(label(order, 'ma_dat_phong')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Quay lại')),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Xác nhận'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await widget.api.request(
        '/lich-phong/don-dat-phong/${order['id']}',
        admin: true,
        method: 'PATCH',
        body: {'hanh_dong': action},
      );
      if (mounted) {
        setState(load);
        await openBooking(order);
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> bookingChat(Json order) async {
    try {
      final conversation = await widget.api.request(
        '/lich-phong/don-dat-phong/${order['id']}/hoi-thoai',
        admin: true,
        method: 'POST',
      );
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(
          heightFactor: .85,
          child: TroChuyen(
            api: widget.api,
            threadId: label(conversation, 'id'),
            title: label(conversation, 'ten_hien_thi', 'Tin nhắn đơn đặt phòng'),
          ),
        ),
      );
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Future<void> bookingPhotos(Json order) async {
    final path = '/lich-phong/don-dat-phong/${order['id']}/anh';
    Future<dynamic> pictures = widget.api.request(path, admin: true);
    bool uploading = false;
    String? failure;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => SafeArea(
          child: FractionallySizedBox(
            heightFactor: .7,
            child: Column(
              children: [
                ListTile(
                  title: const Text('Ảnh đơn đặt phòng'),
                  trailing: IconButton.filled(
                    tooltip: 'Thêm ảnh',
                    icon: const Icon(Icons.add_a_photo_outlined),
                    onPressed: uploading
                        ? null
                        : () async {
                            const formats = {
                              'jpg': 'image/jpeg',
                              'jpeg': 'image/jpeg',
                              'png': 'image/png',
                              'webp': 'image/webp',
                            };
                            update(() {
                              uploading = true;
                              failure = null;
                            });
                            try {
                              final result = await FilePicker.platform.pickFiles(
                                type: FileType.custom,
                                allowedExtensions: formats.keys.toList(),
                                withData: true,
                              );
                              if (result == null || !context.mounted) return;
                              final file = result.files.single;
                              final mime = formats[file.extension?.toLowerCase()];
                              if (mime == null || file.bytes == null || file.size > 5242880)
                                throw const FormatException(
                                  'Chọn ảnh JPG, PNG hoặc WebP tối đa 5 MB.',
                                );
                              await widget.api.uploadFile(
                                path,
                                file.bytes!,
                                file.name,
                                mime,
                                admin: true,
                              );
                              if (context.mounted)
                                update(() => pictures = widget.api.request(path, admin: true));
                            } catch (error) {
                              if (context.mounted) update(() => failure = '$error');
                            } finally {
                              if (context.mounted) update(() => uploading = false);
                            }
                          },
                  ),
                ),
                if (failure != null)
                  Padding(padding: const EdgeInsets.all(8), child: Text(failure!)),
                Expanded(
                  child: FutureBuilder<dynamic>(
                    future: pictures,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Center(child: Text('${snapshot.error}'));
                      if (!snapshot.hasData)
                        return const Center(child: CircularProgressIndicator());
                      final list = rows(snapshot.data);
                      if (list.isEmpty) return const Center(child: Text('Đơn chưa có ảnh.'));
                      return ListView(
                        padding: const EdgeInsets.all(16),
                        children: [for (final item in list) heroImage(label(item, 'url'))],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> cancelBooking(Json order) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Hủy đơn đặt phòng?'),
        content: Text(label(order, 'ma_dat_phong')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Quay lại')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Hủy đơn')),
        ],
      ),
    );
    if (!mounted || confirmed != true) return;
    try {
      await widget.api.request(
        '/lich-phong/don-dat-phong/${order['id']}',
        admin: true,
        method: 'DELETE',
      );
      if (mounted) setState(load);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    }
  }

  Future<void> openBooking(Json booking) async {
    final id = label(booking, 'id');
    if (id.isEmpty) return;
    final detail = widget.api.request('/lich-phong/don-dat-phong/$id', admin: true);
    await showDialog<void>(
      context: context,
      builder: (context) => Dialog(
        child: SizedBox(
          width: 580,
          height: MediaQuery.sizeOf(context).height * .76,
          child: FutureBuilder<dynamic>(
            future: detail,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('${snapshot.error}'),
                  ),
                );
              }
              if (snapshot.data is! Map) {
                return const Center(child: CircularProgressIndicator());
              }
              final order = Map<String, dynamic>.from(snapshot.data as Map);
              return ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          label(order, 'ten_khach', 'Chi tiết đơn'),
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                      ),
                      IconButton(
                        tooltip: 'Đóng',
                        icon: const Icon(Icons.close),
                        onPressed: () => Navigator.pop(context),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  ...bookingFields(context, [
                    ('Phòng', label(order, 'ten_phong')),
                    (
                      'Điện thoại',
                      label(order, 'so_dien_thoai', label(order, 'so_dien_thoai_dat')),
                    ),
                    ('Nhận phòng', time(order['nhan_phong_luc'])),
                    ('Trả phòng', time(order['tra_phong_luc'])),
                    ('Trạng thái', label(order, 'trang_thai')),
                    ('Thanh toán', label(order, 'trang_thai_thanh_toan')),
                    if (order['cau_hinh_gia_chot'] case final Map price) ...[
                      (
                        'Nhận sớm / trả muộn',
                        "${price['gio_nhan_som'] ?? 0} giờ / ${price['gio_tra_muon'] ?? 0} giờ",
                      ),
                      ('Phụ thu', money(price['tien_phu_thu'])),
                    ],
                  ]),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final (action, title, states) in [
                        ('xac_nhan', 'Xác nhận đơn', ['Chờ xác nhận']),
                        ('nhan_phong', 'Nhận phòng', ['Đã xác nhận']),
                        ('tra_phong', 'Trả phòng', ['Đã nhận phòng']),
                        ('khong_nhan', 'Không nhận phòng', ['Đã xác nhận', 'Chờ xác nhận']),
                      ])
                        if (states.contains(order['trang_thai']))
                          OutlinedButton(
                            onPressed: () {
                              Navigator.pop(context);
                              changeBooking(order, action, title);
                            },
                            child: Text(title),
                          ),
                    ],
                  ),
                  for (final combo in rows(order['combo_da_chon']))
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(label(combo, 'ten_combo')),
                      subtitle: Text('Số lượng: ${combo['so_luong'] ?? 1}'),
                    ),
                  const Divider(),
                  Wrap(
                    alignment: WrapAlignment.end,
                    children: [
                      IconButton(
                        tooltip: 'Chat',
                        icon: const Icon(Icons.chat_bubble_outline),
                        onPressed: () {
                          Navigator.pop(context);
                          bookingChat(order);
                        },
                      ),
                      IconButton(
                        tooltip: 'Ảnh đơn',
                        icon: const Icon(Icons.photo_library_outlined),
                        onPressed: () {
                          Navigator.pop(context);
                          bookingPhotos(order);
                        },
                      ),
                      IconButton(
                        tooltip: 'Sửa đơn',
                        icon: const Icon(Icons.edit_outlined),
                        onPressed: () {
                          Navigator.pop(context);
                          editBooking(order);
                        },
                      ),
                      if ([
                        'Chờ xác nhận',
                        'Chờ thanh toán',
                        'Đã xác nhận',
                      ].contains(order['trang_thai']))
                        IconButton(
                          tooltip: 'Hủy đơn',
                          icon: const Icon(Icons.delete_outline),
                          onPressed: () {
                            Navigator.pop(context);
                            cancelBooking(order);
                          },
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  List<Widget> bookingFields(BuildContext context, List<(String, String)> values) => [
    for (var i = 0; i < values.length; i += 2)
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var j = i; j < i + 2; j++) ...[
              if (j != i) const SizedBox(width: 8),
              Expanded(
                child: j >= values.length
                    ? const SizedBox.shrink()
                    : Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.surfaceContainerLow,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(values[j].$1, style: Theme.of(context).textTheme.labelLarge),
                            const SizedBox(height: 3),
                            Text(
                              values[j].$2.isEmpty ? '—' : values[j].$2,
                              style: Theme.of(context).textTheme.bodyLarge,
                            ),
                          ],
                        ),
                      ),
              ),
            ],
          ],
        ),
      ),
  ];

  String time(dynamic value) {
    final date = DateTime.tryParse('$value');
    return date == null ? '' : DateFormat('dd/MM HH:mm').format(date.toLocal());
  }

  Widget inventoryCard(Json row) {
    final building = widget.type == 'chi-nhanh';
    final room = widget.type == 'phong';
    final scheme = Theme.of(context).colorScheme;
    final state = label(
      row,
      'trang_thai_hien_thi',
      label(row, 'trang_thai_van_hanh', label(row, 'trang_thai')),
    );
    final title = label(
      row,
      building
          ? 'ten_homestay'
          : room
          ? 'ten_phong'
          : 'ten_loai',
    );
    final cover = label(row, 'anh_dai_dien');
    final fields = <(IconData, String, String)>[
      if (building) ...[
        (
          Icons.place_outlined,
          'Địa chỉ',
          [
            label(row, 'dia_chi'),
            label(row, 'phuong_xa'),
            label(row, 'tinh_thanh'),
          ].where((value) => value.isNotEmpty).join(', '),
        ),
        (Icons.bed_outlined, 'Số phòng', label(row, 'so_phong', '0')),
        (Icons.phone_outlined, 'Điện thoại', label(row, 'so_dien_tho', '—')),
        (
          Icons.location_on_outlined,
          'Vị trí',
          row['vi_do'] != null && row['kinh_do'] != null ? 'Đã ghim trên bản đồ' : 'Chưa ghim',
        ),
      ] else ...[
        (Icons.apartment_outlined, 'Chi nhánh', label(row, 'ten_homestay', '—')),
        if (room) ...[
          (Icons.meeting_room_outlined, 'Loại phòng', label(row, 'ten_loai', '—')),
          (Icons.layers_outlined, 'Tầng', label(row, 'tang', '—')),
          (
            Icons.schedule_outlined,
            '${label(row, 'so_gio_toi_thieu', '1')} giờ đầu',
            money(row['gia_moi_gio']),
          ),
          (Icons.light_mode_outlined, 'Giá/ngày', money(row['gia_moi_ngay'])),
          (Icons.nights_stay_outlined, 'Giá/đêm', money(row['gia_moi_dem'])),
          (Icons.more_time, 'Phụ thu mỗi giờ', money(row['gia_phu_thu_gio'])),
        ] else ...[
          (Icons.people_outline, 'Sức chứa', "${row['suc_chua'] ?? '—'} người"),
          (
            Icons.square_foot,
            'Diện tích',
            row['dien_tich_m2'] == null ? '—' : "${row['dien_tich_m2']} m²",
          ),
          (Icons.bed_outlined, 'Số phòng', label(row, 'so_phong', '0')),
        ],
      ],
      if (label(row, 'mo_ta').isNotEmpty) (Icons.notes_outlined, 'Mô tả', label(row, 'mo_ta')),
    ];
    Widget info((IconData, String, String) field) => Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.$2,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(color: scheme.primary),
          ),
          const SizedBox(height: 3),
          Text(field.$3),
        ],
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            if (!room) ...[
              CircleAvatar(
                backgroundColor: scheme.primaryContainer,
                child: Icon(building ? Icons.apartment_outlined : Icons.meeting_room_outlined),
              ),
              const SizedBox(width: 10),
            ],
            Expanded(child: Text(title, style: Theme.of(context).textTheme.titleLarge)),
          ],
        ),
        if (room) Text(label(row, 'ma_phong')),
        if (state.isNotEmpty)
          Align(
            alignment: Alignment.centerLeft,
            child: Chip(
              label: Text(state),
              visualDensity: VisualDensity.compact,
              backgroundColor: scheme.secondaryContainer,
              side: BorderSide.none,
            ),
          ),
        const SizedBox(height: 8),
        for (var index = 0; index < fields.length; index += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(child: info(fields[index])),
                const SizedBox(width: 6),
                Expanded(
                  child: index + 1 < fields.length
                      ? info(fields[index + 1])
                      : const SizedBox.shrink(),
                ),
              ],
            ),
          ),
        if (room && cover.isNotEmpty)
          Padding(padding: const EdgeInsets.only(top: 8), child: heroImage(cover)),
        Align(
          alignment: Alignment.centerRight,
          child: Wrap(
            children: [
              IconButton(
                tooltip: 'Sửa',
                onPressed: busy ? null : () => editBranch(row),
                icon: const Icon(Icons.edit_outlined),
              ),
              IconButton(
                tooltip: 'Xóa',
                onPressed: busy ? null : () => removeBranch(row),
                icon: Icon(Icons.delete_outline, color: scheme.error),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> editSite(Json? site) async {
    final data = site ?? <String, dynamic>{};
    var province = label(data, 'tinh_thanh'), ward = label(data, 'phuong_xa');
    var status = label(data, 'trang_thai', 'Chờ duyệt');
    final values = {
      for (final key in ['ten_homestay', 'dia_chi', 'so_dien_tho', 'mo_ta', 'vi_do', 'kinh_do'])
        key: label(data, key),
    };
    final latitude = double.tryParse(values['vi_do']!);
    final longitude = double.tryParse(values['kinh_do']!);
    LatLng? pin = latitude != null && longitude != null ? LatLng(latitude, longitude) : null;
    final form = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: Text(site == null ? 'Thêm chi nhánh mới' : 'Chỉnh sửa chi nhánh'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (final (key, title, min) in [
                  ('ten_homestay', 'Tên chi nhánh', 2),
                  ('dia_chi', 'Địa chỉ', 3),
                ])
                  TextFormField(
                    initialValue: values[key],
                    decoration: InputDecoration(labelText: title),
                    validator: (value) => (value ?? '').trim().length < min ? 'Nhập $title' : null,
                    onChanged: (value) => values[key] = value.trim(),
                  ),
                DropdownButtonFormField<String>(
                  initialValue: province.isEmpty ? null : province,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Tỉnh / thành phố'),
                  items: [
                    for (final item in {...diaGioi.keys, if (province.isNotEmpty) province})
                      DropdownMenuItem(
                        value: item,
                        child: Text(item, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: (value) => diaGioi.containsKey(value) ? null : 'Chọn tỉnh / thành phố',
                  onChanged: (value) => update(() {
                    province = value ?? '';
                    ward = '';
                    pin = null;
                  }),
                ),
                DropdownButtonFormField<String>(
                  key: ValueKey(province),
                  initialValue: ward.isEmpty ? null : ward,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Phường / xã'),
                  items: [
                    for (final item in {...?diaGioi[province], if (ward.isNotEmpty) ward})
                      DropdownMenuItem(
                        value: item,
                        child: Text(item, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  validator: (value) =>
                      diaGioi[province]?.contains(value) == true ? null : 'Chọn phường / xã',
                  onChanged: (value) => update(() {
                    ward = value ?? '';
                    pin = null;
                  }),
                ),
                DropdownButtonFormField<String>(
                  initialValue: status,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: [
                    for (final item in {
                      'Chờ duyệt',
                      'Đang hoạt động',
                      'Tạm ngưng',
                      'Ngừng kinh doanh',
                      status,
                    })
                      DropdownMenuItem(value: item, child: Text(item)),
                  ],
                  onChanged: (value) => status = value ?? status,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: FormField<LatLng>(
                    validator: (_) => pin == null ? 'Chọn vị trí chi nhánh trên bản đồ' : null,
                    builder: (field) => Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        OutlinedButton.icon(
                          icon: Icon(
                            pin == null ? Icons.add_location_alt_outlined : Icons.location_on,
                          ),
                          label: Text(
                            pin == null ? 'Chọn ghim trên bản đồ' : 'Đã ghim vị trí · Chỉnh ghim',
                          ),
                          onPressed: () async {
                            final chosen = await Navigator.of(context).push<LatLng>(
                              MaterialPageRoute(
                                fullscreenDialog: true,
                                builder: (_) => GhimChiNhanh(initial: pin),
                              ),
                            );
                            if (!context.mounted || chosen == null) return;
                            update(() => pin = chosen);
                            field.didChange(chosen);
                          },
                        ),
                        if (field.errorText != null)
                          Text(
                            field.errorText!,
                            style: TextStyle(color: Theme.of(context).colorScheme.error),
                          ),
                      ],
                    ),
                  ),
                ),
                TextFormField(
                  initialValue: values['so_dien_tho'],
                  keyboardType: TextInputType.phone,
                  decoration: const InputDecoration(labelText: 'Điện thoại'),
                  onChanged: (value) => values['so_dien_tho'] = value.trim(),
                ),
                TextFormField(
                  initialValue: values['mo_ta'],
                  maxLines: 3,
                  maxLength: 5000,
                  decoration: const InputDecoration(labelText: 'Mô tả'),
                  onChanged: (value) => values['mo_ta'] = value.trim(),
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
              child: Text(site == null ? 'Tạo chi nhánh' : 'Lưu thay đổi'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || save != true) return;
    await mutateBranch(site == null ? '' : '/${site['id']}', site == null ? 'POST' : 'PUT', {
      ...values,
      'tinh_thanh': province,
      'phuong_xa': ward,
      'trang_thai': status,
      'vi_do': pin!.latitude,
      'kinh_do': pin!.longitude,
    });
  }

  Future<void> editBranch([Json? branch]) async {
    if (widget.type == 'chi-nhanh') {
      await editSite(branch);
      return;
    }
    final roomType = widget.type == 'loai-phong';
    final room = widget.type == 'phong';
    if (room && branch != null) {
      try {
        final details = await widget.api.request('/phong/${branch['id']}', admin: true);
        if (!mounted) return;
        branch = Map<String, dynamic>.from(details as Map);
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
        return;
      }
    }
    final fields = room
        ? roomFields
        : roomType
        ? roomTypeFields
        : branchFields;
    final current = branch;
    String? branchId = current?['homestay_id'] as String?;
    String? typeId = current?['loai_phong_id'] as String?;
    var roomStatus = label(current ?? {}, 'trang_thai_van_hanh', 'Trống');
    const flagForPrice = {
      'gia_moi_gio': 'cho_dat_theo_gio',
      'gia_moi_ngay': 'cho_dat_theo_ngay',
      'gia_moi_dem': 'cho_dat_theo_dem',
    };
    final flags = <String, bool>{
      for (final key in roomFlags.keys) key: current?[key] as bool? ?? true,
    };
    final options = room || roomType ? widget.api.request('/phong/tuy-chon', admin: true) : null;
    final controllers = {
      for (final key in fields.keys.where((key) => key != 'homestay_id'))
        key: TextEditingController(
          text: label(current ?? {}, key, key == 'so_gio_toi_thieu' ? '1' : ''),
        ),
    };
    final generalFields = controllers.entries
        .where((entry) => !room || !flagForPrice.containsKey(entry.key))
        .toList();
    try {
      final payload = await showDialog<Json>(
        context: context,
        builder: (context) => StatefulBuilder(
          builder: (context, update) => AlertDialog(
            scrollable: true,
            title: Text(
              '${current == null ? 'Thêm' : 'Sửa'} ${room
                  ? 'phòng'
                  : roomType
                  ? 'loại phòng'
                  : 'chi nhánh'}',
            ),
            content: Column(
              children: [
                if (roomType || room)
                  FutureBuilder<dynamic>(
                    future: options,
                    builder: (context, snapshot) {
                      if (snapshot.hasError) return Text('${snapshot.error}');
                      if (!snapshot.hasData) return const LinearProgressIndicator();
                      final branches = rows(snapshot.data['chi_nhanh']);
                      final types = rows(
                        snapshot.data['loai_phong'],
                      ).where((item) => item['homestay_id'] == branchId).toList();
                      return Column(
                        children: [
                          DropdownButtonFormField<String>(
                            initialValue: branchId,
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Chi nhánh'),
                            items: [
                              for (final option in branches)
                                DropdownMenuItem(
                                  value: label(option, 'id'),
                                  child: Text(
                                    label(option, 'ten_homestay'),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              if (branchId != null &&
                                  !branches.any((option) => option['id'] == branchId))
                                DropdownMenuItem(
                                  value: branchId,
                                  child: Text(
                                    label(branch ?? {}, 'ten_homestay', 'Chi nhánh hiện tại'),
                                  ),
                                ),
                            ],
                            onChanged: (value) => update(() {
                              branchId = value;
                              typeId = null;
                            }),
                          ),
                          if (room)
                            Padding(
                              padding: const EdgeInsets.only(top: 8),
                              child: DropdownButtonFormField<String>(
                                key: ValueKey(branchId),
                                initialValue: types.any((item) => item['id'] == typeId)
                                    ? typeId
                                    : null,
                                decoration: const InputDecoration(labelText: 'Loại phòng'),
                                isExpanded: true,
                                items: [
                                  for (final item in types)
                                    DropdownMenuItem(
                                      value: label(item, 'id'),
                                      child: Text(label(item, 'ten_loai')),
                                    ),
                                ],
                                onChanged: (value) => update(() => typeId = value),
                              ),
                            ),
                          const SizedBox(height: 8),
                        ],
                      );
                    },
                  ),
                for (var i = 0; i < generalFields.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (final entry in generalFields.skip(i).take(2))
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 4),
                              child: TextField(
                                controller: entry.value,
                                decoration: InputDecoration(labelText: fields[entry.key]),
                                maxLines: entry.key == 'mo_ta' ? 3 : 1,
                                keyboardType:
                                    entry.key.startsWith('gia_') ||
                                        [
                                          'tang',
                                          'suc_chua',
                                          'dien_tich_m2',
                                          'so_gio_toi_thieu',
                                        ].contains(entry.key)
                                    ? const TextInputType.numberWithOptions(
                                        decimal: true,
                                        signed: true,
                                      )
                                    : TextInputType.text,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                if (room)
                  for (final price in flagForPrice.entries)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(roomFlags[price.value]!),
                              value: flags[price.value]!,
                              onChanged: (value) =>
                                  update(() => flags[price.value] = value ?? false),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: TextField(
                              controller: controllers[price.key],
                              decoration: InputDecoration(labelText: fields[price.key]),
                              keyboardType: TextInputType.number,
                            ),
                          ),
                        ],
                      ),
                    ),
                if (room)
                  DropdownButtonFormField<String>(
                    initialValue: roomStatus,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Trạng thái vận hành'),
                    items: [
                      for (final entry in {...calendarColors['mau_phong']!.keys, roomStatus})
                        DropdownMenuItem(value: entry, child: Text(entry)),
                    ],
                    onChanged: (value) => roomStatus = value ?? roomStatus,
                  ),
              ],
            ),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
              FilledButton(
                onPressed: () => Navigator.pop(context, <String, dynamic>{
                  for (final entry in controllers.entries) entry.key: entry.value.text.trim(),
                  if (roomType || room) 'homestay_id': branchId,
                  if (room) ...{
                    'loai_phong_id': typeId,
                    'trang_thai_van_hanh': roomStatus,
                    ...flags,
                  },
                  if (!roomType && !room) ...{
                    'trang_thai': branch?['trang_thai'] ?? 'Chờ duyệt',
                    'vi_do': num.tryParse(label(branch ?? {}, 'vi_do')),
                    'kinh_do': num.tryParse(label(branch ?? {}, 'kinh_do')),
                  },
                }),
                child: const Text('Lưu'),
              ),
            ],
          ),
        ),
      );
      if (payload != null && mounted)
        await mutateBranch(
          current == null ? '' : '/${current['id']}',
          current == null ? 'POST' : 'PUT',
          payload,
        );
    } finally {
      for (final controller in controllers.values) {
        controller.dispose();
      }
    }
  }

  static const branchFields = {
    'ten_homestay': 'Tên chi nhánh',
    'dia_chi': 'Địa chỉ',
    'tinh_thanh': 'Tỉnh thành',
    'phuong_xa': 'Phường xã',
    'so_dien_tho': 'Điện thoại',
    'mo_ta': 'Mô tả',
  };

  static const roomTypeFields = {
    'homestay_id': 'Mã chi nhánh',
    'ten_loai': 'Tên loại phòng',
    'suc_chua': 'Sức chứa',
    'dien_tich_m2': 'Diện tích (m²)',
  };

  static const roomFields = {
    'ma_phong': 'Mã phòng',
    'ten_phong': 'Tên phòng',
    'tang': 'Tầng',
    'gia_moi_gio': 'Giá giờ (đ)',
    'gia_moi_ngay': 'Giá ngày (đ)',
    'gia_moi_dem': 'Giá đêm (đ)',
    'gia_phu_thu_gio': 'Phụ thu mỗi giờ (đ)',
    'so_gio_toi_thieu': 'Số giờ tối thiểu',
    'mo_ta': 'Mô tả',
  };
  static const roomFlags = {
    'cho_dat_theo_gio': 'Mở bán theo giờ',
    'cho_dat_theo_ngay': 'Mở bán theo ngày',
    'cho_dat_theo_dem': 'Mở bán qua đêm',
  };

  Future<void> mutateBranch(String suffix, String method, [Json? body]) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      await widget.api.request('${widget.path}$suffix', admin: true, method: method, body: body);
      if (mounted) setState(load);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> removeBranch(Json branch) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          widget.type == 'phong'
              ? 'Xóa phòng?'
              : widget.type == 'loai-phong'
              ? 'Xóa loại phòng?'
              : 'Xóa chi nhánh?',
        ),
        content: Text(
          label(
            branch,
            widget.type == 'phong'
                ? 'ten_phong'
                : widget.type == 'loai-phong'
                ? 'ten_loai'
                : 'ten_homestay',
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );
    if (mounted && confirmed == true) await mutateBranch('/${branch['id']}', 'DELETE');
  }

  Future<void> manageCustomer([Json? customer, bool archive = false]) async {
    final original = customer ?? <String, dynamic>{};
    final key = label(original, 'khach_khoa');
    Json profile = {}, extra = {};
    Json? account;
    var preferences = <Json>[];
    if (customer != null) {
      if (key.isEmpty) return;
      try {
        final detail = await widget.api.request(
          '/khach-hang/chi-tiet?khoa=${Uri.encodeQueryComponent(key)}',
          admin: true,
        );
        if (detail['ho_so'] is Map) profile = Map<String, dynamic>.from(detail['ho_so']);
        if (profile['thong_tin_bo_sung'] is Map)
          extra = Map<String, dynamic>.from(profile['thong_tin_bo_sung']);
        preferences = rows(detail['so_thich']);
        if (detail['tai_khoan'] is Map) account = Map<String, dynamic>.from(detail['tai_khoan']);
      } catch (error) {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
        return;
      }
    }
    if (!mounted) return;
    final fields = <String, String>{
      'ten_khach': label(extra, 'ten_khach', label(original, 'ten_khach')),
      'so_dien_thoai': label(extra, 'so_dien_thoai', label(original, 'so_dien_thoai')),
      if (customer == null) ...{'email': '', 'mat_khau': ''},
      if (customer != null) ...{
        'ghi_chu': label(extra, 'ghi_chu'),
        'ngan_sach_du_kien': label(profile, 'ngan_sach_du_kien'),
        'so_khach_uu_tien': label(profile, 'so_khach_uu_tien'),
      },
    };
    const titles = {
      'ten_khach': 'Tên khách',
      'so_dien_thoai': 'Điện thoại',
      'email': 'Email',
      'mat_khau': 'Mật khẩu ban đầu',
      'ghi_chu': 'Ghi chú',
      'ngan_sach_du_kien': 'Ngân sách',
      'so_khach_uu_tien': 'Số khách ưu tiên',
    };
    final form = GlobalKey<FormState>();
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(
          archive
              ? 'Xóa hồ sơ khách?'
              : customer == null
              ? 'Tạo tài khoản khách'
              : 'Sửa hồ sơ khách',
        ),
        content: archive
            ? const Text('Ẩn hồ sơ khỏi danh sách. Tài khoản và lịch sử đơn vẫn được lưu.')
            : Form(
                key: form,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (customer != null) ...[
                      const ListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text('Thông tin tài khoản'),
                      ),
                      if (account == null)
                        const Text('Khách chưa có tài khoản liên kết.')
                      else ...[
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Họ tên'),
                          subtitle: Text(label(account, 'ho_ten', label(original, 'ten_khach'))),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Số điện thoại tài khoản'),
                          subtitle: Text(label(account, 'so_dien_thoai', 'Chưa liên kết')),
                        ),
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          title: const Text('Email'),
                          subtitle: Text(label(account, 'email', 'Chưa liên kết')),
                        ),
                      ],
                      const Divider(),
                    ],
                    for (final entry in fields.entries)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: TextFormField(
                          initialValue: entry.value,
                          decoration: InputDecoration(labelText: titles[entry.key]),
                          obscureText: entry.key == 'mat_khau',
                          keyboardType: switch (entry.key) {
                            'email' => TextInputType.emailAddress,
                            'so_dien_thoai' => TextInputType.phone,
                            'ngan_sach_du_kien' || 'so_khach_uu_tien' => TextInputType.number,
                            _ => TextInputType.text,
                          },
                          validator: (value) {
                            if (entry.key == 'ten_khach' && (value ?? '').trim().isEmpty)
                              return 'Nhập tên khách';
                            if (entry.key == 'email' && !(value ?? '').contains('@'))
                              return 'Nhập email hợp lệ';
                            if (entry.key == 'mat_khau' && (value ?? '').length < 12)
                              return 'Ít nhất 12 ký tự';
                            return null;
                          },
                          onChanged: (value) =>
                              fields[entry.key] = entry.key == 'mat_khau' ? value : value.trim(),
                        ),
                      ),
                  ],
                ),
              ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              if (archive || form.currentState?.validate() == true) Navigator.pop(context, true);
            },
            child: Text(archive ? 'Xác nhận xóa' : 'Lưu'),
          ),
        ],
      ),
    );
    if (!mounted || confirm != true) return;
    if (customer == null) {
      await mutateBranch('/tai-khoan', 'POST', fields);
    } else {
      await mutateBranch('', 'POST', {
        ...fields,
        'khach_khoa': key,
        'luu_tru': archive,
        'dong_y_phan_tich_ai': profile['dong_y_phan_tich_ai'] == true,
        'bang_chung_dong_y': label(extra, 'bang_chung_dong_y'),
        'so_thich': [
          for (final item in preferences)
            {'ten': item['ten_thuoc_tinh'], 'gia_tri': item['gia_tri'], 'nguon': item['nguon']},
        ],
      });
    }
  }

  Future<void> editStaff([Json? staff]) async {
    final catalog = await result;
    if (!mounted || catalog is! Map) return;
    final branches = rows(catalog['chi_nhanh']);
    final roles = (catalog['vai_tro'] as List? ?? []).whereType<String>().toList();
    final assignments = rows(staff?['phan_cong']);
    final chosen = assignments.map((row) => label(row, 'chi_nhanh_id')).toSet();
    String name = label(staff ?? {}, 'ho_ten'), phone = label(staff ?? {}, 'so_dien_thoai');
    String email = '', password = '';
    String role = assignments.isEmpty ? '' : label(assignments.first, 'vai_tro');
    String state = label(staff ?? {}, 'trang_thai', 'Đang hoạt động');
    final form = GlobalKey<FormState>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(staff == null ? 'Thêm nhân viên' : 'Sửa nhân viên'),
          scrollable: true,
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  initialValue: name,
                  decoration: const InputDecoration(labelText: 'Họ tên'),
                  onChanged: (value) => name = value,
                  validator: (value) => (value ?? '').trim().length < 2 ? 'Nhập họ tên' : null,
                ),
                TextFormField(
                  initialValue: phone,
                  decoration: const InputDecoration(labelText: 'Điện thoại'),
                  keyboardType: TextInputType.phone,
                  onChanged: (value) => phone = value,
                ),
                if (staff == null) ...[
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Email'),
                    keyboardType: TextInputType.emailAddress,
                    onChanged: (value) => email = value,
                    validator: (value) => (value ?? '').contains('@') ? null : 'Nhập email hợp lệ',
                  ),
                  TextFormField(
                    decoration: const InputDecoration(labelText: 'Mật khẩu'),
                    obscureText: true,
                    onChanged: (value) => password = value,
                    validator: (value) => (value ?? '').length < 12 ? 'Ít nhất 12 ký tự' : null,
                  ),
                ],
                DropdownButtonFormField<String>(
                  initialValue: roles.contains(role) ? role : null,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Vai trò'),
                  items: [
                    for (final option in roles)
                      DropdownMenuItem(value: option, child: Text(option)),
                  ],
                  onChanged: (value) => update(() => role = value ?? ''),
                  validator: (value) => value == null ? 'Chọn vai trò' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: state,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Trạng thái'),
                  items: [
                    for (final option in ['Đang hoạt động', 'Tạm khóa'])
                      DropdownMenuItem(value: option, child: Text(option)),
                  ],
                  onChanged: (value) => update(() => state = value ?? state),
                ),
                for (final branch in branches)
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(label(branch, 'ten_homestay')),
                    value: chosen.contains(branch['id']),
                    onChanged: (value) => update(() {
                      final id = label(branch, 'id');
                      if (value == true) {
                        chosen.add(id);
                      } else {
                        chosen.remove(id);
                      }
                    }),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
            FilledButton(
              onPressed: chosen.isEmpty
                  ? null
                  : () {
                      if (form.currentState?.validate() == true) Navigator.pop(context, true);
                    },
              child: const Text('Lưu'),
            ),
          ],
        ),
      ),
    );
    if (confirmed != true || !mounted) return;
    await mutateBranch(staff == null ? '' : "/${staff['id']}", staff == null ? 'POST' : 'PUT', {
      'ho_ten': name.trim(),
      'so_dien_thoai': phone.trim(),
      'vai_tro': role,
      'trang_thai': state,
      'chi_nhanh_ids': chosen.toList(),
      if (staff == null) ...{'email': email.trim(), 'mat_khau': password},
    });
  }

  Future<void> deleteStaff(Json staff) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa nhân viên?'),
        content: Text(label(staff, 'ho_ten')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );
    if (mounted && confirmed == true) await mutateBranch("/${staff['id']}", 'DELETE');
  }

  Future<void> editCombo([Json? combo]) async {
    try {
      final data = await result;
      if (!mounted) return;
      final catalog = data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
      final saved = await Navigator.push<bool>(
        context,
        MaterialPageRoute(
          fullscreenDialog: true,
          builder: (_) => SuaCombo(api: widget.api, catalog: catalog, combo: combo),
        ),
      );
      if (mounted && saved == true) setState(load);
    } catch (error) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$error')));
    }
  }

  Widget comboCard(Json row, Json catalog) {
    final theme = Theme.of(context);
    final cover = label(row, 'anh_dai_dien');
    final photos = rows(row['anh']);
    final scope = label(row, 'pham_vi', 'toan_he_thong');
    final ids = (row[scope == 'phong' ? 'phong_ids' : 'chi_nhanh_ids'] as List? ?? []).toSet();
    final targets = rows(catalog[scope == 'phong' ? 'phong' : 'chi_nhanh'])
        .where((item) => ids.contains(item['id']))
        .map(
          (item) => scope == 'phong'
              ? label(item, 'ten_phong', label(item, 'ma_phong'))
              : label(item, 'ten_homestay'),
        )
        .join(', ');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (cover.isNotEmpty)
          heroImage(
            cover,
            images: photos
                .map((item) => label(item, 'url'))
                .where((url) => url.isNotEmpty)
                .toList(),
          ),
        Row(
          children: [
            Expanded(child: Text(label(row, 'ten_combo'), style: theme.textTheme.titleLarge)),
            IconButton(
              tooltip: 'Sửa combo',
              onPressed: busy ? null : () => editCombo(row),
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              tooltip: 'Xóa combo',
              onPressed: busy ? null : () => deleteCombo(row),
              icon: Icon(Icons.delete_outline, color: theme.colorScheme.error),
            ),
          ],
        ),
        Text(
          money(row['gia_combo']),
          style: theme.textTheme.titleMedium?.copyWith(color: theme.colorScheme.primary),
        ),
        Wrap(
          spacing: 8,
          children: [
            Chip(
              label: Text(nhanLoaiCombo(row)),
              visualDensity: VisualDensity.compact,
            ),
            Chip(
              label: Text(label(row, 'trang_thai')),
              visualDensity: VisualDensity.compact,
              backgroundColor: theme.colorScheme.primaryContainer,
              side: BorderSide.none,
            ),
          ],
        ),
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.calendar_month_outlined),
          title: Text('${time(row['bat_dau'])} – ${time(row['ket_thuc'])}'),
        ),
        ListTile(
          dense: true,
          contentPadding: EdgeInsets.zero,
          leading: const Icon(Icons.apartment_outlined),
          title: Text(comboScopes[scope] ?? scope),
          subtitle: targets.isEmpty ? null : Text(targets),
        ),
        if (label(row, 'mo_ta').isNotEmpty) Text(label(row, 'mo_ta')),
      ],
    );
  }

  Widget heroImage(String cover, {List<String> images = const []}) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: InkWell(
      onTap: () => showDialog<void>(
        context: context,
        builder: (context) => Dialog(
          child: AspectRatio(
            aspectRatio: 4 / 3,
            child: PageView(
              children: [
                for (final url in images.isEmpty ? [cover] : images)
                  InteractiveViewer(child: photo(url)),
              ],
            ),
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(16),
        child: AspectRatio(aspectRatio: 2, child: photo(cover)),
      ),
    ),
  );

  Future<void> deleteCombo(Json combo) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Xóa combo?'),
        content: Text(label(combo, 'ten_combo')),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Xóa')),
        ],
      ),
    );
    if (confirmed == true && mounted) await mutateBranch('/${combo['id']}', 'DELETE');
  }

  String rowCategory(Json row) => label(
    row,
    'trang_thai_hien_thi',
    label(row, 'trang_thai', label(row, 'trang_thai_van_hanh')),
  );

  Widget overview(Json data) {
    final daily = rows(data['theo_ngay']);
    final revenue = daily.fold<num>(
      0,
      (total, row) => total + (num.tryParse(label(row, 'doanh_thu')) ?? 0),
    );
    final activity = rows(data['luot_dat_huy'] ?? data['theo_kieu']);
    final byKind = {for (final row in activity) label(row, 'ten'): row};
    final metrics = [
      (
        Icons.location_city_outlined,
        'Chi nhánh / phòng',
        "${data['tong_homestay'] ?? 0} / ${data['tong_phong'] ?? 0}",
      ),
      (Icons.payments_outlined, 'Doanh thu tháng', money(revenue)),
      (Icons.event_available, 'Đơn đặt phòng', label(data, 'tong_dat_phong', '0')),
      (Icons.people_outline, 'Người dùng', label(data, 'tong_nguoi_dung', '0')),
      (Icons.star_outline, 'Đánh giá', label(data, 'tong_danh_gia', '0')),
    ];
    final scheme = Theme.of(context).colorScheme;
    Widget panel(String title, Widget child) => Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: scheme.outlineVariant),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            child,
          ],
        ),
      ),
    );
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (var index = 0; index < metrics.length; index += 2)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var column = 0; column < 2; column++)
                    Expanded(
                      child: index + column >= metrics.length
                          ? const SizedBox.shrink()
                          : Card(
                              margin: EdgeInsets.only(
                                left: column == 0 ? 0 : 4,
                                right: column == 0 ? 4 : 0,
                              ),
                              color: const [
                                Color(0xffeee6fb),
                                Color(0xffe0f2ea),
                                Color(0xffe1edfb),
                                Color(0xffffecdd),
                                Color(0xffffe8ef),
                              ][index + column],
                              elevation: 0,
                              child: Padding(
                                padding: const EdgeInsets.all(12),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Icon(metrics[index + column].$1, color: scheme.primary),
                                    const SizedBox(height: 6),
                                    Text(metrics[index + column].$2),
                                    const SizedBox(height: 4),
                                    Text(
                                      metrics[index + column].$3,
                                      style: Theme.of(context).textTheme.titleLarge,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                    ),
                ],
              ),
            ),
          ),
        panel('Thống kê đặt phòng theo ngày', bookingBars(daily)),
        panel(
          'Lượt đặt / hủy trong tháng',
          Column(
            children: [
              for (final (kind, icon) in [
                ('Theo giờ', Icons.schedule),
                ('Theo ngày', Icons.light_mode_outlined),
                ('Theo đêm', Icons.nights_stay_outlined),
              ])
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(icon, color: scheme.primary),
                  title: Text(kind),
                  subtitle: Text(
                    "${byKind[kind]?['so_don'] ?? 0} lượt đặt · ${byKind[kind]?['so_huy'] ?? 0} lượt hủy",
                  ),
                ),
            ],
          ),
        ),
        panel(
          'Đánh giá mới nhất',
          Column(
            children: [
              if (rows(data['danh_gia_moi']).isEmpty) const Text('Chưa có đánh giá.'),
              for (final review in rows(data['danh_gia_moi']).take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline),
                  title: Text(label(review, 'ho_ten', 'Khách hàng')),
                  subtitle: Text(label(review, 'noi_dung', 'Không có nhận xét')),
                ),
            ],
          ),
        ),
        panel(
          'Đơn đặt phòng mới nhất',
          Column(
            children: [
              if (rows(data['don']).isEmpty) const Text('Chưa có đơn'),
              for (final order in rows(data['don']).take(5))
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(label(order, 'ten_phong', 'Phòng')),
                  subtitle: Text(
                    [
                      label(order, 'ma_dat_phong'),
                      'Nhận: ${time(order['nhan_phong_luc'])}',
                      'Trả: ${time(order['tra_phong_luc'])}',
                    ].join('\n'),
                  ),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () => openBooking(order),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget bookingBars(List<Json> days) {
    if (days.isEmpty) return const Text('Chưa có dữ liệu đặt phòng.');
    final amounts = [
      for (final day in days)
        (num.tryParse(label(day, 'doanh_thu')) ?? 0).clamp(0, double.infinity),
    ];
    final maximum = amounts.fold<num>(1, (a, b) => a > b ? a : b);
    final theme = Theme.of(context);
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var i = 0; i < days.length; i++)
            Tooltip(
              message: '${money(amounts[i])} · ${label(days[i], 'so_don', '0')} đơn',
              child: SizedBox(
                width: 92,
                child: Column(
                  children: [
                    Text(
                      money(amounts[i]),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      style: theme.textTheme.labelSmall,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Container(
                      width: 32,
                      height: 2 + 148 * (amounts[i] / maximum),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                      ),
                    ),
                    Text('${label(days[i], 'so_don', '0')} đơn', style: theme.textTheme.labelSmall),
                    Text(
                      label(days[i], 'ngay').split('-').last,
                      style: theme.textTheme.labelMedium,
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> editBot(Json state, [Json? article, bool knowledge = false]) async {
    final isConfig = !knowledge;
    final source = isConfig && state['cau_hinh'] is Map
        ? Map<String, dynamic>.from(state['cau_hinh'])
        : article ?? <String, dynamic>{};
    const groups = ['Câu hỏi thường gặp', 'Quy định lưu trú', 'Dịch vụ', 'Hướng dẫn đặt phòng'];
    var group = label(source, 'nhom', groups.first);
    final fields = isConfig
        ? {
            'ten_bot': 'Tên bot',
            'huong_dan': 'Hướng dẫn',
            'loi_chuyen': 'Lời chuyển nhân viên',
            'gioi_han_ngay': 'Giới hạn mỗi ngày',
          }
        : {'tieu_de': 'Tiêu đề', 'noi_dung': 'Nội dung'};
    final values = {for (final key in fields.keys) key: label(source, key)};
    var enabled = source[isConfig ? 'bat' : 'xuat_ban'] == true;
    final form = GlobalKey<FormState>();
    final save = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          scrollable: true,
          title: Text(
            isConfig
                ? 'Thiết lập AI'
                : article == null
                ? 'Thêm kiến thức'
                : 'Sửa kiến thức',
          ),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: Text(isConfig ? 'Bật trả lời tự động' : 'Xuất bản'),
                  value: enabled,
                  onChanged: isConfig && state['co_khoa'] != true && !enabled
                      ? null
                      : (value) => update(() => enabled = value),
                ),
                if (knowledge)
                  DropdownButtonFormField<String>(
                    initialValue: groups.contains(group) ? group : groups.first,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Nhóm'),
                    items: [
                      for (final value in groups)
                        DropdownMenuItem(value: value, child: Text(value)),
                    ],
                    onChanged: (value) => group = value ?? group,
                  ),
                for (final entry in fields.entries)
                  TextFormField(
                    initialValue: values[entry.key],
                    decoration: InputDecoration(labelText: entry.value),
                    maxLines: ['huong_dan', 'noi_dung'].contains(entry.key) ? 4 : 1,
                    keyboardType: entry.key == 'gioi_han_ngay'
                        ? TextInputType.number
                        : TextInputType.text,
                    onChanged: (value) => values[entry.key] = value.trim(),
                    validator: (value) {
                      if (entry.key == 'gioi_han_ngay') {
                        final count = int.tryParse((value ?? '').trim());
                        return count == null || count < 1 || count > 5000
                            ? 'Nhập từ 1 đến 5000'
                            : null;
                      }
                      return ['tieu_de', 'noi_dung', 'loi_chuyen'].contains(entry.key) &&
                              (value ?? '').trim().isEmpty
                          ? 'Không được để trống'
                          : null;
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
    if (!mounted || save != true) return;
    await mutateBranch(isConfig ? '' : '/kien-thuc', isConfig ? 'PUT' : 'POST', {
      ...values,
      if (isConfig) ...{
        'bat': enabled,
        'phien_ban': source['phien_ban'],
        'gioi_han_ngay': int.parse(values['gioi_han_ngay']!),
      } else ...{
        'nhom': group,
        'xuat_ban': enabled,
        if (article?['id'] != null) ...{'id': article!['id'], 'phien_ban': article['phien_ban']},
      },
    });
  }

  Future<void> testChatbot() async {
    var prompt = '';
    final history = <Map<String, String>>[];
    var sending = false;
    String? error;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: const Text('Thử Chatbot'),
          scrollable: true,
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Dùng câu hỏi mẫu, không nhập thông tin riêng của khách.'),
              for (final message in history)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 5),
                  child: SelectableText(
                    '${message['role'] == 'user' ? 'Câu hỏi' : 'AI'} · ${message['text']}',
                  ),
                ),
              if (error != null)
                Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
              TextField(
                key: ValueKey(history.length),
                maxLines: 3,
                enabled: !sending,
                onChanged: (value) => prompt = value,
                decoration: const InputDecoration(labelText: 'Câu hỏi thử'),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Đóng')),
            FilledButton(
              onPressed: sending
                  ? null
                  : () async {
                      final text = prompt.trim();
                      if (text.isEmpty) return;
                      update(() {
                        sending = true;
                        error = null;
                      });
                      var start = history.length > 10 ? history.length - 10 : 0;
                      while (history
                              .skip(start)
                              .fold<int>(0, (sum, item) => sum + item['text']!.length) >
                          20000) {
                        start += 2;
                      }
                      try {
                        final reply = await widget.api.request(
                          '/chatbot/thu',
                          admin: true,
                          method: 'POST',
                          body: {'cau_hoi': text, 'lich_su': history.sublist(start)},
                        );
                        if (!context.mounted) return;
                        update(() {
                          history.add({'role': 'user', 'text': text});
                          history.add({'role': 'model', 'text': label(reply, 'text')});
                          prompt = '';
                          sending = false;
                        });
                      } catch (exception) {
                        if (context.mounted)
                          update(() {
                            error = '$exception';
                            sending = false;
                          });
                      }
                    },
              child: Text(sending ? 'Đang thử…' : 'Gửi câu hỏi mẫu'),
            ),
          ],
        ),
      ),
    );
  }

  Widget chatbot(Json data) {
    final config = data['cau_hinh'];
    final enabled = config is Map && config['bat'] == true;
    return DefaultTabController(
      length: 5,
      child: Column(
        children: [
          const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Thiết lập'),
              Tab(text: 'Kiến thức'),
              Tab(text: 'Tình huống'),
              Tab(text: 'Hội thoại'),
              Tab(text: 'Nhật ký'),
            ],
          ),
          Expanded(
            child: TabBarView(
              children: [
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    ListTile(
                      leading: Icon(Icons.smart_toy_outlined, color: enabled ? Colors.green : null),
                      title: Text(enabled ? 'AI đang bật' : 'AI đang tắt'),
                      subtitle: Text(
                        data['co_khoa'] == true
                            ? label(data, 'model')
                            : 'Chưa cấu hình khóa trên máy chủ',
                      ),
                    ),
                    FilledButton.icon(
                      onPressed: busy || config is! Map ? null : () => editBot(data),
                      icon: const Icon(Icons.tune),
                      label: const Text('Chỉnh thiết lập'),
                    ),
                    OutlinedButton.icon(
                      onPressed: data['co_khoa'] == true ? testChatbot : null,
                      icon: const Icon(Icons.science_outlined),
                      label: const Text('Thử Chatbot'),
                    ),
                  ],
                ),
                for (final scenario in [false, true])
                  ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      FilledButton.icon(
                        onPressed: busy
                            ? null
                            : () => editBot(
                                data,
                                scenario ? {'tieu_de': 'Tình huống: '} : null,
                                true,
                              ),
                        icon: const Icon(Icons.add),
                        label: Text(scenario ? 'Thêm tình huống' : 'Thêm kiến thức'),
                      ),
                      for (final article in rows(data['kien_thuc']).where(
                        (row) => label(row, 'tieu_de').startsWith('Tình huống: ') == scenario,
                      ))
                        Card(
                          child: ListTile(
                            title: Text(label(article, 'tieu_de')),
                            subtitle: Text(
                              '${label(article, 'nhom')} · ${article['xuat_ban'] == true ? 'Đã xuất bản' : 'Bản nháp'}',
                            ),
                            trailing: const Icon(Icons.edit_outlined),
                            onTap: busy ? null : () => editBot(data, article, true),
                          ),
                        ),
                    ],
                  ),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final thread in rows(data['hoi_thoai']))
                      Card(
                        child: SwitchListTile(
                          title: Text('Khách ${label(thread, 'ma_khach_chat')}'),
                          subtitle: Text(label(thread, 'che_do_xu_ly')),
                          value: thread['che_do_xu_ly'] == 'AI hỗ trợ',
                          onChanged: busy || (!enabled && thread['che_do_xu_ly'] != 'AI hỗ trợ')
                              ? null
                              : (active) => mutateBranch('/hoi-thoai/${thread['id']}', 'PUT', {
                                  'che_do': active ? 'AI hỗ trợ' : 'Nhân viên tiếp quản',
                                }),
                        ),
                      ),
                  ],
                ),
                ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final item in rows(data['nhat_ky']))
                      Card(
                        child: ListTile(
                          title: Text(label(item, 'trang_thai')),
                          subtitle: Text(
                            [
                              time(item['ngay_tao']),
                              label(item, 'ma_loi'),
                            ].where((value) => value.isNotEmpty).join(' · '),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> editHome(Json data) async {
    final section = <String, Json>{
      for (final key in ['hero', 'gioi_thieu', 'chan_trang'])
        if (data[key] is Map) key: Map<String, dynamic>.from(data[key]),
    };
    if (section.isEmpty) return;
    final cards = rows(data['the']);
    bool roomsVisible = data['hien_phong'] != false, combosVisible = data['hien_combo'] != false;
    const names = {'hero': 'Ảnh bìa', 'gioi_thieu': 'Giới thiệu', 'chan_trang': 'Chân trang'};
    final form = GlobalKey<FormState>();
    final saved = await showDialog<String>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, refresh) => AlertDialog(
          scrollable: true,
          title: const Text('Chỉnh nội dung trang chủ'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SwitchListTile(
                  title: const Text('Hiện phòng'),
                  value: roomsVisible,
                  onChanged: (value) => refresh(() => roomsVisible = value),
                ),
                SwitchListTile(
                  title: const Text('Hiện combo'),
                  value: combosVisible,
                  onChanged: (value) => refresh(() => combosVisible = value),
                ),
                for (final entry in section.entries) ...[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(names[entry.key]!),
                    value: entry.value['hien'] == true,
                    onChanged: (value) => refresh(() => entry.value['hien'] = value),
                  ),
                  TextFormField(
                    initialValue: label(entry.value, 'tieu_de'),
                    maxLength: 180,
                    decoration: const InputDecoration(labelText: 'Tiêu đề'),
                    onChanged: (value) => entry.value['tieu_de'] = value,
                    validator: (value) =>
                        entry.value['hien'] == true && (value ?? '').trim().isEmpty
                        ? 'Nhập tiêu đề'
                        : null,
                  ),
                  TextFormField(
                    initialValue: label(entry.value, 'noi_dung'),
                    maxLines: 3,
                    decoration: const InputDecoration(labelText: 'Nội dung'),
                    onChanged: (value) => entry.value['noi_dung'] = value,
                  ),
                ],
                for (final (index, card) in cards.indexed) ...[
                  SwitchListTile(
                    title: Text('Thẻ số ${index + 1}'),
                    value: card['hien'] == true,
                    onChanged: (value) => refresh(() => card['hien'] = value),
                  ),
                  TextFormField(
                    initialValue: label(card, 'tieu_de'),
                    maxLength: 180,
                    decoration: const InputDecoration(labelText: 'Tiêu đề thẻ'),
                    onChanged: (value) => card['tieu_de'] = value,
                  ),
                  TextFormField(
                    initialValue: label(card, 'noi_dung'),
                    decoration: const InputDecoration(labelText: 'Nội dung thẻ'),
                    onChanged: (value) => card['noi_dung'] = value,
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
            FilledButton(
              onPressed: () {
                if (form.currentState?.validate() == true) Navigator.pop(context, 'publish');
              },
              child: const Text('Xuất bản'),
            ),
            TextButton(
              onPressed: () {
                if (form.currentState?.validate() == true) Navigator.pop(context, 'draft');
              },
              child: const Text('Lưu nháp'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || saved == null) return;
    await mutateBranch('', 'PUT', {
      'cau_hinh': {
        ...data,
        ...section,
        'the': cards,
        'hien_phong': roomsVisible,
        'hien_combo': combosVisible,
      },
      'phien_ban': homeVersion,
      'xuat_ban': saved == 'publish',
    });
  }

  Widget home(Json data) {
    final hero = data['hero'] is Map
        ? Map<String, dynamic>.from(data['hero'])
        : <String, dynamic>{};
    final images = <String>[
      label(hero, 'anh_nen', label(hero, 'anh')),
      ...(hero['album'] is List ? (hero['album'] as List).whereType<String>() : const <String>[]),
    ].where((image) => image.isNotEmpty).toSet();
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: FilledButton.icon(
            onPressed: busy ? null : () => editHome(data),
            icon: const Icon(Icons.edit_outlined),
            label: const Text('Chỉnh nội dung'),
          ),
        ),
        Text(label(hero, 'tieu_de', 'Trang chủ'), style: Theme.of(context).textTheme.titleLarge),
        Text(label(hero, 'noi_dung')),
        for (final image in images)
          Padding(
            padding: const EdgeInsets.only(top: 12),
            child: AspectRatio(
              aspectRatio: 2,
              child: ClipRRect(borderRadius: BorderRadius.circular(12), child: photo(image)),
            ),
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: widget.fullScreen
        ? null
        : AppBar(
            title: Text(widget.name),
            actions: [
              if (widget.onGuest != null) ...[
                NutThongBao(api: widget.api, onBooking: widget.onBooking),
                if (widget.canChat)
                  IconButton(
                    tooltip: 'Hỗ trợ',
                    onPressed: openSupport,
                    icon: const Icon(Icons.support_agent_outlined),
                  ),
                IconButton(
                  onPressed: () => showDialog<void>(
                    context: context,
                    builder: (_) => HoSo(api: widget.api),
                  ),
                  tooltip: 'Hồ sơ',
                  icon: const Icon(Icons.account_circle_outlined),
                ),
                IconButton(
                  onPressed: widget.onGuest,
                  tooltip: 'Giao diện khách',
                  icon: const Icon(Icons.swap_horiz),
                ),
                IconButton(
                  onPressed: () => widget.api.token = null,
                  tooltip: 'Đăng xuất',
                  icon: const Icon(Icons.logout),
                ),
              ],
              IconButton(
                onPressed: () => setState(load),
                icon: const Icon(Icons.refresh),
                tooltip: 'Tải lại',
              ),
            ],
          ),
    floatingActionButton: !widget.canChat || widget.fullScreen
        ? null
        : FloatingActionButton(
            tooltip: 'Trò chuyện',
            child: const Icon(Icons.chat_bubble_outline),
            onPressed: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              builder: (_) => FractionallySizedBox(
                heightFactor: .85,
                child: DuLieuQuanTri(
                  api: widget.api,
                  name: 'Tin nhắn',
                  path: '/chat',
                  type: 'tin-nhan',
                ),
              ),
            ),
          ),
    body: Column(
      children: [
        if (widget.type == 'dat-phong')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        decoration: const InputDecoration(
                          labelText: 'Tìm đơn',
                          prefixIcon: Icon(Icons.search),
                        ),
                        textInputAction: TextInputAction.search,
                        onSubmitted: (value) => setState(() {
                          orderSearch = value.trim();
                          load();
                        }),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      onPressed: () => editBooking(),
                      tooltip: 'Thêm đơn',
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                FutureBuilder<dynamic>(
                  future: orderCounts,
                  builder: (context, snapshot) {
                    final counts = snapshot.data;
                    return SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final state in [
                            '',
                            'Chờ xác nhận',
                            'Đã xác nhận',
                            'Đã nhận phòng',
                            'Đã trả phòng',
                            'Đã hủy',
                            'Chưa nhận phòng',
                            'Thanh toán',
                            'Hết hạn',
                          ])
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: ChoiceChip(
                                label: Text(
                                  "${state.isEmpty
                                      ? 'Tất cả'
                                      : state == 'Đã xác nhận'
                                      ? 'Chờ nhận phòng'
                                      : state == 'Chưa nhận phòng'
                                      ? 'Không nhận phòng'
                                      : state}${counts is Map ? ' (${counts[state.isEmpty ? 'Tất cả' : state] ?? 0})' : ''}",
                                ),
                                selected: state == orderStatus,
                                onSelected: (_) => setState(() {
                                  orderStatus = state;
                                  load();
                                }),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        if (widget.type == 'goi-combo')
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Combo')),
                ButtonSegment(value: true, label: Text('Voucher')),
              ],
              selected: {voucherTab},
              onSelectionChanged: (value) => setState(() => voucherTab = value.single),
            ),
          ),
        if (['goi-combo', 'khach-hang', 'nhan-vien', 'danh-gia'].contains(widget.type) &&
            !voucherTab)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Tìm theo tên hoặc mã',
                prefixIcon: Icon(Icons.search),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => setState(() {
                rowSearch = value.trim();
                if (widget.type == 'phong' || widget.type == 'chi-nhanh') load();
              }),
            ),
          ),
        if (widget.type == 'khach-hang')
          TextButton.icon(
            onPressed: busy ? null : () => manageCustomer(),
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Thêm khách'),
          ),
        if (widget.type == 'nhan-vien')
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Nhân viên')),
              ButtonSegment(value: true, label: Text('Vai trò và quyền')),
            ],
            selected: {rolesTab},
            onSelectionChanged: (value) {
              setState(() {
                rolesTab = value.single;
                if (!rolesTab) load();
              });
            },
          ),
        if (widget.type == 'nhan-vien' && !rolesTab)
          TextButton.icon(
            onPressed: busy ? null : () => editStaff(),
            icon: const Icon(Icons.person_add_alt),
            label: const Text('Thêm nhân viên'),
          ),
        if (widget.type == 'goi-combo' && !voucherTab)
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: IconButton.filled(
                tooltip: 'Thêm combo',
                onPressed: busy ? null : () => editCombo(),
                icon: const Icon(Icons.add),
              ),
            ),
          ),
        if (['chi-nhanh', 'phong', 'loai-phong'].contains(widget.type))
          Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: const EdgeInsets.only(right: 16),
              child: IconButton.filled(
                tooltip: widget.type == 'phong'
                    ? 'Thêm phòng'
                    : widget.type == 'loai-phong'
                    ? 'Thêm loại phòng'
                    : 'Thêm chi nhánh',
                onPressed: busy ? null : () => editBranch(),
                icon: const Icon(Icons.add),
              ),
            ),
          ),
        if (widget.type == 've-sinh')
          Padding(
            padding: const EdgeInsets.all(12),
            child: Wrap(
              spacing: 8,
              children: [
                for (final tab in ['Chưa hoàn thành', 'Sắp tới', 'Hoàn thành'])
                  ChoiceChip(
                    label: Text(tab),
                    selected: cleaningTab == tab,
                    onSelected: (_) => setState(() => cleaningTab = tab),
                  ),
              ],
            ),
          ),
        if (widget.type == 'tin-nhan')
          SegmentedButton<bool>(
            segments: const [
              ButtonSegment(value: false, label: Text('Tất cả')),
              ButtonSegment(value: true, label: Text('Nội bộ')),
            ],
            selected: {internalChat},
            onSelectionChanged: (value) => setState(() => internalChat = value.single),
          ),
        if (widget.type == 'tin-nhan' && internalChat)
          TextButton.icon(
            onPressed: openInternalDirectory,
            icon: const Icon(Icons.contacts_outlined),
            label: const Text('Danh bạ nhân viên'),
          ),
        if (widget.type == 'tin-nhan')
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              decoration: const InputDecoration(
                labelText: 'Tìm hội thoại theo tên',
                prefixIcon: Icon(Icons.search),
              ),
              textInputAction: TextInputAction.search,
              onSubmitted: (value) => setState(() {
                conversationSearch = value;
                load();
              }),
            ),
          ),
        Expanded(
          child: rolesTab
              ? VaiTroPage(api: widget.api)
              : voucherTab
              ? VoucherPage(api: widget.api)
              : FutureBuilder<dynamic>(
                  future: result,
                  builder: (context, snapshot) {
                    if (snapshot.hasError)
                      return Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text('${snapshot.error}'),
                        ),
                      );
                    if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
                    final data = snapshot.data;
                    if (data is Map && widget.type == 'lich') {
                      final calendar = Map<String, dynamic>.from(data);
                      return LichNgay(
                        data: calendar,
                        day: day,
                        lastDay: lastDay ?? day,
                        onOrder: openBooking,
                        onLock: editLock,
                        onCreate: (room, start, end) =>
                            createFromCalendar(calendar, room, start, end),
                        onPrices: (room) => openRoomPrices(calendar, room),
                        onRange: pickCalendarRange,
                        onHours: editHours,
                        onDisplay: () => editCalendarDisplay(calendar),
                        fullScreen: widget.fullScreen,
                        onFullScreen: widget.onFullScreen ?? () {},
                      );
                    }
                    if (data is Map && widget.type == 'tong-quan')
                      return overview(Map<String, dynamic>.from(data));
                    if (data is Map && widget.type == 'chatbot')
                      return chatbot(Map<String, dynamic>.from(data));
                    if (data is Map && widget.type == 'trang-chu') {
                      final draft = data['ban_nhap'];
                      homeVersion = int.tryParse('${data['phien_ban']}');
                      if (draft is! Map || homeVersion == null)
                        return const Center(child: Text('Chưa tải được bản nháp trang chủ.'));
                      return home(Map<String, dynamic>.from(draft));
                    }
                    var list = data is List
                        ? rows(data)
                        : data is Map
                        ? rows(
                            data['hoi_thoai'] ??
                                data['khach'] ??
                                data['combos'] ??
                                data['du_lieu'] ??
                                data['items'] ??
                                data['phong'] ??
                                data['data'],
                          )
                        : <Json>[];
                    if (widget.type == 'khach-hang') {
                      list = list.where((row) {
                        final extra = row['thong_tin_bo_sung'];
                        return extra is! Map || extra['luu_tru'] != true;
                      }).toList();
                    }
                    if (widget.type == 'tin-nhan' && internalChat)
                      list = list.where((row) => row['noi_bo'] == true).toList();
                    final cleaningBranches = <String, String>{
                      if (widget.type == 've-sinh')
                        for (final task in list)
                          label(task, 'homestay_id'): label(task, 'ten_homestay'),
                    }..remove('');
                    if (widget.type == 've-sinh') {
                      if (cleaningBranch.isNotEmpty)
                        list = list.where((row) => row['homestay_id'] == cleaningBranch).toList();
                      final now = DateTime.now();
                      list = list.where((row) {
                        final status = row['trang_thai'];
                        if (status == 'Đã hủy') return false;
                        if (cleaningTab == 'Hoàn thành') return status == 'Hoàn thành';
                        if (status == 'Hoàn thành') return false;
                        final checkout = DateTime.tryParse(label(row, 'tra_phong_luc'));
                        if (checkout == null) return false;
                        if (cleaningTab == 'Sắp tới') return checkout.isAfter(now);
                        return status != 'Sắp tới' && !checkout.isAfter(now);
                      }).toList();
                      DateTime? taskTime(Json row) =>
                          (cleaningTab == 'Hoàn thành'
                              ? DateTime.tryParse(label(row, 'hoan_thanh_luc'))
                              : null) ??
                          DateTime.tryParse(label(row, 'tra_phong_luc'));
                      list.sort((a, b) {
                        final first = taskTime(a);
                        final second = taskTime(b);
                        if (first == null) return second == null ? 0 : 1;
                        if (second == null) return -1;
                        return cleaningTab == 'Hoàn thành'
                            ? second.compareTo(first)
                            : first.compareTo(second);
                      });
                    }
                    if (data is Map && list.isEmpty && data.containsKey('id'))
                      list = [Map<String, dynamic>.from(data)];
                    if (rowSearch.isNotEmpty && !['phong', 'chi-nhanh'].contains(widget.type)) {
                      final query = rowSearch.toLowerCase();
                      list = list
                          .where(
                            (row) => row.values.whereType<String>().any(
                              (value) => value.toLowerCase().contains(query),
                            ),
                          )
                          .toList();
                    }
                    if (widget.type == 'goi-combo' && data is Map) {
                      final roomIds = rows(data['phong'])
                          .where((room) => room['homestay_id'] == comboBranch)
                          .map((room) => room['id'])
                          .toSet();
                      final range = comboDates;
                      list = list.where((row) {
                        if (comboKind.isNotEmpty &&
                            laComboLuuTru(row) != (comboKind == 'luu-tru'))
                          return false;
                        if (comboBranch.isNotEmpty && row['pham_vi'] != 'toan_he_thong') {
                          final applies = row['pham_vi'] == 'phong'
                              ? (row['phong_ids'] as List? ?? []).any(roomIds.contains)
                              : (row['chi_nhanh_ids'] as List? ?? []).contains(comboBranch);
                          if (!applies) return false;
                        }
                        if (range == null) return true;
                        final begins = DateTime.tryParse(label(row, 'bat_dau'));
                        final ends = DateTime.tryParse(label(row, 'ket_thuc'));
                        final a = DateTime.utc(
                          range.start.year,
                          range.start.month,
                          range.start.day,
                        ).subtract(const Duration(hours: 7));
                        final z = DateTime.utc(
                          range.end.year,
                          range.end.month,
                          range.end.day + 1,
                        ).subtract(const Duration(hours: 7));
                        return (begins == null || begins.isBefore(z)) &&
                            (ends == null || ends.isAfter(a));
                      }).toList();
                    }
                    final filterable = [
                      'phong',
                      'chi-nhanh',
                      'goi-combo',
                      'nhan-vien',
                      'danh-gia',
                    ].contains(widget.type);
                    final types = filterable
                        ? list.map(rowCategory).where((value) => value.isNotEmpty).toSet().toList()
                        : <String>[];
                    final visible = rowType.isEmpty || !types.contains(rowType)
                        ? list
                        : list.where((row) => rowCategory(row) == rowType).toList();
                    return ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        if (widget.type == 'goi-combo' && data is Map) ...[
                          Row(
                            children: [
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: comboKind,
                                  isExpanded: true,
                                  decoration: const InputDecoration(labelText: 'Kiểu combo'),
                                  items: [
                                    for (final (id, title) in [
                                      ('', 'Tất cả'),
                                      ('luu-tru', 'Lưu trú'),
                                      ('dich-vu', 'Dịch vụ'),
                                    ])
                                      DropdownMenuItem(value: id, child: Text(title)),
                                  ],
                                  onChanged: (value) => setState(() => comboKind = value ?? ''),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: DropdownButtonFormField<String>(
                                  initialValue: comboBranch,
                                  isExpanded: true,
                                  decoration: const InputDecoration(labelText: 'Chi nhánh'),
                                  items: [
                                    const DropdownMenuItem(value: '', child: Text('Tất cả')),
                                    for (final item in rows(data['chi_nhanh']))
                                      DropdownMenuItem(
                                        value: label(item, 'id'),
                                        child: Text(
                                          label(item, 'ten_homestay'),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                  ],
                                  onChanged: (value) => setState(() => comboBranch = value ?? ''),
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            children: [
                              TextButton.icon(
                                icon: const Icon(Icons.date_range),
                                label: Text(
                                  comboDates == null
                                      ? 'Khoảng thời gian'
                                      : '${DateFormat('dd/MM').format(comboDates!.start)} – ${DateFormat('dd/MM').format(comboDates!.end)}',
                                ),
                                onPressed: () async {
                                  final range = await showDateRangePicker(
                                    context: context,
                                    initialDateRange: comboDates,
                                    firstDate: DateTime(2020),
                                    lastDate: DateTime(2100),
                                  );
                                  if (mounted && range != null) setState(() => comboDates = range);
                                },
                              ),
                              if (comboDates != null)
                                IconButton(
                                  tooltip: 'Bỏ lọc ngày',
                                  onPressed: () => setState(() => comboDates = null),
                                  icon: const Icon(Icons.clear),
                                ),
                            ],
                          ),
                        ],
                        if (cleaningBranches.length > 1)
                          DropdownButtonFormField<String>(
                            initialValue: cleaningBranches.containsKey(cleaningBranch)
                                ? cleaningBranch
                                : '',
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Chi nhánh'),
                            items: [
                              const DropdownMenuItem(value: '', child: Text('Tất cả chi nhánh')),
                              for (final item in cleaningBranches.entries)
                                DropdownMenuItem(value: item.key, child: Text(item.value)),
                            ],
                            onChanged: (value) => setState(() => cleaningBranch = value ?? ''),
                          ),
                        if (types.length > 1)
                          DropdownButtonFormField<String>(
                            key: ValueKey(types.join('|')),
                            initialValue: types.contains(rowType) ? rowType : '',
                            isExpanded: true,
                            decoration: const InputDecoration(labelText: 'Lọc theo trạng thái'),
                            items: [
                              const DropdownMenuItem(value: '', child: Text('Tất cả')),
                              for (final value in types)
                                DropdownMenuItem(value: value, child: Text(value)),
                            ],
                            onChanged: (value) => setState(() => rowType = value ?? ''),
                          ),
                        if (visible.isEmpty)
                          const Padding(
                            padding: EdgeInsets.all(24),
                            child: Text('Chưa có dữ liệu.'),
                          ),
                        for (final row in visible)
                          Builder(
                            builder: (_) {
                              final out = DateTime.tryParse('${row['tra_phong_luc']}');
                              final warning =
                                  widget.type == 've-sinh' &&
                                  cleaningTab == 'Chưa hoàn thành' &&
                                  out != null &&
                                  DateTime.now().difference(out) > const Duration(minutes: 30);
                              return Card(
                                shape: warning
                                    ? RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: const BorderSide(color: Colors.orange, width: 2),
                                      )
                                    : null,
                                child: Padding(
                                  padding: const EdgeInsets.all(16),
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      if (widget.type == 've-sinh') ...[
                                        Text(
                                          'Phòng ${label(row, 'ma_phong')}',
                                          style: Theme.of(context).textTheme.titleLarge,
                                        ),
                                        const SizedBox(height: 8),
                                        Text(label(row, 'ten_homestay')),
                                        Text('Trả phòng: ${time(row['tra_phong_luc'])}'),
                                        Text(
                                          warning
                                              ? 'Đã quá 30 phút từ giờ trả phòng'
                                              : label(row, 'trang_thai'),
                                        ),
                                        if (cleaningTab == 'Chưa hoàn thành')
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: FilledButton(
                                              onPressed: busy || row['co_the_hoan_thanh'] != true
                                                  ? null
                                                  : () => finish(row),
                                              child: const Text('Hoàn thành'),
                                            ),
                                          ),
                                      ] else if (widget.type == 'tin-nhan')
                                        ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          leading: CircleAvatar(
                                            backgroundColor: Theme.of(context).colorScheme.primaryContainer,
                                            foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
                                            child: Icon(row['noi_bo'] == true
                                                ? Icons.groups_outlined : Icons.person_outline),
                                          ),
                                          title: Text(label(row, 'ten_hien_thi', 'Hội thoại'),
                                            maxLines: 1, overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(fontWeight: FontWeight.w600)),
                                          subtitle: Text(
                                            [
                                              label(row, 'tin_cuoi'),
                                              time(row['tin_cuoi_luc']),
                                            ].where((text) => text.isNotEmpty).join('\n'),
                                          ),
                                          trailing: Badge(
                                            isLabelVisible:
                                                (int.tryParse(label(row, 'chua_doc')) ?? 0) > 0,
                                            label: Text(label(row, 'chua_doc')),
                                            child: const Icon(Icons.chat_bubble_outline),
                                          ),
                                          onTap: () async {
                                            await showModalBottomSheet<void>(
                                              context: context,
                                              isScrollControlled: true,
                                              builder: (_) => SizedBox(
                                                height: MediaQuery.sizeOf(context).height * .85,
                                                child: TroChuyen(
                                                  api: widget.api,
                                                  threadId: label(row, 'id'),
                                                  title: label(row, 'ten_hien_thi', 'Hội thoại'),
                                                ),
                                              ),
                                            );
                                            if (mounted) setState(load);
                                          },
                                        )
                                      else if (widget.type == 'khach-hang') ...[
                                        PopupMenuButton<String>(
                                          enabled: !busy,
                                          tooltip: 'Thao tác khách hàng',
                                          onSelected: (action) => manageCustomer(row, action == 'delete'),
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(value: 'edit', child: Text('Sửa')),
                                            PopupMenuItem(value: 'delete', child: Text('Xóa')),
                                          ],
                                          child: ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: const CircleAvatar(
                                              child: Icon(Icons.person_outline),
                                            ),
                                            title: Text(label(row, 'ten_khach')),
                                            subtitle: Text(label(row, 'so_dien_thoai')),
                                            trailing: const Icon(Icons.more_vert),
                                          ),
                                        ),
                                        Wrap(
                                          spacing: 12,
                                          runSpacing: 8,
                                          children: [
                                            Text('Số đơn: ${row['so_don'] ?? 0}'),
                                            Text('Hủy: ${row['huy'] ?? 0}'),
                                            Text('Giá trị đơn: ${money(row['gia_tri_don'])}'),
                                            Text('Đã thu: ${money(row['da_thu'])}'),
                                            Text('Gần nhất: ${time(row['gan_nhat'])}'),
                                          ],
                                        ),
                                      ] else if (widget.type == 'nhan-vien') ...[
                                        ListTile(
                                          contentPadding: EdgeInsets.zero,
                                          leading: const CircleAvatar(
                                            child: Icon(Icons.badge_outlined),
                                          ),
                                          title: Text(label(row, 'ho_ten')),
                                          subtitle: Text(
                                            [
                                              label(row, 'email'),
                                              label(row, 'so_dien_thoai'),
                                              label(row, 'trang_thai'),
                                            ].where((value) => value.isNotEmpty).join(' · '),
                                          ),
                                        ),
                                        Wrap(
                                          spacing: 6,
                                          runSpacing: 4,
                                          children: [
                                            for (final assignment in rows(row['phan_cong']))
                                              Chip(
                                                label: Text(
                                                  [
                                                    label(assignment, 'vai_tro'),
                                                    label(assignment, 'ten_chi_nhanh'),
                                                  ].where((value) => value.isNotEmpty).join(' · '),
                                                ),
                                              ),
                                          ],
                                        ),
                                        Wrap(
                                          children: [
                                            TextButton.icon(
                                              onPressed: busy ? null : () => editStaff(row),
                                              icon: const Icon(Icons.edit_outlined),
                                              label: const Text('Sửa'),
                                            ),
                                            TextButton.icon(
                                              onPressed: busy ? null : () => deleteStaff(row),
                                              icon: const Icon(Icons.delete_outline),
                                              label: const Text('Xóa'),
                                            ),
                                          ],
                                        ),
                                      ] else if (widget.type == 'goi-combo')
                                        comboCard(
                                          row,
                                          data is Map ? Map<String, dynamic>.from(data) : {},
                                        )
                                      else if ([
                                        'chi-nhanh',
                                        'loai-phong',
                                        'phong',
                                      ].contains(widget.type))
                                        inventoryCard(row)
                                      else if (widget.type == 'dat-phong')
                                        InkWell(
                                          onTap: () => openBooking(row),
                                          borderRadius: BorderRadius.circular(14),
                                          child: Column(
                                            crossAxisAlignment: CrossAxisAlignment.stretch,
                                            children: [
                                              Text(
                                                label(
                                                  row,
                                                  'ho_ten',
                                                  label(row, 'ten_khach', 'Khách đặt phòng'),
                                                ),
                                                style: Theme.of(context).textTheme.titleLarge,
                                              ),
                                              const SizedBox(height: 10),
                                              ...bookingFields(context, [
                                                ('Phòng', label(row, 'ten_phong')),
                                                (
                                                  'Thanh toán',
                                                  label(
                                                    row,
                                                    'trang_thai_thanh_toan',
                                                    'Chưa thanh toán',
                                                  ),
                                                ),
                                                ('Nhận phòng', time(row['nhan_phong_luc'])),
                                                ('Trả phòng', time(row['tra_phong_luc'])),
                                              ]),
                                              Wrap(
                                                spacing: 8,
                                                crossAxisAlignment: WrapCrossAlignment.center,
                                                children: [
                                                  Text(
                                                    label(
                                                      row,
                                                      'trang_thai_hien_thi',
                                                      label(row, 'trang_thai'),
                                                    ),
                                                  ),
                                                  if (row['trang_thai'] == 'Chờ xác nhận')
                                                    TextButton(
                                                      onPressed: () => changeBooking(
                                                        row,
                                                        'xac_nhan',
                                                        'Xác nhận đơn',
                                                      ),
                                                      child: const Text('Xác nhận đơn'),
                                                    ),
                                                  if (row['trang_thai'] == 'Đã nhận phòng')
                                                    TextButton(
                                                      onPressed: () => changeBooking(
                                                        row,
                                                        'tra_phong',
                                                        'Trả phòng',
                                                      ),
                                                      child: const Text('Trả phòng'),
                                                    ),
                                                ],
                                              ),
                                            ],
                                          ),
                                        )
                                      else ...[
                                        for (final entry in row.entries.where(
                                          (e) =>
                                              e.value != null &&
                                              e.value is! List &&
                                              e.value is! Map &&
                                              !e.key.endsWith('_id') &&
                                              e.key != 'id',
                                        ))
                                          Padding(
                                            padding: const EdgeInsets.only(bottom: 6),
                                            child: Text(
                                              '${entry.key.replaceAll('_', ' ')}: ${entry.value}',
                                            ),
                                          ),
                                      ],
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                      ],
                    );
                  },
                ),
        ),
      ],
    ),
  );
}