import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'prefs.dart';
import '../models/gallery.dart';

/// Đọc dữ liệu phòng từ repo hako-data (qua jsDelivr): sửa JSON trên repo là cập nhật,
/// không cần build lại app. Mất mạng thì dùng cache, chưa có cache thì dùng asset gói sẵn.
class GalleryRepo {
  static const _base = 'https://cdn.jsdelivr.net/gh/hoasama/hako-data@main/';

  static Future<String> _load(String assetPath) async {
    final name = assetPath.split('/').last; // index.json, ancient-egypt.json...
    // jsDelivr bảo trình duyệt cache 7 ngày; đổi query mỗi giờ để cập nhật hiện trong ~1h mà vẫn cache trong giờ.
    // shortcut: trễ tối đa ~1h. Cần tức thì thì giảm mẫu số, hoặc purge.jsdelivr.net sau khi sửa.
    final bust = DateTime.now().millisecondsSinceEpoch ~/ 3600000;
    try {
      final res = await http
          .get(Uri.parse('$_base$name?t=$bust'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes); // tránh hỏng dấu tiếng Việt
        Prefs.cacheJson(name, body);
        return body;
      }
    } catch (_) {
      // mất mạng / lỗi → rơi xuống cache rồi asset
    }
    return Prefs.cachedJson(name) ?? await rootBundle.loadString(assetPath);
  }

  static Future<List<GalleryInfo>> loadIndex() async {
    final raw = await _load('assets/galleries/index.json');
    final list = (jsonDecode(raw)['galleries'] as List);
    return list.map((e) => GalleryInfo.fromJson(e as Map<String, dynamic>)).toList();
  }

  static Future<GalleryInfo?> infoById(String id) async {
    final all = await loadIndex();
    for (final g in all) {
      if (g.id == id) return g;
    }
    return null;
  }

  static Future<Gallery> loadGallery(String assetPath) async {
    final raw = await _load(assetPath);
    return Gallery.fromJson(jsonDecode(raw));
  }

  /// Mọi hiện vật từ các phòng đã mở, kèm phòng chứa và số trang (trang 0 là intro).
  static Future<List<({GalleryInfo room, Artifact item, int page})>>
      allArtifacts() async {
    final out = <({GalleryInfo room, Artifact item, int page})>[];
    for (final r
        in (await loadIndex()).where((r) => !r.locked && r.asset.isNotEmpty)) {
      final items = (await loadGallery(r.asset)).items;
      for (var i = 0; i < items.length; i++) {
        out.add((room: r, item: items[i], page: i + 1));
      }
    }
    return out;
  }
}
