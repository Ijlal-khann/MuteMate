import 'package:flutter/material.dart';

class WordBadge extends StatelessWidget {
  final String word;
  final int colorIndex;

  const WordBadge({super.key, required this.word, this.colorIndex = 0});

  static const List<List<Color>> _gradients = [
    [Color(0xFF7C4DFF), Color(0xFFB388FF)],
    [Color(0xFFFF6D00), Color(0xFFFFAB40)],
    [Color(0xFFE91E63), Color(0xFFF48FB1)],
    [Color(0xFF00BCD4), Color(0xFF80DEEA)],
    [Color(0xFF43A047), Color(0xFFA5D6A7)],
    [Color(0xFFF9A825), Color(0xFFFFECB3)],
  ];

  @override
  Widget build(BuildContext context) {
    final gradient = _gradients[colorIndex % _gradients.length];

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 400),
      switchInCurve: Curves.elasticOut,
      switchOutCurve: Curves.easeIn,
      transitionBuilder: (child, animation) {
        return ScaleTransition(scale: animation, child: child);
      },
      child: Container(
        key: ValueKey(word),
        padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 18),
        decoration: BoxDecoration(
          gradient: LinearGradient(colors: gradient),
          borderRadius: BorderRadius.circular(50),
          boxShadow: [
            BoxShadow(
              color: gradient[0].withValues(alpha: 0.4),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Text(
          word.toUpperCase().replaceAll('_', ' '),
          style: const TextStyle(
            fontSize: 40,
            fontWeight: FontWeight.w900,
            color: Colors.white,
            letterSpacing: 2,
          ),
        ),
      ),
    );
  }
}
