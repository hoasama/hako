import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../data/collections.dart';
import '../models/gallery.dart';
import '../theme.dart';

/// Hộp nhập tên bộ sưu tập (tạo mới hoặc đổi tên). Trả về tên đã gọn, null nếu huỷ.
Future<String?> askCollectionName(BuildContext context,
    {String initial = '', String title = 'Bộ sưu tập mới'}) async {
  final name = await showDialog<String>(
    context: context,
    builder: (_) => _NameDialog(initial: initial, title: title),
  );
  if (name == null) return null;
  final clean = Collections.cleanName(name);
  return clean.isEmpty ? null : clean;
}

// Widget riêng để controller được dispose sau khi hộp thoại đóng hẳn (hết animation).
class _NameDialog extends StatefulWidget {
  final String initial;
  final String title;
  const _NameDialog({required this.initial, required this.title});

  @override
  State<_NameDialog> createState() => _NameDialogState();
}

class _NameDialogState extends State<_NameDialog> {
  late final _ctrl = TextEditingController(text: widget.initial);

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: card,
      title: Text(widget.title, style: const TextStyle(color: ink, fontSize: 18)),
      content: TextField(
        controller: _ctrl,
        autofocus: true,
        maxLength: Collections.maxNameLength,
        style: const TextStyle(color: ink),
        cursorColor: accent,
        textCapitalization: TextCapitalization.sentences,
        decoration: const InputDecoration(
          hintText: 'Vd: Muốn xem tận mắt',
          hintStyle: TextStyle(color: muted),
          counterStyle: TextStyle(color: muted),
          enabledBorder: UnderlineInputBorder(borderSide: BorderSide(color: line)),
          focusedBorder: UnderlineInputBorder(borderSide: BorderSide(color: accent)),
        ),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Huỷ', style: TextStyle(color: muted))),
        TextButton(
            onPressed: () => Navigator.of(context).pop(_ctrl.text),
            child: const Text('Lưu', style: TextStyle(color: accent))),
      ],
    );
  }
}

/// Tải sẵn ảnh hiện vật vào cache đĩa để bộ sưu tập xem được khi mất mạng.
void cacheForOffline(BuildContext context, Artifact item) {
  precacheImage(CachedNetworkImageProvider(item.image), context,
      onError: (_, __) {}); // lỗi mạng: bỏ qua, ảnh sẽ được cache lần xem sau
}

/// Bảng "Lưu vào bộ sưu tập": tick để thêm/bỏ hiện vật ở từng bộ, hoặc tạo bộ mới.
Future<void> showCollectionSheet(BuildContext context, Artifact item) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: card,
    showDragHandle: true,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18))),
    builder: (_) => _CollectionSheet(item: item),
  );
}

class _CollectionSheet extends StatefulWidget {
  final Artifact item;
  const _CollectionSheet({required this.item});

  @override
  State<_CollectionSheet> createState() => _CollectionSheetState();
}

class _CollectionSheetState extends State<_CollectionSheet> {
  List<ArtCollection> _list = Collections.all();

  void _reload() => setState(() => _list = Collections.all());

  void _toggle(ArtCollection c) {
    if (Collections.toggle(c.id, widget.item.url)) {
      cacheForOffline(context, widget.item);
    }
    _reload();
  }

  Future<void> _create() async {
    final name = await askCollectionName(context);
    if (name == null || !mounted) return;
    Collections.create(name, firstItem: widget.item.url);
    cacheForOffline(context, widget.item);
    _reload();
  }

  @override
  Widget build(BuildContext context) {
    final url = widget.item.url;
    return SafeArea(
      child: ConstrainedBox(
        constraints:
            BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          children: [
            const Text('Lưu vào bộ sưu tập',
                style: TextStyle(color: ink, fontSize: 20)),
            Text(widget.item.titleVi,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: muted, fontSize: 13)),
            const SizedBox(height: 8),
            for (final c in _list)
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: c.items.contains(url),
                onChanged: (_) => _toggle(c),
                activeColor: accent,
                checkColor: wall,
                side: const BorderSide(color: muted),
                title: Text(c.name, style: const TextStyle(color: ink, fontSize: 15)),
                subtitle: Text('${c.items.length} hiện vật',
                    style: const TextStyle(color: muted, fontSize: 12.5)),
              ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: const Icon(Icons.add, color: accent),
              title: const Text('Tạo bộ sưu tập mới',
                  style: TextStyle(color: accent, fontSize: 15)),
              onTap: _create,
            ),
          ],
        ),
      ),
    );
  }
}
