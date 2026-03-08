import 'package:flutter/material.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// A refreshable Fluttermoji avatar that can be forced to reload
class RefreshableFluttermojiAvatar extends StatefulWidget {
  final double radius;
  final Color? backgroundColor;
  final int refreshKey; // When this changes, avatar reloads

  const RefreshableFluttermojiAvatar({
    super.key,
    required this.radius,
    this.backgroundColor,
    required this.refreshKey,
  });

  @override
  State<RefreshableFluttermojiAvatar> createState() => _RefreshableFluttermojiAvatarState();
}

class _RefreshableFluttermojiAvatarState extends State<RefreshableFluttermojiAvatar> {
  FluttermojiController? _controller;
  String? _currentString;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAvatar();
  }

  @override
  void didUpdateWidget(RefreshableFluttermojiAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.refreshKey != widget.refreshKey) {
      _loadAvatar();
    }
  }

  Future<void> _loadAvatar() async {
    setState(() => _isLoading = true);
    
    try {
      // Dispose old controller
      _controller?.dispose();
      
      // Get current string from SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      _currentString = prefs.getString('fluttermoji');
      
      // Wait a bit to ensure data is ready
      await Future.delayed(const Duration(milliseconds: 100));
      
      // Create new controller
      _controller = FluttermojiController();
      _controller!.setFluttermoji();
      
      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      print('Error loading avatar: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _controller == null) {
      return SizedBox(
        width: widget.radius * 2,
        height: widget.radius * 2,
        child: const CircularProgressIndicator(strokeWidth: 2),
      );
    }

    return FluttermojiCircleAvatar(
      key: ValueKey('refreshable_${widget.refreshKey}_$_currentString'),
      radius: widget.radius,
      backgroundColor: widget.backgroundColor ?? Colors.grey[200]!,
    );
  }
}











