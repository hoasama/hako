// Tour theo chủ đề: lộ trình có sẵn đi qua các hiện vật (có thể ở nhiều phòng) theo thứ tự kể chuyện.
import 'gallery.dart';

/// 1 bước trong tours.json: trỏ tới hiện vật bằng phòng + `url` (mã hiện vật, giống khoá ♥/đã xem).
class TourStopRef {
  final String room;
  final String url;
  final String bridgeVi; // đoạn dẫn nối sang hiện vật sau; rỗng ở bước cuối

  TourStopRef({required this.room, required this.url, required this.bridgeVi});

  factory TourStopRef.fromJson(Map<String, dynamic> j) => TourStopRef(
        room: j['room'] ?? '',
        url: j['url'] ?? '',
        bridgeVi: j['bridge_vi'] ?? '',
      );
}

class Tour {
  final String id;
  final String titleVi;
  final String subtitleVi;
  final String cover; // ảnh bìa ở Home (đã qua mobileImage/imgProxy)
  final String introVi;
  final String outroVi; // lời kết khi đi hết tour
  final List<String> regions; // mã nơi ra đời (origins.dart) để Bản đồ gợi ý tour
  final List<TourStopRef> stops;

  Tour({
    required this.id,
    required this.titleVi,
    required this.subtitleVi,
    required this.cover,
    required this.introVi,
    required this.outroVi,
    required this.regions,
    required this.stops,
  });

  factory Tour.fromJson(Map<String, dynamic> j) => Tour(
        id: j['id'] ?? '',
        titleVi: j['title_vi'] ?? '',
        subtitleVi: j['subtitle_vi'] ?? '',
        cover: imgProxy(mobileImage(j['cover'] ?? '')),
        introVi: j['intro_vi'] ?? '',
        outroVi: j['outro_vi'] ?? '',
        regions: ((j['regions'] as List?) ?? const []).cast<String>(),
        stops: ((j['stops'] as List?) ?? const [])
            .map((e) => TourStopRef.fromJson(e as Map<String, dynamic>))
            .toList(),
      );

  static List<Tour> listFromJson(Map<String, dynamic> j) =>
      ((j['tours'] as List?) ?? const [])
          .map((e) => Tour.fromJson(e as Map<String, dynamic>))
          .toList();
}

/// 1 bước đã ghép với hiện vật thật, kèm phòng và số trang để mở "Xem trong phòng".
class TourStop {
  final GalleryInfo room;
  final Artifact item;
  final int page; // trang trong phòng (trang 0 là intro)
  final String bridgeVi;

  TourStop(
      {required this.room,
      required this.item,
      required this.page,
      required this.bridgeVi});
}

/// Ghép các bước của tour với dữ liệu phòng. Bước trỏ tới hiện vật không còn
/// (phòng khoá / đổi url trên hako-data) bị bỏ qua để tour vẫn đi được.
/// Đoạn dẫn của bước cuối còn lại luôn rỗng (không còn gì để dẫn sang).
List<TourStop> resolveTour(Tour tour, Map<String, GalleryInfo> rooms,
    Map<String, Gallery> galleries) {
  final out = <TourStop>[];
  for (final s in tour.stops) {
    final info = rooms[s.room];
    final items = galleries[s.room]?.items;
    if (info == null || info.locked || items == null) continue;
    final i = items.indexWhere((a) => a.url == s.url);
    if (i < 0) continue;
    out.add(TourStop(room: info, item: items[i], page: i + 1, bridgeVi: s.bridgeVi));
  }
  if (out.isNotEmpty && out.last.bridgeVi.isNotEmpty) {
    final l = out.removeLast();
    out.add(TourStop(room: l.room, item: l.item, page: l.page, bridgeVi: ''));
  }
  return out;
}

/// Các tour gợi ý cho 1 vùng trên Bản đồ nguồn gốc.
List<Tour> toursForRegion(List<Tour> tours, String regionCode) =>
    tours.where((t) => t.regions.contains(regionCode)).toList();
