part of '../trang_chu/trang_khach.dart';

class _DatPhongTaiCho extends StatefulWidget {
  const _DatPhongTaiCho({
    required this.api,
    required this.branches,
    required this.catalog,
    this.onSaved,
  });
  final Api api;
  final List<Json> branches, catalog;
  final VoidCallback? onSaved;
  @override
  State<_DatPhongTaiCho> createState() => _DatPhongTaiChoState();
}

class _DatPhongTaiChoState extends State<_DatPhongTaiCho> {
  static const offset = Duration(hours: 7);
  final config = <String, dynamic>{};
  List<Json>? results;
  String branch = '', kind = 'Theo giờ';
  String? error;
  bool loading = false, ready = false;
  late DateTime start, end;
  DateTime get now => DateTime.now().toUtc().add(offset);
  DateTime day(DateTime d) => DateTime.utc(d.year, d.month, d.day);
  @override
  void initState() {
    super.initState();
    start = now;
    end = now.add(const Duration(hours: 1));
    loadConfig();
  }

  Future<void> loadConfig() async {
    try {
      final data = await widget.api.request('/cau-hinh');
      if (!mounted) return;
      setState(() {
        config.addAll(Map<String, dynamic>.from(data['khung_gio'] as Map));
        ready = true;
        error = null;
        normalize();
      });
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    }
  }

  List<DateTime> slots(bool first) => mocGioDatPhong(
    config: config,
    start: start,
    end: end,
    first: first,
    minimum: 1,
    notBefore: now,
  );
  DateTime clock(DateTime date, String key, String fallback) {
    final text = '${config[key] ?? fallback}'.split(':');
    return day(date).add(Duration(hours: int.parse(text[0]), minutes: int.parse(text[1])));
  }

  DateTime earliestDay(DateTime current) => kind == 'Theo đêm' && current.hour < 6
      ? day(current).subtract(const Duration(days: 1))
      : day(current);

  bool previousNight(DateTime current) =>
      kind == 'Theo đêm' && day(start).isBefore(day(current)) &&
      !day(start).isBefore(earliestDay(current)) && end.isAfter(current);

  void normalize() {
    if (kind == 'Theo giờ') {
      var starts = slots(true);
      if (starts.isEmpty) {
        start = day(now).add(const Duration(days: 1));
        starts = slots(true);
      }
      if (starts.isNotEmpty && !starts.contains(start)) start = starts.first;
      if (day(end).isBefore(day(start))) end = start;
      final ends = slots(false);
      if (ends.isNotEmpty && !ends.contains(end)) end = ends.first;
    } else {
      final prefix = kind == 'Theo ngày' ? 'ngay' : 'dem';
      start = clock(start, '${prefix}_tu', prefix == 'ngay' ? '14:00' : '20:00');
      end = clock(end, '${prefix}_den', prefix == 'ngay' ? '12:00' : '08:00');
      while (!end.isAfter(start)) end = end.add(const Duration(days: 1));
      final current = now;
      if (start.isBefore(current) && !previousNight(current)) {
        start = clock(current, '${prefix}_tu', prefix == 'ngay' ? '14:00' : '20:00');
        if (start.isBefore(current)) start = start.add(const Duration(days: 1));
        while (!end.isAfter(start)) end = end.add(const Duration(days: 1));
      }
    }
  }

  void change(VoidCallback update) => setState(() {
    update();
    results = null;
    error = null;
  });
  Future<void> pickDates() async {
    final current = now, first = earliestDay(now);
    final dates = await showDateRangePicker(
      context: context,
      firstDate: first,
      lastDate: day(current).add(const Duration(days: 180)),
      initialDateRange: day(start).isBefore(first)
          ? null
          : DateTimeRange(start: day(start), end: day(end)),
    );
    if (!mounted || dates == null) return;
    change(() {
      start = day(dates.start);
      end = day(dates.end);
      normalize();
    });
  }

  Future<void> pickHours() async {
    final selection = await showDialog<DateTimeRange>(
      context: context,
      builder: (_) => _KhungChonGio(
        start: start,
        end: end,
        starts: slots(true),
        endsFor: (value) => mocGioDatPhong(
          config: config,
          start: value,
          end: day(end).isBefore(day(value)) ? value : end,
          first: false,
          minimum: 1,
        ),
      ),
    );
    if (!mounted || selection == null) return;
    change(() {
      start = selection.start;
      end = selection.end;
    });
  }

  Future<void> search() async {
    if (!ready || loading) return;
    final current = now;
    if (!end.isAfter(start) || (start.isBefore(current) && !previousNight(current))) {
      setState(() => error = 'Chọn giờ nhận và trả phòng hợp lệ.');
      return;
    }
    final query = Uri(
      queryParameters: {
        'chi_nhanh_id': branch,
        'hinh_thuc_dat': kind,
        'bat_dau': start.subtract(offset).toIso8601String(),
        'ket_thuc': end.subtract(offset).toIso8601String(),
      },
    ).query;
    setState(() {
      loading = true;
      error = null;
      results = null;
    });
    try {
      final result = rows(await widget.api.request('/phong?$query'));
      final catalog = {for (final room in widget.catalog) room['id']: room};
      if (mounted)
        setState(
          () => results = [
            for (final room in result) {...?catalog[room['id']], ...room},
          ],
        );
    } catch (e) {
      if (mounted) setState(() => error = thongBaoLoi(e));
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> openRoom(Json room) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute(
        builder: (_) => DatPhong(
          api: widget.api,
          room: room,
          initialKind: kind,
          initialStart: start,
          initialEnd: end,
          onSaved: widget.onSaved,
        ),
      ),
    );
    if (mounted) await search();
  }

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.fromLTRB(20, 16, 20, 76),
    children: [
      DropdownButtonFormField<String>(
        initialValue: branch,
        isExpanded: true,
        decoration: const InputDecoration(labelText: 'Chi nhánh'),
        items: [
          const DropdownMenuItem(value: '', child: Text('Tất cả chi nhánh')),
          for (final item in widget.branches)
            DropdownMenuItem(
              value: label(item, 'id'),
              child: Text(label(item, 'ten_homestay'), overflow: TextOverflow.ellipsis),
            ),
        ],
        onChanged: loading ? null : (value) => change(() => branch = value ?? ''),
      ),
      const SizedBox(height: 10),
      Wrap(
        spacing: 8,
        children: [
          for (final value in ['Theo giờ', 'Theo ngày', 'Theo đêm'])
            ChoiceChip(
              label: Text(value),
              selected: kind == value,
              onSelected: !ready || loading
                  ? null
                  : (_) => change(() {
                      kind = value;
                      normalize();
                    }),
            ),
        ],
      ),
      OutlinedButton.icon(
        onPressed: !ready || loading ? null : pickDates,
        icon: const Icon(Icons.date_range),
        label: Text(
          '${DateFormat('dd/MM/yyyy').format(start)} – ${DateFormat('dd/MM/yyyy').format(end)}',
        ),
      ),
      if (ready && kind == 'Theo giờ')
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: loading ? null : pickHours,
                child: Text(
                  'Giờ nhận · ${DateFormat('HH:mm').format(start)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: loading ? null : pickHours,
                child: Text(
                  'Giờ trả · ${DateFormat('HH:mm').format(end)}',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      FilledButton.icon(
        onPressed: loading
            ? null
            : ready
            ? search
            : loadConfig,
        icon: const Icon(Icons.search),
        label: Text(
          loading
              ? 'Đang tìm…'
              : ready
              ? 'Tìm phòng'
              : 'Tải lại',
        ),
      ),
      if (error != null) Text(error!, style: TextStyle(color: Theme.of(context).colorScheme.error)),
      if (results?.isEmpty == true)
        const Padding(padding: EdgeInsets.all(12), child: Text('Không có phòng trống.')),
      for (var i = 0; i < (results?.length ?? 0); i += 2)
        Padding(
          padding: const EdgeInsets.only(top: 16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = i; j < i + 2; j++)
                Expanded(
                  child: j >= results!.length
                      ? const SizedBox()
                      : Padding(
                          padding: EdgeInsets.only(left: j == i ? 0 : 6, right: j == i ? 6 : 0),
                          child: _Card(
                            item: results![j],
                            combo: false,
                            bookingKind: kind,
                            onTap: () => openRoom(results![j]),
                          ),
                        ),
                ),
            ],
          ),
        ),
    ],
  );
}

class _KhungChonGio extends StatefulWidget {
  const _KhungChonGio({
    required this.start,
    required this.end,
    required this.starts,
    required this.endsFor,
  });

  final DateTime start, end;
  final List<DateTime> starts;
  final List<DateTime> Function(DateTime) endsFor;

  @override
  State<_KhungChonGio> createState() => _KhungChonGioState();
}

class _KhungChonGioState extends State<_KhungChonGio> {
  late DateTime start = widget.starts.contains(widget.start) ? widget.start : widget.starts.first;
  late List<DateTime> ends = widget.endsFor(start);
  late DateTime? end = ends.contains(widget.end) ? widget.end : ends.firstOrNull;

  @override
  Widget build(BuildContext context) {
    if (widget.starts.isEmpty) {
      return const AlertDialog(content: Text('Không có mốc giờ phù hợp.'));
    }
    return AlertDialog(
      title: const Text('Chọn giờ'),
      content: SizedBox(
        width: 360,
        child: Row(
          children: [
            Expanded(
              child: _CotChonGio(
                label: 'Giờ nhận',
                slots: widget.starts,
                selected: start,
                onChanged: (value) => setState(() {
                  start = value;
                  ends = widget.endsFor(start);
                  if (!ends.contains(end)) end = ends.firstOrNull;
                }),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _CotChonGio(
                key: ValueKey(start),
                label: 'Giờ trả',
                slots: ends,
                selected: end,
                onChanged: (value) => setState(() => end = value),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: const Text('Hủy')),
        FilledButton(
          onPressed: end == null
              ? null
              : () => Navigator.pop(context, DateTimeRange(start: start, end: end!)),
          child: const Text('Xong'),
        ),
      ],
    );
  }
}

class _CotChonGio extends StatefulWidget {
  const _CotChonGio({
    super.key,
    required this.label,
    required this.slots,
    required this.selected,
    required this.onChanged,
  });

  final String label;
  final List<DateTime> slots;
  final DateTime? selected;
  final ValueChanged<DateTime> onChanged;

  @override
  State<_CotChonGio> createState() => _CotChonGioState();
}

class _CotChonGioState extends State<_CotChonGio> {
  late final controller = _createController();

  FixedExtentScrollController _createController() {
    final selected = widget.selected;
    final index = selected == null ? -1 : widget.slots.indexOf(selected);
    return FixedExtentScrollController(initialItem: index < 0 ? 0 : index);
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(widget.label, textAlign: TextAlign.center),
      SizedBox(
        height: 156,
        child: widget.slots.isEmpty
            ? const Center(child: Text('—'))
            : ListWheelScrollView.useDelegate(
                controller: controller,
                itemExtent: 39,
                physics: const FixedExtentScrollPhysics(),
                onSelectedItemChanged: (index) => widget.onChanged(widget.slots[index]),
                childDelegate: ListWheelChildBuilderDelegate(
                  childCount: widget.slots.length,
                  builder: (context, index) {
                    final slot = widget.slots[index];
                    return Center(
                      child: Text(
                        DateFormat('HH:mm').format(slot),
                        style: slot == widget.selected
                            ? Theme.of(context).textTheme.titleLarge
                            : null,
                      ),
                    );
                  },
                ),
              ),
      ),
    ],
  );
}