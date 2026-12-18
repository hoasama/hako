import 'dart:convert';
import 'prefs.dart';

/// 1 bộ sưu tập do người dùng đặt tên, chứa hiện vật (nhận diện bằng `Artifact.url`).
class ArtCollection {
  final String id;
  final String name;
  final List<String> items; // thứ tự thêm vào, mới nhất ở cuối

  const ArtCollection({required this.id, required this.name, required this.items});

  factory ArtCollection.fromJson(Map<String, dynamic> j) => ArtCollection(
        id: j['id'] as String,
        name: j['name'] as String? ?? '',
        items: List<String>.from(j['items'] as List? ?? const []),
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'items': items};

  ArtCollection copyWith({String? name, List<String>? items}) =>
      ArtCollection(id: id, name: name ?? this.name, items: items ?? this.items);
}

/// Lưu bộ sưu tập trên máy (SharedPreferences) → xem được cả khi mất mạng.
/// Dữ liệu hiện vật lấy từ cache JSON của GalleryRepo; ảnh được tải sẵn khi thêm vào bộ sưu tập.
class Collections {
  static const maxNameLength = 40;

  static List<ArtCollection> all() {
    final raw = Prefs.collectionsJson;
    if (raw == null || raw.isEmpty) return [];
    try {
      return (jsonDecode(raw) as List)
          .map((e) => ArtCollection.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return []; // dữ liệu hỏng thì coi như chưa có, không làm sập tab
    }
  }

  static void _save(List<ArtCollection> list) =>
      Prefs.setCollectionsJson(jsonEncode(list.map((c) => c.toJson()).toList()));

  static ArtCollection? byId(String id) {
    for (final c in all()) {
      if (c.id == id) return c;
    }
    return null;
  }

  /// Tên đã gọn khoảng trắng và cắt độ dài; rỗng = không hợp lệ.
  static String cleanName(String name) {
    final s = name.trim().replaceAll(RegExp(r'\s+'), ' ');
    return s.length > maxNameLength ? s.substring(0, maxNameLength) : s;
  }

  /// Tạo bộ sưu tập mới (tuỳ chọn thêm sẵn 1 hiện vật). Trả về null nếu tên rỗng.
  static ArtCollection? create(String name, {String? firstItem}) {
    final clean = cleanName(name);
    if (clean.isEmpty) return null;
    final list = all();
    var id = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
    while (list.any((c) => c.id == id)) {
      id = '${id}x';
    }
    final c = ArtCollection(
        id: id, name: clean, items: [if (firstItem != null) firstItem]);
    _save([...list, c]);
    return c;
  }

  static void rename(String id, String name) {
    final clean = cleanName(name);
    if (clean.isEmpty) return;
    _save([for (final c in all()) c.id == id ? c.copyWith(name: clean) : c]);
  }

  static void delete(String id) => _save(all().where((c) => c.id != id).toList());

  /// Thêm/bỏ hiện vật khỏi 1 bộ sưu tập, trả về trạng thái mới (true = đang có trong bộ).
  static bool toggle(String id, String url) {
    final list = all();
    final i = list.indexWhere((c) => c.id == id);
    if (i < 0) return false;
    final c = list[i];
    final has = !c.items.contains(url);
    list[i] = c.copyWith(
        items: has ? [...c.items, url] : c.items.where((u) => u != url).toList());
    _save(list);
    return has;
  }

  static void remove(String id, String url) {
    if (byId(id)?.items.contains(url) ?? false) toggle(id, url);
  }

  /// Id các bộ sưu tập đang chứa hiện vật này.
  static Set<String> containing(String url) =>
      {for (final c in all()) if (c.items.contains(url)) c.id};
}
