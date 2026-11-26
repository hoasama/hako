import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../models/gallery.dart';
import '../theme.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FutureBuilder<List<GalleryInfo>>(
        future: GalleryRepo.loadIndex(),
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text('Lỗi: ${snap.error}',
                style: const TextStyle(color: muted)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          final rooms = snap.data!;
          return CustomScrollView(slivers: [
            const SliverToBoxAdapter(child: _Header()),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
              sliver: SliverList.separated(
                itemCount: rooms.length,
                separatorBuilder: (_, __) => const SizedBox(height: 14),
                itemBuilder: (_, i) => _RoomCard(info: rooms[i]),
              ),
            ),
          ]);
        },
      ),
    );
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
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('HAKO', style: TextStyle(
              color: accent, fontSize: 14, letterSpacing: 6, fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          const Text('Bảo tàng trong túi',
              style: TextStyle(color: ink, fontSize: 28, fontWeight: FontWeight.w600)),
          const SizedBox(height: 4),
          const Text('Chọn một phòng để bắt đầu dạo',
              style: TextStyle(color: muted, fontSize: 14)),
        ]),
      ),
    );
  }
}

class _RoomCard extends StatelessWidget {
  final GalleryInfo info;
  const _RoomCard({required this.info});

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
            : () => context.push('/gallery/${info.id}'),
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
                padding: const EdgeInsets.all(16),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(info.titleEn.toUpperCase(),
                        style: const TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
                    const SizedBox(height: 4),
                    Text(info.titleVi,
                        style: const TextStyle(color: ink, fontSize: 22, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Text(info.subtitleVi,
                        maxLines: 2, overflow: TextOverflow.ellipsis,
                        style: const TextStyle(color: muted, fontSize: 13, height: 1.4)),
                    const SizedBox(height: 8),
                    Text(locked ? 'Sắp ra mắt' : '${info.count} hiện vật',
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
