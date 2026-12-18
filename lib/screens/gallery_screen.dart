import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../data/collections.dart';
import '../data/prefs.dart';
import '../models/gallery.dart';
import 'video360_screen.dart';
import 'panorama_screen.dart';
import '../theme.dart';
import '../widgets/collection_sheet.dart';

/// Màn "đi dọc phòng": nạp phòng theo id rồi hiển thị PageView.
class GalleryScreen extends StatefulWidget {
  final String galleryId;
  final int? initialPage; // nhảy thẳng tới hiện vật (từ tìm kiếm); null = trang đã dừng
  const GalleryScreen({super.key, required this.galleryId, this.initialPage});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  PageController?
      _controller; // tạo sau khi nạp phòng, để mở lại đúng trang đang dừng
  Gallery? _gallery;
  String? _error;
  int _page = 0;

  String get _id => widget.galleryId;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final info = await GalleryRepo.infoById(_id);
      if (info == null || info.asset.isEmpty) {
        setState(() => _error = 'Không tìm thấy phòng "$_id"');
        return;
      }
      final g = await GalleryRepo.loadGallery(info.asset);
      Prefs.setLastRoom(_id); // để Home gợi ý "Tiếp tục dạo"
      if (!mounted) return;
      _page = (widget.initialPage ?? Prefs.lastPage(_id)).clamp(0, g.items.length);
      _markSeen(g);
      _controller = PageController(initialPage: _page)..addListener(_onScroll);
      setState(() => _gallery = g);
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _onScroll() {
    final p = _controller!.page?.round() ?? 0;
    if (p == _page) return;
    HapticFeedback.selectionClick(); // rung nhẹ khi sang hiện vật khác
    setState(() => _page = p);
    Prefs.setLastPage(_id, p);
    _markSeen(_gallery!);
  }

  void _markSeen(Gallery g) {
    if (_page > 0) Prefs.markSeen(_id, g.items[_page - 1].url);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = _gallery;
    Widget body;
    if (_error != null) {
      body = Center(
          child: Text(_error!,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted)));
    } else if (g == null || _controller == null) {
      body = const Center(child: CircularProgressIndicator(color: accent));
    } else {
      final total = g.items.length + 1; // +1 trang intro
      body = Stack(children: [
        PageView.builder(
          controller: _controller!,
          itemCount: total,
          itemBuilder: (_, i) => i == 0
              ? _IntroFrame(gallery: g)
              : ArtifactFrame(item: g.items[i - 1]),
        ),
        _TopBar(gallery: g, page: _page),
      ]);
    }
    return Scaffold(body: body);
  }
}

class _TopBar extends StatelessWidget {
  final Gallery gallery;
  final int page;
  const _TopBar({required this.gallery, required this.page});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
        child: Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: ink),
            // mở thẳng từ link thì không có trang nào phía sau → về Home thay vì pop
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/'),
          ),
          Column(
              mainAxisSize: MainAxisSize
                  .min, // không thì Row giãn hết màn hình, nút ← trôi xuống giữa
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(gallery.titleVi,
                    style: const TextStyle(color: ink, fontSize: 18)),
                Text(gallery.titleEn.toUpperCase(),
                    style: const TextStyle(
                        color: muted, fontSize: 10, letterSpacing: 1.2)),
              ]),
          const Spacer(),
          if (page > 0)
            Text('$page / ${gallery.items.length}',
                style: const TextStyle(color: muted, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _IntroFrame extends StatelessWidget {
  final Gallery gallery;
  const _IntroFrame({required this.gallery});

  @override
  Widget build(BuildContext context) {
    return Center(
      // cuộn được: intro dài + các nút 360° có thể vượt màn hình máy nhỏ
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 72, 28, 24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(gallery.source.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: accent, fontSize: 11, letterSpacing: 2)),
          const SizedBox(height: 16),
          Text(gallery.titleVi,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: ink, fontSize: 30, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          Text(gallery.introVi,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 15, height: 1.7)),
          const SizedBox(height: 26),
          const Text('Vuốt sang ngang để đi dọc phòng →',
              style: TextStyle(color: accent, fontSize: 13)),
          if (gallery.video360 case final v?) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              style: _btnStyle,
              icon: const Icon(Icons.play_circle_outline, color: accent),
              label: Text('Video 360° · ${v.titleVi}',
                  textAlign: TextAlign.center),
              onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => Video360Screen(video: v))),
            ),
          ],
          if (gallery.panorama != null) ...[
            const SizedBox(height: 22),
            OutlinedButton.icon(
              style: _btnStyle,
              icon: const Icon(Icons.threesixty, color: accent),
              label: Text('Đứng giữa ${gallery.panorama!.titleVi}'),
              onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => PanoramaScreen(panorama: gallery.panorama!))),
            ),
          ],
        ]),
      ),
    );
  }
}

final _btnStyle = OutlinedButton.styleFrom(
  foregroundColor: ink,
  side: const BorderSide(color: accent),
  padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
);

// Thẻ mô tả thu gọn chiếm phần này của chiều cao; vuốt lên để đọc hết.
const _sheetMin = 0.30;

/// 1 hiện vật: ảnh (chạm để phóng to, chạm đúp để thích) + thẻ mô tả kéo lên được.
/// Dùng chung cho đi phòng và Tour theo chủ đề.
class ArtifactFrame extends StatefulWidget {
  final Artifact item;
  final double topInset; // chừa chỗ cho thanh tiêu đề nổi phía trên ảnh
  const ArtifactFrame({super.key, required this.item, this.topInset = 64});

  @override
  State<ArtifactFrame> createState() => _ArtifactFrameState();
}

class _ArtifactFrameState extends State<ArtifactFrame> {
  late bool _liked = Prefs.isLiked(widget.item.url);
  bool _burst = false; // tim lớn hiện thoáng qua khi chạm đúp

  void _toggleLike() {
    HapticFeedback.lightImpact();
    setState(() => _liked = Prefs.toggleLike(widget.item.url));
  }

  // đang nằm trong ít nhất 1 bộ sưu tập tự đặt tên
  late bool _saved = Collections.containing(widget.item.url).isNotEmpty;

  Future<void> _saveToCollection() async {
    await showCollectionSheet(context, widget.item);
    if (mounted) {
      setState(() =>
          _saved = Collections.containing(widget.item.url).isNotEmpty);
    }
  }

  // chạm đúp kiểu Instagram: chỉ thả tim, không bỏ tim
  void _doubleTapLike() {
    if (!_liked) _toggleLike();
    setState(() => _burst = true);
    Future.delayed(const Duration(milliseconds: 700), () {
      if (mounted) setState(() => _burst = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final item = widget.item;
    return LayoutBuilder(builder: (context, box) {
      return Stack(children: [
        Positioned.fill(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                  16, widget.topInset, 16, box.maxHeight * _sheetMin + 12),
              child: Center(
                child: GestureDetector(
                  onDoubleTap: _doubleTapLike,
                  onTap: () => _Zoom.open(context, item.image, item.hires),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      border: Border.all(color: line),
                      boxShadow: const [
                        BoxShadow(
                            color: Colors.black54,
                            blurRadius: 30,
                            offset: Offset(0, 10))
                      ],
                    ),
                    child: Stack(alignment: Alignment.center, children: [
                      Hero(
                        tag: item.hires,
                        child: CachedNetworkImage(
                          imageUrl: item.image,
                          fit: BoxFit.contain,
                          placeholder: (_, __) => const SizedBox(
                              height: 200,
                              child: Center(
                                  child: CircularProgressIndicator(
                                      color: accent))),
                          // bản 1280px không có (ảnh gốc nhỏ hơn) → dùng ảnh gốc
                          errorWidget: (_, __, ___) => CachedNetworkImage(
                            imageUrl: item.hires,
                            fit: BoxFit.contain,
                            errorWidget: (_, __, ___) => const Padding(
                                padding: EdgeInsets.all(40),
                                child: Icon(Icons.image_not_supported,
                                    color: muted)),
                          ),
                        ),
                      ),
                      IgnorePointer(
                        child: AnimatedOpacity(
                          opacity: _burst ? 1 : 0,
                          duration: const Duration(milliseconds: 200),
                          child: AnimatedScale(
                            scale: _burst ? 1 : 0.5,
                            duration: const Duration(milliseconds: 250),
                            curve: Curves.easeOutBack,
                            child: const Icon(Icons.favorite,
                                color: Colors.white,
                                size: 96,
                                shadows: [
                                  Shadow(color: Colors.black54, blurRadius: 20)
                                ]),
                          ),
                        ),
                      ),
                    ]),
                  ),
                ),
              ),
            ),
          ),
        ),
        DraggableScrollableSheet(
          initialChildSize: _sheetMin,
          minChildSize: _sheetMin,
          maxChildSize: 0.84, // dừng dưới thanh tiêu đề (← / tên phòng) để chữ không đè nhau
          snap: true,
          builder: (_, scroll) => Container(
            decoration: const BoxDecoration(
              color: card,
              border: Border(top: BorderSide(color: line)),
              borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
            ),
            child: ListView(
              controller: scroll,
              // không chừa home-indicator: nội dung tràn sát mép dưới (home-indicator nổi đè lên)
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 12),
                    decoration: BoxDecoration(
                        color: line, borderRadius: BorderRadius.circular(2)),
                  ),
                ),
                Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(
                    child: Text(item.titleVi,
                        style: const TextStyle(
                            color: ink, fontSize: 18, height: 1.3)),
                  ),
                  IconButton(
                    tooltip: _liked ? 'Bỏ thích' : 'Thích',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(_liked ? Icons.favorite : Icons.favorite_border,
                        color: _liked ? const Color(0xFFE0604F) : muted),
                    onPressed: _toggleLike,
                  ),
                  IconButton(
                    tooltip: 'Lưu vào bộ sưu tập',
                    visualDensity: VisualDensity.compact,
                    icon: Icon(
                        _saved ? Icons.bookmark : Icons.bookmark_border,
                        color: _saved ? accent : muted),
                    onPressed: _saveToCollection,
                  ),
                ]),
                const SizedBox(height: 4),
                Text(item.meta,
                    style: const TextStyle(color: accent, fontSize: 12.5)),
                const SizedBox(height: 10),
                Text(item.desc,
                    style: const TextStyle(
                        color: muted, fontSize: 15, height: 1.6)),
                if (item.context case final c?) ..._contextSection(context, c),
                const SizedBox(height: 12),
                Text(
                    item.credit.isNotEmpty
                        ? item.credit
                        : 'Nguồn: The Met (CC0)',
                    style: const TextStyle(
                        color: Color(0xFF7C7266), fontSize: 11)),
              ],
            ),
          ),
        ),
      ]);
    });
  }
}

/// Mục "Được dùng thế nào" trong thẻ mô tả: tranh lăng mộ (chạm để phóng to) + lời giải thích.
List<Widget> _contextSection(BuildContext context, UseContext c) => [
      const SizedBox(height: 20),
      const Text('ĐƯỢC DÙNG THẾ NÀO',
          style: TextStyle(color: accent, fontSize: 11, letterSpacing: 1.5)),
      const SizedBox(height: 10),
      GestureDetector(
        onTap: () => _Zoom.open(context, c.image, c.hires),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Hero(
            tag: c.hires,
            child: CachedNetworkImage(
              imageUrl: c.image,
              fit: BoxFit.cover,
              placeholder: (_, __) => const SizedBox(height: 160),
              errorWidget: (_, __, ___) => const Padding(
                padding: EdgeInsets.all(16),
                child: Text('Không tải được tranh · chạm để thử ảnh gốc',
                    style: TextStyle(color: muted, fontSize: 12)),
              ),
            ),
          ),
        ),
      ),
      const SizedBox(height: 10),
      Text(c.captionVi,
          style: const TextStyle(color: muted, fontSize: 14.5, height: 1.6)),
      const SizedBox(height: 6),
      Text(c.credit,
          style: const TextStyle(color: Color(0xFF7C7266), fontSize: 11)),
    ];

/// Xem ảnh lớn: chụm để zoom, chạm đúp để phóng/thu, vuốt xuống (khi chưa zoom) hoặc chạm để đóng.
class _Zoom extends StatefulWidget {
  final String image; // bản nhẹ đã có trong cache, hiện trong lúc tải ảnh gốc
  final String hires;
  const _Zoom({required this.image, required this.hires});

  static void open(BuildContext context, String image, String hires) =>
      Navigator.of(context).push(PageRouteBuilder(
        opaque: false,
        pageBuilder: (_, __, ___) => _Zoom(image: image, hires: hires),
        transitionsBuilder: (_, anim, __, child) =>
            FadeTransition(opacity: anim, child: child),
      ));

  @override
  State<_Zoom> createState() => _ZoomState();
}

class _ZoomState extends State<_Zoom> {
  final _tc = TransformationController();
  Offset _tapAt = Offset.zero;
  double _dragY = 0; // độ lệch dọc khi vuốt để đóng

  bool get _zoomed => _tc.value.getMaxScaleOnAxis() > 1.01;

  @override
  void initState() {
    super.initState();
    // xem ảnh lớn: ẩn thanh trạng thái/điều hướng, vuốt từ mép để hiện tạm
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  void _toggleZoom() {
    setState(() {
      if (_zoomed) {
        _tc.value = Matrix4.identity();
      } else {
        const s = 2.5;
        // phóng quanh điểm vừa chạm
        _tc.value = Matrix4.identity()
          ..translateByDouble(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0, 1)
          ..scaleByDouble(s, s, 1, 1);
      }
    });
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    _tc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final fade = (1 - _dragY.abs() / 400).clamp(0.3, 1.0);
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      onDoubleTapDown: (d) => _tapAt = d.localPosition,
      onDoubleTap: _toggleZoom,
      child: Container(
        color: Colors.black.withValues(alpha: 0.95 * fade),
        child: InteractiveViewer(
          transformationController: _tc,
          maxScale: 5,
          // Khi chưa zoom, kéo 1 ngón không làm ảnh dịch được → dùng nó để vuốt đóng.
          onInteractionUpdate: (d) {
            if (!_zoomed && d.pointerCount == 1) {
              setState(() => _dragY += d.focalPointDelta.dy);
            }
          },
          onInteractionEnd: (d) {
            if (!_zoomed &&
                (_dragY.abs() > 120 ||
                    d.velocity.pixelsPerSecond.dy.abs() > 900)) {
              Navigator.of(context).pop();
            } else {
              setState(() => _dragY = 0);
            }
          },
          child: Center(
            child: Transform.translate(
              offset: Offset(0, _dragY),
              child: Hero(
                tag: widget.hires,
                child: CachedNetworkImage(
                  imageUrl: widget.hires,
                  fit: BoxFit.contain,
                  // ảnh lướt đã có trong cache → hiện ngay trong lúc tải bản gốc
                  placeholder: (_, __) => CachedNetworkImage(
                      imageUrl: widget.image, fit: BoxFit.contain),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
