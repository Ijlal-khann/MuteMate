import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/widgets/character_avatar_grid.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ShopUI extends StatefulWidget {
  final VoidCallback? onAvatarUpdated;
  final FluttermojiController? sharedController;
  final ValueChanged<int>? onTabChanged; 
  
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
    _fluttermojiController = widget.sharedController ?? FluttermojiController();
    _tabController = TabController(length: 3, vsync: this);
    _tabController.addListener(() {
      if (!_tabController.indexIsChanging) {
        setState(() {
          _currentTabIndex = _tabController.index;
        });
        widget.onTabChanged?.call(_tabController.index);
      }
    });
  }

  @override
  void dispose() {
    _tabController.dispose();
    if (widget.sharedController == null) {
      _fluttermojiController.dispose();
    }
    widget.onAvatarUpdated?.call();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Colors.white, Colors.green.shade50.withOpacity(0.5)],
        ),
      ),
      child: Column(
        children: [
          // Custom Bubble TabBar
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: _buildBubbleTabBar(),
          ),
          
          // Tab Content
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildFluttermojiTab(),
                CharacterAvatarGrid(
                  currencyType: 'points',
                  onPurchaseComplete: widget.onAvatarUpdated,
                ),
                CharacterAvatarGrid(
                  currencyType: 'gems',
                  onPurchaseComplete: widget.onAvatarUpdated,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBubbleTabBar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey.shade100,
        borderRadius: BorderRadius.circular(25),
      ),
      child: TabBar(
        controller: _tabController,
        indicator: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(
            colors: [Colors.green.shade600, Colors.green.shade400],
          ),
          boxShadow: [
            BoxShadow(color: Colors.green.withOpacity(0.3), blurRadius: 8, offset: const Offset(0, 4)),
          ],
        ),
        labelColor: Colors.white,
        unselectedLabelColor: Colors.grey.shade600,
        labelStyle: GoogleFonts.fredoka(fontWeight: FontWeight.bold, fontSize: 14),
        unselectedLabelStyle: GoogleFonts.fredoka(fontWeight: FontWeight.w500, fontSize: 14),
        dividerColor: Colors.transparent,
        indicatorSize: TabBarIndicatorSize.tab,
        tabs: const [
          Tab(text: 'Free'),
          Tab(text: 'Points'),
          Tab(text: 'Gems'),
        ],
      ),
    );
  }

  Widget _buildFluttermojiTab() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(30)),
        child: FluttermojiCustomizer(
          scaffoldHeight: MediaQuery.of(context).size.height,
          theme: FluttermojiThemeData(
            selectedIconColor: Colors.green.shade700,
            unselectedIconColor: Colors.grey,
            boxDecoration: const BoxDecoration(color: Colors.transparent),
          ),
        ),
      ),
    ).animate().fadeIn(duration: 400.ms);
  }
}
