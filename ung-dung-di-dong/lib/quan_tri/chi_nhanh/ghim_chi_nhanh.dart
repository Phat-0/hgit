import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';

class GhimChiNhanh extends StatefulWidget {
  const GhimChiNhanh({super.key, this.initial});
  final LatLng? initial;

  @override
  State<GhimChiNhanh> createState() => _GhimChiNhanhState();
}

class _GhimChiNhanhState extends State<GhimChiNhanh> {
  late LatLng? selected = widget.initial;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ghim vị trí chi nhánh')),
    body: Column(
      children: [
        const Padding(
          padding: EdgeInsets.all(12),
          child: Text('Kéo, phóng to bản đồ rồi chạm vào vị trí chi nhánh.'),
        ),
        Expanded(
          child: FlutterMap(
            options: MapOptions(
              initialCenter: widget.initial ?? const LatLng(14.4, 108.2),
              initialZoom: widget.initial == null ? 5.5 : 16,
              minZoom: 3,
              maxZoom: 19,
              interactionOptions: const InteractionOptions(
                flags: InteractiveFlag.all & ~InteractiveFlag.rotate,
              ),
              onTap: (_, point) => setState(() => selected = point),
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'vn.charmy.homestay',
                maxNativeZoom: 19,
              ),
              if (selected != null)
                MarkerLayer(
                  markers: [
                    Marker(
                      point: selected!,
                      width: 44,
                      height: 48,
                      alignment: Alignment.topCenter,
                      child: const Icon(Icons.location_on, size: 43, color: Color(0xffa22544)),
                    ),
                  ],
                ),
              Align(
                alignment: Alignment.bottomRight,
                child: Material(
                  color: Theme.of(context).colorScheme.surface,
                  child: InkWell(
                    onTap: () => launchUrl(Uri.https('www.openstreetmap.org', '/copyright')),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                      child: Text('© OpenStreetMap contributors', style: TextStyle(fontSize: 11)),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    selected == null
                        ? 'Chưa chọn vị trí'
                        : '${selected!.latitude.toStringAsFixed(5)}, ${selected!.longitude.toStringAsFixed(5)}',
                  ),
                ),
                FilledButton.icon(
                  onPressed: selected == null ? null : () => Navigator.pop(context, selected),
                  icon: const Icon(Icons.check),
                  label: const Text('Dùng vị trí này'),
                ),
              ],
            ),
          ),
        ),
      ],
    ),
  );
}
