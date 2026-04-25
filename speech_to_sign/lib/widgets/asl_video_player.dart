import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

class AslVideoPlayer extends StatefulWidget {
  final VideoPlayerController controller;
  final VoidCallback onVideoEnd;

  const AslVideoPlayer({
    super.key,
    required this.controller,
    required this.onVideoEnd,
  });

  @override
  State<AslVideoPlayer> createState() => _AslVideoPlayerState();
}

class _AslVideoPlayerState extends State<AslVideoPlayer> {
  bool _endFired = false;

  @override
  void initState() {
    super.initState();
    _endFired = false;
    widget.controller.addListener(_onVideoProgress);
  }

  @override
  void didUpdateWidget(AslVideoPlayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onVideoProgress);
      _endFired = false;
      widget.controller.addListener(_onVideoProgress);
    }
  }

  void _onVideoProgress() {
    if (!mounted) return;
    final ctrl = widget.controller;
    if (!ctrl.value.isInitialized) return;

    final duration = ctrl.value.duration;
    final position = ctrl.value.position;

    if (!_endFired &&
        duration.inMilliseconds > 0 &&
        position.inMilliseconds >= duration.inMilliseconds - 200) {
      _endFired = true;
      widget.onVideoEnd();
    }
    setState(() {});
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onVideoProgress);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final isReady = ctrl.value.isInitialized;

    // Fixed portrait frame so the layout is consistent between videos.
    // 9:16 is the typical aspect ratio for vertically-filmed ASL clips.
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 360, maxHeight: 640),
        child: AspectRatio(
          aspectRatio: 9 / 16,
          child: Container(
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF5C2D91), Color(0xFF7C4DFF)],
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55000000),
                  blurRadius: 30,
                  offset: Offset(0, 12),
                ),
              ],
            ),
            padding: const EdgeInsets.all(6),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Container(
                color: Colors.black,
                child: isReady
                    ? FittedBox(
                        fit: BoxFit.cover,
                        clipBehavior: Clip.hardEdge,
                        child: SizedBox(
                          width: ctrl.value.size.width,
                          height: ctrl.value.size.height,
                          child: VideoPlayer(ctrl),
                        ),
                      )
                    : const Center(
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 3,
                        ),
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
