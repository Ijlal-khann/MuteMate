import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/utils/responsive_helper.dart';

// Data model for a chat message
class Message {
  final String text;
  final bool isFromUser;

  Message({required this.text, required this.isFromUser});
}

class SignBuddyAiScreen extends StatefulWidget {
  static const String routeName = '/signbuddy-ai';
  const SignBuddyAiScreen({super.key});

  @override
  State<SignBuddyAiScreen> createState() => _SignBuddyAiScreenState();
}

class _SignBuddyAiScreenState extends State<SignBuddyAiScreen> {
  final TextEditingController _controller = TextEditingController();
  final List<Message> _messages = [
    Message(
      text: "Hello! I'm SignBuddy, your AI assistant. How can I help you support your child's sign language journey today?",
      isFromUser: false,
    ),
  ];

  void _sendMessage() {
    final text = _controller.text;
    if (text.isEmpty) return;

    setState(() {
      _messages.add(Message(text: text, isFromUser: true));
    });
    _controller.clear();

    // Simulate AI response after a short delay
    Future.delayed(const Duration(milliseconds: 500), () {
      setState(() {
        _messages.add(
          Message(text: "That's a great question! Let me find the best information for you...", isFromUser: false),
        );
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color primaryColor = const Color(0xFF2C3E50);

    return Scaffold(
      backgroundColor: const Color(0xFFECF0F1),
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text('SignBuddy AI', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(16.0),
              itemCount: _messages.length,
              itemBuilder: (context, index) {
                final message = _messages[index];
                return _buildChatBubble(message, primaryColor);
              },
            ),
          ),
          _buildInputArea(primaryColor),
        ],
      ),
    );
  }

  Widget _buildChatBubble(Message message, Color primaryColor) {
    return Align(
      alignment: message.isFromUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        decoration: BoxDecoration(
          color: message.isFromUser ? primaryColor : Colors.white,
          borderRadius: BorderRadius.circular(16).subtract(
            message.isFromUser
                ? const BorderRadius.only(bottomRight: Radius.circular(12))
                : const BorderRadius.only(bottomLeft: Radius.circular(12)),
          ),
        ),
        child: Text(
          message.text,
          style: TextStyle(
            color: message.isFromUser ? Colors.white : Colors.black87,
          ),
        ),
      ),
    );
  }

  Widget _buildInputArea(Color primaryColor) {
    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.all(12.0),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _controller,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFECF0F1),
                  hintText: 'Ask a question...',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 10),
            IconButton(
              onPressed: _sendMessage,
              icon: const Icon(Icons.send_rounded),
              style: IconButton.styleFrom(
                backgroundColor: primaryColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.all(12),
              ),
            ),
          ],
        ),
      ),
    );
  }
}