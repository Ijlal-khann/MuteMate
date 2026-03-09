import 'package:chewie/chewie.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/config/app_config.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:video_player/video_player.dart';

class LectureVideoScreen extends StatefulWidget {
  static const String routeName = '/lecture-video';

  final String assetPath;
  final String title;
  final String subtitle;

  const LectureVideoScreen({
    super.key,
    required this.assetPath,
    required this.title,
    required this.subtitle,
  });

  @override
  State<LectureVideoScreen> createState() => _LectureVideoScreenState();
}

class _LectureVideoScreenState extends State<LectureVideoScreen> {
  late VideoPlayerController _videoController;
  ChewieController? _chewieController;
  bool _isInitialized = false;
  String? _errorMessage;
  bool _rewardGiven = false; // prevent awarding twice per session

  static const Color _navy = Color(0xFF1E3A8A);
  static const Color _navyLight = Color(0xFFEFF6FF);
  static const int _lecturePoints = 10;

  @override
  void initState() {
    super.initState();
    _initPlayer();
  }

  Future<void> _initPlayer() async {
    try {
      debugPrint('[LectureVideo] assetPath="${widget.assetPath}", kIsWeb=$kIsWeb');
      if (kIsWeb) {
        final filename = widget.assetPath.split('/').last;
        final url = '${AppConfig.translatorBaseUrl}/lectures/$filename';
        debugPrint('[LectureVideo] Loading network URL: $url');
        _videoController = VideoPlayerController.networkUrl(Uri.parse(url));
      } else {
        _videoController = VideoPlayerController.asset(widget.assetPath);
      }
      await _videoController.initialize();

      // Listen for 90% completion to award points once per lecture
      _videoController.addListener(_onVideoProgress);

      _chewieController = ChewieController(
        videoPlayerController: _videoController,
        autoPlay: true,
        looping: false,
        allowFullScreen: true,
        allowMuting: true,
        showControls: true,
        materialProgressColors: ChewieProgressColors(
          playedColor: _navy,
          handleColor: _navy,
          backgroundColor: Colors.grey.shade300,
          bufferedColor: Colors.lightBlue.shade100,
        ),
        placeholder: Container(
          color: Colors.black,
          child: const Center(
            child: CircularProgressIndicator(color: Colors.white),
          ),
        ),
        errorBuilder: (context, errorMessage) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Text(
              'Could not load video: $errorMessage',
              style: const TextStyle(color: Colors.white),
              textAlign: TextAlign.center,
            ),
          ),
        ),
      );

      if (mounted) setState(() => _isInitialized = true);
    } catch (e) {
      if (mounted) setState(() => _errorMessage = e.toString());
    }
  }

  void _onVideoProgress() {
    if (_rewardGiven) return;
    final duration = _videoController.value.duration;
    final position = _videoController.value.position;
    if (duration.inMilliseconds > 0 &&
        position.inMilliseconds / duration.inMilliseconds >= 0.9) {
      _rewardGiven = true;
      _awardLectureReward();
    }
  }

  Future<void> _awardLectureReward() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    final lectureId = widget.assetPath.isNotEmpty
        ? widget.assetPath.split('/').last.replaceAll('.mp4', '')
        : widget.title.toLowerCase().replaceAll(' ', '_');
    try {
      // Check if already rewarded for this lecture to avoid duplicates
      final existing = await SupabaseService.client
          .from('reward_transactions')
          .select('id')
          .eq('user_id', user.id)
          .eq('source', 'lecture')
          .eq('source_id', lectureId)
          .maybeSingle();
      if (existing != null) return; // already rewarded

      await RewardService.awardPoints(
        userId: user.id,
        points: _lecturePoints,
        source: 'lecture',
        sourceId: lectureId,
        description: 'Completed lecture: ${widget.title}',
      );

      // Trigger badge/milestone checks
      await RewardService.checkBadgeEligibilityAndCreatePending(user.id);
      await RewardService.checkMilestonesAndCreatePending(user.id);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: _navy,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Row(
              children: [
                const Icon(Icons.star_rounded, color: Colors.amber, size: 20),
                const SizedBox(width: 8),
                Text(
                  '+$_lecturePoints points for completing "${widget.title}"!',
                  style: GoogleFonts.nunito(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        );
      }
    } catch (e) {
      debugPrint('[LectureReward] Error: $e');
    }
  }

  @override
  void dispose() {
    _videoController.removeListener(_onVideoProgress);
    _chewieController?.dispose();
    _videoController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: _navy,
        foregroundColor: Colors.white,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.title,
              style: GoogleFonts.nunito(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            Text(
              widget.subtitle,
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.8),
              ),
            ),
          ],
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_errorMessage != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.error_outline, color: Colors.redAccent, size: 56),
              const SizedBox(height: 16),
              Text(
                'Could not load lecture video',
                style: GoogleFonts.nunito(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                _errorMessage!,
                style: GoogleFonts.nunito(
                  color: Colors.white60,
                  fontSize: 13,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              ElevatedButton.icon(
                onPressed: () {
                  setState(() {
                    _errorMessage = null;
                    _isInitialized = false;
                  });
                  _initPlayer();
                },
                icon: const Icon(Icons.refresh),
                label: Text('Retry', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _navy,
                  foregroundColor: Colors.white,
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (!_isInitialized) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Colors.white, strokeWidth: 3),
            const SizedBox(height: 16),
            Text(
              'Loading lecture...',
              style: GoogleFonts.nunito(color: Colors.white70, fontSize: 14),
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        // Video player — 16:9 aspect ratio
        AspectRatio(
          aspectRatio: 16 / 9,
          child: Chewie(controller: _chewieController!),
        ),

        // Info panel below the video
        Expanded(
          child: Container(
            color: Colors.white,
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: GoogleFonts.nunito(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: _navyLight,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    widget.subtitle,
                    style: GoogleFonts.nunito(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: _navy,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.info_outline, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Watch the full lecture before taking the quiz. '
                        'Use the controls to pause, seek or go fullscreen.',
                        style: GoogleFonts.nunito(
                          fontSize: 13,
                          color: Colors.grey.shade600,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
