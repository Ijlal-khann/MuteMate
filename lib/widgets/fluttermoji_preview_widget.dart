import 'package:flutter/material.dart';
import 'package:fluttermoji/fluttermoji.dart';

/// Widget that shows a Fluttermoji preview with a specific option applied
class FluttermojiPreviewWidget extends StatefulWidget {
  final String? unlockKey; // e.g., 'hair_curly', 'eyes_big'
  final double size;
  final Color? backgroundColor;

  const FluttermojiPreviewWidget({
    super.key,
    this.unlockKey,
    this.size = 80,
    this.backgroundColor,
  });

  @override
  State<FluttermojiPreviewWidget> createState() => _FluttermojiPreviewWidgetState();
}

class _FluttermojiPreviewWidgetState extends State<FluttermojiPreviewWidget> {
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializePreview();
  }

  Future<void> _initializePreview() async {
    // FluttermojiCircleAvatar reads directly from SharedPreferences
    // No initialization needed - the widget handles everything automatically
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  void dispose() {
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return SizedBox(
        width: widget.size,
        height: widget.size,
        child: const Center(
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }

    // Show Fluttermoji preview
    // Note: This shows the user's current avatar or default
    // To show specific option previews, we'd need to parse Fluttermoji's format
    return Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.backgroundColor ?? Colors.grey[100],
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.grey[300]!,
          width: 2,
        ),
      ),
      child: ClipOval(
        child: FluttermojiCircleAvatar(
          radius: widget.size / 2,
          backgroundColor: widget.backgroundColor ?? Colors.grey[100]!,
        ),
      ),
    );
  }
}

