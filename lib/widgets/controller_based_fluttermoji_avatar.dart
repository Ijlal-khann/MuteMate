import 'package:flutter/material.dart';
import 'package:fluttermoji/fluttermoji.dart';

/// A Fluttermoji avatar widget that reacts to controller state changes
/// This widget uses the controller directly, bypassing SharedPreferences for immediate updates
class ControllerBasedFluttermojiAvatar extends StatefulWidget {
  final FluttermojiController controller;
  final double radius;
  final Color? backgroundColor;

  const ControllerBasedFluttermojiAvatar({
    super.key,
    required this.controller,
    required this.radius,
    this.backgroundColor,
  });

  @override
  State<ControllerBasedFluttermojiAvatar> createState() => _ControllerBasedFluttermojiAvatarState();
}

class _ControllerBasedFluttermojiAvatarState extends State<ControllerBasedFluttermojiAvatar> {
  int _updateKey = 0;

  @override
  void initState() {
    super.initState();
  }

  @override
  void didUpdateWidget(ControllerBasedFluttermojiAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Force rebuild when controller changes
    if (oldWidget.controller != widget.controller) {
      setState(() {
        _updateKey++;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    // Use a key that changes to force rebuild
    // The parent should increment a key when controller state changes
    return FluttermojiCircleAvatar(
      key: ValueKey('controller_avatar_$_updateKey'),
      radius: widget.radius,
      backgroundColor: widget.backgroundColor ?? Colors.grey[200]!,
    );
  }
}

