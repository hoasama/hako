import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/collections.dart';
import '../data/gallery_repo.dart';
import '../models/gallery.dart';
import '../theme.dart';
import '../widgets/collection_sheet.dart';
import 'collection_picker.dart';
import 'favorites_screen.dart' show ArtifactCell;

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

/// 1 bộ sưu tập: lưới hiện vật theo thứ tự đã lưu; đổi tên, xoá bộ, nhấn giữ ảnh để bỏ ra.
/// Dữ liệu lấy từ cache JSON + ảnh đã tải sẵn → xem được khi mất mạng.
class CollectionScreen extends StatefulWidget {
  final String collectionId;
  const CollectionScreen({super.key, required this.collectionId});

  @override
  State<CollectionScreen> createState() => _CollectionScreenState();
}

class _CollectionScreenState extends State<CollectionScreen> {
  final _all = GalleryRepo.allArtifacts();
  late ArtCollection? _c = Collections.byId(widget.collectionId);

  void _reload() => setState(() => _c = Collections.byId(widget.collectionId));

  void _back() => context.canPop() ? context.pop() : context.go('/');

  Future<void> _rename() async {
    final name = await askCollectionName(context,
        initial: _c!.name, title: 'Đổi tên bộ sưu tập');
    if (name == null) return;
    Collections.rename(_c!.id, name);
    _reload();
  }

  Future<void> _add() async {
    await CollectionPicker.open(context, _c!.id);
    if (mounted) _reload();
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: card,
        title: Text('Xoá "${_c!.name}"?',
            style: const TextStyle(color: ink, fontSize: 18)),
        content: const Text(
            'Chỉ xoá bộ sưu tập. Hiện vật vẫn còn trong phòng, và vẫn ở mục Tất cả nếu bạn đã thả ♥.',
            style: TextStyle(color: muted, height: 1.5)),
        actions: [
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(false),
              child: const Text('Huỷ', style: TextStyle(color: muted))),
          TextButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: const Text('Xoá', style: TextStyle(color: Color(0xFFE0604F)))),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    Collections.delete(_c!.id);
    _back();
  }

  Future<void> _askRemove(_Hit h) async {
    final remove = await showModalBottomSheet<bool>(
      context: context,
      backgroundColor: card,
      showDragHandle: true,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(h.item.titleVi,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: ink, fontSize: 16)),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.bookmark_remove_outlined,
                  color: Color(0xFFE0604F)),
              title: Text('Bỏ khỏi "${_c!.name}"',
                  style: const TextStyle(color: ink, fontSize: 15)),
              onTap: () => Navigator.of(ctx).pop(true),
            ),
          ]),
        ),
      ),
    );
    if (remove != true) return;
    Collections.remove(_c!.id, h.item.url);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final c = _c;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wall,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: ink), onPressed: _back),
        title: Text(c?.name ?? 'Bộ sưu tập',
            style: const TextStyle(color: ink, fontSize: 19)),
        actions: [
          if (c != null)
            IconButton(
                icon: const Icon(Icons.add, color: ink),
                tooltip: 'Thêm hiện vật',
                onPressed: _add),
          if (c != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: ink),
              color: card,
              onSelected: (v) => v == 'rename' ? _rename() : _delete(),
              itemBuilder: (_) => const [
                PopupMenuItem(
                    value: 'rename',
                    child: Text('Đổi tên', style: TextStyle(color: ink))),
                PopupMenuItem(
                    value: 'delete',
                    child: Text('Xoá bộ sưu tập',
                        style: TextStyle(color: Color(0xFFE0604F)))),
              ],
            ),
        ],
      ),
      body: c == null
          ? const Center(
              child: Text('Bộ sưu tập này không còn nữa.',
                  style: TextStyle(color: muted)))
          : FutureBuilder<List<_Hit>>(
              future: _all,
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(
                      child: Text('Không tải được nội dung.',
                          style: TextStyle(color: muted)));
                }
                if (!snap.hasData) {
                  return const Center(
                      child: CircularProgressIndicator(color: accent));
                }
                final byUrl = {for (final h in snap.data!) h.item.url: h};
                final hits = [
                  for (final u in c.items)
                    if (byUrl[u] case final h?) h
                ];
                if (hits.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        const Text(
                            'Chưa có hiện vật nào.\nTrong phòng, bấm 🔖 cạnh ♡ để lưu vào đây.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: muted, fontSize: 14, height: 1.5)),
                        const SizedBox(height: 16),
                        FilledButton(
                            onPressed: _add, child: const Text('Thêm hiện vật')),
                      ]),
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                  ),
                  itemCount: hits.length,
                  itemBuilder: (_, i) => ArtifactCell(
                      hit: hits[i], onLongPress: () => _askRemove(hits[i])),
                );
              },
            ),
    );
  }
}
