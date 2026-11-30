import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

int _minute(dynamic value, int fallback) {
  final parts = '$value'.split(':');
  if (parts.length != 2) return fallback;
  final hour = int.tryParse(parts.first);
  final minute = int.tryParse(parts.last);
  if (hour == null || minute == null || hour < 0 || hour > 23 || minute < 0 || minute > 59) return fallback;
  return hour * 60 + minute;
}

DateTime _day(DateTime date) => date.isUtc
    ? DateTime.utc(date.year, date.month, date.day)
    : DateTime(date.year, date.month, date.day);

List<DateTime> mocGioDatPhong({
  required Map config,
  required DateTime start,
  required DateTime end,
  required bool first,
  required int minimum,
  DateTime? notBefore,
}) {
  final open = _minute(config['gio_tu'], 8 * 60);
  final close = _minute(config['gio_den'], 22 * 60);
  final startDay = _day(start);
  if (first) {
    return [
      for (var m = 0; m < 1440; m += 30)
        if ((open == close || (open < close ? m >= open && m < close : m >= open || m < close))
            && (notBefore == null || !startDay.add(Duration(minutes: m)).isBefore(notBefore)))
          startDay.add(Duration(minutes: m)),
    ];
  }
  final overnight = open > close;
  final startMinute = start.hour * 60 + start.minute;
  final closing = overnight && startMinute >= close
      ? startDay.add(Duration(days: 1, minutes: close))
      : startDay.add(Duration(minutes: close));
  final endDay = _day(end);
  if (open == close && endDay.isAfter(startDay.add(const Duration(days: 31)))) return [];
  final nextDay = endDay.add(const Duration(days: 1));
  final firstMinute = start.add(Duration(hours: minimum));
  final midnight = overnight && !endDay.isAfter(closing) ? startDay : endDay;
  final slots = <DateTime>[];
  for (var i = 0; i <= 96; i++) {
    final slot = midnight.add(Duration(minutes: 30 * i));
    if (slot.isBefore(firstMinute)) continue;
    if (open != close && slot.isAfter(closing)) break;
    if ((!overnight && !slot.isBefore(nextDay)) || slot.isAfter(closing) && overnight) break;
    slots.add(slot);
  }
  return slots;
}

class ThanhGioNuaTieng extends StatelessWidget {
  const ThanhGioNuaTieng({
    super.key, required this.label, required this.selected, required this.slots, required this.onChanged,
  });

  final String label;
  final DateTime selected;
  final List<DateTime> slots;
  final ValueChanged<DateTime>? onChanged;

  @override
  Widget build(BuildContext context) {
    if (slots.isEmpty) return Text('$label · Không có mốc giờ phù hợp');
    var index = slots.indexWhere((date) => !date.isBefore(selected));
    if (index < 0) index = slots.length - 1;
    final format = DateFormat('dd/MM HH:mm');
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('$label · ${format.format(slots[index])}'),
      if (slots.length > 1)
        Slider(
          value: index.toDouble(),
          max: (slots.length - 1).toDouble(),
          divisions: slots.length - 1,
          label: format.format(slots[index]),
          onChanged: onChanged == null ? null : (value) => onChanged!(slots[value.round()]),
        ),
      if (selected != slots[index] && onChanged != null)
        TextButton(onPressed: () => onChanged!(slots[index]), child: const Text('Dùng mốc đang hiển thị')),
    ]);
  }
}
