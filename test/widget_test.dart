import 'package:flutter_test/flutter_test.dart';
import 'package:hako_app/data/gallery_repo.dart';
import 'package:hako_app/data/prefs.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:hako_app/models/gallery.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Không pump HomeScreen: CachedNetworkImage cần plugin path_provider, không chạy trong test.
  test('Đọc được index và mọi phòng đã mở', () async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    final rooms = await GalleryRepo.loadIndex();
    expect(rooms.first.titleVi, 'Ai Cập cổ đại');
    for (final r in rooms.where((r) => !r.locked)) {
      final g = await GalleryRepo.loadGallery(r.asset);
      expect(g.items.length, r.count, reason: 'count của ${r.id} lệch với số hiện vật');
      // ảnh CDN The Met không cho trình duyệt tải trực tiếp và hay bị chặn → chỉ dùng bản sao trên Commons
      expect(g.items.where((a) => a.image.contains('metmuseum.org')), isEmpty, reason: r.id);
      if (r.id == 'louvre') expect(g.panorama?.image, contains('panosphere'));
      if (r.id == 'ancient-egypt') expect(g.video360?.url, contains('h9OTCFAmbmA'));
      if (r.id == 'ancient-egypt') expect(g.panorama?.vFov, 62); // ảnh vòng ngang Giza
      if (r.id == 'louvre') expect(g.panorama?.vFov, 180); // ảnh cầu đầy đủ
      for (final c in g.items.map((a) => a.context).whereType<UseContext>()) {
        expect(c.image, contains('/1280px-')); // xem trong thẻ bằng bản nhẹ
        expect(c.credit, contains('CC0'), reason: 'tranh bối cảnh phải ghi nguồn');
      }
      if (r.id == 'ancient-egypt') expect(g.items.where((a) => a.context != null).length, 7);
    }
  });

  test('Ảnh vòng ngang được phóng sẵn để không lộ viền đen', () {
    final giza = Panorama(titleVi: '', image: '', credit: '', vFov: 62);
    expect(giza.minZoom, closeTo(1.276, 0.01)); // tan(37.5°) / tan(31°)
    expect(giza.maxLatitude, closeTo(0, 1e-9));
    final sphere = Panorama(titleVi: '', image: '', credit: '');
    expect([sphere.minZoom, sphere.maxLatitude], [1, 90]);
  });

  test('Thích/bỏ thích, đánh dấu đã xem và phòng Bộ sưu tập', () async {
    SharedPreferences.setMockInitialValues({});
    await Prefs.init();
    final egypt = (await GalleryRepo.loadIndex()).first;
    final first = (await GalleryRepo.loadGallery(egypt.asset)).items.first;

    expect(Prefs.toggleLike(first.url), true);
    final liked = (await GalleryRepo.allArtifacts()).where((h) => Prefs.isLiked(h.item.url));
    expect(liked.single.item.url, first.url);
    expect(Prefs.toggleLike(first.url), false);
    expect(Prefs.likes, isEmpty);

    Prefs.markSeen(egypt.id, first.url);
    Prefs.markSeen(egypt.id, first.url); // xem lại không đếm 2 lần
    expect(Prefs.seen(egypt.id).length, 1);
  });

  test('mobileImage đổi ảnh Wikimedia sang thumb 1280px', () {
    const base = 'https://upload.wikimedia.org/wikipedia/commons';
    expect(mobileImage('$base/thumb/e/e0/A.jpg/1920px-A.jpg'),
        '$base/thumb/e/e0/A.jpg/1280px-A.jpg');
    expect(mobileImage('$base/d/dd/Nike.jpg'), '$base/thumb/d/dd/Nike.jpg/1280px-Nike.jpg');
    const met = 'https://images.metmuseum.org/CRDImages/eg/web-large/1.jpg';
    expect(mobileImage(met), met);
  });
}
