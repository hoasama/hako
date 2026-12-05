import 'package:latlong2/latlong.dart';

/// Nơi một hiện vật "ra đời" (nền văn hoá/quốc gia tạo ra nó), để chấm lên bản đồ.
/// Toạ độ chỉ là một điểm đại diện cho vùng, không phải vị trí chính xác của hiện vật.
class OriginPlace {
  final String labelVi;
  final LatLng pos;
  const OriginPlace(this.labelVi, this.pos);
}

const _places = <String, OriginPlace>{
  'egypt': OriginPlace('Ai Cập', LatLng(25.7, 32.6)),
  'france': OriginPlace('Pháp', LatLng(48.86, 2.35)),
  'italy': OriginPlace('Ý', LatLng(43.3, 11.5)),
  'greece': OriginPlace('Hy Lạp', LatLng(37.98, 23.73)),
  'iraq': OriginPlace('Lưỡng Hà (Iraq)', LatLng(32.54, 44.42)),
  'iran': OriginPlace('Ba Tư (Iran)', LatLng(32.19, 48.26)),
  'netherlands': OriginPlace('Hà Lan', LatLng(52.1, 5.1)),
  'austria': OriginPlace('Áo', LatLng(48.21, 16.37)),
  'russia': OriginPlace('Nga', LatLng(55.75, 37.62)),
  'usa': OriginPlace('Mỹ', LatLng(40.71, -74.0)),
  'germany': OriginPlace('Đức', LatLng(50.9, 10.5)),
  'norway': OriginPlace('Na Uy', LatLng(59.91, 10.75)),
  'china': OriginPlace('Trung Quốc', LatLng(34.3, 108.9)),
  'korea': OriginPlace('Hàn Quốc', LatLng(37.57, 126.98)),
  'japan': OriginPlace('Nhật Bản', LatLng(35.68, 139.65)),
  'vietnam': OriginPlace('Việt Nam', LatLng(20.94, 106.33)),
  'scandinavia': OriginPlace('Scandinavia', LatLng(60.5, 9.0)),
  'england': OriginPlace('Anh', LatLng(51.5, -0.12)),
  'turkey': OriginPlace('Thổ Nhĩ Kỳ', LatLng(41.0, 28.98)),
  'tibet': OriginPlace('Tây Tạng', LatLng(29.65, 91.1)),
};

OriginPlace? placeOf(String code) => _places[code];

/// Nguồn gốc mặc định của cả phòng (đa số hiện vật trong phòng ra đời ở đây).
const _roomDefault = <String, String>{
  'ancient-egypt': 'egypt',
  'louvre': 'france',
  'moma': 'france',
  'impressionism': 'france',
  'east-asian-ceramics': 'china',
  'medieval-arms': 'italy',
};

/// Ngoại lệ theo tên hiện vật (khác với mặc định của phòng).
/// shortcut: khoá theo title_vi; nếu đổi tên hiện vật trên repo data thì mục đó rơi về
/// mặc định phòng. Cần chắc chắn hơn thì khoá theo url (dài hơn) hoặc thêm field origin vào JSON.
const _override = <String, String>{
  // Louvre (mặc định Pháp)
  'Nàng Mona Lisa (La Joconde)': 'italy',
  'Tiệc cưới ở Cana': 'italy',
  'Người thợ đăng ten': 'netherlands',
  'Đức Mẹ, Chúa Hài đồng và Thánh Anne': 'italy',
  'Thần Vệ Nữ thành Milo': 'greece',
  'Nữ thần Chiến thắng thành Samothrace': 'greece',
  'Thần Psyche hồi sinh bởi nụ hôn thần Ái Tình': 'italy',
  'Bộ luật Hammurabi': 'iraq',
  'Tượng người ghi chép ngồi': 'egypt',
  'Bò thần có cánh Lamassu': 'iraq',
  'Đại Nhân sư Tanis': 'egypt',
  'Phù điêu đội cung thủ': 'iran',
  'Đức Mẹ trong hang đá': 'italy',
  'La Belle Ferronnière': 'italy',
  'Chân dung Baldassare Castiglione': 'italy',
  'Mùa hè': 'italy',
  // MoMA (mặc định Pháp)
  'Hy vọng II': 'austria',
  'Thành phố trỗi dậy': 'italy',
  'Bố cục Tuyệt đối: Trắng trên trắng': 'russia',
  'Broadway Boogie Woogie': 'usa',
  'Cỗ máy hót líu lo': 'germany',
  'Cơn bão': 'norway',
  'Người phụ nữ gánh nước': 'russia',
  'Trạng thái tâm hồn: Những lời từ biệt': 'italy',
  'Sức động của cầu thủ bóng đá': 'italy',
  // Gốm sứ Á Đông (mặc định Trung Quốc)
  'Bình mai thời Cao Ly': 'korea',
  'Hũ trăng': 'korea',
  'Nồi gốm "ngọn lửa" Jōmon': 'japan',
  'Bát trà Raku của Chōjirō': 'japan',
  'Đĩa lớn vẽ hoa trà': 'japan',
  'Gốm hoa lam Chu Đậu': 'vietnam',
  'Bình men ngọc khảm hình quả dưa': 'korea',
  'Bình buncheong vẽ cá': 'korea',
  'Bình hoa Bizen "Tabimakura"': 'japan',
  'Đĩa sứ Kutani': 'japan',
  'Bình gốm thời Lý': 'vietnam',
  // Vũ khí trung cổ (mặc định Ý)
  'Kiếm Viking': 'scandinavia',
  'Thảm thêu Bayeux': 'england',
  'Quân cờ hiệp sĩ Lewis': 'norway',
  'Kinh Thánh Maciejowski': 'france',
  'Giáp samurai ō-yoroi': 'japan',
  'Kiếm ral gri': 'tibet',
  'Nỏ của bá tước Ulrich V': 'germany',
  'Khiên đứng pavise': 'austria',
  'Giáp cho người và ngựa': 'turkey',
  'Bộ giáp của vua Henry VIII': 'england',
  'Chùy': 'turkey',
  'Giáp đầu ngựa': 'turkey',
  'Bộ giáp của vua Henri II': 'france',
  'Kiếm tachi': 'japan',
  'Bộ giáp của bá tước Cumberland': 'england',
};

/// Mã nơi ra đời của 1 hiện vật, hoặc null nếu phòng chưa gắn nguồn gốc.
String? originCode(String roomId, String titleVi) =>
    _override[titleVi] ?? _roomDefault[roomId];

/// Các title có ngoại lệ nguồn gốc — để test khớp với dữ liệu phòng thật.
Iterable<String> get overrideTitles => _override.keys;
