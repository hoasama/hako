// Model phòng trưng bày. Plain Dart (chưa cần freezed/codegen ở bước 1).

// CDN Met núp sau Incapsula → không trả CORS cho trình duyệt (CanvasKit cần CORS) → proxy qua weserv.
// Wikimedia Commons đã gửi Access-Control-Allow-Origin:* nên load thẳng, không cần proxy.
String imgProxy(String url) => url.contains('metmuseum.org')
    ? 'https://images.weserv.nl/?url=${url.replaceFirst(RegExp(r'^https?://'), '')}'
    : url;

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
        cover: imgProxy(j['cover'] ?? ''),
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

  Gallery({
    required this.titleVi,
    required this.titleEn,
    required this.source,
    required this.introVi,
    required this.items,
  });

  factory Gallery.fromJson(Map<String, dynamic> j) => Gallery(
        titleVi: j['title_vi'] ?? '',
        titleEn: j['title_en'] ?? '',
        source: j['source'] ?? '',
        introVi: j['intro_vi'] ?? '',
        items: (j['items'] as List)
            .map((e) => Artifact.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}

class Artifact {
  final String titleVi;
  final String meta;
  final String desc;
  final String image; // web-large: dùng khi lướt
  final String hires; // original: dùng khi zoom
  final String url;
  final String credit; // dòng ghi công/nguồn riêng; rỗng = dùng mặc định của màn hình

  Artifact({
    required this.titleVi,
    required this.meta,
    required this.desc,
    required this.image,
    required this.hires,
    required this.url,
    required this.credit,
  });

  factory Artifact.fromJson(Map<String, dynamic> j) => Artifact(
        titleVi: j['title_vi'] ?? '',
        meta: j['meta'] ?? '',
        desc: j['desc'] ?? '',
        image: imgProxy(j['image'] ?? ''),
        hires: imgProxy(j['hires'] ?? j['image'] ?? ''),
        url: j['url'] ?? '',
        credit: j['credit'] ?? '',
      );
}
