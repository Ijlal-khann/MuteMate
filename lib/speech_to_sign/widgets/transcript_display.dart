import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/speech_to_sign_provider.dart';

/// Displays the live speech transcript and the sign word chips.
class TranscriptDisplay extends StatelessWidget {
  const TranscriptDisplay({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<SpeechToSignProvider>(
      builder: (context, provider, _) {
        final transcript = provider.transcript;
        final signs = provider.signQueue;
        final hasContent = transcript.isNotEmpty || signs.isNotEmpty;

        if (!hasContent && provider.status == SpeechToSignStatus.idle) {
          return const SizedBox.shrink();
        }

        final theme = Theme.of(context);

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: theme.colorScheme.primary.withValues(alpha: 0.08),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (transcript.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.record_voice_over_rounded,
                          size: 16, color: theme.colorScheme.primary),
                      const SizedBox(width: 6),
                      Text(
                        'Recognized speech',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.primary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(transcript, style: theme.textTheme.bodyMedium),
                  if (signs.isNotEmpty) const Divider(height: 20),
                ],
                if (signs.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(Icons.sign_language_rounded,
                          size: 16, color: theme.colorScheme.secondary),
                      const SizedBox(width: 6),
                      Text(
                        'Sign sequence',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.secondary,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  _SignChips(
                      signs: signs,
                      currentIndex: provider.currentSignIndex),
                ],
                if (provider.status == SpeechToSignStatus.error)
                  _ErrorBanner(message: provider.errorMessage),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SignChips extends StatelessWidget {
  final List<dynamic> signs;
  final int currentIndex;

  const _SignChips({required this.signs, required this.currentIndex});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: List.generate(signs.length, (i) {
        final sign = signs[i];
        final isCurrent = i == currentIndex;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          child: Chip(
            label: Text(
              sign.word.toUpperCase(),
              style: TextStyle(
                fontSize: 11,
                fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                color: isCurrent
                    ? theme.colorScheme.onPrimary
                    : theme.colorScheme.onSurfaceVariant,
              ),
            ),
            backgroundColor: isCurrent
                ? theme.colorScheme.primary
                : theme.colorScheme.surfaceContainerHighest,
            side: BorderSide.none,
            padding: const EdgeInsets.symmetric(horizontal: 4),
          ),
        );
      }),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              size: 18,
              color: Theme.of(context).colorScheme.onErrorContainer),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onErrorContainer,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
