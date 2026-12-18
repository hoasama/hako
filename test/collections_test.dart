import 'package:flutter_test/flutter_test.dart';
import 'package:hako_app/data/collections.dart';
import 'package:hako_app/data/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
  });

  test('tạo, thêm/bỏ hiện vật, đổi tên, xoá bộ sưu tập', () {
    expect(Collections.all(), isEmpty);
    expect(Collections.create('   '), isNull, reason: 'tên rỗng không tạo');

    final a = Collections.create('  Muốn   xem tận mắt ', firstItem: 'u1')!;
    final b = Collections.create('Ai Cập')!;
    expect(a.name, 'Muốn xem tận mắt');
    expect(a.id, isNot(b.id));
    expect(Collections.all().map((c) => c.name), ['Muốn xem tận mắt', 'Ai Cập']);

    expect(Collections.toggle(b.id, 'u1'), true);
    expect(Collections.toggle(b.id, 'u2'), true);
    expect(Collections.byId(b.id)!.items, ['u1', 'u2']);
    expect(Collections.containing('u1'), {a.id, b.id});

    expect(Collections.toggle(b.id, 'u1'), false);
    expect(Collections.containing('u1'), {a.id});
    Collections.remove(a.id, 'u1');
    expect(Collections.containing('u1'), isEmpty);
    expect(Collections.toggle('khong-co', 'u1'), false);

    Collections.rename(b.id, 'Ai Cập cổ đại');
    expect(Collections.byId(b.id)!.name, 'Ai Cập cổ đại');
    Collections.rename(b.id, '');
    expect(Collections.byId(b.id)!.name, 'Ai Cập cổ đại', reason: 'tên rỗng bỏ qua');

    Collections.delete(a.id);
    expect(Collections.all().map((c) => c.id), [b.id]);
  });

  test('tên dài bị cắt, dữ liệu hỏng không làm sập', () {
    final c = Collections.create('x' * 100)!;
    expect(c.name.length, Collections.maxNameLength);
    Prefs.setCollectionsJson('{không phải json');
    expect(Collections.all(), isEmpty);
  });
}
