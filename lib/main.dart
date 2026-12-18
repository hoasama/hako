import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:device_preview/device_preview.dart';
import 'package:flutter/foundation.dart' show kReleaseMode;
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'data/prefs.dart';
import 'screens/main_shell.dart';
import 'screens/gallery_screen.dart';
import 'screens/tour_screen.dart';
import 'screens/collection_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Prefs.init();
  // status bar trong suốt + nội dung vẽ tràn lên trên (edge-to-edge), SafeArea lo phần chữ
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.transparent,
  ));
  runApp(DevicePreview(
    enabled: !kReleaseMode, // xem app trên nhiều máy; tắt hẳn ở release
    builder: (_) => const HakoApp(),
  ));
}

final _router = GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, __) => const MainShell()),
    GoRoute(
      path: '/gallery/:id',
      builder: (_, state) => GalleryScreen(
        galleryId: state.pathParameters['id']!,
        initialPage: int.tryParse(state.uri.queryParameters['page'] ?? ''),
      ),
    ),
    GoRoute(
      path: '/collection/:id',
      builder: (_, state) =>
          CollectionScreen(collectionId: state.pathParameters['id']!),
    ),
    GoRoute(
      path: '/tour/:id',
      builder: (_, state) => TourScreen(
        tourId: state.pathParameters['id']!,
        initialStep: int.tryParse(state.uri.queryParameters['step'] ?? ''),
      ),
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
      locale: DevicePreview.locale(context),
      builder: DevicePreview.appBuilder,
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
