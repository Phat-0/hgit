import 'package:flutter/material.dart';
import '../charmy_logo.dart';
import 'package:intl/intl.dart';
import '../../dung_chung/api.dart';
import '../../dung_chung/chuyen_dong.dart';
import '../../dung_chung/gio_nua_tieng.dart';
import '../../dung_chung/thong_bao.dart';
import '../dat_phong/dat_phong.dart';
import '../tai_khoan/ho_so.dart';

part '../dat_phong/tim_phong.dart';
part '../phong/chi_tiet_phong.dart';
part '../combo/dat_combo.dart';

bool laComboLuuTru(Json combo) =>
    (combo['kieu_combo'] is String && label(combo, 'kieu_combo').isNotEmpty) ||
    (combo['cau_hinh_gia'] is Map && (combo['cau_hinh_gia'] as Map).isNotEmpty) ||
    (num.tryParse('${combo['so_gio_bao_gom']}') ?? 0) > 0;

String nhanLoaiCombo(Json combo) =>
    laComboLuuTru(combo) ? 'Combo lưu trú' : 'Combo dịch vụ';

String money(dynamic value) =>
    '${NumberFormat.decimalPattern('vi').format(num.tryParse('$value') ?? 0)} đ';
List<String> photos(Json item) => (item['anh'] is List ? item['anh'] as List : [])
    .whereType<String>()
    .where((e) => e.startsWith('http'))
    .toList();
Widget photo(String? url, {BoxFit fit = BoxFit.cover}) => url == null || url.isEmpty
    ? const ColoredBox(
        color: Color(0xff493225),
        child: Center(child: Icon(Icons.bed_outlined, size: 54)),
      )
    : Image.network(
        url,
        fit: fit,
        errorBuilder: (_, __, ___) => const ColoredBox(
          color: Color(0xff493225),
          child: Center(child: Icon(Icons.image_not_supported_outlined)),
        ),
      );

class TrangKhach extends StatefulWidget {
  const TrangKhach({
    super.key,
    required this.api,
    required this.scale,
    required this.onScale,
    this.section = 0,
    this.adminAction,
    this.onBookingSaved,
  });
  final Api api;
  final int section;
  final VoidCallback? adminAction, onBookingSaved;
  final double scale;
  final ValueChanged<double> onScale;
  @override
  State<TrangKhach> createState() => _TrangKhachState();
}

class _TrangKhachState extends State<TrangKhach> {
  final imageEntrance = HangHienDan();
  late Future<List<dynamic>> data;
  String branch = '';
  int tab = 0;
  String sort = 'noi_bat';
  @override
  void initState() {
    super.initState();
    tab = widget.section == 3 ? 1 : 0;
    reload();
  }

  void reload() {
    data = Future.wait<dynamic>([
      widget.api.request('/gioi-thieu'),
      widget.section == 0 ? widget.api.request('/trang-chu') : Future.value(<String, dynamic>{}),
      widget.section == 0
          ? widget.api.request('/phong-trong-hien-tai').catchError((_) => null)
          : Future<dynamic>.value(null),
    ]);
  }

  void settings() => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Cỡ chữ', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 16),
            Wrap(
              spacing: 8,
              children: [1.0, 1.15, 1.3, 1.5]
                  .map(
                    (s) => ChoiceChip(
                      label: Text('${(s * 100).round()}%'),
                      selected: widget.scale == s,
                      onSelected: (_) {
                        widget.onScale(s);
                        Navigator.pop(context);
                      },
                    ),
                  )
                  .toList(),
            ),
          ],
        ),
      ),
    ),
  );
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: widget.section == 2
          ? const Text("Đặt phòng")
          : Image.memory(
              charmyLogo,
              width: 46,
              height: 46,
              fit: BoxFit.contain,
              semanticLabel: 'Charmy Homestay',
            ),
      actions: [
        NutThongBao(api: widget.api),
        if (widget.adminAction != null)
          IconButton(
            onPressed: widget.adminAction,
            icon: const Icon(Icons.dashboard_outlined),
            tooltip: 'Quản trị',
          ),
        IconButton(
          onPressed: () => showDialog<void>(
            context: context,
            builder: (_) => HoSo(api: widget.api),
          ),
          icon: const Icon(Icons.person_outline),
          tooltip: 'Hồ sơ',
        ),
        IconButton(onPressed: settings, icon: const Icon(Icons.text_fields), tooltip: 'Cỡ chữ'),
      ],
    ),
    body: FutureBuilder<List<dynamic>>(
      future: data,
      builder: (context, snapshot) {
        if (snapshot.hasError)
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(thongBaoLoi(snapshot.error), textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(onPressed: () => setState(reload), child: const Text('Thử lại')),
                ],
              ),
            ),
          );
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        final catalog = Map<String, dynamic>.from(snapshot.data![0] as Map);
        final cms = Map<String, dynamic>.from(snapshot.data![1] as Map);
        final hero = cms['hero'] is Map
            ? Map<String, dynamic>.from(cms['hero'])
            : <String, dynamic>{};
        final ui = cms['giao_dien'] is Map
            ? Map<String, dynamic>.from(cms['giao_dien'])
            : <String, dynamic>{};
        final rooms = rows(catalog['phong']);
        final album = <String>{
          ...(hero['album'] is List
              ? (hero['album'] as List).whereType<String>()
              : const <String>[]),
          for (final item in rows(hero['bo_anh']))
            if (item['url'] is String)
              item['url'] as String
            else
              for (final room in rooms.where((room) => room['id'] == item['phong_id']))
                for (final image in rows(
                  room['anh_chon'],
                ).where((image) => image['id'] == item['anh_id']))
                  label(image, 'url'),
        }.where((url) => url.startsWith('https://')).toList();
        final combos = rows(catalog['combo']);
        final branches = rows(catalog['chi_nhanh']);
        final available = rows(snapshot.data![2]);
        final shown =
            (tab == 0
                    ? rooms
                    : tab == 1
                    ? combos
                    : available)
                .where(
                  (p) =>
                      branch.isEmpty ||
                      (tab != 1
                          ? p['homestay_id'] == branch
                          : p['pham_vi'] == 'toan_he_thong' ||
                                (p['chi_nhanh_ids'] is List &&
                                    (p['chi_nhanh_ids'] as List).contains(branch)) ||
                                (p['pham_vi'] == 'phong' &&
                                    p['phong_ids'] is List &&
                                    rooms.any(
                                      (room) =>
                                          room['homestay_id'] == branch &&
                                          (p['phong_ids'] as List).contains(room['id']),
                                    ))),
                )
                .toList();
        shown.sort((a, b) {
          final key = tab == 1 ? 'gia_combo' : 'gia_moi_gio';
          final price = (num.tryParse('${a[key]}') ?? 0).compareTo(num.tryParse('${b[key]}') ?? 0);
          return sort == 'gia_tang'
              ? price
              : sort == 'gia_giam'
              ? -price
              : (num.tryParse('${b['luot_dat']}') ?? 0).compareTo(
                  num.tryParse('${a['luot_dat']}') ?? 0,
                );
        });
        if (widget.section == 2) {
          return _DatPhongTaiCho(
            api: widget.api,
            branches: branches,
            catalog: rooms,
            onSaved: widget.onBookingSaved,
          );
        }
        return RefreshIndicator(
          onRefresh: () async {
            setState(reload);
            await data;
          },
          child: CustomScrollView(
            slivers: [
              if (widget.section == 0)
                SliverToBoxAdapter(
                  child: _Hero(
                    heading: label(hero, 'tieu_de', 'Đổi không gian. Chạm cảm hứng.'),
                    description: label(hero, 'noi_dung'),
                    image: label(
                      hero,
                      'anh_nen',
                      label(
                        hero,
                        'anh',
                        rooms.isNotEmpty && photos(rooms.first).isNotEmpty
                            ? photos(rooms.first).first
                            : '',
                      ),
                    ),
                    name: label(ui, 'ten_web', 'HomeStay'),
                  ),
                ),
              if (widget.section == 0 && album.isNotEmpty)
                SliverToBoxAdapter(
                  child: SizedBox(
                    height: 124,
                    child: ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      scrollDirection: Axis.horizontal,
                      itemCount: album.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 8),
                      itemBuilder: (context, index) => HienDan(
                        key: ValueKey(album[index]),
                        nextDelay: imageEntrance.reserve,
                        child: SizedBox(
                          width: 172,
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(12),
                            child: photo(album[index]),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverToBoxAdapter(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (widget.section == 0)
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Wrap(
                            spacing: 8,
                            children: [
                              ChoiceChip(
                                label: const Text('Phòng & giá'),
                                selected: tab == 0,
                                onSelected: (_) => setState(() => tab = 0),
                              ),
                              ChoiceChip(
                                label: const Text('Combo'),
                                selected: tab == 1,
                                onSelected: (_) => setState(() => tab = 1),
                              ),
                              ChoiceChip(
                                label: const Text('Phòng trống hiện tại'),
                                selected: tab == 2,
                                onSelected: (_) => setState(() {
                                  tab = 2;
                                  reload();
                                }),
                              ),
                            ],
                          ),
                        ),
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: branch,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Chi nhánh'),
                              items: [
                                const DropdownMenuItem(value: '', child: Text('Tất cả chi nhánh')),
                                ...branches.map(
                                  (b) => DropdownMenuItem(
                                    value: label(b, 'id'),
                                    child: Text(
                                      label(b, 'ten_homestay', label(b, 'ten')),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ],
                              onChanged: (v) => setState(() => branch = v ?? ''),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DropdownButtonFormField<String>(
                              initialValue: sort,
                              isExpanded: true,
                              decoration: const InputDecoration(labelText: 'Sắp xếp'),
                              items: const [
                                DropdownMenuItem(value: 'noi_bat', child: Text('Nổi bật')),
                                DropdownMenuItem(value: 'gia_tang', child: Text('Giá tăng dần')),
                                DropdownMenuItem(value: 'gia_giam', child: Text('Giá giảm dần')),
                              ],
                              onChanged: (v) => setState(() => sort = v ?? 'noi_bat'),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      if (shown.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            tab == 2 && snapshot.data![2] == null
                                ? 'Chưa tải được phòng trống. Kéo xuống để thử lại.'
                                : 'Chưa có dữ liệu phù hợp.',
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                sliver: SliverLayoutBuilder(
                  builder: (context, constraints) {
                    const count = 2;
                    return SliverList(
                      delegate: SliverChildBuilderDelegate((context, index) {
                        final slice = shown.skip(index * count).take(count).toList();
                        return Padding(
                          key: ValueKey('$tab-$branch-$sort-$index'),
                          padding: const EdgeInsets.only(bottom: 16),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              for (var n = 0; n < count; n++)
                                Expanded(
                                  child: n >= slice.length
                                      ? const SizedBox()
                                      : Padding(
                                          padding: EdgeInsets.only(
                                            left: n == 0 ? 0 : 6,
                                            right: n == count - 1 ? 0 : 6,
                                          ),
                                          child: HienDan(
                                            key: ValueKey(slice[n]['id']),
                                            nextDelay: imageEntrance.reserve,
                                            child: _Card(
                                              item: slice[n],
                                              combo: tab == 1,
                                              onTap: () => Navigator.push(
                                                context,
                                                MaterialPageRoute<void>(
                                                  builder: (_) => ChiTiet(
                                                    api: widget.api,
                                                    item: slice[n],
                                                    combo: tab == 1,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                ),
                            ],
                          ),
                        );
                      }, childCount: (shown.length / count).ceil()),
                    );
                  },
                ),
              ),
              if (widget.section == 0)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 96),
                    child: HienDan(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Khách hàng nói về homestay',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 16),
                          for (final review in rows(catalog['danh_gia']).take(3))
                            Card(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '${label(review, 'ten_khach')} · ${label(review, 'so_sao')} ★',
                                    ),
                                    const SizedBox(height: 8),
                                    Text(label(review, 'noi_dung')),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    ),
  );
}

class _Hero extends StatelessWidget {
  const _Hero({
    required this.heading,
    required this.description,
    required this.image,
    required this.name,
  });
  final String heading, description, image, name;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(16),
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        children: [
          Positioned.fill(child: photo(image)),
          const Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(colors: [Color(0xc9201814), Color(0x55201814)]),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(color: Color(0xffe9bd80))),
                const SizedBox(height: 12),
                Text(
                  heading,
                  style: Theme.of(context).textTheme.headlineMedium?.copyWith(color: Colors.white),
                ),
                if (description.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(description, style: const TextStyle(color: Colors.white)),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _Card extends StatelessWidget {
  const _Card({required this.item, required this.combo, required this.onTap, this.bookingKind});
  final Json item;
  final bool combo;
  final VoidCallback onTap;
  final String? bookingKind;

  String get priceLabel {
    if (combo) {
      if (item['kieu_combo'] != null && item['cach_tinh_combo'] != 'gia_co_dinh')
        return 'Theo giá phòng';
      return money(item['gia_co_dinh_combo'] ?? item['gia_combo']);
    }
    if (bookingKind != null) return '$bookingKind · ${money(item['tien_phong'])}';
    return 'Giờ ${money(item['gia_moi_gio'])} · Đêm ${money(item['gia_moi_dem'])}';
  }

  @override
  Widget build(BuildContext context) => Card(
    clipBehavior: Clip.antiAlias,
    margin: EdgeInsets.zero,
    child: InkWell(
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.5,
            child: SizedBox.expand(child: photo(photos(item).firstOrNull)),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label(item, combo ? 'ten_combo' : 'ten_phong', label(item, 'ma_phong')),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                Text(priceLabel, style: const TextStyle(color: Color(0xffe9bd80))),
                const SizedBox(height: 8),
                Text(combo ? nhanLoaiCombo(item) : label(item, 'ten_homestay')),
                const SizedBox(height: 8),
                const Wrap(
                  spacing: 8,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [Text('Xem chi tiết'), Icon(Icons.arrow_forward, size: 18)],
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}