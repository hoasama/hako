import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../data/gallery_repo.dart';
import '../models/gallery.dart';
import '../theme.dart';

/// Màn "đi dọc phòng": nạp phòng theo id rồi hiển thị PageView.
class GalleryScreen extends StatefulWidget {
  final String galleryId;
  const GalleryScreen({super.key, required this.galleryId});

  @override
  State<GalleryScreen> createState() => _GalleryScreenState();
}

class _GalleryScreenState extends State<GalleryScreen> {
  final _controller = PageController();
  Gallery? _gallery;
  String? _error;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _load();
    _controller.addListener(() {
      final p = _controller.page?.round() ?? 0;
      if (p != _page) setState(() => _page = p);
    });
  }

  Future<void> _load() async {
    try {
      final info = await GalleryRepo.infoById(widget.galleryId);
      if (info == null || info.asset.isEmpty) {
        setState(() => _error = 'Không tìm thấy phòng "${widget.galleryId}"');
        return;
      }
      final g = await GalleryRepo.loadGallery(info.asset);
      setState(() => _gallery = g);
    } catch (e) {
      setState(() => _error = '$e');
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final g = _gallery;
    Widget body;
    if (_error != null) {
      body = Center(child: Text(_error!, textAlign: TextAlign.center,
          style: const TextStyle(color: muted)));
    } else if (g == null) {
      body = const Center(child: CircularProgressIndicator(color: accent));
    } else {
      final total = g.items.length + 1; // +1 trang intro
      body = Stack(children: [
        PageView.builder(
          controller: _controller,
          itemCount: total,
          itemBuilder: (_, i) =>
              i == 0 ? _IntroFrame(gallery: g) : _ArtifactFrame(item: g.items[i - 1]),
        ),
        _TopBar(gallery: g, page: _page),
        _Dots(count: total, active: _page),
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
            onPressed: () => Navigator.of(context).pop(),
          ),
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(gallery.titleVi, style: const TextStyle(color: ink, fontSize: 18)),
            Text(gallery.titleEn.toUpperCase(),
                style: const TextStyle(color: muted, fontSize: 10, letterSpacing: 1.2)),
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
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(gallery.source.toUpperCase(),
              textAlign: TextAlign.center,
              style: const TextStyle(color: accent, fontSize: 11, letterSpacing: 2)),
          const SizedBox(height: 16),
          Text(gallery.titleVi,
              textAlign: TextAlign.center,
              style: const TextStyle(color: ink, fontSize: 30, fontWeight: FontWeight.w600)),
          const SizedBox(height: 14),
          Text(gallery.introVi,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 15, height: 1.7)),
          const SizedBox(height: 26),
          const Text('Vuốt sang ngang để đi dọc phòng →',
              style: TextStyle(color: accent, fontSize: 13)),
        ]),
      ),
    );
  }
}

class _ArtifactFrame extends StatelessWidget {
  final Artifact item;
  const _ArtifactFrame({required this.item});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 72, 20, 24),
        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
          Flexible(
            child: GestureDetector(
              onTap: () => Navigator.of(context).push(PageRouteBuilder(
                opaque: false,
                pageBuilder: (_, __, ___) => _Zoom(url: item.hires),
              )),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.black,
                  border: Border.all(color: line),
                  boxShadow: const [
                    BoxShadow(color: Colors.black54, blurRadius: 30, offset: Offset(0, 10))
                  ],
                ),
                child: CachedNetworkImage(
                  imageUrl: item.image,
                  fit: BoxFit.contain,
                  placeholder: (_, __) => const SizedBox(
                      height: 200,
                      child: Center(child: CircularProgressIndicator(color: accent))),
                  errorWidget: (_, __, ___) => const Padding(
                      padding: EdgeInsets.all(40),
                      child: Icon(Icons.image_not_supported, color: muted)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            constraints: const BoxConstraints(maxWidth: 520),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: card,
              border: Border.all(color: line),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.titleVi, style: const TextStyle(color: ink, fontSize: 18, height: 1.3)),
              const SizedBox(height: 4),
              Text(item.meta, style: const TextStyle(color: accent, fontSize: 12.5)),
              const SizedBox(height: 8),
              Text(item.desc, style: const TextStyle(color: muted, fontSize: 14, height: 1.6)),
              const SizedBox(height: 10),
              Text(item.credit.isNotEmpty ? item.credit : 'Nguồn: The Met (CC0)',
                  style: const TextStyle(color: Color(0xFF7C7266), fontSize: 11)),
            ]),
          ),
        ]),
      ),
    );
  }
}

class _Zoom extends StatelessWidget {
  final String url;
  const _Zoom({required this.url});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => Navigator.of(context).pop(),
      child: Container(
        color: Colors.black.withValues(alpha: 0.95),
        child: InteractiveViewer(
          maxScale: 5,
          child: Center(child: CachedNetworkImage(imageUrl: url, fit: BoxFit.contain)),
        ),
      ),
    );
  }
}

class _Dots extends StatelessWidget {
  final int count, active;
  const _Dots({required this.count, required this.active});

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.bottomCenter,
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            for (int i = 0; i < count; i++)
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: i == active ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: i == active ? accent : const Color(0xFF5A5048),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}
