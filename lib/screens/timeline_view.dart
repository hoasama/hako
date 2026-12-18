import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../data/eras.dart';
import '../models/gallery.dart';
import '../theme.dart';

typedef _Hit = ({GalleryInfo room, Artifact item, int page});

const _markW = 132.0; // vạch mốc thời kỳ
const _cardW = 164.0; // 1 hiện vật

/// 1 ô trên trục: vạch mốc thời kỳ (hit == null) hoặc 1 hiện vật.
class _Entry {
  final int era;
  final _Hit? hit;
  final ArtifactDate? date;
  final int count; // số hiện vật của thời kỳ (chỉ dùng cho vạch mốc)
  const _Entry.mark(this.era, this.count)
      : hit = null,
        date = null;
  const _Entry.item(this.era, _Hit this.hit, ArtifactDate this.date) : count = 0;
  double get width => hit == null ? _markW : _cardW;
}

/// Dòng thời gian: hiện vật xếp trên 1 trục ngang theo niên đại, chia theo thời kỳ.
/// Năm đọc từ dòng meta của hiện vật (xem data/eras.dart).
class TimelineView extends StatefulWidget {
  final List<_Hit> hits;
  final double topInset; // chừa chỗ cho nút chuyển Bản đồ / Dòng thời gian
  const TimelineView({super.key, required this.hits, this.topInset = 0});

  @override
  State<TimelineView> createState() => _TimelineViewState();
}

class _TimelineViewState extends State<TimelineView> {
  final _scroll = ScrollController();
  late final List<_Entry> _entries;
  late final List<double> _offsets; // vị trí bắt đầu của từng ô trên trục
  late final Map<int, int> _eraStart; // thời kỳ → chỉ số vạch mốc
  late final int _undated;
  final _chipKeys = <int, GlobalKey>{};
  int _era = 0;

  @override
  void initState() {
    super.initState();
    final sorted = sortByDate(widget.hits, (h) => h.item.meta);
    _undated = sorted.undated.length;
    final perEra = <int, int>{};
    for (final (_, d) in sorted.dated) {
      perEra.update(eraIndexOf(d.from), (n) => n + 1, ifAbsent: () => 1);
    }
    _entries = [];
    _eraStart = {};
    var last = -1;
    for (final (h, d) in sorted.dated) {
      final e = eraIndexOf(d.from);
      if (e != last) {
        _eraStart[e] = _entries.length;
        _entries.add(_Entry.mark(e, perEra[e]!));
        _chipKeys[e] = GlobalKey();
        last = e;
      }
      _entries.add(_Entry.item(e, h, d));
    }
    _offsets = [];
    var x = 0.0;
    for (final e in _entries) {
      _offsets.add(x);
      x += e.width;
    }
    if (_entries.isNotEmpty) _era = _entries.first.era;
    _scroll.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  // thời kỳ đang xem = thời kỳ của ô nằm ở ~1/4 màn hình từ trái
  void _onScroll() {
    final probe = _scroll.offset + _scroll.position.viewportDimension * 0.25;
    var i = 0;
    while (i + 1 < _offsets.length && _offsets[i + 1] <= probe) {
      i++;
    }
    final era = _entries[i].era;
    if (era != _era) {
      setState(() => _era = era);
      final ctx = _chipKeys[era]?.currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx,
            alignment: 0.5, duration: const Duration(milliseconds: 200));
      }
    }
  }

  void _jump(int era) {
    final i = _eraStart[era];
    if (i == null || !_scroll.hasClients) return;
    _scroll.animateTo(
        _offsets[i].clamp(0, _scroll.position.maxScrollExtent).toDouble(),
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    if (_entries.isEmpty) {
      return const Center(
          child: Text('Chưa có hiện vật nào ghi niên đại.',
              style: TextStyle(color: muted)));
    }
    // cuộn ngang không làm thu nhỏ thanh điều hướng dưới (MainShell nghe cuộn dọc)
    return NotificationListener<UserScrollNotification>(
      onNotification: (n) => n.metrics.axis == Axis.horizontal,
      child: Column(children: [
        SizedBox(height: widget.topInset),
        SizedBox(
          height: 40,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              for (final e in _eraStart.keys)
                Padding(
                  key: _chipKeys[e],
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(eras[e].nameVi),
                    selected: _era == e,
                    onSelected: (_) => _jump(e),
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    backgroundColor: card,
                    selectedColor: accent.withValues(alpha: 0.22),
                    side: BorderSide(color: _era == e ? accent : line),
                    labelStyle: TextStyle(
                        color: _era == e ? ink : muted, fontSize: 13),
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: LayoutBuilder(builder: (context, box) {
            // khối = nhãn năm 40 + trục 24 + khoảng 10 + ảnh + tên/phòng 70
            final imgH = (box.maxHeight - 40 - 24 - 10 - 70 - 24)
                .clamp(110.0, 240.0)
                .toDouble();
            final blockH = 40 + 24 + 10 + imgH + 70;
            return ListView.builder(
              controller: _scroll,
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 12),
              itemCount: _entries.length,
              itemBuilder: (_, i) {
                final e = _entries[i];
                return SizedBox(
                  width: e.width,
                  child: Center(
                    child: SizedBox(
                      height: blockH,
                      child: e.hit == null
                          ? _EraMark(era: eras[e.era], count: e.count)
                          : _ItemCard(hit: e.hit!, date: e.date!, imgH: imgH),
                    ),
                  ),
                );
              },
            );
          }),
        ),
        if (_undated > 0)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text('$_undated hiện vật chưa ghi niên đại nên không có trên trục',
                style: const TextStyle(color: muted, fontSize: 11.5)),
          ),
        const SizedBox(height: 88), // chừa chỗ thanh điều hướng nổi
      ]),
    );
  }
}

/// Đoạn trục ngang (vẽ ở mỗi ô, nối liền nhau) với 1 chấm hoặc 1 vạch ở giữa.
class _Axis extends StatelessWidget {
  final Widget mark;
  const _Axis({required this.mark});

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 24,
        child: Stack(alignment: Alignment.center, children: [
          Container(height: 2, color: line),
          mark,
        ]),
      );
}

class _EraMark extends StatelessWidget {
  final Era era;
  final int count;
  const _EraMark({required this.era, required this.count});

  @override
  Widget build(BuildContext context) {
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.only(left: 12),
          child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(era.nameVi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        color: ink, fontSize: 15, fontWeight: FontWeight.w600)),
                Text(era.rangeVi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: muted, fontSize: 11.5)),
              ]),
        ),
      ),
      _Axis(
        mark: Align(
          alignment: Alignment.centerLeft,
          child: Container(
              margin: const EdgeInsets.only(left: 12),
              width: 3,
              height: 24,
              color: accent),
        ),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 10, 8, 0),
        child: Text('$count hiện vật',
            style: const TextStyle(color: accent, fontSize: 12.5)),
      ),
    ]);
  }
}

class _ItemCard extends StatelessWidget {
  final _Hit hit;
  final ArtifactDate date;
  final double imgH;
  const _ItemCard({required this.hit, required this.date, required this.imgH});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => context.push('/gallery/${hit.room.id}?page=${hit.page}'),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        SizedBox(
          height: 40,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Align(
              alignment: Alignment.bottomCenter,
              child: Text(date.label,
                  maxLines: 2,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: accent, fontSize: 12.5, height: 1.25)),
            ),
          ),
        ),
        _Axis(
          mark: Container(
            width: 12,
            height: 12,
            decoration: BoxDecoration(
              color: accent,
              shape: BoxShape.circle,
              border: Border.all(color: wall, width: 2),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: imgH,
              child: CachedNetworkImage(
                imageUrl: hit.item.image,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(color: card),
                errorWidget: (_, __, ___) => Container(
                    color: card,
                    child: const Icon(Icons.image_not_supported,
                        color: muted, size: 20)),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
          child: Text(hit.item.titleVi,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: ink, fontSize: 13.5, height: 1.3)),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(hit.room.titleVi,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: muted, fontSize: 11.5)),
        ),
      ]),
    );
  }
}
