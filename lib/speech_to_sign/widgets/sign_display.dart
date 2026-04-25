import 'dart:async';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/sign_entry.dart';
import '../providers/speech_to_sign_provider.dart';
import 'native_gif_image_stub.dart'
    if (dart.library.html) 'native_gif_image_web.dart';

/// Plays ASL sign GIFs sequentially from the [SpeechToSignProvider].
class SignDisplay extends StatefulWidget {
  const SignDisplay({super.key});

  @override
  State<SignDisplay> createState() => _SignDisplayState();
}

class _SignDisplayState extends State<SignDisplay> {
  Timer? _advanceTimer;
  int _lastScheduledIndex = -1;

  @override
  void dispose() {
    _advanceTimer?.cancel();
    super.dispose();
  }

  void _scheduleAdvance(
      SignEntry sign, int index, SpeechToSignProvider provider) {
    if (index == _lastScheduledIndex) return;
    _lastScheduledIndex = index;
    _advanceTimer?.cancel();
    _advanceTimer = Timer(sign.duration, () {
      if (mounted) provider.nextSign();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SpeechToSignProvider>(
      builder: (context, provider, _) {
        final sign = provider.currentSign;
        final isDisplaying = provider.isDisplaying;
        final currentIndex = provider.currentSignIndex;

        if (isDisplaying && sign != null) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _scheduleAdvance(sign, currentIndex, provider);
          });
        } else if (!isDisplaying) {
          _advanceTimer?.cancel();
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 300),
              child: _buildMediaFrame(context, sign, currentIndex),
            ),
            const SizedBox(height: 16),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                sign != null ? sign.word.toUpperCase() : '',
                key: ValueKey(sign?.word),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2,
                    ),
              ),
            ),
            if (sign != null && _movementHint(sign.word) != null) ...[
              const SizedBox(height: 8),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 200),
                child: Container(
                  key: ValueKey('hint_${sign.word}'),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.tertiaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _movementHint(sign.word)!,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context)
                              .colorScheme
                              .onTertiaryContainer,
                        ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 8),
            if (provider.signQueue.isNotEmpty)
              _buildProgress(context, provider),
          ],
        );
      },
    );
  }

  String? _movementHint(String letter) {
    switch (letter.toUpperCase()) {
      case 'J':
        return 'Trace a J-shape downward';
      case 'Z':
        return 'Trace a Z-shape with your index finger';
      default:
        return null;
    }
  }

  Widget _buildMediaFrame(BuildContext context, SignEntry? sign, int index) {
    final theme = Theme.of(context);
    final bg = theme.colorScheme.surfaceContainerHighest;

    if (sign == null) return _EmptyFrame(color: bg);

    final Widget content = sign.isAsset
        ? Image.asset(
            sign.assetPath!,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => _LetterFallback(text: sign.word),
          )
        : _fallbackImage(sign);

    return Container(
      key: ValueKey('${sign.word}_$index'),
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: theme.colorScheme.primary.withValues(alpha: 0.18),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }

  Widget _fallbackImage(SignEntry sign) {
    if (sign.gifUrl == null) return _LetterFallback(text: sign.word);

    final letterBehind = _LetterFallback(text: sign.word);

    if (kIsWeb) {
      final webImg = buildNativeWebImage(sign.gifUrl!, fit: BoxFit.contain);
      if (webImg != null) {
        return Stack(
          fit: StackFit.expand,
          children: [letterBehind, webImg],
        );
      }
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        letterBehind,
        Image.network(
          sign.gifUrl!,
          fit: BoxFit.contain,
          gaplessPlayback: true,
          errorBuilder: (_, __, ___) => const SizedBox.shrink(),
        ),
      ],
    );
  }

  Widget _buildProgress(BuildContext context, SpeechToSignProvider provider) {
    final total = provider.signQueue.length;
    final current = provider.currentSignIndex + 1;
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(
          '$current / $total',
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        const SizedBox(height: 6),
        SizedBox(
          width: 220,
          child: LinearProgressIndicator(
            value: total > 0 ? current / total : 0,
            borderRadius: BorderRadius.circular(4),
            minHeight: 6,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.outlined(
              icon: const Icon(Icons.skip_previous_rounded),
              tooltip: 'Replay from start',
              onPressed: provider.signQueue.isNotEmpty
                  ? () {
                      _lastScheduledIndex = -1;
                      provider.replayAll();
                    }
                  : null,
            ),
            const SizedBox(width: 8),
            IconButton.outlined(
              icon: const Icon(Icons.skip_next_rounded),
              tooltip: 'Next sign',
              onPressed: provider.hasMoreSigns ? provider.nextSign : null,
            ),
          ],
        ),
      ],
    );
  }
}

class _EmptyFrame extends StatelessWidget {
  final Color color;
  const _EmptyFrame({required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 300,
      height: 300,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.sign_language_rounded,
              size: 72,
              color: Theme.of(context).colorScheme.primary.withValues(alpha: 0.4)),
          const SizedBox(height: 16),
          Text(
            'Signs will appear here',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
          ),
        ],
      ),
    );
  }
}

class _LetterFallback extends StatelessWidget {
  final String text;
  const _LetterFallback({required this.text});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSingleLetter = text.trim().length == 1;
    return Container(
      color: theme.colorScheme.primaryContainer,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              text.toUpperCase(),
              style: (isSingleLetter
                      ? theme.textTheme.displayLarge
                      : theme.textTheme.headlineLarge)
                  ?.copyWith(
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.onPrimaryContainer,
                letterSpacing: isSingleLetter ? 0 : 4,
              ),
            ),
            if (isSingleLetter) ...[
              const SizedBox(height: 8),
              Text(
                'ASL · ${text.toUpperCase()}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onPrimaryContainer
                      .withValues(alpha: 0.6),
                  letterSpacing: 2,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
