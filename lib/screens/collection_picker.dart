import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../data/collections.dart';
import '../data/gallery_repo.dart';
import '../data/prefs.dart';
import '../models/gallery.dart';
import '../theme.dart';
import '../widgets/collection_sheet.dart';

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

const _accented = 'àáạảãâầấậẩẫăằắặẳẵèéẹẻẽêềếệểễìíịỉĩòóọỏõôồốộổỗơờớợởỡùúụủũưừứựửữỳýỵỷỹđ';
const _plain = 'aaaaaaaaaaaaaaaaaeeeeeeeeeeeiiiiiooooooooooooooooouuuuuuuuuuuyyyyyd';

/// Chữ thường, bỏ dấu tiếng Việt, để "gom" khớp "gốm".
String _fold(String s) {
  final b = StringBuffer();
  for (final r in s.toLowerCase().runes) {
    final ch = String.fromCharCode(r);
    final i = _accented.indexOf(ch);
    b.write(i < 0 ? ch : _plain[i]);
  }
  return b.toString();
}

/// Chọn nhiều hiện vật để thêm/bỏ khỏi 1 bộ sưu tập ngay trong màn bộ sưu tập.
class CollectionPicker extends StatefulWidget {
  final String collectionId;
  const CollectionPicker({super.key, required this.collectionId});

  static Future<void> open(BuildContext context, String id) => Navigator.of(context)
      .push(MaterialPageRoute(builder: (_) => CollectionPicker(collectionId: id)));

  @override
  State<CollectionPicker> createState() => _CollectionPickerState();
}

class _CollectionPickerState extends State<CollectionPicker> {
  final _all = GalleryRepo.allArtifacts();
  late ArtCollection? _c = Collections.byId(widget.collectionId);
  String _q = '';

  void _toggle(_Hit h) {
    final added = Collections.toggle(widget.collectionId, h.item.url);
    if (added) cacheForOffline(context, h.item);
    setState(() => _c = Collections.byId(widget.collectionId));
  }

  Widget _header(String text) => SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 8),
          child: Text(text,
              style: const TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
        ),
      );

  Widget _grid(List<_Hit> hits, Set<String> picked) => SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        sliver: SliverGrid.builder(
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3, mainAxisSpacing: 10, crossAxisSpacing: 10),
          itemCount: hits.length,
          itemBuilder: (_, i) =>
              _PickCell(hit: hits[i], on: picked.contains(hits[i].item.url), onTap: () => _toggle(hits[i])),
        ),
      );

  List<Widget> _sections(List<_Hit> all, Set<String> picked) {
    final q = _fold(_q.trim());
    if (q.isNotEmpty) {
      final hits = [for (final h in all) if (_fold(h.item.titleVi).contains(q)) h];
      return [_header('KẾT QUẢ'), _grid(hits, picked)];
    }
    final liked = [for (final h in all) if (Prefs.isLiked(h.item.url)) h];
    final rooms = <String, List<_Hit>>{};
    for (final h in all) {
      rooms.putIfAbsent(h.room.id, () => []).add(h);
    }
    return [
      if (liked.isNotEmpty) ...[_header('ĐÃ THÍCH'), _grid(liked, picked)],
      for (final r in rooms.values) ...[
        _header(r.first.room.titleVi.toUpperCase()),
        _grid(r, picked),
      ],
    ];
  }

  @override
  Widget build(BuildContext context) {
    final picked = _c?.items.toSet() ?? const <String>{};
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wall,
        leading: IconButton(
            icon: const Icon(Icons.close, color: ink),
            onPressed: () => Navigator.of(context).pop()),
        title: Text('Thêm vào "${_c?.name ?? ''}"',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: ink, fontSize: 17)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Xong · ${picked.length}',
                style: const TextStyle(color: accent, fontSize: 15)),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(56),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
            child: Container(
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: card,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: line),
              ),
              child: Row(children: [
                const Icon(Icons.search, color: muted, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    style: const TextStyle(color: ink, fontSize: 16),
                    cursorColor: accent,
                    decoration: const InputDecoration(
                      isCollapsed: true,
                      hintText: 'Tìm hiện vật theo tên…',
                      hintStyle: TextStyle(color: muted),
                      border: InputBorder.none,
                    ),
                    onChanged: (v) => setState(() => _q = v),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
      body: FutureBuilder<List<_Hit>>(
        future: _all,
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
                child: Text('Không tải được nội dung.', style: TextStyle(color: muted)));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          return CustomScrollView(slivers: [
            ..._sections(snap.data!, picked),
            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ]);
        },
      ),
    );
  }
}

class _PickCell extends StatelessWidget {
  final _Hit hit;
  final bool on;
  final VoidCallback onTap;
  const _PickCell({required this.hit, required this.on, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Stack(fit: StackFit.expand, children: [
          CachedNetworkImage(
            imageUrl: hit.item.image,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(color: card),
            errorWidget: (_, __, ___) => Container(
                color: card,
                child: const Icon(Icons.image_not_supported, color: muted, size: 20)),
          ),
          if (on) Container(color: Colors.black38),
          if (on)
            DecoratedBox(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: accent, width: 2.5),
              ),
            ),
          if (on)
            const Positioned(
              top: 4,
              right: 4,
              child: CircleAvatar(
                  radius: 10,
                  backgroundColor: accent,
                  child: Icon(Icons.check, size: 14, color: Colors.black)),
            ),
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
              child: Text(hit.item.titleVi,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: Colors.white, fontSize: 11)),
            ),
          ),
        ]),
      ),
    );
  }
}
