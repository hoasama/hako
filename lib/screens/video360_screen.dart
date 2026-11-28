import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:youtube_player_iframe/youtube_player_iframe.dart';
import '../models/gallery.dart';
import '../theme.dart';

/// Phát video 360° YouTube ngay trong app: kéo trên video để nhìn quanh.
/// Xoay máy để nhìn quanh không chắc chạy trong trình phát nhúng → có nút mở app YouTube.
class Video360Screen extends StatefulWidget {
  final Video360 video;
  const Video360Screen({super.key, required this.video});

  @override
  State<Video360Screen> createState() => _Video360ScreenState();
}

class _Video360ScreenState extends State<Video360Screen> {
  late final _player = YoutubePlayerController.fromVideoId(
    videoId: YoutubePlayerController.convertUrlToId(widget.video.url) ?? '',
    autoPlay: true,
    params: const YoutubePlayerParams(showFullscreenButton: true, strictRelatedVideos: true),
  );

  @override
  void dispose() {
    _player.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final v = widget.video;
    return Scaffold(
      backgroundColor: Colors.black,
      body: SafeArea(
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 16, 0),
            child: Row(children: [
              IconButton(
                icon: const Icon(Icons.arrow_back, color: ink),
                onPressed: () => Navigator.of(context).pop(),
              ),
              Expanded(child: Text(v.titleVi, style: const TextStyle(color: ink, fontSize: 17))),
            ]),
          ),
          Expanded(
            child: Center(
              // vuốt dọc phải để nhìn lên/xuống trong video 360°, không phải bật toàn màn hình
              child: YoutubePlayer(controller: _player, enableFullScreenOnVerticalDrag: false),
            ),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 20),
            child: Text('Kéo trên video để nhìn quanh 360°',
                textAlign: TextAlign.center, style: TextStyle(color: accent, fontSize: 13)),
          ),
          TextButton.icon(
            icon: const Icon(Icons.open_in_new, color: muted, size: 18),
            label: const Text('Mở bằng app YouTube (xoay máy để nhìn quanh)',
                style: TextStyle(color: muted, fontSize: 12.5)),
            onPressed: () => launchUrl(Uri.parse(v.url), mode: LaunchMode.externalApplication)
                .catchError((_) => false),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Text(v.credit,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFF7C7266), fontSize: 11)),
          ),
        ]),
      ),
    );
  }
}
