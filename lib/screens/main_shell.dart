import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import '../theme.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'favorites_screen.dart';
import 'map_screen.dart';

/// Khung chính: thanh điều hướng dưới giữ 3 mục — Phòng / Tìm / Đã thích.
class MainShell extends StatefulWidget {
  const MainShell({super.key});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _i = 0;
  Key _favKey = UniqueKey(); // đổi để tải lại bộ sưu tập khi mở tab (cập nhật ♥ mới)
  bool _barShown = true; // kiểu Instagram: cuộn xuống ẩn pill, cuộn lên hiện lại

  void _select(int i) => setState(() {
        if (i == 2) _favKey = UniqueKey();
        _i = i;
      });

  bool _onScroll(UserScrollNotification n) {
    if (n.direction == ScrollDirection.reverse && _barShown) {
      setState(() => _barShown = false);
    } else if (n.direction == ScrollDirection.forward && !_barShown) {
      setState(() => _barShown = true);
    }
    return false;
  }

  // 1 nút trong pill tự dựng (thay NavigationBar để không dính SafeArea của PWA).
  Widget _navIcon(IconData icon, IconData selIcon, int i) {
    final sel = _i == i;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _select(i),
      child: Container(
        width: 48,
        height: 34,
        alignment: Alignment.center,
        decoration: sel
            ? BoxDecoration(
                color: accent.withValues(alpha: 0.22),
                borderRadius: BorderRadius.circular(17))
            : null,
        child: Icon(sel ? selIcon : icon, color: ink, size: 24),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // iOS 26 PWA standalone báo 0 qua MediaQuery.viewPadding → đọc thẳng từ View (đúng 34px)
    // để pill nằm TRÊN thanh home-indicator, không bị nó che icon.
    final view = View.of(context);
    final safeBottom = view.viewPadding.bottom / view.devicePixelRatio;
    return Scaffold(
      extendBody: true, // nội dung cuộn xuống dưới pill nổi → không còn dải nền đặc chiếm chỗ
      body: NotificationListener<UserScrollNotification>(
        onNotification: _onScroll,
        child: IndexedStack(index: _i, children: [
          const HomeScreen(),
          const SearchScreen(),
          KeyedSubtree(key: _favKey, child: const FavoritesScreen()),
          const MapScreen(),
        ]),
      ),
      // pill nổi nhỏ gọn, sát đáy kiểu Instagram
      bottomNavigationBar: Padding(
          // pill gần mép dưới kiểu Instagram: icon ở giữa 56px vẫn cách đáy ~44px nên không bị home-indicator che
          padding: EdgeInsets.only(bottom: safeBottom > 0 ? 16 : 8),
          // Row căn giữa ngang mà KHÔNG giãn dọc (Center sẽ lấp hết chiều cao, đẩy body ra)
          child: AnimatedScale(
            scale: _barShown ? 1.0 : 0.85, // cuộn xuống thu nhỏ, cuộn lên to lại (không ẩn hẳn)
            alignment: Alignment.bottomCenter,
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOut,
            child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                width: 300,
                height: 56, // pill tự dựng, cao cố định — không dùng NavigationBar nên không dính safe-area PWA
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: line),
                    boxShadow: const [
                      BoxShadow(color: Colors.black38, blurRadius: 20, offset: Offset(0, 6)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    // kính mờ: làm mờ + phủ màu bán trong suốt → nội dung sau pill hiện lờ mờ (kiểu Instagram)
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                      child: ColoredBox(
                        color: card.withValues(alpha: 0.55),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            _navIcon(Icons.museum_outlined, Icons.museum, 0),
                            _navIcon(Icons.search, Icons.search, 1),
                            _navIcon(Icons.favorite_border, Icons.favorite, 2),
                            _navIcon(Icons.public_outlined, Icons.public, 3),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
    );
  }
}
