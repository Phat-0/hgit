part of '../trang_chu/trang_khach.dart';

class ChiTiet extends StatelessWidget {
  const ChiTiet({super.key, required this.api, required this.item, required this.combo});
  final Api api;
  final Json item;
  final bool combo;
  @override
  Widget build(BuildContext context) {
    final images = photos(item);
    return Scaffold(
      appBar: AppBar(title: Text(label(item, combo ? 'ten_combo' : 'ten_phong'))),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: LayoutBuilder(
          builder: (context, box) {
            final gallery = Column(
              children: [
                Stack(
                  children: [
                    AspectRatio(
                      aspectRatio: 1.15,
                      child: PageView(
                        children: [
                          for (final image in images)
                            GestureDetector(
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(
                                  fullscreenDialog: true,
                                  builder: (_) => Scaffold(
                                    appBar: AppBar(title: const Text('Ảnh phòng')),
                                    body: PageView(
                                      controller: PageController(
                                        initialPage: images.indexOf(image),
                                      ),
                                      children: [
                                        for (final src in images)
                                          InteractiveViewer(
                                            minScale: 1,
                                            maxScale: 4,
                                            child: Center(child: photo(src, fit: BoxFit.contain)),
                                          ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: photo(image),
                              ),
                            ),
                          if (images.isEmpty) photo(null),
                        ],
                      ),
                    ),
                    if (!combo && item['dang_su_dung'] is bool)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: Chip(
                          backgroundColor: item['dang_su_dung'] == true
                              ? const Color(0xff743829)
                              : const Color(0xff235b42),
                          label: Text(
                            item['dang_su_dung'] == true ? 'Đang sử dụng' : 'Đang trống',
                            style: const TextStyle(color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
                if (images.length > 1)
                  const Padding(
                    padding: EdgeInsets.all(12),
                    child: Text('Vuốt xem ảnh · Chạm để phóng to'),
                  ),
              ],
            );
            final info = Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label(item, combo ? 'ten_combo' : 'ten_phong'),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const SizedBox(height: 20),
                if (combo) ...[
                  Text(money(item['gia_combo'])),
                  const SizedBox(height: 16),
                  ComboDat(api: api, combo: item),
                ] else ...[
                  Text('Theo giờ: ${money(item['gia_moi_gio'])}'),
                  Text('Qua đêm: ${money(item['gia_moi_dem'])}'),
                  Text('Theo ngày: ${money(item['gia_moi_ngay'])}'),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => DatPhong(api: api, room: item),
                      ),
                    ),
                    icon: const Icon(Icons.calendar_month),
                    label: const Text('Đặt phòng'),
                  ),
                ],
                const SizedBox(height: 24),
                Text(
                  label(item, 'mo_ta', 'Thông tin đang cập nhật'),
                  style: const TextStyle(height: 1.6),
                ),
                if (item['tien_nghi'] is List)
                  Padding(
                    padding: const EdgeInsets.only(top: 20),
                    child: Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final amenity in item['tien_nghi']) Chip(label: Text('$amenity')),
                      ],
                    ),
                  ),
              ],
            );
            return box.maxWidth > 800 && MediaQuery.textScalerOf(context).scale(14) < 24
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 3, child: gallery),
                      const SizedBox(width: 24),
                      Expanded(flex: 2, child: info),
                    ],
                  )
                : Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [gallery, const SizedBox(height: 24), info],
                  );
          },
        ),
      ),
    );
  }
}
