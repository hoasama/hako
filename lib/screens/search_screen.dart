import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../models/gallery.dart';
import '../theme.dart';

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

/// Tìm hiện vật trên mọi phòng đã mở; lọc ngay trong bộ nhớ (không cần backend).
class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _all = GalleryRepo.allArtifacts();
  final _c = TextEditingController();
  String _q = '';

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  void _set(String v) {
    _c.text = v;
    _c.selection = TextSelection.collapsed(offset: v.length);
    setState(() => _q = v);
  }

  // shortcut: so khớp phân biệt dấu, người dùng gõ có dấu mới ra. Nâng lên bỏ-dấu nếu cần.
  List<_Hit> _filter(List<_Hit> hits) {
    final q = _q.trim().toLowerCase();
    if (q.isEmpty) return const [];
    return hits
        .where((h) =>
            h.item.titleVi.toLowerCase().contains(q) ||
            h.item.meta.toLowerCase().contains(q) ||
            h.item.desc.toLowerCase().contains(q) ||
            h.room.titleVi.toLowerCase().contains(q))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: wall,
        titleSpacing: 16,
        title: Container(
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
                controller: _c,
                autofocus: false,
                style: const TextStyle(color: ink, fontSize: 16),
                cursorColor: accent,
                textInputAction: TextInputAction.search,
                decoration: const InputDecoration(
                  isCollapsed: true,
                  hintText: 'Tìm hiện vật, phòng…',
                  hintStyle: TextStyle(color: muted),
                  border: InputBorder.none,
                ),
                onChanged: (v) => setState(() => _q = v),
              ),
            ),
            if (_q.isNotEmpty)
              GestureDetector(
                onTap: () => _set(''),
                child: const Icon(Icons.close, color: muted, size: 18),
              ),
          ]),
        ),
      ),
      body: FutureBuilder<List<_Hit>>(
        future: _all,
        builder: (context, snap) {
          if (snap.hasError) {
            return const _Empty(
                icon: Icons.cloud_off,
                text: 'Không tải được nội dung.\nKiểm tra mạng rồi thử lại.');
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator(color: accent));
          }
          final all = snap.data!;
          if (_q.trim().isEmpty) return _Suggestions(hits: all, onPick: _set);
          final hits = _filter(all);
          if (hits.isEmpty) {
            return _Empty(
                icon: Icons.search_off,
                text: 'Không thấy hiện vật nào khớp\n“${_q.trim()}”');
          }
          return ListView.separated(
            padding: const EdgeInsets.fromLTRB(0, 8, 0, 96),
            itemCount: hits.length,
            separatorBuilder: (_, __) =>
                const Divider(height: 1, color: line, indent: 84),
            itemBuilder: (_, i) => _HitTile(hit: hits[i]),
          );
        },
      ),
    );
  }
}

/// Màn trước khi gõ: gợi ý các phòng, chạm vào để tìm trong phòng đó.
class _Suggestions extends StatelessWidget {
  final List<_Hit> hits;
  final void Function(String) onPick;
  const _Suggestions({required this.hits, required this.onPick});

  @override
  Widget build(BuildContext context) {
    final rooms = <String>{for (final h in hits) h.room.titleVi}.toList();
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 28, 24, 96),
      children: [
        const Icon(Icons.auto_awesome, color: accent, size: 34),
        const SizedBox(height: 14),
        const Text('Tìm trong các phòng đã mở',
            textAlign: TextAlign.center,
            style: TextStyle(color: ink, fontSize: 18)),
        const SizedBox(height: 6),
        Text('${hits.length} hiện vật đang chờ bạn khám phá',
            textAlign: TextAlign.center,
            style: const TextStyle(color: muted, fontSize: 13.5)),
        const SizedBox(height: 26),
        const Text('GỢI Ý',
            style: TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final r in rooms)
              ActionChip(
                label: Text(r, style: const TextStyle(color: ink, fontSize: 13)),
                backgroundColor: card,
                side: const BorderSide(color: line),
                onPressed: () => onPick(r),
              ),
          ],
        ),
      ],
    );
  }
}

class _HitTile extends StatelessWidget {
  final _Hit hit;
  const _HitTile({required this.hit});

  @override
  Widget build(BuildContext context) {
    return ListTile(
      onTap: () => context.push('/gallery/${hit.room.id}?page=${hit.page}'),
      leading: ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: CachedNetworkImage(
          imageUrl: hit.item.image,
          width: 52,
          height: 52,
          fit: BoxFit.cover,
          placeholder: (_, __) => Container(width: 52, height: 52, color: card),
          errorWidget: (_, __, ___) =>
              Container(width: 52, height: 52, color: card),
        ),
      ),
      title: Text(hit.item.titleVi,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: ink, fontSize: 15)),
      subtitle: Text(hit.room.titleVi,
          style: const TextStyle(color: muted, fontSize: 12.5)),
      trailing: const Icon(Icons.chevron_right, color: muted, size: 20),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String text;
  const _Empty({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Icon(icon, color: muted, size: 36),
            const SizedBox(height: 12),
            Text(text,
                textAlign: TextAlign.center,
                style: const TextStyle(color: muted, fontSize: 14, height: 1.5)),
          ]),
        ),
      );
}
