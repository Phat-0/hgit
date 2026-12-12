import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../dung_chung/api.dart';
import 'mau_lich.dart';

class LichNgay extends StatefulWidget {
  const LichNgay({
    super.key,
    required this.data,
    required this.day,
    required this.lastDay,
    required this.onOrder,
    required this.onLock,
    required this.onCreate,
    required this.onPrices,
    required this.onRange,
    required this.onHours,
    required this.onDisplay,
    required this.fullScreen,
    required this.onFullScreen,
  });
  final Json data;
  final DateTime day, lastDay;
  final ValueChanged<Json> onOrder, onPrices;
  final void Function(Json room, DateTime start, DateTime? end) onCreate;
  final void Function(Json room, Json? lock, int? minute, DateTime date) onLock;
  final VoidCallback onRange, onHours, onDisplay, onFullScreen;
  final bool fullScreen;

  @override
  State<LichNgay> createState() => _LichNgayState();
}

class _LichNgayState extends State<LichNgay> {
  static const zone = Duration(hours: 7);
  static const defaultHours = {
    'ngay_tu': '14:00',
    'ngay_den': '12:00',
    'gio_tu': '08:00',
    'gio_den': '22:00',
    'dem_tu': '20:00',
    'dem_den': '08:00',
  };
  final horizontal = ScrollController();
  bool hourly = false;
  int zoom = 100;
  String branch = '';
  Object? expanded;
  late final currency = NumberFormat.decimalPattern('vi_VN');

  @override
  void dispose() {
    horizontal.dispose();
    super.dispose();
  }

  DateTime date(int index) =>
      DateTime.utc(widget.day.year, widget.day.month, widget.day.day + index);
  int minutes(String key) {
    final config = widget.data['cau_hinh_gio'];
    final parts = (config is Map ? '${config[key] ?? defaultHours[key]}' : defaultHours[key]!)
        .split(':');
    return int.parse(parts.first) * 60 + int.parse(parts.last);
  }

  static const bookingBuffer = Duration(minutes: 30);
  static const bufferColor = Color(0xff94a3b8);

  (DateTime?, DateTime?) interval(Json item) => (
    DateTime.tryParse('${item['bat_dau'] ?? item['nhan_phong_luc']}'),
    DateTime.tryParse('${item['ket_thuc'] ?? item['tra_phong_luc']}'),
  );

  bool overlaps(Json item, DateTime start, DateTime end) {
    final (a, b) = interval(item);
    return a != null && b != null && a.isBefore(end) && b.isAfter(start);
  }

  void openSlot(Json room, int index, int? minute) {
    final start = minute ?? minutes('ngay_tu');
    final end = minutes('ngay_den');
    widget.onCreate(
      room,
      date(index).add(Duration(minutes: start)),
      minute == null ? date(index).add(Duration(minutes: end + (end <= start ? 1440 : 0))) : null,
    );
  }

  Color eventColor(Json item, bool locked, ColorScheme scheme) {
    final display = widget.data['hien_thi'];
    final key = locked
        ? item['trang_thai_phong'] ?? 'Bị khóa'
        : item['trang_thai_thanh_toan'] ?? 'Chưa thanh toán';
    final hex = calendarHex(display, locked ? 'mau_phong' : 'mau_thanh_toan', key);
    final value = int.tryParse(hex.replaceFirst('#', ''), radix: 16);
    if (hex.length == 7 && value != null) return Color(0xff000000 | value);
    return locked ? scheme.errorContainer : scheme.primaryContainer;
  }

  @override
  Widget build(BuildContext context) {
    final count =
        DateTime.utc(
          widget.lastDay.year,
          widget.lastDay.month,
          widget.lastDay.day,
        ).difference(date(0)).inDays +
        1;
    final rooms = rows(widget.data['phong']);
    final events = [
      for (final event in rows(widget.data['dat_phong']))
        if (!['Đã hủy', 'Hết hạn'].contains(event['trang_thai'])) (event, false),
      for (final event in rows(widget.data['khoa'])) (event, true),
    ];
    final rules = rows(widget.data['gia']);
    final branches = {
      for (final room in rooms) label(room, 'homestay_id'): label(room, 'ten_homestay'),
    };
    final shown = rooms.where((room) => branch.isEmpty || room['homestay_id'] == branch).toList();
    final scheme = Theme.of(context).colorScheme;
    final roomWidth = MediaQuery.sizeOf(context).width < 520 ? 150.0 : 205.0;
    const slotWidth = 54.0;
    final half = slotWidth * zoom / 100;
    final dayWidth = hourly ? half * 48 : 110.0;
    final gridWidth = dayWidth * count;
    final months = <(DateTime, int)>[];
    for (var i = 0; i < count; i++) {
      final current = date(i);
      if (months.isNotEmpty && months.last.$1.month == current.month) {
        final previous = months.removeLast();
        months.add((previous.$1, previous.$2 + 1));
      } else {
        months.add((current, 1));
      }
    }

    Widget cell(double width, Widget child, {Color? color}) => Container(
      width: width,
      alignment: Alignment.center,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      decoration: BoxDecoration(
        color: color,
        border: Border(
          right: BorderSide(color: scheme.outlineVariant),
          bottom: BorderSide(color: scheme.outlineVariant),
        ),
      ),
      child: child,
    );

    Widget gridRow(double height, Widget name, List<Widget> cells) => SizedBox(
      height: height,
      child: Stack(
        children: [
          Row(
            children: [
              SizedBox(width: roomWidth),
              ...cells,
            ],
          ),
          AnimatedBuilder(
            animation: horizontal,
            child: cell(roomWidth, name, color: scheme.surfaceContainerLow),
            builder: (context, child) => Positioned(
              left: horizontal.hasClients ? horizontal.offset : 0,
              top: 0,
              bottom: 0,
              child: child!,
            ),
          ),
        ],
      ),
    );

    Widget line(String title, List<Widget> cells, {double height = 33, VoidCallback? onTap}) =>
        gridRow(
          height,
          onTap == null
              ? Text(title)
              : TextButton(
                  onPressed: onTap,
                  child: Text(title, maxLines: 2, overflow: TextOverflow.ellipsis),
                ),
          cells,
        );

    Widget movingLabel(double start, String value) => LayoutBuilder(
      builder: (context, constraints) => AnimatedBuilder(
        animation: horizontal,
        child: Text(value, maxLines: 1, overflow: TextOverflow.ellipsis),
        builder: (context, child) {
          final shift = ((horizontal.hasClients ? horizontal.offset : 0) - start)
              .clamp(0.0, (constraints.maxWidth - 100).clamp(0.0, double.infinity))
              .toDouble();
          return Padding(
            padding: EdgeInsets.only(left: shift),
            child: Align(alignment: Alignment.centerLeft, child: child),
          );
        },
      ),
    );

    void jumpToNow() {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !hourly || !horizontal.hasClients) return;
        final now = DateTime.now().toUtc().add(zone);
        final today = DateTime.utc(now.year, now.month, now.day);
        final index = today.difference(date(0)).inDays;
        if (index < 0 || index >= count) return;
        final offset = (index * 48 + now.hour * 2 + now.minute ~/ 30) * slotWidth * zoom / 100;
        horizontal.jumpTo(offset.clamp(0.0, horizontal.position.maxScrollExtent).toDouble());
      });
    }

    String price(Json room, String kind, int index, int minute) {
      final start = date(index).subtract(zone).add(Duration(minutes: minute));
      dynamic amount =
          room[switch (kind) {
            'gio' => 'gia_moi_gio',
            'qua-dem' => 'gia_moi_dem',
            _ => 'gia_moi_ngay',
          }];
      for (final rule in rules.reversed) {
        final weekdays = rule['thu_trong_tuan'];
        if (rule['phong_id'] == room['id'] &&
            rule['loai_gia'] == kind &&
            (weekdays is! List || weekdays.isEmpty || weekdays.contains(date(index).weekday % 7)) &&
            overlaps(rule, start, start.add(const Duration(seconds: 1)))) {
          amount = rule['gia'];
          break;
        }
      }
      return '${currency.format(num.tryParse('$amount') ?? 0)} đ';
    }

    List<Widget> hourPrices(Json room, String kind, String prefix) {
      final from = minutes('${prefix}_tu'), to = minutes('${prefix}_den');
      final bands = <(String, int)>[];
      for (var i = 0; i < count * 48; i++) {
        final minute = (i % 48) * 30;
        final active =
            from == to ||
            (from < to ? minute >= from && minute < to : minute >= from || minute < to);
        final value = active ? price(room, kind, i ~/ 48, minute) : '';
        if (bands.isNotEmpty && bands.last.$1 == value) {
          final previous = bands.removeLast();
          bands.add((value, previous.$2 + 1));
        } else {
          bands.add((value, 1));
        }
      }
      var start = 0.0;
      final cells = <Widget>[];
      for (final (value, length) in bands) {
        final width = half * length;
        cells.add(cell(width, movingLabel(start, value)));
        start += width;
      }
      return cells;
    }

    int available(Json room, int index) {
      final prefix = hourly ? 'dem' : 'ngay';
      final from = minutes('${prefix}_tu'), to = minutes('${prefix}_den');
      final base = date(index).subtract(zone);
      final a = base.add(Duration(minutes: from));
      final b = base.add(Duration(minutes: to + (to <= from ? 1440 : 0)));
      return rooms.where((candidate) {
        final type = room['loai_phong_id'];
        if (type == null ? candidate['id'] != room['id'] : candidate['loai_phong_id'] != type)
          return false;
        return !['Bảo trì', 'Bị khóa'].contains(candidate['trang_thai_van_hanh']) &&
            !events.any(
              (event) => event.$1['phong_id'] == candidate['id'] && overlaps(event.$1, a, b),
            );
      }).length;
    }

    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          child: Row(
            children: [
              for (final mode in [false, true])
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: ChoiceChip(
                    selected: hourly == mode,
                    label: Text(mode ? 'Lịch theo giờ / qua đêm' : 'Lịch theo ngày'),
                    onSelected: (_) {
                      if (horizontal.hasClients) horizontal.jumpTo(0);
                      if (hourly == mode) return;
                      setState(() => hourly = mode);
                      if (mode) jumpToNow();
                    },
                  ),
                ),
              DropdownButton<String>(
                value: branches.containsKey(branch) ? branch : '',
                items: [
                  const DropdownMenuItem(value: '', child: Text('Tất cả chi nhánh')),
                  for (final entry in branches.entries)
                    DropdownMenuItem(value: entry.key, child: Text(entry.value)),
                ],
                onChanged: (value) => setState(() => branch = value ?? ''),
              ),
              TextButton.icon(
                onPressed: widget.onRange,
                icon: const Icon(Icons.date_range),
                label: Text(
                  '${DateFormat('dd/MM/yyyy').format(widget.day)} – ${DateFormat('dd/MM/yyyy').format(widget.lastDay)}',
                ),
              ),
              PopupMenuButton<String>(
                tooltip: 'Thiết lập',
                onSelected: (value) {
                  if (value == 'hours') widget.onHours();
                  if (value == 'display') widget.onDisplay();
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'hours', child: Text('Điều chỉnh giờ')),
                  PopupMenuItem(value: 'display', child: Text('Màu trạng thái lịch')),
                ],
                child: const Padding(
                  padding: EdgeInsets.all(8),
                  child: Row(
                    children: [
                      Icon(Icons.settings_outlined),
                      SizedBox(width: 4),
                      Text('Thiết lập'),
                      Icon(Icons.arrow_drop_down),
                    ],
                  ),
                ),
              ),
              IconButton(
                onPressed: widget.onFullScreen,
                tooltip: widget.fullScreen ? 'Thoát toàn màn hình' : 'Toàn màn hình',
                icon: Icon(widget.fullScreen ? Icons.fullscreen_exit : Icons.fullscreen),
              ),
              if (hourly)
                DropdownButton<int>(
                  value: zoom,
                  items: [
                    for (final value in [50, 75, 100, 125, 150, 200])
                      DropdownMenuItem(value: value, child: Text('$value%')),
                  ],
                  onChanged: (value) {
                    if (value == null || value == zoom) return;
                    final old = horizontal.hasClients ? horizontal.offset * value / zoom : 0.0;
                    setState(() => zoom = value);
                    WidgetsBinding.instance.addPostFrameCallback((_) {
                      if (mounted && horizontal.hasClients)
                        horizontal.jumpTo(
                          old.clamp(0.0, horizontal.position.maxScrollExtent).toDouble(),
                        );
                    });
                  },
                ),
            ],
          ),
        ),
        if (shown.isEmpty)
          const Expanded(child: Center(child: Text('Chưa có phòng trong lịch.')))
        else
          Expanded(
            child: Scrollbar(
              controller: horizontal,
              thumbVisibility: true,
              child: SingleChildScrollView(
                controller: horizontal,
                scrollDirection: Axis.horizontal,
                child: SizedBox(
                  width: roomWidth + gridWidth,
                  child: Column(
                    children: [
                      line('', [
                        for (final (month, length) in months)
                          cell(
                            dayWidth * length,
                            Text('Tháng ${month.month}/${month.year}'),
                            color: scheme.surfaceContainerHigh,
                          ),
                      ]),
                      line('Phòng', [
                        for (var i = 0; i < count; i++)
                          cell(
                            dayWidth,
                            hourly
                                ? movingLabel(
                                    i * dayWidth,
                                    DateFormat('dd/MM/yyyy').format(date(i)),
                                  )
                                : Text(DateFormat('dd/MM/yyyy').format(date(i))),
                            color: scheme.surfaceContainerHigh,
                          ),
                      ]),
                      if (hourly)
                        line('', [
                          for (var i = 0; i < count * 48; i++)
                            cell(
                              half,
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  '${(i % 48 ~/ 2).toString().padLeft(2, '0')}:${i.isEven ? '00' : '30'}',
                                  maxLines: 1,
                                ),
                              ),
                              color: scheme.surfaceContainerHigh,
                            ),
                        ]),
                      Expanded(
                        child: ListView.builder(
                          itemCount: shown.length,
                          itemBuilder: (context, index) {
                            final room = shown[index];
                            final roomEvents =
                                events.where((event) => event.$1['phong_id'] == room['id']).toList()
                                  ..sort(
                                    (a, b) => (interval(a.$1).$1 ?? date(0)).compareTo(
                                      interval(b.$1).$1 ?? date(0),
                                    ),
                                  );
                            final now = DateTime.now().toUtc();
                            final todayVn = now.add(zone);
                            final today = DateTime.utc(todayVn.year, todayVn.month, todayVn.day);
                            final daily = [
                              for (var i = 0; i < count; i++)
                                roomEvents.where((event) {
                                  final (item, locked) = event;
                                  if (!overlaps(item, date(i).subtract(zone), date(i + 1).subtract(zone)))
                                    return false;
                                  if (date(i).isBefore(today))
                                    return !locked && item['hinh_thuc_dat'] == 'Theo ngày';
                                  final (_, end) = interval(item);
                                  return end != null && end.isAfter(now) &&
                                      (locked || (item['da_tra_phong_luc'] == null &&
                                          item['trang_thai'] != 'Đã trả phòng'));
                                }).take(1).toList(),
                            ];
                            final lanes = daily.fold<int>(
                              1,
                              (max, items) => items.length > max ? items.length : max,
                            );
                            final height = hourly
                                ? 62.0
                                : (12.0 + 34 * lanes).clamp(58.0, double.infinity).toDouble();
                            final exactStart = date(0).subtract(zone);
                            double offset(DateTime? value) =>
                                ((value?.difference(exactStart).inMinutes ?? 0) / 1440 * dayWidth)
                                    .clamp(0, gridWidth)
                                    .toDouble();
                            final isOpen = expanded == room['id'];

                            Widget eventPill((Json, bool) event, int dayIndex) {
                              final (item, locked) = event;
                              final color = eventColor(item, locked, scheme);
                              final text = locked
                                  ? label(item, 'ten_khach', label(item, 'ly_do', 'Khóa lịch'))
                                  : label(
                                      item,
                                      'ten_don',
                                      label(
                                        item,
                                        'ten_khach',
                                        label(item, 'ma_dat_phong', 'Đặt phòng'),
                                      ),
                                    );
                              return Material(
                                color: color,
                                borderRadius: hourly && !locked
                                    ? BorderRadius.zero
                                    : BorderRadius.circular(8),
                                clipBehavior: Clip.antiAlias,
                                child: InkWell(
                                  onTap: () {
                                    if (item['la_ve_sinh'] == true) return;
                                    if (locked) {
                                      widget.onLock(room, item, null, date(dayIndex));
                                    } else {
                                      widget.onOrder(item);
                                    }
                                  },
                                  child: Center(
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 5),
                                      child: Text(
                                        text,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          color:
                                              ThemeData.estimateBrightnessForColor(color) ==
                                                  Brightness.dark
                                              ? Colors.white
                                              : const Color(0xff172033),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              );
                            }

                            Iterable<Widget> hourBuffers() sync* {
                              for (final (item, locked) in roomEvents) {
                                final (start, end) = interval(item);
                                if (locked || start == null || end == null ||
                                    !['Theo giờ', 'Theo đêm'].contains(item['hinh_thuc_dat']))
                                  continue;
                                for (final (from, to, label) in [
                                  (start.subtract(bookingBuffer), start, 'trước nhận phòng'),
                                  (end, end.add(bookingBuffer), 'sau trả phòng'),
                                ]) {
                                  final left = offset(from), width = offset(to) - left;
                                  if (width <= 0) continue;
                                  yield Positioned(
                                    left: left,
                                    top: 6,
                                    bottom: 6,
                                    width: width,
                                    child: Tooltip(
                                      message: 'Đệm 30 phút $label',
                                      child: Material(
                                        color: bufferColor,
                                        child: InkWell(onTap: () => widget.onOrder(item)),
                                      ),
                                    ),
                                  );
                                }
                              }
                            }

                            Iterable<Widget> dayEvents() sync* {
                              for (var i = 0; i < count;) {
                                final items = daily[i];
                                var span = 1;
                                if (items.length == 1) {
                                  while (i + span < count &&
                                      daily[i + span].length == 1 &&
                                      daily[i + span].single == items.single) {
                                    span++;
                                  }
                                }
                                for (var lane = 0; lane < items.length; lane++) {
                                  yield Positioned(
                                    left: i * dayWidth + 3,
                                    top: 6 + lane * 34,
                                    height: 30,
                                    width: span * dayWidth - 6,
                                    child: eventPill(items[lane], i),
                                  );
                                }
                                i += span;
                              }
                            }

                            return Column(
                              children: [
                                gridRow(
                                  height,
                                  InkWell(
                                    onTap: () =>
                                        setState(() => expanded = isOpen ? null : room['id']),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(horizontal: 4),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              label(room, 'ten_phong', label(room, 'ma_phong')),
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: Theme.of(context).textTheme.bodyMedium,
                                            ),
                                          ),
                                          Icon(
                                            isOpen ? Icons.expand_less : Icons.expand_more,
                                            size: 17,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  [
                                    SizedBox(
                                      width: gridWidth,
                                      height: height,
                                      child: Stack(
                                        children: [
                                          Row(
                                            children: [
                                              for (var i = 0; i < count * (hourly ? 48 : 1); i++)
                                                SizedBox(
                                                  width: hourly ? half : dayWidth,
                                                  height: height,
                                                  child: InkWell(
                                                    onTap: () => openSlot(
                                                      room,
                                                      hourly ? i ~/ 48 : i,
                                                      hourly ? (i % 48) * 30 : null,
                                                    ),
                                                    child: cell(
                                                      hourly ? half : dayWidth,
                                                      const SizedBox.shrink(),
                                                      color: i.isEven
                                                          ? scheme.surface
                                                          : scheme.surfaceContainerLowest,
                                                    ),
                                                  ),
                                                ),
                                            ],
                                          ),
                                          if (hourly) ...hourBuffers(),
                                          if (hourly)
                                            for (final event in roomEvents)
                                              if (offset(interval(event.$1).$2) >
                                                  offset(interval(event.$1).$1))
                                                Positioned(
                                                  left: offset(interval(event.$1).$1),
                                                  top: 6,
                                                  bottom: 6,
                                                  width:
                                                      offset(interval(event.$1).$2) -
                                                      offset(interval(event.$1).$1),
                                                  child: eventPill(event, 0),
                                                ),
                                          if (!hourly) ...dayEvents(),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                                if (isOpen) ...[
                                  if (!hourly)
                                    line('Giá/ngày · Thiết lập', [
                                      for (var i = 0; i < count; i++)
                                        cell(
                                          dayWidth,
                                          Text(price(room, 'ngay', i, minutes('ngay_tu'))),
                                        ),
                                    ], onTap: () => widget.onPrices(room)),
                                  if (hourly) ...[
                                    line(
                                      'Giá giờ · Thiết lập',
                                      hourPrices(room, 'gio', 'gio'),
                                      onTap: () => widget.onPrices(room),
                                    ),
                                    line(
                                      'Giá đêm · Thiết lập',
                                      hourPrices(room, 'qua-dem', 'dem'),
                                      onTap: () => widget.onPrices(room),
                                    ),
                                  ],
                                  line('Số phòng còn trống', [
                                    for (var i = 0; i < count; i++)
                                      cell(dayWidth, Text('${available(room, i)}')),
                                  ]),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}