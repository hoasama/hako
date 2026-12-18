import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import '../data/gallery_repo.dart';
import '../data/prefs.dart';
import '../models/tour.dart';
import '../theme.dart';
import 'gallery_screen.dart' show ArtifactFrame;

/// Tour theo chủ đề: trang mở đầu → từng hiện vật theo thứ tự kể chuyện → trang kết.
/// Trang i (1..n) là hiện vật thứ i; trang 0 là mở đầu, trang n+1 là lời kết.
class TourScreen extends StatefulWidget {
  final String tourId;
  final int? initialStep; // null = bước đang dừng lần trước
  const TourScreen({super.key, required this.tourId, this.initialStep});

  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _TourScreenState extends State<TourScreen> {
  Tour? _tour;
  List<TourStop> _stops = const [];
  PageController? _controller;
  String? _error;
  int _page = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final tour = await GalleryRepo.tourById(widget.tourId);
      if (tour == null) {
        if (mounted) {
          setState(() => _error = 'Không tìm thấy tour "${widget.tourId}"');
        }
        return;
      }
      final stops = await GalleryRepo.loadTourStops(tour);
      if (!mounted) return;
      if (stops.isEmpty) {
        setState(() => _error = 'Tour này chưa có hiện vật nào xem được');
        return;
      }
      // đã đi hết lần trước → mở lại từ đầu thay vì kẹt ở trang kết
      var page = widget.initialStep ?? Prefs.tourStep(tour.id);
      if (page > stops.length) page = 0;
      _page = page.clamp(0, stops.length);
      _controller = PageController(initialPage: _page);
      _markSeen(stops);
      setState(() {
        _tour = tour;
        _stops = stops;
      });
    } catch (e) {
      if (mounted) setState(() => _error = '$e');
    }
  }

  void _markSeen(List<TourStop> stops) {
    if (_page >= 1 && _page <= stops.length) {
      final s = stops[_page - 1];
      Prefs.markSeen(s.room.id, s.item.url); // tính luôn vào "đã xem" của phòng
    }
  }

  void _onPage(int p) {
    HapticFeedback.selectionClick();
    setState(() => _page = p);
    // đi hết tour thì lưu 0 để lần sau bắt đầu lại; Home hiện "Đã đi hết"
    Prefs.setTourStep(_tour!.id, p > _stops.length ? 0 : p);
    if (p > _stops.length) Prefs.markTourDone(_tour!.id);
    _markSeen(_stops);
  }

  // nhảy xa (vd. "Đi lại từ đầu") thì nhảy thẳng, không cuộn lướt qua từng bước
  // (mỗi trang lướt qua sẽ rung, tải ảnh và ghi tiến độ)
  void _go(int p) => (p - _page).abs() > 1
      ? _controller!.jumpToPage(p)
      : _controller!.animateToPage(p,
          duration: const Duration(milliseconds: 320),
          curve: Curves.easeOutCubic);

  void _close() => context.canPop() ? context.pop() : context.go('/');

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tour = _tour;
    if (_error != null || tour == null || _controller == null) {
      return Scaffold(
        appBar: AppBar(
            backgroundColor: wall,
            leading: IconButton(
                icon: const Icon(Icons.arrow_back, color: ink),
                onPressed: _close)),
        body: Center(
          child: _error == null
              ? const CircularProgressIndicator(color: accent)
              : Padding(
                  padding: const EdgeInsets.all(32),
                  child: Text(_error!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: muted)),
                ),
        ),
      );
    }
    final n = _stops.length;
    final onStop = _page >= 1 && _page <= n;
    final stop = onStop ? _stops[_page - 1] : null;
    return Scaffold(
      body: Column(children: [
        SafeArea(
          bottom: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 8, 0),
            child: Row(children: [
              IconButton(
                  icon: const Icon(Icons.close, color: ink),
                  tooltip: 'Thoát tour',
                  onPressed: _close),
              Expanded(
                child: Text(tour.titleVi,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: ink, fontSize: 16)),
              ),
              if (stop != null)
                IconButton(
                  icon: const Icon(Icons.meeting_room_outlined, color: muted),
                  tooltip: 'Xem trong phòng ${stop.room.titleVi}',
                  onPressed: () => context
                      .push('/gallery/${stop.room.id}?page=${stop.page}'),
                ),
            ]),
          ),
        ),
        TourProgressBar(step: _page.clamp(0, n), total: n),
        Expanded(
          // thanh tiêu đề phía trên đã chừa status bar → bỏ đệm trên, kẻo SafeArea
          // trong ArtifactFrame cộng thêm lần nữa
          child: MediaQuery.removePadding(
            context: context,
            removeTop: true,
            child: PageView.builder(
              controller: _controller,
              onPageChanged: _onPage,
              itemCount: n + 2,
              itemBuilder: (_, i) {
                if (i == 0) {
                  return _TourCover(
                      title: tour.titleVi,
                      subtitle: tour.subtitleVi,
                      body: tour.introVi,
                      footer: '$n điểm dừng',
                      action: 'Bắt đầu',
                      onAction: () => _go(1));
                }
                if (i == n + 1) {
                  return _TourCover(
                      title: 'Hoàn thành tour',
                      subtitle: tour.titleVi,
                      body: tour.outroVi,
                      footer: 'Đã đi qua $n/$n hiện vật',
                      action: 'Đi lại từ đầu',
                      onAction: () => _go(0),
                      secondary: 'Xong',
                      onSecondary: _close);
                }
                // ảnh ngay dưới thanh tiến độ, không có thanh nổi đè lên
                return ArtifactFrame(item: _stops[i - 1].item, topInset: 8);
              },
            ),
          ),
        ),
        if (stop != null)
          TourControls(
            bridgeVi: stop.bridgeVi,
            isFirst: _page == 1,
            isLast: _page == n,
            onPrev: () => _go(_page - 1),
            onNext: () => _go(_page + 1),
          ),
      ]),
    );
  }
}

/// Thanh tiến độ "3/8" của tour. step = 0 ở trang mở đầu.
class TourProgressBar extends StatelessWidget {
  final int step;
  final int total;
  const TourProgressBar({super.key, required this.step, required this.total});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
      child: Row(children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(3),
            child: LinearProgressIndicator(
              value: total == 0 ? 0 : step / total,
              minHeight: 5,
              color: accent,
              backgroundColor: line,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text('$step/$total',
            style: const TextStyle(color: muted, fontSize: 13)),
      ]),
    );
  }
}

/// Đáy màn tour: đoạn dẫn sang hiện vật sau + nút Trước / Tiếp theo.
class TourControls extends StatelessWidget {
  final String bridgeVi;
  final bool isFirst;
  final bool isLast;
  final VoidCallback onPrev;
  final VoidCallback onNext;
  const TourControls({
    super.key,
    required this.bridgeVi,
    required this.isFirst,
    required this.isLast,
    required this.onPrev,
    required this.onNext,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: wall,
        border: Border(top: BorderSide(color: line)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 16, 10),
          child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (bridgeVi.isNotEmpty) ...[
                  Text(bridgeVi,
                      style: const TextStyle(
                          color: ink,
                          fontSize: 14,
                          height: 1.5,
                          fontStyle: FontStyle.italic)),
                  const SizedBox(height: 10),
                ],
                Row(children: [
                  TextButton.icon(
                    onPressed: isFirst ? null : onPrev,
                    style: TextButton.styleFrom(foregroundColor: muted),
                    icon: const Icon(Icons.chevron_left),
                    label: const Text('Trước'),
                  ),
                  const Spacer(),
                  FilledButton.icon(
                    onPressed: onNext,
                    style: FilledButton.styleFrom(
                        backgroundColor: accent, foregroundColor: wall),
                    iconAlignment: IconAlignment.end,
                    icon: Icon(
                        isLast ? Icons.flag_outlined : Icons.arrow_forward),
                    label: Text(isLast ? 'Hoàn thành' : 'Tiếp theo'),
                  ),
                ]),
              ]),
        ),
      ),
    );
  }
}

/// Trang mở đầu / kết thúc tour.
class _TourCover extends StatelessWidget {
  final String title;
  final String subtitle;
  final String body;
  final String footer;
  final String action;
  final VoidCallback onAction;
  final String? secondary;
  final VoidCallback? onSecondary;
  const _TourCover({
    required this.title,
    required this.subtitle,
    required this.body,
    required this.footer,
    required this.action,
    required this.onAction,
    this.secondary,
    this.onSecondary,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(28, 24, 28, 32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text('TOUR THEO CHỦ ĐỀ',
              style: TextStyle(color: accent, fontSize: 11, letterSpacing: 2)),
          const SizedBox(height: 14),
          Text(title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  color: ink, fontSize: 28, fontWeight: FontWeight.w600)),
          const SizedBox(height: 8),
          Text(subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(color: accent, fontSize: 14)),
          const SizedBox(height: 16),
          Text(body,
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted, fontSize: 15, height: 1.7)),
          const SizedBox(height: 18),
          Text(footer, style: const TextStyle(color: muted, fontSize: 13)),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: onAction,
            style: FilledButton.styleFrom(
                backgroundColor: accent,
                foregroundColor: wall,
                padding:
                    const EdgeInsets.symmetric(horizontal: 28, vertical: 14)),
            child: Text(action),
          ),
          if (secondary != null) ...[
            const SizedBox(height: 8),
            TextButton(
                onPressed: onSecondary,
                style: TextButton.styleFrom(foregroundColor: muted),
                child: Text(secondary!)),
          ],
        ]),
      ),
    );
  }
}
