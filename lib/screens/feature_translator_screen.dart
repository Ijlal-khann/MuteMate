import 'package:flutter/material.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class FeatureTranslatorScreen extends StatefulWidget {
  static const String routeName = '/feature-translator';
  const FeatureTranslatorScreen({super.key});

  @override
  State<FeatureTranslatorScreen> createState() => _FeatureTranslatorScreenState();
}

class _FeatureTranslatorScreenState extends State<FeatureTranslatorScreen> {
  String outputText = '—';
  int confidence = 0; // percentage
  String status = 'Listening...';

  Color get yellow => const Color(0xFFEDCA0E);
  Color get lightyellow => const Color(0xFFEFF956);

  void _simulateRecognition() {
    setState(() {
      outputText = 'Hello';
      confidence = 95;
      status = 'Sign Recognized!';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7FFF8),
      appBar: AppBar(
        title: const Text('Instructor'),
        backgroundColor: Colors.yellow,
        foregroundColor: Colors.white,
      ),
      body: SafeArea(
        child: Padding(
          padding: ResponsiveHelper.responsivePadding(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              // Dominant camera view
              Container(
                height: 280,
                decoration: BoxDecoration(
                  color: lightyellow,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: yellow, width: 2),
                ),
                child: const Center(
                  child: Text('Camera View: Sign Recognition Active', style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(height: 14),
              // Translated output card
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                child: Padding(
                  padding: ResponsiveHelper.responsivePadding(context),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      Text('I Signed: $outputText', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                      const SizedBox(height: 8),
                      Row(
                        children: <Widget>[
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(color: lightyellow, borderRadius: BorderRadius.circular(16)),
                            child: Text('Confidence: ${confidence.clamp(0, 100)}% ',
                                style: const TextStyle(fontWeight: FontWeight.w800)),
                          ),
                          const SizedBox(width: 10),
                          Text(status, style: TextStyle(color: yellow, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              const Spacer(),
              // Single, child-friendly control to simulate recognition
              SizedBox(
                height: 56,
                child: ElevatedButton.icon(
                  onPressed: _simulateRecognition,
                  icon: const Icon(Icons.videocam_rounded, color: Colors.black87),
                  label: const Text('Start / Simulate Recognition', style: TextStyle(fontWeight: FontWeight.w900)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: yellow,
                    foregroundColor: Colors.black87,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}


