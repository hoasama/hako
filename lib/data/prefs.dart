import 'package:shared_preferences/shared_preferences.dart';

/// Dữ liệu riêng của người dùng, lưu trên máy: hiện vật đã thích, đã xem, trang đang dừng.
/// Hiện vật được nhận diện bằng `Artifact.url` (trang gốc, không trùng nhau).
class Prefs {
  static late SharedPreferences _p;

  static Future<void> init() async => _p = await SharedPreferences.getInstance();

  static Set<String> get likes => (_p.getStringList('likes') ?? const []).toSet();

  static bool isLiked(String key) => likes.contains(key);

  /// Đổi trạng thái thích, trả về trạng thái mới.
  static bool toggleLike(String key) {
    final s = likes;
    final liked = s.add(key) || !s.remove(key);
    _p.setStringList('likes', s.toList());
    return liked;
  }

  static Set<String> seen(String galleryId) =>
      (_p.getStringList('seen/$galleryId') ?? const []).toSet();

  static void markSeen(String galleryId, String key) {
    final s = seen(galleryId);
    if (s.add(key)) _p.setStringList('seen/$galleryId', s.toList());
  }

  static int lastPage(String galleryId) => _p.getInt('page/$galleryId') ?? 0;

  static void setLastPage(String galleryId, int page) => _p.setInt('page/$galleryId', page);

  /// Phòng mở gần nhất, để Home gợi ý "Tiếp tục dạo".
  static String? get lastRoom => _p.getString('lastRoom');

  static void setLastRoom(String galleryId) => _p.setString('lastRoom', galleryId);

  /// Cache JSON tải từ xa, để lần sau mở nhanh và dùng được khi mất mạng.
  static String? cachedJson(String name) => _p.getString('json/$name');

  static void cacheJson(String name, String body) => _p.setString('json/$name', body);

  /// Bước đang dừng của tour (0 = trang mở đầu), để quay lại đi tiếp.
  static int tourStep(String tourId) => _p.getInt('tour/$tourId') ?? 0;

  static void setTourStep(String tourId, int step) => _p.setInt('tour/$tourId', step);

  /// Tour đã đi hết ít nhất 1 lần.
  static bool isTourDone(String tourId) => _p.getBool('tourDone/$tourId') ?? false;

  static void markTourDone(String tourId) => _p.setBool('tourDone/$tourId', true);

  /// Các bộ sưu tập người dùng tự đặt tên (JSON, xem data/collections.dart).
  static String? get collectionsJson => _p.getString('collections');

  static void setCollectionsJson(String body) => _p.setString('collections', body);
}
