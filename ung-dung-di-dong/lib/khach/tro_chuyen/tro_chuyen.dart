import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:uuid/uuid.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import '../../dung_chung/api.dart';

class TroChuyen extends StatefulWidget {
  const TroChuyen({super.key, required this.api, this.threadId, this.title});
  final Api api;
  final String? threadId, title;
  @override
  State<TroChuyen> createState() => _TroChuyenState();
}

class _TroChuyenState extends State<TroChuyen> with WidgetsBindingObserver {
  final input = TextEditingController();
  final scroll = ScrollController();
  String? id, error, pendingId, lastReadId;
  String pendingText = '';
  List<Json> messages = [];
  Timer? timer;
  io.Socket? socket;
  bool sending = false, loading = false, templates = false, canEnableAi = false;
  String? aiMode;
  bool aiThinking = false;
  bool aiChanging = false;
  String? localTitle;
  String get titleKey => 'admin.conversation.title.$id';

  Future<void> renameConversation() async {
    String name = localTitle ?? widget.title ?? '';
    final form = GlobalKey<FormState>();
    final next = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Đổi tên hội thoại trên thiết bị'),
        content: Form(
          key: form,
          child: TextFormField(
            autofocus: true,
            initialValue: name,
            maxLength: 80,
            decoration: const InputDecoration(labelText: 'Tên hội thoại'),
            onChanged: (value) => name = value,
            validator: (value) => (value ?? '').trim().isEmpty ? 'Nhập tên hội thoại' : null,
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
          FilledButton(
            onPressed: () {
              if (form.currentState?.validate() == true) Navigator.pop(context, name.trim());
            },
            child: const Text('Lưu'),
          ),
        ],
      ),
    );
    if (next == null || !mounted) return;
    try {
      await SharedPreferencesAsync().setString(titleKey, next);
      if (mounted) setState(() => localTitle = next);
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    }
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    start();
  }

  Future<void> start() async {
    try {
      final result = widget.threadId != null
          ? {'id': widget.threadId}
          : await widget.api.request('/chat', body: {'chi_nhanh_id': null});
      if (!mounted) return;
      id = '${result['id']}';
      widget.api.guest = result['guest_token'] ?? widget.api.guest;
      await refresh();
      if (!mounted) return;
      if (templates && widget.threadId != null) {
        final savedTitle = await SharedPreferencesAsync().getString(titleKey);
        if (!mounted) return;
        setState(() => localTitle = savedTitle);
      }
      listenForMessages();
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    }
  }

  void listenForMessages() {
    timer?.cancel();
    socket?.dispose();
    if (id == null) return;
    socket = io.io(
      Uri.parse(widget.api.base).origin,
      io.OptionBuilder()
          .setPath('/api/chat-socket')
          .setTransports(['websocket'])
          .setAuth({'hoi_thoai': id, 'token': widget.api.token, 'guest': widget.api.guest})
          .disableAutoConnect()
          .enableForceNew()
          .build(),
    );
    socket!.onConnect((_) => refresh());
    socket!.on('tin-moi', (_) => refresh());
    socket!.connect();
    timer = Timer.periodic(const Duration(seconds: 5), (tick) {
      if (socket?.connected != true || aiThinking || tick.tick % 2 == 0) refresh();
    });
  }

  Future<void> refresh() async {
    if (id == null || loading) return;
    loading = true;
    try {
      final result = await widget.api.request('/chat/$id/tin-nhan');
      if (mounted) {
        final updated = rows(result['tin_nhan']);
        final changed = updated.isNotEmpty && updated.last['id'] != messages.lastOrNull?['id'];
        setState(() {
          messages = {
            for (final row in [...messages, ...updated]) row['id']: row,
          }.values.toList();
          error = null;
          templates = result['duoc_dung_mau'] == true;
          canEnableAi = result['co_the_bat_ai'] == true;
          aiMode = result['che_do_ai'] as String?;
          aiThinking = result['ai_dang_xu_ly'] == true;
        });
        final latest = updated.isEmpty ? '' : label(updated.last, 'id');
        if (latest.isNotEmpty && latest != lastReadId) {
          try {
            await widget.api.request('/chat/$id/da-doc', body: {'tin_nhan_id': latest});
            lastReadId = latest;
          } catch (_) {}
        }
        if (changed && mounted)
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && scroll.hasClients)
              scroll.animateTo(
                scroll.position.maxScrollExtent,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
              );
          });
      }
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      loading = false;
    }
  }

  Future<void> send() async {
    final text = input.text.trim();
    if (text.isEmpty || id == null || sending) return;
    if (pendingText != text) {
      pendingId = const Uuid().v4();
      pendingText = text;
    }
    setState(() => sending = true);
    try {
      await widget.api.request(
        '/chat/$id/tin-nhan',
        body: {'noi_dung': text, 'ma_phia_khach': pendingId},
      );
      if (!mounted) return;
      input.clear();
      pendingId = null;
      pendingText = '';
      await refresh();
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> loadOlder() async {
    if (id == null || messages.isEmpty || loading) return;
    loading = true;
    try {
      final before = Uri.encodeQueryComponent(label(messages.first, 'id'));
      final result = await widget.api.request('/chat/$id/tin-nhan?truoc=$before');
      if (!mounted) return;
      setState(
        () => messages = {
          for (final row in [...rows(result['tin_nhan']), ...messages]) row['id']: row,
        }.values.toList(),
      );
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      loading = false;
    }
  }

  Future<void> addTemplate() async {
    try {
      final data = await widget.api.request('/cau-tra-loi-mau', admin: true);
      if (!mounted) return;
      final branches = rows(data['chi_nhanh']);
      final form = GlobalKey<FormState>();
      var name = '', content = '';
      String? branch;
      final save = await showDialog<bool>(
        context: context,
        builder: (dialog) => AlertDialog(
          scrollable: true,
          title: const Text('Thêm câu trả lời mẫu'),
          content: Form(
            key: form,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Tên mẫu'),
                  maxLength: 120,
                  onChanged: (text) => name = text.trim(),
                  validator: (_) => name.isEmpty ? 'Nhập tên mẫu' : null,
                ),
                TextFormField(
                  decoration: const InputDecoration(labelText: 'Nội dung'),
                  maxLines: 4,
                  maxLength: 4000,
                  onChanged: (text) => content = text.trim(),
                  validator: (_) => content.isEmpty ? 'Nhập nội dung' : null,
                ),
                DropdownButtonFormField<String>(
                  initialValue: '',
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Chi nhánh'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('Dùng chung')),
                    for (final item in branches)
                      DropdownMenuItem(
                        value: label(item, 'id'),
                        child: Text(label(item, 'ten_homestay')),
                      ),
                  ],
                  onChanged: (value) => branch = value?.isEmpty == true ? null : value,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: const Text('Hủy')),
            FilledButton(
              onPressed: () {
                if (form.currentState?.validate() == true) Navigator.pop(dialog, true);
              },
              child: const Text('Lưu mẫu'),
            ),
          ],
        ),
      );
      if (!mounted || save != true) return;
      await widget.api.request(
        '/cau-tra-loi-mau',
        admin: true,
        body: {
          'tieu_de': name,
          'nhom': 'Hỗ trợ',
          'noi_dung': content,
          'homestay_id': branch,
          'hien': true,
        },
      );
      if (mounted) await browse('mau');
    } catch (exception) {
      if (mounted) setState(() => error = '$exception');
    }
  }

  Future<void> browse(String mode) async {
    if (id == null) return;
    String query = '';
    if (mode == 'tim') {
      query =
          await showDialog<String>(
            context: context,
            builder: (context) => AlertDialog(
              title: const Text('Tìm tin nhắn'),
              content: TextField(
                autofocus: true,
                textInputAction: TextInputAction.search,
                onChanged: (text) => query = text,
                onSubmitted: (text) => Navigator.pop(context, text.trim()),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context, query.trim()),
                  child: const Text('Tìm'),
                ),
              ],
            ),
          ) ??
          '';
      if (query.isEmpty || !mounted) return;
    }
    final path = switch (mode) {
      'tim' => '/tim?tim=${Uri.encodeQueryComponent(query)}',
      'mau' => '/cau-tra-loi',
      _ => '/tep?loai=$mode',
    };
    final data = widget.api.request('/chat/$id$path');
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) => FutureBuilder<dynamic>(
        future: data,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Center(child: Text(thongBaoLoi(snapshot.error)));
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final items = rows(
            snapshot.data[mode == 'tim'
                ? 'tin_nhan'
                : mode == 'mau'
                ? 'mau'
                : 'tep'],
          );
          return ListView(
            children: [
              if (mode == 'mau')
                ListTile(
                  leading: const Icon(Icons.add),
                  title: const Text('Thêm câu trả lời mẫu'),
                  onTap: () {
                    Navigator.pop(context);
                    unawaited(addTemplate());
                  },
                ),
              if (items.isEmpty) const ListTile(title: Text('Chưa có kết quả')),
              for (final item in items)
                if (mode == 'anh' || mode == 'tep')
                  attachment(item)
                else
                  ListTile(
                    title: Text(label(item, mode == 'mau' ? 'tieu_de' : 'noi_dung')),
                    subtitle: mode == 'mau' ? Text(label(item, 'noi_dung_da_dien')) : null,
                    onTap: mode == 'mau'
                        ? () {
                            input.text = label(item, 'noi_dung_da_dien');
                            Navigator.pop(context);
                          }
                        : null,
                  ),
            ],
          );
        },
      ),
    );
  }

  Widget attachment(Json file) {
    final url = Uri.tryParse(label(file, 'url'));
    if (url?.scheme != 'https') return Text(label(file, 'ten_tep'));
    if (file['la_anh'] == true) {
      return GestureDetector(
        onTap: () => showDialog<void>(
          context: context,
          builder: (_) => Dialog(
            child: InteractiveViewer(child: Image.network(url.toString(), fit: BoxFit.contain)),
          ),
        ),
        child: Image.network(
          url.toString(),
          width: 200,
          height: 140,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => Text(label(file, 'ten_tep')),
        ),
      );
    }
    return TextButton.icon(
      onPressed: () async {
        try {
          await launchUrl(url!, mode: LaunchMode.externalApplication);
        } catch (e) {
          if (mounted) setState(() => error = 'Không mở được tệp');
        }
      },
      icon: const Icon(Icons.attach_file),
      label: Text(label(file, 'ten_tep', 'Tệp đính kèm')),
    );
  }

  Future<void> attach({bool imagesOnly = false}) async {
    const types = {
      'jpg': 'image/jpeg',
      'jpeg': 'image/jpeg',
      'png': 'image/png',
      'webp': 'image/webp',
      'pdf': 'application/pdf',
      'txt': 'text/plain',
      'csv': 'text/csv',
      'docx': 'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
      'xlsx': 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    };
    if (id == null || sending) return;
    setState(() => sending = true);
    try {
      final choice = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: types.entries
            .where((entry) => !imagesOnly || entry.value.startsWith('image/'))
            .map((entry) => entry.key)
            .toList(),
        withData: true,
      );
      final file = choice?.files.single;
      if (!mounted || file == null || file.bytes == null) return;
      final mime = types[file.extension?.toLowerCase()];
      if (mime == null || file.size > 20 * 1024 * 1024) {
        throw const FormatException('Loại tệp không hỗ trợ hoặc lớn hơn 20 MB');
      }
      await widget.api.uploadChat(
        id!,
        file.bytes!,
        file.name,
        mime,
        const Uuid().v4(),
        input.text.trim(),
      );
      if (!mounted) return;
      input.clear();
      await refresh();
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  Future<void> switchAi(String mode) async {
    if (aiChanging || id == null) return;
    setState(() => aiChanging = true);
    try {
      final result = await widget.api.request('/chat/$id/ai', body: {'che_do': mode});
      if (mounted) setState(() => aiMode = label(result, 'che_do_ai'));
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      if (mounted) setState(() => aiChanging = false);
    }
  }

  Widget bubble(Json message) {
    final sender = message['loai_nguoi_gui'];
    final own = templates && aiMode != null && sender != null
        ? sender == 'Nhân viên'
        : message['cua_toi'] == true;
    final stamp = DateTime.tryParse(label(message, 'ngay_gui'));
    final colors = Theme.of(context).colorScheme;
    return Align(
      alignment: own ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * .8),
        child: Card(
          elevation: 0,
          margin: const EdgeInsets.symmetric(vertical: 4),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.only(
              topLeft: const Radius.circular(17),
              topRight: const Radius.circular(17),
              bottomLeft: Radius.circular(own ? 17 : 5),
              bottomRight: Radius.circular(own ? 5 : 17),
            ),
            side: BorderSide(color: colors.outlineVariant),
          ),
          color: own ? colors.primaryContainer : colors.surfaceContainerHigh,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 8,
                  children: [
                    Text(
                      label(message, 'ten_nguoi_gui'),
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (stamp != null)
                      Text(
                        DateFormat('HH:mm').format(stamp.toLocal()),
                        style: Theme.of(context).textTheme.labelSmall,
                      ),
                  ],
                ),
                if (label(message, 'noi_dung').isNotEmpty) ...[
                  const SizedBox(height: 4),
                  SelectableText(label(message, 'noi_dung')),
                ],
                if (message['tep'] is Map) attachment(Map<String, dynamic>.from(message['tep'])),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    timer?.cancel();
    socket?.dispose();
    socket = null;
    if (state == AppLifecycleState.resumed && id != null) {
      refresh();
      listenForMessages();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    socket?.dispose();
    WidgetsBinding.instance.removeObserver(this);
    input.dispose();
    scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(localTitle ?? widget.title ?? 'Tin nhắn', overflow: TextOverflow.ellipsis),
      actions: [
        if (widget.threadId != null && templates && id != null && aiMode != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: IconButton.filled(
              tooltip: aiMode == 'AI hỗ trợ' ? 'AI đang bật · Tắt AI' : 'AI đang tắt · Bật AI',
              style: IconButton.styleFrom(
                backgroundColor: aiMode == 'AI hỗ trợ'
                    ? const Color(0xff177245)
                    : const Color(0xff303644),
                foregroundColor: Colors.white,
                disabledBackgroundColor: aiMode == 'AI hỗ trợ'
                    ? const Color(0xff177245)
                    : const Color(0xff303644),
                disabledForegroundColor: Colors.white70,
              ),
              onPressed: aiChanging
                  ? null
                  : aiMode == 'AI hỗ trợ'
                  ? (templates ? () => switchAi('Nhân viên tiếp quản') : null)
                  : (canEnableAi ? () => switchAi('AI hỗ trợ') : null),
              icon: const Icon(Icons.auto_awesome),
            ),
          ),
        if (id != null)
          IconButton(
            onPressed: () => browse('tim'),
            tooltip: 'Tìm tin nhắn',
            icon: const Icon(Icons.search),
          ),
        if (id != null)
          PopupMenuButton<String>(
            tooltip: 'Công cụ trò chuyện',
            onSelected: (value) {
              if (value == 'cu') {
                loadOlder();
              } else if (value == 'doi-ten') {
                renameConversation();
              } else {
                browse(value);
              }
            },
            itemBuilder: (_) => [
              const PopupMenuItem(value: 'anh', child: Text('Ảnh đã gửi')),
              const PopupMenuItem(value: 'tep', child: Text('Tệp đã gửi')),
              const PopupMenuItem(value: 'cu', child: Text('Tải tin cũ')),

              if (templates && widget.threadId != null)
                const PopupMenuItem(value: 'doi-ten', child: Text('Đổi tên hội thoại')),
            ],
          ),
      ],
    ),
    body: SafeArea(
      child: Column(
        children: [
          if (error != null)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(child: Text(error!)),
                  TextButton(onPressed: id == null ? start : refresh, child: const Text('Thử lại')),
                ],
              ),
            ),
          Expanded(
            child: id == null && error == null
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty && error == null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.forum_outlined, size: 38,
                            color: Theme.of(context).colorScheme.primary),
                          const SizedBox(height: 10),
                          const Text('Chưa có tin nhắn'),
                        ],
                      ),
                    ),
                  )
                : ListView.builder(
                    controller: scroll,
                    padding: const EdgeInsets.all(12),
                    itemCount: messages.length,
                    itemBuilder: (context, index) => bubble(messages[index]),
                  ),
          ),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: input,
            builder: (context, value, child) {
              if (!aiThinking && !sending && value.text.trim().isEmpty)
                return const SizedBox.shrink();
              return const Align(alignment: Alignment.centerLeft, child: _BaChamChat());
            },
          ),
          Container(
            padding: const EdgeInsets.fromLTRB(8, 8, 12, 12),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerLow,
              border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                IconButton(
                  onPressed: sending || id == null ? null : attach,
                  tooltip: 'Gửi tệp',
                  icon: const Icon(Icons.attach_file),
                ),
                IconButton(
                  onPressed: sending || id == null ? null : () => attach(imagesOnly: true),
                  tooltip: 'Gửi ảnh',
                  icon: const Icon(Icons.image_outlined),
                ),
                Expanded(
                  child: TextField(
                    controller: input,
                    enabled: !sending,
                    minLines: 1,
                    maxLines: 5,
                    maxLength: 4000,
                    decoration: const InputDecoration(
                      hintText: 'Nhập tin nhắn…',
                      counterText: '',
                      filled: true,
                      contentPadding: EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(20)),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (templates)
                      IconButton(
                        onPressed: sending || id == null ? null : () => browse('mau'),
                        tooltip: 'Câu trả lời mẫu',
                        icon: const Icon(Icons.add),
                      ),
                    IconButton.filled(
                      onPressed: sending || id == null ? null : send,
                      tooltip: 'Gửi tin nhắn',
                      icon: const Icon(Icons.send),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _BaChamChat extends StatefulWidget {
  const _BaChamChat();
  @override
  State<_BaChamChat> createState() => _BaChamChatState();
}

class _BaChamChatState extends State<_BaChamChat> with SingleTickerProviderStateMixin {
  late final motion = AnimationController(vsync: this, duration: const Duration(milliseconds: 950))
    ..repeat();
  @override
  void dispose() {
    motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    child: Semantics(
      label: 'Đang xử lý tin nhắn',
      child: AnimatedBuilder(
        animation: motion,
        builder: (context, _) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: const EdgeInsets.all(2),
                child: Opacity(
                  opacity: (motion.value * 3).floor() == i ? 1 : .35,
                  child: const DecoratedBox(
                    decoration: BoxDecoration(shape: BoxShape.circle, color: Color(0xffd8ad76)),
                    child: SizedBox(width: 6, height: 6),
                  ),
                ),
              ),
          ],
        ),
      ),
    ),
  );
}