import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mutemate/widgets/shop_ui.dart';
import 'package:mutemate/widgets/controller_based_fluttermoji_avatar.dart';
import 'package:mutemate/widgets/avatar_management_sidebar.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/models/reward_model.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:flutter_animate/flutter_animate.dart';

class ShopScreen extends StatefulWidget {
  static const String routeName = '/shop';
  const ShopScreen({super.key});

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  late FluttermojiController _fluttermojiController;
  int _avatarUpdateKey = 0;
  bool _isSaving = false;
  String? _selectedCharacterImagePath;
  bool _isFluttermojiSelected = true;
  int _currentTabIndex = 0; 
  RewardModel? _userRewards;

  @override
  void initState() {
    super.initState();
    _fluttermojiController = FluttermojiController();
    _fluttermojiController.setFluttermoji();
    _loadData();
  }

  @override
  void dispose() {
    _fluttermojiController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    await _loadSelectedAvatar();
    await _loadRewards();
  }

  Future<void> _loadRewards() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;
    
    final rewards = await RewardService.getUserRewards(user.id);
    if (mounted) {
      setState(() {
        _userRewards = rewards;
      });
    }
  }

  Future<void> _loadSelectedAvatar() async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    final selectedCharacter = await AvatarService.getSelectedCharacter(user.id);
    if (selectedCharacter?.characterDetails != null) {
      if (mounted) {
        setState(() {
          _selectedCharacterImagePath = selectedCharacter!.characterDetails!.assetPath;
          _isFluttermojiSelected = false;
        });
      }
    } else {
      final userAvatar = await AvatarService.getUserAvatar(user.id);
      if (userAvatar?.fluttermojiData != null) {
        if (mounted) {
          setState(() {
            _selectedCharacterImagePath = null;
            _isFluttermojiSelected = true;
          });
        }
      }
    }
  }

  void _refreshAvatar() {
    _fluttermojiController.setFluttermoji();
    _loadData();
    if (mounted) {
      setState(() {
        _avatarUpdateKey++;
      });
    }
  }

  Future<void> _saveAvatar() async {
    setState(() => _isSaving = true);
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;

      _fluttermojiController.setFluttermoji();
      final prefs = await SharedPreferences.getInstance();
      String? fluttermojiString = prefs.getString('fluttermoji');
      
      Map<String, dynamic> fluttermojiData = {
        'fluttermoji_string': fluttermojiString ?? '',
        'customized': fluttermojiString != null && fluttermojiString.isNotEmpty,
        'saved_at': DateTime.now().toIso8601String(),
      };

      bool dbSaveSuccess = await AvatarService.saveFluttermojiData(
        userId: user.id,
        fluttermojiData: fluttermojiData,
      );
      
      if (dbSaveSuccess && mounted) {
        _refreshAvatar();
        setState(() {
          _isFluttermojiSelected = true;
          _selectedCharacterImagePath = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Avatar saved successfully! 🎉'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } catch (e) {
      debugPrint('Error saving avatar: $e');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      drawer: AvatarManagementSidebar(onAvatarChanged: _refreshAvatar),
      body: CustomScrollView(
        slivers: [
          _buildSliverAppBar(),
          SliverToBoxAdapter(child: _buildCurrencyBar()),
          if (_currentTabIndex == 0) SliverToBoxAdapter(child: _buildAvatarPreview()),
          SliverFillRemaining(
            child: ShopUI(
              sharedController: _fluttermojiController,
              onAvatarUpdated: _refreshAvatar,
              onTabChanged: (index) => setState(() => _currentTabIndex = index),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliverAppBar() {
    return SliverAppBar(
      expandedHeight: 100,
      floating: false,
      pinned: true,
      elevation: 0,
      stretch: true,
      backgroundColor: Colors.green.shade600,
      flexibleSpace: FlexibleSpaceBar(
        title: Text(
          'MuteMate Shop',
          style: GoogleFonts.fredoka(fontWeight: FontWeight.bold, fontSize: 22),
        ),
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Colors.green.shade700, Colors.green.shade400],
            ),
          ),
        ),
      ),
      actions: [
        if (_isFluttermojiSelected)
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: _isSaving 
              ? const Center(child: SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white)))
              : IconButton(
                  icon: const Icon(Icons.check_circle_outline, size: 28),
                  onPressed: _saveAvatar,
                  tooltip: 'Save to Dashboard',
                ),
          ),
      ],
    );
  }

  Widget _buildCurrencyBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10, offset: const Offset(0, 2)),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _CurrencyChip(
            label: 'Points',
            value: '${_userRewards?.totalPoints ?? 0}',
            icon: Icons.stars_rounded,
            color: Colors.amber,
          ),
          _CurrencyChip(
            label: 'Gems',
            value: '${_userRewards?.totalGems ?? 0}',
            icon: Icons.diamond_rounded,
            color: Colors.blue,
          ),
        ],
      ),
    );
  }

  Widget _buildAvatarPreview() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Customizing Your Style',
            style: GoogleFonts.fredoka(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.grey.shade800),
          ),
          const SizedBox(height: 20),
          Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: 160,
                height: 160,
                decoration: BoxDecoration(
                  color: Colors.green.shade50,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.green.shade100, width: 4),
                ),
              ).animate(onPlay: (c) => c.repeat()).shimmer(duration: 2000.ms, color: Colors.white54),
              ControllerBasedFluttermojiAvatar(
                key: ValueKey('shop_avatar_$_avatarUpdateKey'),
                controller: _fluttermojiController,
                radius: 70,
                backgroundColor: Colors.transparent,
              ),
            ],
          ),
        ],
      ),
    ).animate().fadeIn(duration: 500.ms).slideY(begin: 0.1, end: 0);
  }
}

class _CurrencyChip extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _CurrencyChip({required this.label, required this.value, required this.icon, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 8),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: GoogleFonts.nunito(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.grey.shade600)),
              Text(value, style: GoogleFonts.nunito(fontSize: 16, fontWeight: FontWeight.w900, color: color.darken())),
            ],
          ),
        ],
      ),
    );
  }
}

extension ColorExtension on Color {
  Color darken([double amount = .1]) {
    assert(amount >= 0 && amount <= 1);
    final hsv = HSVColor.fromColor(this);
    final darkenedHsv = hsv.withValue((hsv.value - amount).clamp(0.0, 1.0));
    return darkenedHsv.toColor();
  }
}
