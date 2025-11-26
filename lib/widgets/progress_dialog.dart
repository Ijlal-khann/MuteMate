import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

class ProgressDialog extends StatelessWidget {
  final String title;
  final String description;
  final int currentProgress;
  final int targetProgress;
  final IconData icon;
  final Color color;
  final String motivationalMessage;

  const ProgressDialog({
    super.key,
    required this.title,
    required this.description,
    required this.currentProgress,
    required this.targetProgress,
    required this.icon,
    required this.color,
    this.motivationalMessage = 'Keep going! You can do it!',
  });

  static void show(
    BuildContext context, {
    required String title,
    required String description,
    required int currentProgress,
    required int targetProgress,
    required IconData icon,
    required Color color,
    String motivationalMessage = 'Keep going! You can do it!',
  }) {
    showDialog(
      context: context,
      builder: (context) => ProgressDialog(
        title: title,
        description: description,
        currentProgress: currentProgress,
        targetProgress: targetProgress,
        icon: icon,
        color: color,
        motivationalMessage: motivationalMessage,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final progress = targetProgress > 0 ? (currentProgress / targetProgress).clamp(0.0, 1.0) : 0.0;
    final remaining = (targetProgress - currentProgress).clamp(0, targetProgress);

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icon
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 50,
                color: Colors.grey[400],
              ),
            ),
            const SizedBox(height: 20),

            // Title with lock icon
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.lock_outline, color: Colors.grey[600], size: 20),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    title,
                    style: GoogleFonts.nunito(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Description
            Text(
              description,
              style: GoogleFonts.nunito(
                fontSize: 14,
                color: Colors.grey[600],
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),

            // Progress section
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  // Progress bar
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: LinearProgressIndicator(
                      value: progress,
                      minHeight: 12,
                      backgroundColor: Colors.grey[300],
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Progress text
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Progress',
                        style: GoogleFonts.nunito(
                          fontSize: 14,
                          color: Colors.grey[700],
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        '$currentProgress / $targetProgress',
                        style: GoogleFonts.nunito(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                    ],
                  ),

                  if (remaining > 0) ...[
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.trending_up, size: 16, color: Colors.orange[700]),
                          const SizedBox(width: 6),
                          Text(
                            '$remaining more to go!',
                            style: GoogleFonts.nunito(
                              fontSize: 13,
                              color: Colors.orange[700],
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Motivational message
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: color.withOpacity(0.3)),
              ),
              child: Row(
                children: [
                  Icon(Icons.emoji_events, color: color, size: 24),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      motivationalMessage,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Close button
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: color,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  'Got it!',
                  style: GoogleFonts.nunito(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}



