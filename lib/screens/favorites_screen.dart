import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../data/collections.dart';
import '../data/gallery_repo.dart';
import '../data/prefs.dart';
import '../models/gallery.dart';
import '../theme.dart';
import '../widgets/collection_sheet.dart';

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

// Mục con đang xem; để ngoài State vì MainShell dựng lại tab mỗi lần mở (cập nhật ♥ mới).
int _lastTab = 0;

/// Tab "Đã thích": mục "Tất cả" là lưới hiện vật đã thả ♥, mục "Bộ sưu tập" là các bộ tự đặt tên.
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({super.key});

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  final _all = GalleryRepo.allArtifacts();
  int _tab = _lastTab; // 0 = Tất cả, 1 = Bộ sưu tập
  List<ArtCollection> _cols = Collections.all();

  void _reloadCols() => setState(() => _cols = Collections.all());

  void _setTab(int i) => setState(() => _tab = _lastTab = i);

  Future<void> _create() async {
    final name = await askCollectionName(context);
    if (name == null) return;
    final c = Collections.create(name);
    _reloadCols();
    if (c != null) await _openCollection(c);
  }

  Future<void> _saveTo(Artifact item) async {
    await showCollectionSheet(context, item);
    _reloadCols();
  }

  Future<void> _openCollection(ArtCollection c) async {
    await context.push('/collection/${c.id}');
    if (mounted) _reloadCols();
  }

  Widget _chip(String label, int i) => ChoiceChip(
        label: Text(label),
        selected: _tab == i,
        onSelected: (_) => _setTab(i),
        showCheckmark: false,
        backgroundColor: card,
        selectedColor: accent.withValues(alpha: 0.22),
        side: BorderSide(color: _tab == i ? accent : line),
        labelStyle: TextStyle(color: _tab == i ? ink : muted, fontSize: 13.5),
      );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wall,
        titleSpacing: 20,
        title: const Text('Bộ sưu tập của tôi',
            style: TextStyle(color: ink, fontSize: 20)),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(48),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(children: [
              _chip('Tất cả', 0),
              const SizedBox(width: 8),
              _chip(_cols.isEmpty ? 'Bộ sưu tập' : 'Bộ sưu tập · ${_cols.length}', 1),
            ]),
          ),
        ),
      ),
      body: FutureBuilder<List<_Hit>>(
        future: _all,
        builder: (context, snap) {
          if (snap.hasError) {
            return const _Message(
                icon: Icons.cloud_off,
                title: 'Không tải được nội dung.',
                body: 'Kiểm tra mạng rồi thử lại.');
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          return _tab == 0 ? _liked(snap.data!) : _collections(snap.data!);
        },
      ),
    );
  }

  Widget _liked(List<_Hit> hits) {
    final liked = hits.where((h) => Prefs.isLiked(h.item.url)).toList();
    if (liked.isEmpty) {
      return const _Message(
          icon: Icons.favorite_border,
          title: 'Chưa có hiện vật nào',
          body: 'Trong phòng, chạm đúp vào ảnh hoặc bấm ♡ để thêm vào đây.');
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: liked.length,
      itemBuilder: (_, i) => ArtifactCell(
        hit: liked[i],
        onLongPress: () => _saveTo(liked[i].item), // nhấn giữ: lưu vào bộ sưu tập
      ),
    );
  }

  Widget _collections(List<_Hit> hits) {
    final byUrl = {for (final h in hits) h.item.url: h};
    if (_cols.isEmpty) {
      return _Message(
        icon: Icons.collections_bookmark_outlined,
        title: 'Chưa có bộ sưu tập nào',
        body: 'Gom hiện vật theo ý bạn, vd "Muốn xem tận mắt". '
            'Trong phòng, bấm 🔖 cạnh ♡, hoặc nhấn giữ 1 ảnh ở mục Tất cả.',
        action: TextButton.icon(
          onPressed: _create,
          icon: const Icon(Icons.add, color: accent),
          label: const Text('Tạo bộ sưu tập',
              style: TextStyle(color: accent, fontSize: 15)),
        ),
      );
    }
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 4, 16, 0),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: _create,
              icon: const Icon(Icons.add, color: accent),
              label: const Text('Tạo bộ sưu tập mới',
                  style: TextStyle(color: accent, fontSize: 14.5)),
            ),
          ),
        ),
      ),
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 96),
        sliver: SliverGrid(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 16,
            crossAxisSpacing: 14,
            childAspectRatio: 0.78, // ô vuông ảnh + 2 dòng chữ
          ),
          delegate: SliverChildBuilderDelegate(
            childCount: _cols.length,
            (_, i) {
              final c = _cols[i];
              final found = [
                for (final u in c.items)
                  if (byUrl[u] case final h?) h
              ];
              return _CollectionTile(
                  name: c.name, hits: found, onTap: () => _openCollection(c));
            },
          ),
        ),
      ),
    ]);
  }
}

/// Ô ảnh hiện vật dùng chung cho lưới Đã thích và màn bộ sưu tập: chạm mở đúng trang trong phòng.
class ArtifactCell extends StatelessWidget {
  final ({GalleryInfo room, Artifact item, int page}) hit;
  final VoidCallback? onLongPress;
  const ArtifactCell({super.key, required this.hit, this.onLongPress});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => context.push('/gallery/${hit.room.id}?page=${hit.page}'),
      onLongPress: onLongPress,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: _Thumb(url: hit.item.image),
      ),
    );
  }
}

class _Thumb extends StatelessWidget {
  final String url;
  const _Thumb({required this.url});

  @override
  Widget build(BuildContext context) => CachedNetworkImage(
        imageUrl: url,
        fit: BoxFit.cover,
        placeholder: (_, __) => Container(color: card),
        errorWidget: (_, __, ___) => Container(
            color: card,
            child: const Icon(Icons.image_not_supported, color: muted, size: 20)),
      );
}

/// Bìa bộ sưu tập: ghép 4 ảnh đầu (thiếu thì để ô trống), tên và số hiện vật.
class _CollectionTile extends StatelessWidget {
  final String name;
  final List<_Hit> hits;
  final VoidCallback onTap;
  const _CollectionTile(
      {required this.name, required this.hits, required this.onTap});

  Widget _cell(int i) => Expanded(
        child: i < hits.length
            ? _Thumb(url: hits[i].item.image)
            : const ColoredBox(color: card),
      );

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 1,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              color: line,
              child: Column(children: [
                Expanded(child: Row(children: [_cell(0), const SizedBox(width: 2), _cell(1)])),
                const SizedBox(height: 2),
                Expanded(child: Row(children: [_cell(2), const SizedBox(width: 2), _cell(3)])),
              ]),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: ink, fontSize: 15)),
        Text('${hits.length} hiện vật',
            style: const TextStyle(color: muted, fontSize: 12.5)),
      ]),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String title;
  final String body;
  final Widget? action;
  const _Message(
      {required this.icon, required this.title, required this.body, this.action});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, color: muted, size: 40),
          const SizedBox(height: 14),
          Text(title, style: const TextStyle(color: ink, fontSize: 17)),
          const SizedBox(height: 6),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 13.5, height: 1.5)),
          if (action != null) ...[const SizedBox(height: 12), action!],
        ]),
      ),
    );
  }
}
