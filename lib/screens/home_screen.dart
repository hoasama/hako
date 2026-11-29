import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../data/prefs.dart';
import '../models/gallery.dart';
import '../theme.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _rooms = GalleryRepo.loadIndex();

  // vào phòng rồi quay lại → vẽ lại để cập nhật "đã xem" và bộ sưu tập
  Future<void> _open(String id) async {
    await context.push('/gallery/$id');
    if (mounted) setState(() {});
  }

  /// Phòng mở gần nhất còn đang xem dở (trang > 0), để gợi ý "Tiếp tục dạo".
  (GalleryInfo, int)? _continue(List<GalleryInfo> rooms) {
    final id = Prefs.lastRoom;
    if (id == null) return null;
    final page = Prefs.lastPage(id);
    if (page <= 0) return null;
    for (final r in rooms) {
      if (r.id == id && !r.locked) return (r, page);
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent, // để ảnh nền phủ kín hiện xuyên qua
      body: FutureBuilder<List<GalleryInfo>>(
        future: _rooms,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Lỗi: ${snap.error}',
                style: const TextStyle(color: muted)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          final rooms = snap.data!;
          final cont = _continue(rooms);
          final cover = rooms.isEmpty
              ? ''
              : rooms
                  .firstWhere((r) => r.cover.isNotEmpty, orElse: () => rooms.first)
                  .cover;
          return Stack(children: [
            if (cover.isNotEmpty) Positioned.fill(child: _Backdrop(cover: cover)),
            CustomScrollView(slivers: [
            const SliverToBoxAdapter(child: _Header()),
            if (cont != null)
              SliverToBoxAdapter(
                child: _ContinueCard(
                    info: cont.$1, page: cont.$2, onOpen: _open)),
            SliverPadding(
              // đệm đáy chừa chỗ cho pill nổi (extendBody) để thẻ cuối không bị che
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
              sliver: SliverList.separated(
                itemCount: rooms.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (_, i) => _RoomCard(info: rooms[i], onOpen: _open),
              ),
            ),
          ]),
          ]);
        },
      ),
    );
  }
}

/// Ảnh nền phủ kín màn Home: cover phòng, làm mờ mạnh + phủ tối để thẻ/chữ vẫn rõ.
class _Backdrop extends StatelessWidget {
  final String cover;
  const _Backdrop({required this.cover});

  @override
  Widget build(BuildContext context) {
    return Stack(fit: StackFit.expand, children: [
      ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: CachedNetworkImage(
          imageUrl: cover,
          fit: BoxFit.cover,
          errorWidget: (_, __, ___) => const SizedBox(),
        ),
      ),
      ColoredBox(color: wall.withValues(alpha: 0.62)),
    ]);
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
        child: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.museum, color: accent, size: 28),
            SizedBox(width: 10),
            Expanded(
              child: Text('Bảo tàng trong túi',
                  style: TextStyle(color: ink, fontSize: 28, fontWeight: FontWeight.w600)),
            ),
          ]),
          SizedBox(height: 4),
          Text('Chọn một phòng để bắt đầu dạo',
              style: TextStyle(color: muted, fontSize: 14)),
        ]),
      ),
    );
  }
}

class _ContinueCard extends StatelessWidget {
  final GalleryInfo info;
  final int page;
  final void Function(String id) onOpen;
  const _ContinueCard(
      {required this.info, required this.page, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 14),
      child: ListTile(
        onTap: () => onOpen(info.id),
        tileColor: card,
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: const BorderSide(color: accent)),
        leading: const Icon(Icons.play_circle_outline, color: accent),
        title: const Text('Tiếp tục dạo',
            style: TextStyle(color: ink, fontSize: 17)),
        subtitle: Text('${info.titleVi} · $page/${info.count}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: muted, fontSize: 12.5)),
        trailing: const Icon(Icons.chevron_right, color: muted),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final GalleryInfo info;
  final void Function(String id) onOpen;
  const _RoomCard({required this.info, required this.onOpen});

  String _progress() {
    final seen = Prefs.seen(info.id).length.clamp(0, info.count);
    if (seen == 0) return '${info.count} hiện vật';
    if (seen == info.count) return 'Đã xem hết ${info.count} hiện vật ✓';
    return 'Đã xem $seen/${info.count} · chạm để đi tiếp';
  }

  @override
  Widget build(BuildContext context) {
    final locked = info.locked;
    return Opacity(
      opacity: locked ? 0.55 : 1,
      child: GestureDetector(
        onTap: locked
            ? () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Phòng này đang được cập nhật'),
                    duration: Duration(seconds: 1)))
            : () => onOpen(info.id),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: Container(
            height: 150,
            decoration: BoxDecoration(color: card, border: Border.all(color: line)),
            child: Stack(fit: StackFit.expand, children: [
              if (info.cover.isNotEmpty)
                CachedNetworkImage(imageUrl: info.cover, fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => const SizedBox())
              else
                const Center(child: Icon(Icons.museum_outlined, color: muted, size: 40)),
              // lớp phủ tối để chữ rõ
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.centerLeft, end: Alignment.centerRight,
                    colors: [Color(0xE6000000), Color(0x33000000)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(info.titleEn.toUpperCase(),
                        style: const TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
                    const SizedBox(height: 4),
                    Text(info.titleVi,
                        style: const TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(info.subtitleVi,
                        maxLines: 1, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 13, height: 1.4)),
                    const SizedBox(height: 8),
                    Text(locked ? 'Sắp ra mắt' : _progress(),
                        style: const TextStyle(color: muted, fontSize: 12)),
                  ],
                ),
              ),
              if (locked)
                const Positioned(top: 12, right: 12,
                    child: Icon(Icons.lock_outline, color: muted, size: 18)),
            ]),
          ),
        ),
      ),
    );
  }
}
