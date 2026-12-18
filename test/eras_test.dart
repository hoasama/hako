import 'dart:convert';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:hako_app/data/eras.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('đọc niên đại từ meta', () {
    void expectDate(String meta, int from, int to, [String? label]) {
      final d = dateOf(meta);
      expect(d, isNotNull, reason: meta);
      expect((d!.from, d.to), (from, to), reason: meta);
      if (label != null) expect(d.label, label, reason: meta);
    }

    expectDate('Da · ~1981–1550 TCN · Trung Vương quốc', -1981, -1550, '~1981–1550 TCN');
    // "Vương triều 12" không phải năm
    expectDate('Gốm men faience · Trung Vương quốc, Vương triều 12 · khoảng 1961–1878 TCN',
        -1961, -1878, '~1961–1878 TCN');
    expectDate('Sa thạch · Nubia · hoàn thành khoảng năm 10 TCN, thời hoàng đế Augustus',
        -10, -10, '~10 TCN');
    expectDate('Vải bồi thạch cao (cartonnage) · thời La Mã · khoảng năm 60–70', 60, 70);
    expectDate('Gốm đỏ vẽ màu · thời đồ đá mới · khoảng 5.000–7.000 năm trước',
        -5000, -3000);
    // "số 262" không phải năm
    expectDate('Sứ trắng · triều Joseon (Hàn Quốc), thế kỷ 17–18 · Bảo vật Quốc gia số 262',
        1601, 1800, 'thế kỷ 17–18');
    expectDate('Sứ Nhữ diêu · Bắc Tống · cuối thế kỷ 11 – đầu thế kỷ 12', 1067, 1133);
    expectDate('Lưỡi thế kỷ 16, bao kiếm giữa thế kỷ 19 · Nhật Bản', 1501, 1600);
    expectDate('Gốm Từ Châu · Bắc Tống · Bảo tàng Thượng Hải', 960, 1127, 'Bắc Tống (960–1127)');
    expectDate('Gốm Quân diêu · nhà Kim – nhà Nguyên · Bắc Trung Quốc', 1115, 1368,
        'nhà Kim – nhà Nguyên (1115–1368)');
    expectDate('Sứ men phấn thái · nhà Thanh, 1736–1795', 1736, 1795);
    expectDate('Claude Monet · sơn dầu · 1872', 1872, 1872, '1872');
    expect(dateOf('Sơn dầu trên toan'), isNull);
  });

  test('chia thời kỳ', () {
    expect(eraIndexOf(-3500), 0);
    expect(eraIndexOf(-1981), 1);
    expect(eraIndexOf(-10), 2);
    expect(eraIndexOf(1067), 3);
    expect(eraIndexOf(1503), 4);
    expect(eraIndexOf(1669), 5);
    expect(eraIndexOf(1872), 6);
    expect(eraIndexOf(1910), 7);
  });

  test('xếp theo niên đại, tách hiện vật không có năm', () {
    final r = sortByDate(['1910', '~1981 TCN', 'không rõ', 'thế kỷ 12'], (s) => s);
    expect(r.dated.map((e) => e.$1), ['~1981 TCN', 'thế kỷ 12', '1910']);
    expect(r.undated, ['không rõ']);
  });

  // Đọc thẳng JSON asset gói sẵn: mọi hiện vật hiện có phải lên được dòng thời gian.
  test('mọi hiện vật thật đều đọc được niên đại', () async {
    final index =
        jsonDecode(await rootBundle.loadString('assets/galleries/index.json'));
    var n = 0;
    for (final g in (index['galleries'] as List)) {
      if (g['locked'] == true || (g['asset'] ?? '') == '') continue;
      final raw = jsonDecode(await rootBundle.loadString(g['asset'] as String));
      for (final it in (raw['items'] as List)) {
        final meta = it['meta'] as String;
        final d = dateOf(meta);
        expect(d, isNotNull, reason: 'Không đọc được năm: ${g['id']} · ${it['title_vi']} · $meta');
        expect(d!.from <= d.to, isTrue, reason: meta);
        expect(d.from, inInclusiveRange(-10000, 2030), reason: meta);
        n++;
      }
    }
    expect(n, greaterThan(100));
  });
}
