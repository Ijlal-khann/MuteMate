import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// Enum to manage the current input mode
enum InputMode { speech, camera }

class FeatureInstructorScreen extends StatefulWidget {
  static const String routeName = '/feature-instructor';
  const FeatureInstructorScreen({super.key});

  @override
  State<FeatureInstructorScreen> createState() => _FeatureInstructorScreenState();
}

class _FeatureInstructorScreenState extends State<FeatureInstructorScreen> {
  // --- State Variables ---
  InputMode _currentMode = InputMode.speech;
  final List<_Message> _messages = [
    // UPDATED: Initial message for translator
    const _Message(sender: 'System', text: 'Ready to translate. Select an input mode below to begin.'),
  ];

  // --- UI Colors ---
  final Color primaryColor = Colors.indigo.shade600;
  final Color lightBgColor = Colors.indigo.shade50;

  // --- Logic for Handling Inputs ---

  // Simulate receiving speech input and getting a sign language translation
  void _handleSpeechInput() {
    setState(() {
      _messages.add(const _Message(sender: 'You', text: 'How are you?'));
      _messages.add(const _Message(sender: 'System', text: 'Translating to sign...'));
    });
  }

  // Simulate opening the camera for sign recognition
  void _handleCameraInput() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: primaryColor,
        content: const Text('Opening camera to translate sign to speech...'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        // UPDATED: AppBar title reflects new purpose
        title: Text('Real-Time Translator', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: <Widget>[
          // 3D Avatar Area for displaying signs
          Container(
            height: 200,
            width: double.infinity,
            color: lightBgColor,
            child: const Center(
              child: Text(
                '3D Avatar Translation Area',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.black54),
              ),
            ),
          ),
          // Translation history
          Expanded(
            child: ListView.builder(
              padding: ResponsiveHelper.responsivePadding(context),
              itemCount: _messages.length,
              itemBuilder: (BuildContext context, int index) {
                final message = _messages[index];
                final isYou = message.sender == 'You';
                return Align(
                  alignment: isYou ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 5),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
                    decoration: BoxDecoration(
                      color: isYou ? primaryColor : const Color(0xFFE8EAF6),
                      borderRadius: BorderRadius.circular(16).subtract(
                        isYou ? const BorderRadius.only(bottomRight: Radius.circular(12)) : const BorderRadius.only(bottomLeft: Radius.circular(12)),
                      ),
                    ),
                    child: Text(
                      message.text,
                      style: TextStyle(fontWeight: FontWeight.w500, color: isYou ? Colors.white : Colors.black87),
                    ),
                  ),
                );
              },
            ),
          ),
          // Dynamic Input Area
          _buildInputArea(),
        ],
      ),
    );
  }

  /// Builds the bottom input panel with a mode switcher and contextual buttons.
  Widget _buildInputArea() {
    return SafeArea(
      top: false,
      child: Container(
        padding: ResponsiveHelper.responsivePadding(context),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Column(
          children: [
            // Mode Switcher (Speech vs. Camera)
            ToggleButtons(
              isSelected: [_currentMode == InputMode.speech, _currentMode == InputMode.camera],
              onPressed: (index) {
                setState(() {
                  _currentMode = index == 0 ? InputMode.speech : InputMode.camera;
                });
              },
              borderRadius: BorderRadius.circular(8.0),
              selectedColor: Colors.white,
              fillColor: primaryColor,
              color: primaryColor,
              constraints: BoxConstraints(minHeight: 40.0, minWidth: (MediaQuery.of(context).size.width - 48) / 2),
              children: const [
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.mic), SizedBox(width: 8), Text('Speech-to-Sign')]),
                Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.camera_alt), SizedBox(width: 8), Text('Sign-to-Speech')]),
              ],
            ),
            const SizedBox(height: 12),
            // Contextual Input Button
            if (_currentMode == InputMode.speech)
              IconButton(
                icon: const Icon(Icons.mic, size: 32),
                onPressed: _handleSpeechInput,
                style: IconButton.styleFrom(
                  backgroundColor: lightBgColor,
                  foregroundColor: primaryColor,
                  padding: ResponsiveHelper.responsivePadding(context),
                ),
                tooltip: 'Tap to Speak',
              )
            else
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.videocam),
                  label: const Text('Start Sign Recognition'),
                  onPressed: _handleCameraInput,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    backgroundColor: primaryColor,
                    foregroundColor: Colors.white,
                    textStyle: GoogleFonts.nunito(fontWeight: FontWeight.bold),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

// Data model for a message
class _Message {
  final String sender;
  final String text;
  const _Message({required this.sender, required this.text});
}