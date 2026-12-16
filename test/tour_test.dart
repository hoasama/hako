import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_test/flutter_test.dart';
import 'package:hako_app/data/gallery_repo.dart';
import 'package:hako_app/data/origins.dart';
import 'package:hako_app/data/prefs.dart';
import 'package:hako_app/models/gallery.dart';
import 'package:hako_app/models/tour.dart';
import 'package:hako_app/screens/tour_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

Artifact _a(String url, [String title = '']) => Artifact(
    titleVi: title, meta: '', desc: '', image: '', hires: '', url: url, credit: '');

GalleryInfo _room(String id, {bool locked = false}) => GalleryInfo(
    id: id,
    titleVi: id,
    titleEn: id,
    subtitleVi: '',
    cover: '',
    count: 0,
    asset: '',
    locked: locked);

Gallery _gallery(List<Artifact> items) =>
    Gallery(titleVi: '', titleEn: '', source: '', introVi: '', items: items);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    // trong test mạng trả 400 → GalleryRepo rơi về asset gói sẵn
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
  });

  group('Dữ liệu tours.json khớp dữ liệu phòng thật', () {
    late List<Tour> tours;
    late Map<String, GalleryInfo> rooms;
    final galleries = <String, Gallery>{};

    setUpAll(() async {
      tours = Tour.listFromJson(jsonDecode(
          await rootBundle.loadString('assets/galleries/tours.json')));
      final index =
          jsonDecode(await rootBundle.loadString('assets/galleries/index.json'));
      rooms = {
        for (final g in (index['galleries'] as List))
          g['id'] as String: GalleryInfo.fromJson(g as Map<String, dynamic>)
      };
      for (final r in rooms.values) {
        galleries[r.id] = Gallery.fromJson(
            jsonDecode(await rootBundle.loadString(r.asset)));
      }
    });

    test('có 2–3 tour mẫu, id không trùng', () {
      expect(tours.length, inInclusiveRange(2, 3));
      expect(tours.map((t) => t.id).toSet().length, tours.length);
      for (final t in tours) {
        expect([t.titleVi, t.subtitleVi, t.introVi, t.outroVi, t.cover],
            everyElement(isNotEmpty),
            reason: 'tour ${t.id} thiếu chữ/ảnh bìa');
      }
    });

    test('mỗi bước trỏ đúng 1 hiện vật có thật, không lặp, khoảng 8 bước', () {
      for (final t in tours) {
        expect(t.stops.length, inInclusiveRange(6, 10), reason: t.id);
        final keys = t.stops.map((s) => s.url).toList();
        expect(keys.toSet().length, keys.length, reason: 'tour ${t.id} lặp hiện vật');
        for (final s in t.stops) {
          expect(rooms[s.room], isNotNull, reason: '${t.id}: không có phòng ${s.room}');
          expect(rooms[s.room]!.locked, isFalse, reason: '${t.id}: phòng ${s.room} đang khoá');
          expect(galleries[s.room]!.items.where((a) => a.url == s.url).length, 1,
              reason: '${t.id}: không thấy hiện vật ${s.url} trong ${s.room}');
        }
        // ghép đủ, không bước nào bị bỏ
        expect(resolveTour(t, rooms, galleries).length, t.stops.length, reason: t.id);
      }
    });

    test('mọi bước trừ bước cuối đều có đoạn dẫn sang hiện vật sau', () {
      for (final t in tours) {
        for (final s in t.stops.take(t.stops.length - 1)) {
          expect(s.bridgeVi.trim(), isNotEmpty, reason: '${t.id}: thiếu đoạn dẫn ở ${s.url}');
        }
        expect(t.stops.last.bridgeVi, isEmpty, reason: '${t.id}: bước cuối không dẫn đi đâu');
      }
    });

    test('vùng gợi ý có trên bản đồ và tour thật sự đi qua vùng đó', () {
      for (final t in tours) {
        expect(t.regions, isNotEmpty, reason: t.id);
        final origins = {
          for (final s in t.stops)
            originCode(s.room,
                galleries[s.room]!.items.firstWhere((a) => a.url == s.url).titleVi)
        };
        for (final code in t.regions) {
          expect(placeOf(code), isNotNull, reason: '${t.id}: mã vùng "$code" không có toạ độ');
          expect(origins, contains(code),
              reason: '${t.id}: gắn vùng "$code" nhưng không hiện vật nào ra đời ở đó');
        }
      }
    });

    test('chấm Ai Cập trên bản đồ gợi ý tour Ai Cập', () {
      expect(toursForRegion(tours, 'egypt').map((t) => t.id),
          contains('ancient-egypt-afterlife'));
      expect(toursForRegion(tours, 'vietnam').map((t) => t.id), ['ceramic-road']);
      expect(toursForRegion(tours, 'tibet'), isEmpty);
    });
  });

  test('GalleryRepo nạp tour và ghép hiện vật từ nhiều phòng', () async {
    final tour = (await GalleryRepo.tourById('ancient-egypt-afterlife'))!;
    final stops = await GalleryRepo.loadTourStops(tour);
    expect(stops.length, 8);
    expect(stops.map((s) => s.room.id).toSet(), {'ancient-egypt', 'louvre'});
    expect(stops.first.item.titleVi, 'Khuôn mặt vua Senwosret III');
    expect(stops.first.page, 19); // trang trong phòng, để "Xem trong phòng" mở đúng chỗ
    expect(stops.last.bridgeVi, isEmpty);
    expect(await GalleryRepo.tourById('khong-co'), isNull);
  });

  test('resolveTour bỏ bước hỏng nhưng vẫn giữ thứ tự, bước cuối không có đoạn dẫn', () {
    final tour = Tour.fromJson({
      'id': 't',
      'regions': ['egypt'],
      'stops': [
        {'room': 'a', 'url': 'u1', 'bridge_vi': 'sang u2'},
        {'room': 'a', 'url': 'mat', 'bridge_vi': 'hiện vật đã bị xoá'},
        {'room': 'khoa', 'url': 'k1', 'bridge_vi': 'phòng đang khoá'},
        {'room': 'b', 'url': 'u2', 'bridge_vi': 'sang k1'},
      ],
    });
    final rooms = {'a': _room('a'), 'b': _room('b'), 'khoa': _room('khoa', locked: true)};
    final galleries = {
      'a': _gallery([_a('u0'), _a('u1')]),
      'b': _gallery([_a('u2')]),
      'khoa': _gallery([_a('k1')]),
    };
    final stops = resolveTour(tour, rooms, galleries);
    expect(stops.map((s) => s.item.url), ['u1', 'u2']);
    expect(stops.map((s) => s.page), [2, 1]);
    expect(stops.first.bridgeVi, 'sang u2');
    expect(stops.last.bridgeVi, isEmpty);
    expect(toursForRegion([tour], 'egypt'), [tour]);
  });

  test('Prefs lưu bước đang dừng và trạng thái đã đi hết của tour', () {
    expect(Prefs.tourStep('t'), 0);
    Prefs.setTourStep('t', 3);
    expect(Prefs.tourStep('t'), 3);
    expect(Prefs.isTourDone('t'), isFalse);
    Prefs.markTourDone('t');
    expect(Prefs.isTourDone('t'), isTrue);
  });

  // Không pump TourScreen đầy đủ: ảnh dùng CachedNetworkImage cần plugin, không chạy trong test.
  testWidgets('thanh tiến độ 3/8 và nút Tiếp theo / Trước / Hoàn thành', (tester) async {
    var next = 0, prev = 0;
    Widget build({required bool first, required bool last, String bridge = 'Sang hiện vật sau'}) =>
        MaterialApp(
          home: Scaffold(
            body: Column(children: [
              const TourProgressBar(step: 3, total: 8),
              const Spacer(),
              TourControls(
                bridgeVi: bridge,
                isFirst: first,
                isLast: last,
                onPrev: () => prev++,
                onNext: () => next++,
              ),
            ]),
          ),
        );

    await tester.pumpWidget(build(first: false, last: false));
    expect(find.text('3/8'), findsOneWidget);
    final bar = tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator));
    expect(bar.value, closeTo(3 / 8, 1e-9));
    expect(find.text('Sang hiện vật sau'), findsOneWidget);

    await tester.tap(find.text('Tiếp theo'));
    await tester.tap(find.text('Trước'));
    expect([next, prev], [1, 1]);

    // bước đầu: không lùi được
    await tester.pumpWidget(build(first: true, last: false));
    await tester.tap(find.text('Trước'));
    expect(prev, 1);

    // bước cuối: không còn đoạn dẫn, nút đổi thành Hoàn thành
    await tester.pumpWidget(build(first: false, last: true, bridge: ''));
    expect(find.text('Tiếp theo'), findsNothing);
    await tester.tap(find.text('Hoàn thành'));
    expect(next, 2);
  });
}
