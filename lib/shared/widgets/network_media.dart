import 'dart:io';

import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:video_player/video_player.dart';

import '../../core/theme/app_theme.dart';

bool isLocalMediaPath(String url) =>
    url.startsWith('/') ||
    url.contains(':\\') ||
    url.startsWith('file:') ||
    !url.startsWith('http');

class NetworkImageView extends StatelessWidget {
  const NetworkImageView({
    super.key,
    required this.url,
    this.fit = BoxFit.cover,
  });

  final String url;
  final BoxFit fit;

  @override
  Widget build(BuildContext context) {
    if (url.startsWith('http')) {
      return CachedNetworkImage(
        imageUrl: url,
        fit: fit,
        placeholder: (_, __) => const ColoredBox(
          color: AppColors.surface,
          child: Center(
            child: SizedBox(
              width: 24,
              height: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
        ),
        errorWidget: (_, __, ___) => const ColoredBox(
          color: AppColors.surface,
          child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondary),
        ),
      );
    }
    final path = url.startsWith('file:') ? Uri.parse(url).toFilePath() : url;
    return Image.file(
      File(path),
      fit: fit,
      errorBuilder: (_, __, ___) => const ColoredBox(
        color: AppColors.surface,
        child: Icon(Icons.broken_image_outlined, color: AppColors.textSecondary),
      ),
    );
  }
}

class NetworkVideoPlayer extends StatefulWidget {
  const NetworkVideoPlayer({
    super.key,
    required this.url,
    this.autoplay = true,
    this.looping = true,
    this.showControls = false,
  });

  final String url;
  final bool autoplay;
  final bool looping;
  final bool showControls;

  @override
  State<NetworkVideoPlayer> createState() => _NetworkVideoPlayerState();
}

class _NetworkVideoPlayerState extends State<NetworkVideoPlayer> {
  VideoPlayerController? _controller;
  bool _ready = false;
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    final VideoPlayerController controller;
    if (widget.url.startsWith('http')) {
      controller = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    } else {
      final path = widget.url.startsWith('file:')
          ? Uri.parse(widget.url).toFilePath()
          : widget.url;
      controller = VideoPlayerController.file(File(path));
    }
    _controller = controller;
    await controller.initialize();
    await controller.setLooping(widget.looping);
    await controller.setVolume(_muted ? 0 : 1);
    if (widget.autoplay) await controller.play();
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready || _controller == null) {
      return const ColoredBox(
        color: Colors.black,
        child: Center(
          child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
        ),
      );
    }
    return GestureDetector(
      onTap: () {
        final c = _controller!;
        if (c.value.isPlaying) {
          c.pause();
        } else {
          c.play();
        }
        setState(() {});
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          FittedBox(
            fit: BoxFit.cover,
            child: SizedBox(
              width: _controller!.value.size.width,
              height: _controller!.value.size.height,
              child: VideoPlayer(_controller!),
            ),
          ),
          if (widget.showControls)
            Positioned(
              right: 12,
              bottom: 12,
              child: IconButton(
                onPressed: () {
                  setState(() {
                    _muted = !_muted;
                    _controller!.setVolume(_muted ? 0 : 1);
                  });
                },
                icon: Icon(
                  _muted ? Icons.volume_off : Icons.volume_up,
                  color: Colors.white,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
