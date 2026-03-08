import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/fluttermoji_item_unlock_service.dart';
import 'package:mutemate/services/shop_service.dart';
import 'package:mutemate/screens/shop_screen.dart';

/// Wrapper around FluttermojiCustomizer that blocks unpurchased options
class UnlockableFluttermojiCustomizer extends StatefulWidget {
  final double scaffoldHeight;
  final FluttermojiThemeData? theme;
  final bool isFirstTime;

  const UnlockableFluttermojiCustomizer({
    super.key,
    required this.scaffoldHeight,
    this.theme,
    this.isFirstTime = false,
  });

  @override
  State<UnlockableFluttermojiCustomizer> createState() =>
      _UnlockableFluttermojiCustomizerState();
}

class _UnlockableFluttermojiCustomizerState
    extends State<UnlockableFluttermojiCustomizer> {
  final FluttermojiController _controller = FluttermojiController();
  List<String> _unlockedItems = [];
  Map<String, List<String>> _unlockedByCategory = {};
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

      // Get all unlocked items
      final unlocked = await FluttermojiItemUnlockService.getUnlockedItems(user.id);
      
      // Group by category
      final byCategory = <String, List<String>>{};
      for (var unlockKey in unlocked) {
        // Extract category from unlock_key (e.g., 'hair_curly' -> 'hair')
        final category = unlockKey.split('_').first;
        byCategory.putIfAbsent(category, () => []).add(unlockKey);
      }

      if (mounted) {
        setState(() {
          _unlockedItems = unlocked;
          _unlockedByCategory = byCategory;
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
          'Locked Item',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Text(
          'This customization is locked. Purchase it from the Shop to unlock!',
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

    // Show FluttermojiCustomizer with unlock overlay messages
    return Stack(
      children: [
        // Fluttermoji Customizer (always visible, but items are tracked)
        FluttermojiCustomizer(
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
        
        // Info banner about unlocks
        Positioned(
          top: 0,
          left: 0,
          right: 0,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.amber.shade50,
              border: Border(
                bottom: BorderSide(color: Colors.amber.shade200),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.info_outline, size: 20, color: Colors.amber.shade800),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Purchase more styles in the Shop!',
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
        ),
      ],
    );
  }
}














