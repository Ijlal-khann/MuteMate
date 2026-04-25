import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/speech_to_sign_provider.dart';

/// Animated microphone button that controls speech recognition.
class MicButton extends StatefulWidget {
  const MicButton({super.key});

  @override
  State<MicButton> createState() => _MicButtonState();
}

class _MicButtonState extends State<MicButton>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.18).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<SpeechToSignProvider>(
      builder: (context, provider, _) {
        final isListening = provider.isListening;
        final isInitializing =
            provider.status == SpeechToSignStatus.initializing ||
                provider.status == SpeechToSignStatus.searching ||
                provider.status == SpeechToSignStatus.processing;

        if (isListening) {
          _pulseController.repeat(reverse: true);
        } else {
          _pulseController.stop();
          _pulseController.reset();
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedBuilder(
              animation: _pulseAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: isListening ? _pulseAnimation.value : 1.0,
                  child: child,
                );
              },
              child: _MicFab(
                isListening: isListening,
                isLoading: isInitializing,
                onPressed: isInitializing
                    ? null
                    : () => _handleTap(provider, context),
              ),
            ),
            const SizedBox(height: 10),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _statusLabel(provider),
                key: ValueKey(provider.status),
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: isListening
                          ? Theme.of(context).colorScheme.error
                          : Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
              ),
            ),
          ],
        );
      },
    );
  }

  Future<void> _handleTap(
      SpeechToSignProvider provider, BuildContext context) async {
    if (provider.isListening) {
      await provider.stopListening();
    } else {
      await provider.startListening();
    }
  }

  String _statusLabel(SpeechToSignProvider provider) {
    switch (provider.status) {
      case SpeechToSignStatus.initializing:
        return 'Initializing…';
      case SpeechToSignStatus.listening:
        return 'Listening…';
      case SpeechToSignStatus.processing:
        return 'Processing…';
      case SpeechToSignStatus.searching:
        return 'Finding signs…';
      case SpeechToSignStatus.displaying:
        return 'Tap mic to speak again';
      case SpeechToSignStatus.error:
        return 'Error — tap to retry';
      case SpeechToSignStatus.idle:
        return 'Tap to speak';
    }
  }
}

class _MicFab extends StatelessWidget {
  final bool isListening;
  final bool isLoading;
  final VoidCallback? onPressed;

  const _MicFab({
    required this.isListening,
    required this.isLoading,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return FloatingActionButton.large(
      onPressed: onPressed,
      backgroundColor: isListening ? colorScheme.error : colorScheme.primary,
      foregroundColor: isListening ? colorScheme.onError : colorScheme.onPrimary,
      heroTag: 'mic_button_s2s',
      elevation: 6,
      child: isLoading
          ? const SizedBox(
              width: 28,
              height: 28,
              child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
            )
          : Icon(
              isListening ? Icons.stop_rounded : Icons.mic_rounded,
              size: 38,
            ),
    );
  }
}
