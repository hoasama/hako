import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollDirection;
import '../theme.dart';
import 'home_screen.dart';
import 'search_screen.dart';
import 'favorites_screen.dart';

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
        ]),
      ),
      // pill nổi nhỏ gọn, sát đáy kiểu Instagram
      bottomNavigationBar: Padding(
          // chừa đủ vùng home-indicator (34px standalone) để pill không bị che; tab thường ~8px
          padding: EdgeInsets.only(bottom: safeBottom < 8 ? 8 : safeBottom),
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
                width: 250,
                height: 56, // khóa cứng: PWA standalone không cộng safe-area làm pill phình cao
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
                  // NavigationBar tự cộng safe-area đáy vào chiều cao → bỏ đi để pill đúng 56px
                  child: MediaQuery.removePadding(
                    context: context,
                    removeBottom: true,
                    child: NavigationBar(
                    backgroundColor: card,
                    elevation: 0,
                    height: 56,
                    labelBehavior: NavigationDestinationLabelBehavior.alwaysHide,
                    indicatorColor: accent.withValues(alpha: 0.22),
                    selectedIndex: _i,
                    onDestinationSelected: _select,
                    destinations: const [
                  NavigationDestination(
                      icon: Icon(Icons.museum_outlined),
                      selectedIcon: Icon(Icons.museum),
                      label: 'Phòng'),
                  NavigationDestination(icon: Icon(Icons.search), label: 'Tìm'),
                      NavigationDestination(
                          icon: Icon(Icons.favorite_border),
                          selectedIcon: Icon(Icons.favorite),
                          label: 'Đã thích'),
                    ],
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
