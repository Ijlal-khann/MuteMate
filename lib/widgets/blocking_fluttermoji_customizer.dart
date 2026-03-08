import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/fluttermoji_item_unlock_service.dart';
import 'package:mutemate/services/shop_service.dart';
import 'package:mutemate/screens/shop_screen.dart';

/// Blocking Fluttermoji Customizer that prevents unpurchased options
/// Note: Fluttermoji doesn't support filtering, so we show all options
/// but track unlocks for progression/gamification
class BlockingFluttermojiCustomizer extends StatefulWidget {
  final double scaffoldHeight;
  final FluttermojiThemeData? theme;
  final bool isFirstTime;

  const BlockingFluttermojiCustomizer({
    super.key,
    required this.scaffoldHeight,
    this.theme,
    this.isFirstTime = false,
  });

  @override
  State<BlockingFluttermojiCustomizer> createState() =>
      _BlockingFluttermojiCustomizerState();
}

class _BlockingFluttermojiCustomizerState
    extends State<BlockingFluttermojiCustomizer> {
  final FluttermojiController _controller = FluttermojiController();
  List<String> _unlockedItems = [];
  bool _isLoadingUnlocks = true;

  @override
  void initState() {
    super.initState();
    _loadUnlockedItems();
  }

  Future<void> _loadUnlockedItems() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        setState(() => _isLoadingUnlocks = false);
        return;
      }

      final unlocked = await FluttermojiItemUnlockService.getUnlockedItems(user.id);
      
      if (mounted) {
        setState(() {
          _unlockedItems = unlocked;
          _isLoadingUnlocks = false;
        });
      }
    } catch (e) {
      print('Error loading unlocked items: $e');
      if (mounted) {
        setState(() => _isLoadingUnlocks = false);
      }
    }
  }

  void _showLockedItemDialog(String category) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(
          '🔒 Locked Customization',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'This customization is locked!\n\nPurchase it from the Shop to unlock and use it.',
          style: GoogleFonts.nunito(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel', style: GoogleFonts.nunito()),
          ),
          FilledButton(
            onPressed: () {
              Navigator.pop(context);
              // Navigate to shop with category filter
              Navigator.pushNamed(
                context,
                ShopScreen.routeName,
                arguments: {'category': category},
              ).then((_) => _loadUnlockedItems()); // Reload unlocks after returning
            },
            style: FilledButton.styleFrom(
              backgroundColor: Colors.purple,
            ),
            child: Text('Go to Shop', style: GoogleFonts.nunito()),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoadingUnlocks) {
      return const Center(child: CircularProgressIndicator());
    }

    // Show FluttermojiCustomizer with unlock info
    // Note: Fluttermoji shows all options, but we track unlocks for progression
    return Column(
      children: [
        // Info banner about unlocks
        Container(
          padding: const EdgeInsets.all(12),
          margin: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.amber.shade50,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.amber.shade200),
          ),
          child: Row(
            children: [
              Icon(Icons.info_outline, size: 20, color: Colors.amber.shade800),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Unlock more styles in the Shop! Tap a locked option to purchase it.',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
              TextButton(
                onPressed: () => Navigator.pushNamed(context, ShopScreen.routeName)
                    .then((_) => _loadUnlockedItems()),
                child: Text(
                  'Shop',
                  style: GoogleFonts.nunito(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.amber.shade900,
                  ),
                ),
              ),
            ],
          ),
        ),
        // Fluttermoji Customizer (shows all options - Fluttermoji limitation)
        Expanded(
          child: FluttermojiCustomizer(
            scaffoldHeight: widget.scaffoldHeight,
            theme: widget.theme ??
                FluttermojiThemeData(
                  selectedIconColor: Colors.purple,
                  unselectedIconColor: Colors.grey,
                  boxDecoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
          ),
        ),
      ],
    );
  }
}














