import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/models/reward_model.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/screens/dashboard_screen.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class AvatarSelectionScreen extends StatefulWidget {
  static const String routeName = '/avatar-selection';
  
  const AvatarSelectionScreen({super.key});

  @override
  State<AvatarSelectionScreen> createState() => _AvatarSelectionScreenState();
}

class _AvatarSelectionScreenState extends State<AvatarSelectionScreen> {
  List<AvatarModel> _avatars = [];
  RewardModel? _userRewards;
  AvatarModel? _selectedAvatar;
  int _selectedSkinTone = 1;
  bool _isLoading = true;
  bool _showSkinTonePicker = false;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) return;

      final avatars = await AvatarService.getAllAvatars();
      final rewards = await RewardService.getUserRewards(user.id);

      if (mounted) {
        setState(() {
          _avatars = avatars;
          _userRewards = rewards;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading avatar selection data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _selectAvatar(AvatarModel avatar) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    // Check if purchase is needed
    if (!avatar.isFree) {
      final canAfford = _canAffordAvatar(avatar);
      if (!canAfford) {
        _showInsufficientFundsDialog(avatar);
        return;
      }

      // Show purchase confirmation
      final confirmed = await _showPurchaseConfirmation(avatar);
      if (!confirmed) return;

      // Purchase avatar
      final success = await AvatarService.purchaseAvatar(
        userId: user.id,
        avatarId: avatar.id,
      );

      if (!success) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Purchase failed. Please try again.'),
              backgroundColor: Colors.red,
            ),
          );
        }
        return;
      }

      // Reload rewards after purchase
      await _loadData();
    }

    // Show skin tone picker
    setState(() {
      _selectedAvatar = avatar;
      _showSkinTonePicker = true;
    });
  }

  Future<void> _confirmSelection() async {
    if (_selectedAvatar == null) return;

    final user = SupabaseService.currentUser;
    if (user == null) return;

    try {
      final success = await AvatarService.setUserAvatar(
        userId: user.id,
        avatarId: _selectedAvatar!.id,
        skinTone: _selectedSkinTone,
      );

      if (success && mounted) {
        // Navigate to dashboard
        Navigator.of(context).pushReplacementNamed(DashboardScreen.routeName);
      }
    } catch (e) {
      print('Error setting avatar: $e');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to save avatar. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  bool _canAffordAvatar(AvatarModel avatar) {
    if (_userRewards == null) return false;
    
    if (avatar.priceCoins > 0) {
      return _userRewards!.totalPoints >= avatar.priceCoins;
    } else if (avatar.priceGems > 0) {
      return _userRewards!.totalGems >= avatar.priceGems;
    }
    
    return true;
  }

  Future<bool> _showPurchaseConfirmation(AvatarModel avatar) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Purchase Avatar?',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(_getAvatarIcon(avatar.avatarIcon), size: 80, color: Colors.blue),
            const SizedBox(height: 16),
            Text(
              avatar.name,
              style: GoogleFonts.nunito(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (avatar.priceCoins > 0)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.star, color: Colors.amber, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '${avatar.priceCoins} Coins',
                    style: GoogleFonts.nunito(fontSize: 16),
                  ),
                ],
              ),
            if (avatar.priceGems > 0)
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.diamond, color: Colors.blue, size: 20),
                  const SizedBox(width: 4),
                  Text(
                    '${avatar.priceGems} Gems',
                    style: GoogleFonts.nunito(fontSize: 16),
                  ),
                ],
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('Purchase'),
          ),
        ],
      ),
    );

    return result ?? false;
  }

  void _showInsufficientFundsDialog(AvatarModel avatar) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(
          'Insufficient Funds',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.warning_amber, size: 60, color: Colors.orange),
            const SizedBox(height: 16),
            Text(
              avatar.priceCoins > 0
                  ? 'You need ${avatar.priceCoins} coins to purchase this avatar.'
                  : 'You need ${avatar.priceGems} gems to purchase this avatar.',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(),
            ),
            const SizedBox(height: 8),
            Text(
              'Complete lessons and quizzes to earn more!',
              textAlign: TextAlign.center,
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  IconData _getAvatarIcon(String iconName) {
    if (iconName.contains('hero')) return Icons.face;
    if (iconName.contains('explorer')) return Icons.explore;
    if (iconName.contains('tech')) return Icons.computer;
    if (iconName.contains('adventurer')) return Icons.terrain;
    if (iconName.contains('artist')) return Icons.palette;
    if (iconName.contains('scientist')) return Icons.science;
    if (iconName.contains('sports')) return Icons.sports_basketball;
    if (iconName.contains('music')) return Icons.music_note;
    return Icons.person;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(
          _showSkinTonePicker ? 'Choose Skin Tone' : 'Choose Your Avatar',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
        automaticallyImplyLeading: false,
        actions: [
          if (_userRewards != null)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: Row(
                children: [
                  Chip(
                    avatar: const Icon(Icons.star, color: Colors.amber, size: 16),
                    label: Text('${_userRewards!.totalPoints}'),
                    backgroundColor: Colors.white,
                  ),
                  const SizedBox(width: 8),
                  Chip(
                    avatar: const Icon(Icons.diamond, color: Colors.blue, size: 16),
                    label: Text('${_userRewards!.totalGems}'),
                    backgroundColor: Colors.white,
                  ),
                ],
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _showSkinTonePicker
              ? _buildSkinTonePicker()
              : _buildAvatarGrid(),
    );
  }

  Widget _buildAvatarGrid() {
    return Column(
      children: [
        Padding(
          padding: ResponsiveHelper.responsivePadding(context),
          child: Text(
            'Select your character! Some avatars can be unlocked with coins or gems.',
            textAlign: TextAlign.center,
            style: GoogleFonts.nunito(fontSize: 16, color: Colors.grey[700]),
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: ResponsiveHelper.responsivePadding(context),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: ResponsiveHelper.responsiveGridCount(
                context,
                mobile: 2,
                tablet: 3,
                desktop: 4,
              ),
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              childAspectRatio: 0.8,
            ),
            itemCount: _avatars.length,
            itemBuilder: (context, index) {
              final avatar = _avatars[index];
              return _buildAvatarCard(avatar);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildAvatarCard(AvatarModel avatar) {
    final canAfford = _canAffordAvatar(avatar);
    final isLocked = !avatar.isFree && !canAfford;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: isLocked ? null : () => _selectAvatar(avatar),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: ResponsiveHelper.responsivePadding(context),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Avatar icon
              Icon(
                _getAvatarIcon(avatar.avatarIcon),
                size: 80,
                color: isLocked ? Colors.grey : Colors.blue.shade600,
              ),
              const SizedBox(height: 12),
              // Avatar name
              Text(
                avatar.name,
                textAlign: TextAlign.center,
                style: GoogleFonts.nunito(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: isLocked ? Colors.grey : Colors.black87,
                ),
              ),
              const SizedBox(height: 8),
              // Price or Free tag
              if (avatar.isFree)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'FREE',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                )
              else if (avatar.priceCoins > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.star, color: Colors.amber, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${avatar.priceCoins}',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isLocked ? Colors.grey : Colors.black87,
                      ),
                    ),
                  ],
                )
              else if (avatar.priceGems > 0)
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.diamond, color: Colors.blue, size: 18),
                    const SizedBox(width: 4),
                    Text(
                      '${avatar.priceGems}',
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: isLocked ? Colors.grey : Colors.black87,
                      ),
                    ),
                  ],
                ),
              if (isLocked)
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Icon(Icons.lock, color: Colors.grey, size: 20),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSkinTonePicker() {
    final skinTones = AvatarService.getAllSkinTones();

    return Column(
      children: [
        const SizedBox(height: 32),
        // Preview of selected avatar with current skin tone
        Container(
          width: 200,
          height: 200,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.1),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Center(
            child: Icon(
              _getAvatarIcon(_selectedAvatar!.avatarIcon),
              size: 120,
              color: Color(AvatarService.getSkinToneColor(_selectedSkinTone)),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          'Choose Your Skin Tone',
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 16),
        // Skin tone options
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: skinTones.length,
            itemBuilder: (context, index) {
              final tone = skinTones[index];
              final isSelected = _selectedSkinTone == tone['id'];

              return GestureDetector(
                onTap: () => setState(() => _selectedSkinTone = tone['id']),
                child: Container(
                  width: 60,
                  height: 60,
                  margin: const EdgeInsets.symmetric(horizontal: 8),
                  decoration: BoxDecoration(
                    color: Color(tone['color']),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected ? Colors.blue : Colors.grey,
                      width: isSelected ? 4 : 2,
                    ),
                  ),
                  child: isSelected
                      ? const Icon(Icons.check, color: Colors.white, size: 30)
                      : null,
                ),
              );
            },
          ),
        ),
        const Spacer(),
        // Confirm button
        Padding(
          padding: ResponsiveHelper.responsivePadding(context),
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: FilledButton(
              onPressed: _confirmSelection,
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'Confirm Selection',
                style: GoogleFonts.nunito(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}




