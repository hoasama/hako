// Model phòng trưng bày. Plain Dart (chưa cần freezed/codegen ở bước 1).
import 'dart:math' as math;

// CDN Met núp sau Incapsula → không trả CORS cho trình duyệt (CanvasKit cần CORS) → proxy qua weserv.
// Wikimedia Commons đã gửi Access-Control-Allow-Origin:* nên load thẳng, không cần proxy.
String imgProxy(String url) => url.contains('metmuseum.org')
    ? 'https://images.weserv.nl/?url=${url.replaceFirst(RegExp(r'^https?://'), '')}'
    : url;

// Ảnh lướt trên điện thoại chỉ cần ~1280px (bản 1920px/gốc Wikimedia nặng gấp nhiều lần).
// Đổi URL Commons (gốc hoặc thumb) sang thumb 1280px — 1280 là cỡ chuẩn Wikimedia cache sẵn.
// Ảnh gốc nhỏ hơn 1280px có thể bị Wikimedia từ chối → màn hình fallback về `hires`.
String mobileImage(String url) {
  final thumb = RegExp(r'/\d+px-([^/]+)$');
  if (url.contains('/wikipedia/commons/thumb/')) {
    return url.replaceFirstMapped(thumb, (m) => '/1280px-${m[1]}');
  }
  final orig = RegExp(
          r'^(https://upload\.wikimedia\.org/wikipedia/commons)/(\w/\w\w/([^/]+))$')
      .firstMatch(url);
  return orig == null ? url : '${orig[1]}/thumb/${orig[2]}/1280px-${orig[3]}';
}

/// Mục trong danh sách phòng ở màn home (index.json).
class GalleryInfo {
  final String id;
  final String titleVi;
  final String titleEn;
  final String subtitleVi;
  final String cover;
  final int count;
  final String asset; // đường dẫn JSON phòng; rỗng nếu chưa có
  final bool locked;

  GalleryInfo({
    required this.id,
    required this.titleVi,
    required this.titleEn,
    required this.subtitleVi,
    required this.cover,
    required this.count,
    required this.asset,
    required this.locked,
  });

  factory GalleryInfo.fromJson(Map<String, dynamic> j) => GalleryInfo(
        id: j['id'] ?? '',
        titleVi: j['title_vi'] ?? '',
        titleEn: j['title_en'] ?? '',
        subtitleVi: j['subtitle_vi'] ?? '',
        cover: imgProxy(mobileImage(j['cover'] ?? '')),
        count: j['count'] ?? 0,
        asset: j['asset'] ?? '',
        locked: j['locked'] ?? false,
      );
}

class Gallery {
  final String titleVi;
  final String titleEn;
  final String source;
  final String introVi;
  final List<Artifact> items;
  final Panorama? panorama; // ảnh 360° của phòng; null nếu chưa có
  final Video360? video360; // video 360° bên ngoài (YouTube); null nếu chưa có

  Gallery({
    required this.titleVi,
    required this.titleEn,
    required this.source,
    required this.introVi,
    required this.items,
    this.panorama,
    this.video360,
  });

  factory Gallery.fromJson(Map<String, dynamic> j) => Gallery(
        titleVi: j['title_vi'] ?? '',
        titleEn: j['title_en'] ?? '',
        source: j['source'] ?? '',
        introVi: j['intro_vi'] ?? '',
        items: (j['items'] as List)
            .map((e) => Artifact.fromJson(e as Map<String, dynamic>))
            .toList(),
        panorama: j['panorama'] == null
            ? null
            : Panorama.fromJson(j['panorama'] as Map<String, dynamic>),
        video360: j['video_360'] == null
            ? null
            : Video360.fromJson(j['video_360'] as Map<String, dynamic>),
      );
}

/// Video 360° của bảo tàng (YouTube), phát nhúng trong app.
class Video360 {
  final String titleVi;
  final String url;
  final String credit;

  Video360({required this.titleVi, required this.url, required this.credit});

  factory Video360.fromJson(Map<String, dynamic> j) => Video360(
        titleVi: j['title_vi'] ?? '',
        url: j['url'] ?? '',
        credit: j['credit'] ?? '',
      );
}

/// "Được dùng thế nào": tranh tường lăng mộ vẽ cảnh dùng món đồ, kèm lời giải thích.
class UseContext {
  final String image; // bản 1280px để xem trong thẻ
  final String hires; // ảnh gốc để phóng to
  final String captionVi;
  final String credit;

  UseContext(
      {required this.image,
      required this.hires,
      required this.captionVi,
      required this.credit});

  factory UseContext.fromJson(Map<String, dynamic> j) => UseContext(
        image: imgProxy(mobileImage(j['image'] ?? '')),
        hires: imgProxy(j['image'] ?? ''),
        captionVi: j['caption_vi'] ?? '',
        credit: j['credit'] ?? '',
      );
}

/// Ảnh toàn cảnh 360°: ảnh cầu (equirectangular 2:1) hoặc ảnh vòng ngang (chỉ có dải quanh đường chân trời).
class Panorama {
  final String titleVi;
  final String image;
  final String credit;
  final double vFov; // góc nhìn dọc của ảnh (độ); 180 = ảnh cầu đầy đủ

  Panorama(
      {required this.titleVi,
      required this.image,
      required this.credit,
      this.vFov = 180});

  factory Panorama.fromJson(Map<String, dynamic> j) => Panorama(
        titleVi: j['title_vi'] ?? '',
        image: imgProxy(j['image'] ?? ''),
        credit: j['credit'] ?? '',
        vFov: (j['v_fov'] as num?)?.toDouble() ?? 180,
      );

  // panorama_viewer cố định góc nhìn dọc của camera = 75° khi zoom 1.
  static const _camFov = 75.0;
  static double _rad(double deg) => deg * math.pi / 180;

  /// Zoom tối thiểu để khung nhìn dọc không vượt quá ảnh (ảnh vòng ngang sẽ không lộ viền đen).
  double get minZoom => vFov >= 180
      ? 1
      : math.max(1, math.tan(_rad(_camFov / 2)) / math.tan(_rad(vFov / 2)));

  /// Góc ngẩng/cúi tối đa (độ) ở minZoom mà mép khung nhìn vẫn nằm trong ảnh.
  double get maxLatitude => vFov >= 180
      ? 90
      : math.max(
          0,
          vFov / 2 -
              math.atan(math.tan(_rad(_camFov / 2)) / minZoom) * 180 / math.pi);
}

class Artifact {
  final String titleVi;
  final String meta;
  final String desc;
  final String image; // web-large: dùng khi lướt
  final String hires; // original: dùng khi zoom
  final String url;
  final String
      credit; // dòng ghi công/nguồn riêng; rỗng = dùng mặc định của màn hình
  final UseContext?
      context; // tranh cổ cho thấy hiện vật được dùng thế nào; null nếu chưa có

  Artifact({
    required this.titleVi,
    required this.meta,
    required this.desc,
    required this.image,
    required this.hires,
    required this.url,
    required this.credit,
    this.context,
  });

  factory Artifact.fromJson(Map<String, dynamic> j) => Artifact(
        titleVi: j['title_vi'] ?? '',
        meta: j['meta'] ?? '',
        desc: j['desc'] ?? '',
        image: imgProxy(mobileImage(j['image'] ?? '')),
        hires: imgProxy(j['hires'] ?? j['image'] ?? ''),
        url: j['url'] ?? '',
        credit: j['credit'] ?? '',
        context: j['context'] == null
            ? null
            : UseContext.fromJson(j['context'] as Map<String, dynamic>),
      );
}
