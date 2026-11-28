import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../data/prefs.dart';
import '../models/gallery.dart';
import '../theme.dart';

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

/// Tab "Đã thích": lưới hiện vật đã thả ♥, chạm để mở đúng hiện vật trong phòng.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _all = GalleryRepo.allArtifacts();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wall,
        titleSpacing: 20,
        title: const Text('Bộ sưu tập của tôi',
            style: TextStyle(color: ink, fontSize: 20)),
      ),
      body: FutureBuilder<List<_Hit>>(
        future: _all,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.cloud_off, color: muted, size: 40),
                  SizedBox(height: 14),
                  Text('Không tải được nội dung.\nKiểm tra mạng rồi thử lại.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 14, height: 1.5)),
                ]),
              ),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          final liked =
              snap.data!.where((h) => Prefs.isLiked(h.item.url)).toList();
          if (liked.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(32),
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.favorite_border, color: muted, size: 40),
                  SizedBox(height: 14),
                  Text('Chưa có hiện vật nào',
                      style: TextStyle(color: ink, fontSize: 17)),
                  SizedBox(height: 6),
                  Text('Trong phòng, chạm đúp vào ảnh hoặc bấm ♡ để thêm vào đây.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: muted, fontSize: 13.5, height: 1.5)),
                ]),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
            ),
            itemCount: liked.length,
            itemBuilder: (_, i) => _Cell(hit: liked[i]),
          );
        },
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  final _Hit hit;
  const _Cell({required this.hit});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/gallery/${hit.room.id}?page=${hit.page}'),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: CachedNetworkImage(
          imageUrl: hit.item.image,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(color: card),
          errorWidget: (_, __, ___) => Container(
              color: card,
              child: const Icon(Icons.image_not_supported, color: muted, size: 20)),
        ),
      ),
    );
  }
}
