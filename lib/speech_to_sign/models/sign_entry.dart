/// Represents a single ASL sign to be displayed.
class SignEntry {
  final String word;

  /// MP4 video URL (preferred — shown as looping video).
  final String? videoUrl;

  /// GIF/image URL fallback (used when no video URL available).
  final String? gifUrl;

  /// Local asset path for bundled files.
  final String? assetPath;

  /// Attribution source, e.g. "lifeprint", "local".
  final String source;

  /// How long to show this sign before auto-advancing to the next.
  final Duration duration;

  const SignEntry({
    required this.word,
    this.videoUrl,
    this.gifUrl,
    this.assetPath,
    this.source = '',
    this.duration = const Duration(seconds: 3),
  }) : assert(
          videoUrl != null || gifUrl != null || assetPath != null,
          'At least one of videoUrl, gifUrl, or assetPath must be provided.',
        );

  bool get hasVideo => videoUrl != null;
  bool get isAsset => assetPath != null && videoUrl == null && gifUrl == null;

  @override
  String toString() => 'SignEntry(word: $word, source: $source)';
}
