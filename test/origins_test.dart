import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:hako_app/data/origins.dart';

/// Bảo vệ dữ liệu nguồn gốc trong origins.dart khỏi lỗi gõ sai / đổi tên hiện vật.
/// Đọc thẳng JSON asset gói sẵn (không qua mạng / Prefs).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('nguồn gốc khớp dữ liệu phòng thật', () async {
    final index =
        jsonDecode(await rootBundle.loadString('assets/galleries/index.json'));
    final realTitles = <String>{};

    for (final g in (index['galleries'] as List)) {
      final id = g['id'] as String;
      final raw =
          jsonDecode(await rootBundle.loadString(g['asset'] as String));
      for (final it in (raw['items'] as List)) {
        final title = it['title_vi'] as String;
        realTitles.add(title);
        // mọi hiện vật phải có nơi ra đời hợp lệ (phòng có default, mã có toạ độ)
        final code = originCode(id, title);
        expect(code, isNotNull, reason: 'Thiếu nguồn gốc: phòng $id · $title');
        expect(placeOf(code!), isNotNull,
            reason: 'Mã nơi "$code" không có trong bảng toạ độ');
      }
    }

    // mọi khoá ngoại lệ phải khớp một title thật (bắt lỗi gõ sai / đổi tên)
    for (final t in overrideTitles) {
      expect(realTitles.contains(t), isTrue,
          reason: 'Ngoại lệ không khớp hiện vật nào: "$t"');
    }
  });
}
