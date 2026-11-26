import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import '../models/gallery.dart';

/// Đọc dữ liệu phòng từ asset (chưa có backend).
class GalleryRepo {
  static Future<List<GalleryInfo>> loadIndex() async {
    final raw = await rootBundle.loadString('assets/galleries/index.json');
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
    final raw = await rootBundle.loadString(assetPath);
    return Gallery.fromJson(jsonDecode(raw));
  }
}
