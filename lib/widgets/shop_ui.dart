import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/widgets/character_avatar_grid.dart';

/// Shop UI widget with category tabs (Free, Points, Gems)
class ShopUI extends StatefulWidget {
  final VoidCallback? onAvatarUpdated;
  final FluttermojiController? sharedController;
  final ValueChanged<int>? onTabChanged; // Callback for tab changes
  
  const ShopUI({
    super.key, 
    this.onAvatarUpdated, 
    this.sharedController,
    this.onTabChanged,
  });

  @override
  State<ShopUI> createState() => _ShopUIState();
}

class _ShopUIState extends State<ShopUI> with SingleTickerProviderStateMixin {
  late FluttermojiController _fluttermojiController;
  late TabController _tabController;
  int _currentTabIndex = 0;

  @override
  void initState() {
    super.initState();
    // Use shared controller if provided, otherwise create new one
    _fluttermojiController = widget.sharedController ?? FluttermojiController();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _currentTabIndex = _tabController.index;
        });
        // Notify parent about tab change
        widget.onTabChanged?.call(_tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    // Only dispose controller if we created it (not if it was shared)
    if (widget.sharedController == null) {
      _fluttermojiController.dispose();
    }
    // Notify parent that avatar might have been updated
    widget.onAvatarUpdated?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Category Tabs
        Container(
          color: Colors.white,
          child: TabBar(
            controller: _tabController,
            labelColor: Colors.green.shade700,
            unselectedLabelColor: Colors.grey,
            indicatorColor: Colors.green.shade700,
            labelStyle: GoogleFonts.nunito(
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
            unselectedLabelStyle: GoogleFonts.nunito(
              fontSize: 14,
            ),
            tabs: const [
              Tab(
                icon: Icon(Icons.free_breakfast),
                text: 'Free',
              ),
              Tab(
                icon: Icon(Icons.star),
                text: 'Points',
              ),
              Tab(
                icon: Icon(Icons.diamond),
                text: 'Gems',
              ),
            ],
          ),
        ),
        // Tab Content
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              // Free Tab - Fluttermoji Customizer
              FluttermojiCustomizer(
                scaffoldHeight: MediaQuery.of(context).size.height,
                theme: FluttermojiThemeData(
                  selectedIconColor: Colors.purple,
                  unselectedIconColor: Colors.grey,
                  boxDecoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              // Points Tab - Character Avatars
              CharacterAvatarGrid(
                currencyType: 'points',
                onPurchaseComplete: widget.onAvatarUpdated,
              ),
              // Gems Tab - Character Avatars
              CharacterAvatarGrid(
                currencyType: 'gems',
                onPurchaseComplete: widget.onAvatarUpdated,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
