import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/models/title_model.dart';
import 'package:mutemate/models/reward_model.dart';
import 'package:mutemate/utils/responsive_helper.dart';

class TitlesScreen extends StatefulWidget {
  static const String routeName = '/titles';
  const TitlesScreen({super.key});

  @override
  State<TitlesScreen> createState() => _TitlesScreenState();
}

class _TitlesScreenState extends State<TitlesScreen> {
  List<TitleModel> _titles = [];
  RewardModel? _rewards;
  String? _currentTitleId;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadTitles();
  }

  Future<void> _loadTitles() async {
    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        if (mounted) {
          setState(() => _isLoading = false);
        }
        return;
      }

      final titles = await RewardService.getAllTitles();
      final rewards = await RewardService.getUserRewards(user.id);

      if (mounted) {
        setState(() {
          _titles = titles;
          _rewards = rewards;
          _currentTitleId = rewards?.currentTitleId;
          _isLoading = false;
        });
      }
    } catch (e) {
      print('Error loading titles: $e');
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  bool _isUnlocked(TitleModel title) {
    return _rewards != null && _rewards!.totalPoints >= title.pointsRequired;
  }

  bool _isCurrent(TitleModel title) {
    return title.id == _currentTitleId;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF0F4F8),
      appBar: AppBar(
        title: Text('Titles', style: GoogleFonts.nunito(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.amber,
        foregroundColor: Colors.black87,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _titles.isEmpty
              ? Center(
                  child: Text(
                    'No titles available',
                    style: GoogleFonts.nunito(),
                  ),
                )
              : ListView.builder(
                  padding: ResponsiveHelper.responsivePadding(context),
                  itemCount: _titles.length,
                  itemBuilder: (context, index) {
                    final title = _titles[index];
                    final isUnlocked = _isUnlocked(title);
                    final isCurrent = _isCurrent(title);
                    return _buildTitleCard(title, isUnlocked, isCurrent);
                  },
                ),
    );
  }

  Widget _buildTitleCard(TitleModel title, bool isUnlocked, bool isCurrent) {
    return Card(
      elevation: isCurrent ? 6 : 2,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: isCurrent
              ? Colors.amber
              : (isUnlocked ? Colors.green.withOpacity(0.5) : Colors.grey[300]!),
          width: isCurrent ? 3 : 1,
        ),
      ),
      color: isCurrent
          ? Colors.amber.withOpacity(0.1)
          : (isUnlocked ? Colors.white : Colors.grey[100]),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            // Icon
            Container(
              width: 60,
              height: 60,
              decoration: BoxDecoration(
                color: isUnlocked
                    ? (title.color != null
                        ? Color(int.parse(title.color!.replaceFirst('#', '0xFF')))
                        : Colors.amber)
                    : Colors.grey[300],
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.workspace_premium,
                color: isUnlocked ? Colors.white : Colors.grey[400],
                size: 30,
              ),
            ),
            const SizedBox(width: 16),
            // Title Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title.name,
                          style: GoogleFonts.nunito(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: isUnlocked ? Colors.black87 : Colors.grey[600],
                          ),
                        ),
                      ),
                      if (isCurrent)
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            'Current',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (title.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      title.description!,
                      style: GoogleFonts.nunito(
                        fontSize: 14,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  Text(
                    'Requires ${title.pointsRequired} points',
                    style: GoogleFonts.nunito(
                      fontSize: 12,
                      color: Colors.grey[600],
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (_rewards != null && !isUnlocked) ...[
                    const SizedBox(height: 4),
                    LinearProgressIndicator(
                      value: (_rewards!.totalPoints / title.pointsRequired).clamp(0.0, 1.0),
                      minHeight: 6,
                      backgroundColor: Colors.grey[200],
                      valueColor: AlwaysStoppedAnimation<Color>(Colors.amber),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${title.pointsRequired - _rewards!.totalPoints} points remaining',
                      style: GoogleFonts.nunito(
                        fontSize: 11,
                        color: Colors.grey[500],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

