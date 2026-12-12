part of '../trang_chu/trang_khach.dart';

class ComboDat extends StatefulWidget {
  const ComboDat({super.key, required this.api, required this.combo});
  final Api api;
  final Json combo;
  @override
  State<ComboDat> createState() => _ComboDatState();
}

class _ComboDatState extends State<ComboDat> {
  int quantity = 1;
  bool busy = false;
  Future<void> choose() async {
    setState(() => busy = true);
    try {
      final result = await widget.api.request('/gioi-thieu');
      final rooms = rows(result['phong'])
          .where(
            (p) =>
                widget.combo['pham_vi'] == 'toan_he_thong' ||
                (widget.combo['phong_ids'] is List &&
                    (widget.combo['phong_ids'] as List).contains(p['id'])) ||
                (widget.combo['chi_nhanh_ids'] is List &&
                    (widget.combo['chi_nhanh_ids'] as List).contains(p['homestay_id'])),
          )
          .toList();
      if (!mounted) return;
      final room = await showDialog<Json>(
        context: context,
        builder: (c) => SimpleDialog(
          title: const Text('Chọn phòng'),
          children: [
            if (rooms.isEmpty)
              const Padding(padding: EdgeInsets.all(20), child: Text('Chưa có phòng phù hợp.')),
            for (final p in rooms)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, p),
                child: Text('${label(p, 'ten_phong')} · ${label(p, 'ten_homestay')}'),
              ),
          ],
        ),
      );
      if (room != null && mounted)
        await Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => DatPhong(
              api: widget.api,
              room: room,
              initialCombo: widget.combo,
              initialKind: laComboLuuTru(widget.combo)
                  ? (widget.combo['kieu_combo'] as String? ?? 'Theo giờ')
                  : null,
              initialQuantity: quantity,
            ),
          ),
        );
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(thongBaoLoi(e))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      TextFormField(
        initialValue: '1',
        keyboardType: TextInputType.number,
        decoration: const InputDecoration(labelText: 'Số lượng'),
        onChanged: (v) {
          final n = int.tryParse(v);
          setState(() => quantity = n ?? 0);
        },
      ),
      const SizedBox(height: 12),
      FilledButton(
        onPressed:
            busy || quantity < 1 || quantity > (widget.combo['so_gio_bao_gom'] == null ? 20 : 1)
            ? null
            : choose,
        child: const Text('Chọn phòng và đặt combo'),
      ),
    ],
  );
}