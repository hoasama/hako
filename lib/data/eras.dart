import 'dart:math' as math;

/// Niên đại của 1 hiện vật, đọc từ dòng `meta` (vd "Da · ~1981–1550 TCN · Trung Vương quốc").
/// JSON phòng chưa có field năm riêng nên đọc từ chữ. Năm âm = trước Công nguyên (TCN).
/// shortcut: đọc từ chữ meta; muốn chắc hơn thì thêm field `year_from`/`year_to` vào JSON hako-data.
class ArtifactDate {
  final int from;
  final int to;
  final String label; // ghi như nguồn: "~1981–1550 TCN", "thế kỷ 12", "Bắc Tống (960–1127)"
  const ArtifactDate(this.from, this.to, this.label);

  @override
  String toString() => '$label [$from..$to]';
}

// "cuối thế kỷ 11 – đầu thế kỷ 12", "thế kỷ 14–16", "giữa thế kỷ 16"
final _century = RegExp(
    r'(?:(đầu|giữa|cuối)\s+)?thế kỷ\s+(\d{1,2})(?:\s*[–-]\s*(?:(đầu|giữa|cuối)\s+)?(?:thế kỷ\s+)?(\d{1,2}))?',
    caseSensitive: false);

// "~1503–1519", "khoảng 1961–1878 TCN", "khoảng năm 60–70", "5.000–7.000 năm trước"
final _year = RegExp(
    r'(~\s*|khoảng\s+(?:năm\s+)?|năm\s+)?(\d{1,3}(?:\.\d{3})+|\d{1,4})(?:\s*[–-]\s*(\d{1,3}(?:\.\d{3})+|\d{1,4}))?(\s*TCN|\s*năm trước)?',
    caseSensitive: false);

// Số không phải năm: "Vương triều 12", "Bảo vật Quốc gia số 262"
final _notYear = RegExp(r'(?:Vương triều|số)\s+\d+', caseSensitive: false);

/// Meta chỉ ghi triều đại, không có năm (vd "Gốm Từ Châu · Bắc Tống") → dùng năm của triều đại.
const _dynasties = <String, (int, int)>{
  'nhà Đường': (618, 907),
  'Bắc Tống': (960, 1127),
  'Nam Tống': (1127, 1279),
  'nhà Kim': (1115, 1234),
  'nhà Nguyên': (1271, 1368),
  'nhà Minh': (1368, 1644),
  'nhà Thanh': (1644, 1912),
};

(int, int) _centuryPart(String? q, int c) {
  final s = (c - 1) * 100;
  return switch (q?.toLowerCase()) {
    'đầu' => (s + 1, s + 33),
    'giữa' => (s + 34, s + 66),
    'cuối' => (s + 67, s + 100),
    _ => (s + 1, s + 100),
  };
}

int _num(String s) => int.parse(s.replaceAll('.', ''));

/// Niên đại đọc được đầu tiên trong meta, hoặc null nếu meta không ghi.
ArtifactDate? dateOf(String meta) {
  final c = _century.firstMatch(meta);
  // che các số không phải năm (giữ nguyên độ dài để so vị trí với kết quả thế kỷ)
  var masked = meta.replaceAllMapped(_notYear, (m) => ' ' * m[0]!.length);
  masked = masked.replaceAllMapped(_century, (m) => ' ' * m[0]!.length);
  final y = _year.firstMatch(masked);

  if (c != null && (y == null || c.start < y.start)) {
    final c1 = int.parse(c[2]!);
    final from = _centuryPart(c[1], c1).$1;
    final to = c[4] == null
        ? _centuryPart(c[1], c1).$2
        : _centuryPart(c[3], int.parse(c[4]!)).$2;
    return ArtifactDate(from, to, c[0]!.trim());
  }

  if (y != null) {
    var a = _num(y[2]!);
    var b = y[3] == null ? a : _num(y[3]!);
    final suffix = y[4]?.trim().toLowerCase();
    if (suffix == 'tcn') {
      a = -a;
      b = -b;
    } else if (suffix == 'năm trước') {
      a = 2000 - a;
      b = 2000 - b;
    }
    final approx = (y[1] ?? '').trim().toLowerCase();
    final label = '${approx.startsWith('~') || approx.startsWith('khoảng') ? '~' : ''}'
        '${y[2]}${y[3] == null ? '' : '–${y[3]}'}'
        '${y[4] == null ? '' : ' ${y[4]!.trim()}'}';
    return ArtifactDate(math.min(a, b), math.max(a, b), label);
  }

  final found = _dynasties.keys
      .map((k) => (k, meta.indexOf(k)))
      .where((e) => e.$2 >= 0)
      .toList()
    ..sort((a, b) => a.$2.compareTo(b.$2));
  if (found.isEmpty) return null;
  final from = found.map((e) => _dynasties[e.$1]!.$1).reduce(math.min);
  final to = found.map((e) => _dynasties[e.$1]!.$2).reduce(math.max);
  return ArtifactDate(
      from, to, '${found.map((e) => e.$1).join(' – ')} ($from–$to)');
}

/// Các thời kỳ chia trên dòng thời gian (năm bắt đầu của hiện vật quyết định thời kỳ).
class Era {
  final String nameVi;
  final String rangeVi;
  final int? until; // năm kết thúc (không gồm); null = đến nay
  const Era(this.nameVi, this.rangeVi, this.until);
}

const eras = <Era>[
  Era('Thời tiền sử', 'trước 3000 TCN', -3000),
  Era('Cổ đại sớm', '3000–1000 TCN', -1000),
  Era('Cổ đại', '1000 TCN – năm 500', 500),
  Era('Trung đại', '500–1400', 1400),
  Era('Thế kỷ 15–16', '1400–1600', 1600),
  Era('Thế kỷ 17–18', '1600–1800', 1800),
  Era('Thế kỷ 19', '1800–1900', 1900),
  Era('Thế kỷ 20', 'từ 1900', null),
];

int eraIndexOf(int year) {
  for (var i = 0; i < eras.length; i++) {
    final u = eras[i].until;
    if (u == null || year < u) return i;
  }
  return eras.length - 1;
}

/// Xếp theo niên đại (cũ → mới); hiện vật không đọc được năm tách riêng.
({List<(T, ArtifactDate)> dated, List<T> undated}) sortByDate<T>(
    Iterable<T> items, String Function(T) metaOf) {
  final dated = <(T, ArtifactDate)>[];
  final undated = <T>[];
  for (final it in items) {
    final d = dateOf(metaOf(it));
    if (d == null) {
      undated.add(it);
    } else {
      dated.add((it, d));
    }
  }
  dated.sort((a, b) {
    final c = a.$2.from.compareTo(b.$2.from);
    return c != 0 ? c : a.$2.to.compareTo(b.$2.to);
  });
  return (dated: dated, undated: undated);
}
