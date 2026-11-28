import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:panorama_viewer/panorama_viewer.dart';
import '../models/gallery.dart';
import '../theme.dart';

/// "Đứng giữa phòng": xoay điện thoại (con quay hồi chuyển) hoặc kéo để nhìn quanh 360°.
/// Trên web package tự bỏ qua cảm biến → chỉ kéo.
class PanoramaScreen extends StatefulWidget {
  final Panorama panorama;
  const PanoramaScreen({super.key, required this.panorama});

  @override
  State<PanoramaScreen> createState() => _PanoramaScreenState();
}

class _PanoramaScreenState extends State<PanoramaScreen> {
  bool _loaded = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.panorama;
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(children: [
        PanoramaViewer(
          sensorControl: SensorControl.orientation,
          // Ảnh vòng ngang: trải ảnh lên dải giữa của mặt cầu (đơn vị: cả mặt cầu rộng 1, cao 0.5),
          // phóng sẵn và giới hạn ngẩng/cúi để không thấy vùng trống phía trên/dưới.
          croppedFullWidth: 1,
          croppedFullHeight: 0.5,
          croppedArea: Rect.fromLTWH(0, (180 - p.vFov) / 720, 1, p.vFov / 360),
          zoom: p.minZoom,
          minZoom: p.minZoom,
          maxZoom: p.minZoom * 3,
          minLatitude: -p.maxLatitude,
          maxLatitude: p.maxLatitude,
          onImageLoad: () => setState(() => _loaded = true),
          child: Image(image: CachedNetworkImageProvider(p.image)),
        ),
        if (!_loaded) const Center(child: CircularProgressIndicator(color: accent)),
        SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: ink),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: Text(p.titleVi,
                    style: const TextStyle(color: ink, fontSize: 17, shadows: _shadow)),
              ),
            ]),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                const Text('Xoay điện thoại hoặc kéo để nhìn quanh · chụm để phóng to',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: accent, fontSize: 13, shadows: _shadow)),
                const SizedBox(height: 6),
                Text(p.credit,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: muted, fontSize: 10.5, shadows: _shadow)),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

// chữ đè lên ảnh trời sáng → cần bóng để đọc được
const _shadow = [Shadow(color: Colors.black, blurRadius: 6)];
