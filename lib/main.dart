import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'screens/home_screen.dart';
import 'screens/gallery_screen.dart';
import 'theme.dart';

void main() => runApp(const HakoApp());

final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, __) => const HomeScreen()),
    GoRoute(
      path: '/gallery/:id',
      builder: (_, state) =>
          GalleryScreen(galleryId: state.pathParameters['id']!),
    ),
  ],
);

// Cho phép kéo PageView bằng chuột/trackpad (web + desktop), không chỉ cảm ứng.
class _AppScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
      };
}

class HakoApp extends StatelessWidget {
  const HakoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Hako',
      debugShowCheckedModeBanner: false,
      scrollBehavior: _AppScrollBehavior(),
      routerConfig: _router,
      theme: ThemeData(
        scaffoldBackgroundColor: wall,
        fontFamily: 'Georgia',
        colorScheme: const ColorScheme.dark(surface: wall, primary: accent),
      ),
    );
  }
}
