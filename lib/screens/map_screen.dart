import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../data/origins.dart';
import '../models/gallery.dart';
import '../models/tour.dart';
import '../theme.dart';
import 'timeline_view.dart';

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

/// Bản đồ nguồn gốc: chấm mỗi nơi hiện vật ra đời lên bản đồ thế giới.
/// Nút trên cùng chuyển sang Dòng thời gian: cùng các hiện vật, xếp theo niên đại.
class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  final _all = GalleryRepo.allArtifacts();
  // tour gợi ý theo vùng; tải lỗi thì bảng chỉ không có mục gợi ý
  final _tours = GalleryRepo.loadTours().catchError((_) => <Tour>[]);
  int _mode = 0; // 0 = Bản đồ, 1 = Dòng thời gian

  /// Gom hiện vật theo mã nơi ra đời (bỏ phòng chưa gắn nguồn gốc).
  Map<String, List<_Hit>> _group(List<_Hit> hits) {
    final out = <String, List<_Hit>>{};
    for (final h in hits) {
      final code = originCode(h.room.id, h.item.titleVi);
      if (code == null || placeOf(code) == null) continue;
      out.putIfAbsent(code, () => []).add(h);
    }
    return out;
  }

  Future<void> _openPlace(String code, List<_Hit> items) async {
    final place = placeOf(code)!;
    final tours = toursForRegion(await _tours, code);
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: card,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
      builder: (_) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          children: [
            Text(place.labelVi,
                style: const TextStyle(color: ink, fontSize: 20)),
            Text('${items.length} hiện vật',
                style: const TextStyle(color: accent, fontSize: 13)),
            const SizedBox(height: 8),
            if (tours.isNotEmpty) ...[
              const Text('TOUR GỢI Ý',
                  style: TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
              for (final t in tours)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.route_outlined, color: accent),
                  title: Text(t.titleVi,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: ink, fontSize: 15)),
                  subtitle: Text('${t.stops.length} điểm dừng · ${t.subtitleVi}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 12.5)),
                  trailing: const Icon(Icons.chevron_right, color: muted, size: 20),
                  onTap: () {
                    Navigator.of(context).pop();
                    context.push('/tour/${t.id}');
                  },
                ),
              const Divider(color: line, height: 20),
              const Text('HIỆN VẬT',
                  style: TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
            ],
            for (final h in items)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(h.item.titleVi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ink, fontSize: 15)),
                subtitle: Text(h.room.titleVi,
                    style: const TextStyle(color: muted, fontSize: 12.5)),
                trailing: const Icon(Icons.chevron_right, color: muted, size: 20),
                onTap: () {
                  Navigator.of(context).pop();
                  context.push('/gallery/${h.room.id}?page=${h.page}');
                },
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<_Hit>>(
        future: _all,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
                child: Text('Không tải được nội dung.',
                    style: TextStyle(color: muted)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          final groups = _group(snap.data!);
          final top = MediaQuery.of(context).padding.top;
          final map = FlutterMap(
            options: const MapOptions(
              initialCenter: LatLng(25, 30),
              initialZoom: 1.6,
              minZoom: 1,
              maxZoom: 8,
              // bỏ xoay/nghiêng (vô dụng cho bản đồ chấm, dễ lỡ tay); giữ kéo + chụm zoom.
              interactionOptions:
                  InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
            ),
            children: [
              TileLayer(
                // OSM: miễn phí, không cần API key, có gửi CORS (bắt buộc cho web/CanvasKit).
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.hako_app',
                // màn điện thoại nét cao: lấy ô zoom cao hơn rồi thu nhỏ → đỡ mờ khi zoom.
                retinaMode: RetinaMode.isHighDensity(context),
                // đảo màu để bản đồ sáng của OSM thành tối, hợp nền tường #1A1715.
                tileBuilder: (context, tileWidget, tile) => ColorFiltered(
                  colorFilter: const ColorFilter.matrix([
                    -1, 0, 0, 0, 255, //
                    0, -1, 0, 0, 255, //
                    0, 0, -1, 0, 255, //
                    0, 0, 0, 1, 0, //
                  ]),
                  child: tileWidget,
                ),
              ),
              MarkerLayer(
                markers: [
                  for (final e in groups.entries)
                    Marker(
                      point: placeOf(e.key)!.pos,
                      width: 46,
                      height: 46,
                      child: _Pin(
                        count: e.value.length,
                        onTap: () => _openPlace(e.key, e.value),
                      ),
                    ),
                ],
              ),
              const Align(
                alignment: Alignment.bottomLeft,
                child: Padding(
                  padding: EdgeInsets.all(4),
                  child: Text('© OpenStreetMap',
                      style: TextStyle(color: muted, fontSize: 9)),
                ),
              ),
            ],
          );
          return Stack(fit: StackFit.expand, children: [
            // giữ cả 2 để chuyển qua lại không phải tải lại bản đồ / mất vị trí cuộn
            IndexedStack(index: _mode, sizing: StackFit.expand, children: [
              map,
              TimelineView(hits: snap.data!, topInset: top + 60),
            ]),
            Positioned(
              top: top + 8,
              left: 0,
              right: 0,
              child: Center(
                child: _ModeSwitch(
                    mode: _mode, onChanged: (m) => setState(() => _mode = m)),
              ),
            ),
          ]);
        },
      ),
    );
  }
}

/// Nút chuyển "Bản đồ / Dòng thời gian" nổi trên cùng.
class _ModeSwitch extends StatelessWidget {
  final int mode;
  final ValueChanged<int> onChanged;
  const _ModeSwitch({required this.mode, required this.onChanged});

  Widget _seg(IconData icon, String label, int i) {
    final sel = mode == i;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => onChanged(i),
      child: Container(
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: sel
            ? BoxDecoration(
                color: accent.withValues(alpha: 0.25),
                borderRadius: BorderRadius.circular(18))
            : null,
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 17, color: sel ? ink : muted),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(color: sel ? ink : muted, fontSize: 13.5)),
        ]),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: card.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(21),
        border: Border.all(color: line),
        boxShadow: const [
          BoxShadow(color: Colors.black38, blurRadius: 12, offset: Offset(0, 3)),
        ],
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        _seg(Icons.public, 'Bản đồ', 0),
        _seg(Icons.timeline, 'Dòng thời gian', 1),
      ]),
    );
  }
}

/// Chấm nguồn gốc: vòng tròn mang số hiện vật.
/// Dùng Listener thay GestureDetector vì FlutterMap chiếm gesture arena → onTap không nổ.
/// Chỉ coi là "chạm" khi nhấc tay gần chỗ nhấn (để không mở bảng khi đang kéo bản đồ).
class _Pin extends StatefulWidget {
  final int count;
  final VoidCallback onTap;
  const _Pin({required this.count, required this.onTap});

  @override
  State<_Pin> createState() => _PinState();
}

class _PinState extends State<_Pin> {
  Offset _down = Offset.zero;

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) => _down = e.position,
      onPointerUp: (e) {
        if ((e.position - _down).distance < 12) widget.onTap();
      },
      child: Container(
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: accent,
          shape: BoxShape.circle,
          border: Border.all(color: wall, width: 2),
          boxShadow: const [
            BoxShadow(color: Colors.black54, blurRadius: 6, offset: Offset(0, 2)),
          ],
        ),
        child: Text('${widget.count}',
            style: const TextStyle(
                color: wall, fontSize: 15, fontWeight: FontWeight.w700)),
      ),
    );
  }
}
