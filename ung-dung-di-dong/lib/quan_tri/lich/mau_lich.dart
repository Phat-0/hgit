const calendarColors = <String, Map<String, String>>{
  'mau_phong': {
    'Trống': '#ffffff',
    'Đang sử dụng': '#78c4df',
    'Đang dọn': '#eac577',
    'Bảo trì': '#e994a2',
    'Bị khóa': '#c0a3e0',
  },
  'mau_thanh_toan': {'Chưa thanh toán': '#f8d394', 'Cọc': '#b6a3ef', 'Đủ': '#91d4b2'},
};

String calendarHex(dynamic settings, String group, Object state) {
  final values = settings is Map ? settings[group] : null;
  return (values is Map ? values[state] as String? : null) ??
      calendarColors[group]?[state] ??
      '#d6c5f4';
}
