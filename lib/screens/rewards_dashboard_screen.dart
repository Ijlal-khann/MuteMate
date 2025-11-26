import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/reward_model.dart';
import 'package:mutemate/models/title_model.dart';
import 'package:mutemate/screens/badges_screen.dart';
import 'package:mutemate/screens/titles_screen.dart';
import 'package:mutemate/screens/certificates_screen.dart';
import 'package:mutemate/screens/milestones_screen.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class RewardsDashboardScreen extends StatefulWidget {
  static const String routeName = '/rewards-dashboard';
  const RewardsDashboardScreen({super.key});

  @override
  State<RewardsDashboardScreen> createState() => _RewardsDashboardScreenState();
}

class _RewardsDashboardScreenState extends State<RewardsDashboardScreen> {
  RewardModel? _rewards;
  TitleModel? _currentTitle;
  TitleModel? _nextTitle;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRewards();
  }

  Future<void> _loadRewards() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final rewards = await RewardService.getUserRewards(user.id);
      TitleModel? currentTitle;
      TitleModel? nextTitle;
      
      if (rewards != null) {
        try {
          currentTitle = await RewardService.getCurrentTitle(user.id);
          nextTitle = await RewardService.getNextTitle(user.id);
        } catch (e) {
          print('Error loading titles: $e');
        }
      }

      if (mounted) {
        setState(() {
          _rewards = rewards;
          _currentTitle = currentTitle;
          _nextTitle = nextTitle;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading rewards: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text('My Rewards', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFFFFD54F),
        foregroundColor: Colors.black87,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _rewards == null
              ? Center(
                  child: Text(
                    'No rewards data found',
                    style: GoogleFonts.nunito(),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _loadRewards,
                  child: SingleChildScrollView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: ResponsiveHelper.responsivePadding(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Currency Display
                        _buildCurrencyCard(),
                        const SizedBox(height: 16),
                        // Current Title
                        _buildTitleCard(),
                        const SizedBox(height: 16),
                        // Progress to Next Title
                        if (_nextTitle != null) _buildProgressCard(),
                        const SizedBox(height: 16),
                        // Quick Actions - Row 1
                        _buildQuickActions(),
                        const SizedBox(height: 12),
                        // Quick Actions - Row 2
                        _buildSecondRowActions(),
                        const SizedBox(height: 16),
                        // Stats
                        _buildStatsCard(),
                      ],
                    ),
                  ),
                ),
    );
  }

  Widget _buildCurrencyCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Row(
          children: [
            // Points
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.star, color: Colors.amber, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        '${_rewards!.totalPoints}',
                        style: GoogleFonts.nunito(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.amber[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Points',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
            Container(width: 1, height: 50, color: Colors.grey[300]),
            // Gems
            Expanded(
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.diamond, color: Colors.blue, size: 28),
                      const SizedBox(width: 8),
                      Text(
                        '${_rewards!.totalGems}',
                        style: GoogleFonts.nunito(
                          fontSize: 32,
                          fontWeight: FontWeight.bold,
                          color: Colors.blue[800],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Gems',
                    style: GoogleFonts.nunito(
                      fontSize: 14,
                      color: Colors.grey[600],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTitleCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Current Title',
              style: GoogleFonts.nunito(
                fontSize: 14,
                color: Colors.grey[600],
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: _currentTitle?.color != null
                        ? Color(int.parse(_currentTitle!.color!.replaceFirst('#', '0xFF')))
                        : Colors.grey[300],
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.military_tech,
                    color: Colors.white,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _currentTitle?.name ?? 'No Title',
                        style: GoogleFonts.nunito(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      if (_currentTitle?.description != null) ...[
                        const SizedBox(height: 4),
                        Text(
                          _currentTitle!.description!,
                          style: GoogleFonts.nunito(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressCard() {
    if (_nextTitle == null || _currentTitle == null) return const SizedBox.shrink();

    final progress = _rewards!.totalPoints - _currentTitle!.pointsRequired;
    final needed = _nextTitle!.pointsRequired - _currentTitle!.pointsRequired;
    final progressPercent = needed > 0 ? (progress / needed).clamp(0.0, 1.0) : 1.0;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Next Title: ${_nextTitle!.name}',
              style: GoogleFonts.nunito(
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: progressPercent,
              minHeight: 12,
              borderRadius: BorderRadius.circular(6),
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation<Color>(Colors.amber),
            ),
            const SizedBox(height: 8),
            Text(
              '${_nextTitle!.pointsRequired - _rewards!.totalPoints} points needed',
              style: GoogleFonts.nunito(
                fontSize: 12,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildActionCard(
            icon: Icons.military_tech,
            title: 'Badges',
            color: Colors.blue,
            onTap: () => Navigator.pushNamed(context, BadgesScreen.routeName),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionCard(
            icon: Icons.flag,
            title: 'Milestones',
            color: Colors.green,
            onTap: () => Navigator.pushNamed(context, MilestonesScreen.routeName),
          ),
        ),
      ],
    );
  }

  Widget _buildSecondRowActions() {
    return Row(
      children: [
        Expanded(
          child: _buildActionCard(
            icon: Icons.workspace_premium,
            title: 'Titles',
            color: Colors.amber,
            onTap: () => Navigator.pushNamed(context, TitlesScreen.routeName),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildActionCard(
            icon: Icons.card_membership,
            title: 'Certificates',
            color: Colors.purple,
            onTap: () => Navigator.pushNamed(context, CertificatesScreen.routeName),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(child: Container()), // Empty spacer
      ],
    );
  }

  Widget _buildActionCard({
    required IconData icon,
    required String title,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(
              title,
              style: GoogleFonts.nunito(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: ResponsiveHelper.responsivePadding(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Statistics',
              style: GoogleFonts.nunito(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('Badges', '${_rewards!.totalBadges}', Icons.military_tech),
                _buildStatItem('Points', '${_rewards!.totalPoints}', Icons.star),
                _buildStatItem('Gems', '${_rewards!.totalGems}', Icons.diamond),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 32, color: Colors.grey[700]),
        const SizedBox(height: 8),
        Text(
          value,
          style: GoogleFonts.nunito(
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: GoogleFonts.nunito(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

