import 'package:flutter/material.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class FeatureLectureScreen extends StatelessWidget {
  static const String routeName = '/feature-lecture';
  const FeatureLectureScreen({super.key});

  Color get primaryBlue => const Color(0xFF64B5F6);
  Color get lightBlue => const Color(0xFFE3F2FD);

  @override
  Widget build(BuildContext context) {
    Widget sectionHeader(String title, {IconData icon = Icons.folder_open}) {
      return Padding(
        padding: EdgeInsets.fromLTRB(
          ResponsiveHelper.responsiveSpacing(context, mobile: 12, tablet: 16, desktop: 20),
          ResponsiveHelper.responsiveSpacing(context, mobile: 12, tablet: 16, desktop: 20),
          ResponsiveHelper.responsiveSpacing(context, mobile: 12, tablet: 16, desktop: 20),
          ResponsiveHelper.responsiveSpacing(context, mobile: 6, tablet: 8, desktop: 10),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: primaryBlue),
            const SizedBox(width: 8),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: primaryBlue,
                    fontWeight: FontWeight.w900,
                  ),
            ),
          ],
        ),
      );
    }

    Widget lectureCard({
      required String title,
      required String status,
      double? progress,
      bool locked = false,
      VoidCallback? onTap,
    }) {
      final Color cardColor = Colors.white;
      return Opacity(
        opacity: locked ? 0.65 : 1,
        child: InkWell(
          onTap: locked ? null : onTap,
          borderRadius: BorderRadius.circular(20),
          child: Ink(
            decoration: BoxDecoration(
              color: cardColor,
              borderRadius: BorderRadius.circular(20),
              boxShadow: <BoxShadow>[
                BoxShadow(color: Colors.black12.withOpacity(0.08), blurRadius: 10, offset: const Offset(0, 6)),
              ],
              border: Border.all(color: lightBlue, width: 2),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: <Widget>[
                  Container(
                    height: 56,
                    width: 56,
                    decoration: BoxDecoration(
                      color: lightBlue,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      locked ? Icons.lock : Icons.play_circle_fill,
                      color: primaryBlue,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title,
                          style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16),
                        ),
                        const SizedBox(height: 6),
                        if (progress != null) ...<Widget>[
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              minHeight: 8,
                              value: progress,
                              color: primaryBlue,
                              backgroundColor: lightBlue,
                            ),
                          ),
                          const SizedBox(height: 6),
                        ],
                        Text(
                          status,
                          style: TextStyle(
                            color: locked ? Colors.grey[600] : primaryBlue,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.chevron_right),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF7FAFF),
      appBar: AppBar(
        title: const Text('Lectures'),
        backgroundColor: primaryBlue,
        foregroundColor: Colors.white,
      ),
      body: ListView(
        children: <Widget>[
          // Theme 1
          sectionHeader('Theme 1: Greetings & Emotions', icon: Icons.emoji_emotions_outlined),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: <Widget>[
                lectureCard(
                  title: 'Lecture 1: Basic Greetings',
                  status: 'Completed',
                  progress: 1,
                  onTap: () {},
                ),
                const SizedBox(height: 12),
                lectureCard(
                  title: 'Lecture 2: Expressing Joy',
                  status: 'In Progress — 50% (Quiz-gated)',
                  progress: 0.5,
                  onTap: () async {
                    // Quiz screen will handle face verification automatically
                    final bool? passed = await Navigator.pushNamed(
                      context,
                      '/quiz',
                      arguments: null,
                    ) as bool?;
                    if (passed == true && context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Quiz passed! Next lecture unlocked.')),
                      );
                    }
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Theme 2
          sectionHeader('Theme 2: Daily Life', icon: Icons.restaurant_menu),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: <Widget>[
                lectureCard(
                  title: 'Lecture 3: Asking for Food',
                  status: 'Locked — Complete previous quiz to unlock',
                  locked: true,
                  onTap: () {},
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}


