# Hako — MVP bước 1 (đi phòng)

App Flutter 1 màn hình: đọc JSON phòng trưng bày đóng gói sẵn và cho "đi dọc phòng" bằng cách vuốt ngang, tap ảnh để phóng to. **Chưa có backend** — dữ liệu nằm trong `assets/galleries/`.

## Cấu trúc
```
hako_app/
├── pubspec.yaml                      # 1 dependency: cached_network_image
├── assets/galleries/ancient-egypt.json   # 1 phòng (12 hiện vật Met CC0, mô tả tiếng Việt)
└── lib/
    ├── main.dart                     # PageView đi phòng + zoom ảnh
    └── models/gallery.dart           # model plain Dart (chưa cần freezed)
```

## Chạy lần đầu
Máy chưa có thư mục nền tảng (android/ios/windows) vì project được viết tay. Sinh ra bằng:

```powershell
cd hako_app
flutter create --platforms=windows,android,ios .
flutter pub get
flutter run
```

> `flutter create .` chỉ thêm thư mục nền tảng còn thiếu, **không ghi đè** `lib/`, `pubspec.yaml` hay `assets/` đã có.
> Chạy nhanh nhất để xem thử: chọn thiết bị `windows` hoặc `chrome` (`flutter run -d chrome`).

## Bước tiếp theo (chưa làm)
- Màn danh sách phòng (home) → thêm `go_router` + `Riverpod` khi có màn thứ 2.
- Lưu "đã xem / bộ sưu tập" bằng `shared_preferences`.
- Audio thuyết minh (`just_audio`).
- Backend Spring Boot cache ảnh về R2 khi cần tài khoản/đồng bộ.
