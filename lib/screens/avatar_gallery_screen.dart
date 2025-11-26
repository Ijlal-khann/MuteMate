import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/models/reward_model.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/screens/shop_screen.dart';
import 'package:mutemate/widgets/avatar_renderer.dart';
import 'package:mutemate/screens/avatar_customizer_screen.dart';
import 'package:fluttermoji/fluttermoji.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class AvatarGalleryScreen extends StatefulWidget {
  static const String routeName = '/avatar-gallery';
  
  const AvatarGalleryScreen({super.key});

  @override
  State<AvatarGalleryScreen> createState() => _AvatarGalleryScreenState();
}

class _AvatarGalleryScreenState extends State<AvatarGalleryScreen> {
  List<AvatarModel> _allAvatars = [];
  UserAvatarModel? _currentAvatar;
  RewardModel? _userRewards;
  bool _isLoading = true;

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
      final currentAvatar = await AvatarService.getUserAvatar(user.id);
      final rewards = await RewardService.getUserRewards(user.id);

      if (mounted) {
        setState(() {
          _allAvatars = avatars;
          _currentAvatar = currentAvatar;
          _userRewards = rewards;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading avatar gallery data: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  int _getOwnedCount() {
    // For now, user only owns current avatar (no switching)
    return _currentAvatar != null ? 1 : 0;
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
    final ownedCount = _getOwnedCount();
    final totalCount = _allAvatars.length;
    final percentage = totalCount > 0 ? (ownedCount / totalCount * 100).toInt() : 0;

    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text(
          'My Avatar Collection',
          style: GoogleFonts.nunito(fontWeight: FontWeight.bold),
        ),
        backgroundColor: Colors.purple,
        foregroundColor: Colors.white,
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
          : SingleChildScrollView(
              padding: ResponsiveHelper.responsivePadding(context),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Progress header
                  Container(
                    width: double.infinity,
                    padding: ResponsiveHelper.responsivePadding(context),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.purple.shade400, Colors.blue.shade400],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Avatar Collection',
                          style: GoogleFonts.nunito(
                            fontSize: 24,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$ownedCount / $totalCount Collected',
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: LinearProgressIndicator(
                            value: ownedCount / totalCount,
                            minHeight: 20,
                            backgroundColor: Colors.white.withOpacity(0.3),
                            valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '$percentage% Complete',
                          style: GoogleFonts.nunito(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Current Avatar
                  if (_currentAvatar != null) ...[
                    Text(
                      'Your Current Avatar',
                      style: GoogleFonts.nunito(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.grey[800],
                      ),
                    ),
                    const SizedBox(height: 12),
                    _buildCurrentAvatarCard(),
                    const SizedBox(height: 32),
                  ],
                  
                  // Other Avatars
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'All Avatars',
                        style: GoogleFonts.nunito(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.grey[800],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () => Navigator.pushNamed(context, ShopScreen.routeName),
                        icon: const Icon(Icons.shopping_bag),
                        label: const Text('Visit Shop'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: ResponsiveHelper.responsiveGridCount(
                        context,
                        mobile: 2,
                        tablet: 3,
                        desktop: 4,
                      ),
                      crossAxisSpacing: ResponsiveHelper.responsiveSpacing(
                        context,
                        mobile: 10,
                        tablet: 12,
                        desktop: 16,
                      ),
                      mainAxisSpacing: ResponsiveHelper.responsiveSpacing(
                        context,
                        mobile: 10,
                        tablet: 12,
                        desktop: 16,
                      ),
                      childAspectRatio: 0.8,
                    ),
                    itemCount: _allAvatars.length,
                    itemBuilder: (context, index) {
                      final avatar = _allAvatars[index];
                      final isOwned = _currentAvatar?.avatarId == avatar.id;
                      return _buildAvatarCard(avatar, isOwned);
                    },
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildCurrentAvatarCard() {
    if (_currentAvatar == null) return const SizedBox.shrink();

    final avatarDetails = _currentAvatar!.avatarDetails;
    if (avatarDetails == null) return const SizedBox.shrink();

    return Card(
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.green.shade400, width: 3),
      ),
      child: Container(
        padding: ResponsiveHelper.responsivePadding(context),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.green.shade50,
              Colors.blue.shade50,
            ],
          ),
        ),
        child: Column(
          children: [
            // Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.green,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.check_circle, color: Colors.white, size: 20),
                  const SizedBox(width: 8),
                  Text(
                    'This is You!',
                    style: GoogleFonts.nunito(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            
            // Avatar preview (Fluttermoji or fallback)
            Container(
              width: 150,
              height: 150,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: FluttermojiCircleAvatar(
                radius: 75,
                backgroundColor: Colors.grey[100]!,
              ),
            ),
            const SizedBox(height: 16),
            
            Text(
              avatarDetails.name,
              style: GoogleFonts.nunito(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            // Customize button
            SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                onPressed: () => Navigator.pushNamed(context, AvatarCustomizerScreen.routeName),
                icon: const Icon(Icons.edit),
                label: const Text('Customize Avatar'),
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.purple,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAvatarCard(AvatarModel avatar, bool isOwned) {
    final isLocked = !avatar.isFree && !isOwned;

    return Card(
      elevation: isOwned ? 6 : 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: isOwned
            ? BorderSide(color: Colors.green.shade400, width: 2)
            : BorderSide.none,
      ),
      child: Stack(
        children: [
          Padding(
            padding: ResponsiveHelper.responsivePadding(context),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Avatar icon
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: isLocked ? Colors.grey.shade200 : Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: Stack(
                    children: [
                      Center(
                        child: Icon(
                          _getAvatarIcon(avatar.avatarIcon),
                          size: 50,
                          color: isLocked
                              ? Colors.grey
                              : Colors.blue.shade600,
                        ),
                      ),
                      if (isLocked)
                        Center(
                          child: Icon(
                            Icons.lock,
                            size: 40,
                            color: Colors.grey.shade600,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                
                // Avatar name
                Text(
                  avatar.name,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: isLocked ? Colors.grey : Colors.black87,
                  ),
                ),
                const SizedBox(height: 8),
                
                // Status/Price
                if (isOwned)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.check, color: Colors.white, size: 14),
                        const SizedBox(width: 4),
                        Text(
                          'Owned',
                          style: GoogleFonts.nunito(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                else if (avatar.isFree)
                  Chip(
                    label: const Text('FREE'),
                    backgroundColor: Colors.green.shade100,
                    labelStyle: GoogleFonts.nunito(
                      fontWeight: FontWeight.bold,
                      color: Colors.green.shade800,
                    ),
                  )
                else if (avatar.priceCoins > 0)
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.star, color: Colors.amber, size: 16),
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
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.diamond, color: Colors.blue, size: 16),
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}

