import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/reward_service.dart';
import 'package:mutemate/utils/responsive_helper.dart';
import 'package:flutter_animate/flutter_animate.dart';

class CharacterAvatarGrid extends StatefulWidget {
  final String currencyType; 
  final VoidCallback? onPurchaseComplete;

  const CharacterAvatarGrid({
    super.key,
    required this.currencyType,
    this.onPurchaseComplete,
  });

  @override
  State<CharacterAvatarGrid> createState() => _CharacterAvatarGridState();
}

class _CharacterAvatarGridState extends State<CharacterAvatarGrid> {
  List<CharacterAvatarModel> _characters = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadCharacters();
  }

  Future<void> _loadCharacters() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final user = SupabaseService.currentUser;
      if (user == null) {
        setState(() {
          _errorMessage = 'Please sign in to view characters';
          _isLoading = false;
        });
        return;
      }

      final characters = await AvatarService.getCharacterAvatarsForUser(
        user.id,
        widget.currencyType,
      );

      setState(() {
        _characters = characters;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Error loading characters: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _purchaseCharacter(CharacterAvatarModel character) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    final rewards = await RewardService.getUserRewards(user.id);
    if (rewards == null) return;

    final hasEnough = widget.currencyType == 'points'
        ? rewards.totalPoints >= character.priceCoins
        : rewards.totalGems >= character.priceGems;

    if (!hasEnough) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Not enough ${widget.currencyType == 'points' ? 'points' : 'gems'} 😢'),
            backgroundColor: Colors.orange,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return;
    }

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Unlock ${character.name}?', style: GoogleFonts.fredoka(fontWeight: FontWeight.bold)),
        content: Text(
          'This will cost ${character.price} ${widget.currencyType == 'points' ? 'points' : 'gems'}.',
          style: GoogleFonts.nunito(),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Not yet', style: GoogleFonts.nunito(color: Colors.grey)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text('Unlock!', style: GoogleFonts.nunito(color: Colors.white, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    final success = await AvatarService.purchaseCharacter(
      userId: user.id,
      characterId: character.id,
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${character.name} unlocked! 🎉'),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
          ),
        );
        await _loadCharacters();
        widget.onPurchaseComplete?.call();
      }
    }
  }

  Future<void> _selectCharacter(CharacterAvatarModel character) async {
    final user = SupabaseService.currentUser;
    if (user == null) return;

    final success = await AvatarService.selectCharacter(
      userId: user.id,
      characterId: character.id,
    );

    if (mounted && success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('${character.name} is now your avatar!'),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
        ),
      );
      await _loadCharacters();
      widget.onPurchaseComplete?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Center(child: CircularProgressIndicator());

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 64, color: Colors.red.shade200),
            const SizedBox(height: 16),
            Text(_errorMessage!, style: GoogleFonts.nunito(color: Colors.grey.shade600)),
            TextButton(onPressed: _loadCharacters, child: const Text('Retry')),
          ],
        ),
      );
    }

    if (_characters.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 64, color: Colors.grey.shade300),
            const SizedBox(height: 16),
            Text('No items here yet!', style: GoogleFonts.fredoka(fontSize: 18, color: Colors.grey.shade500)),
          ],
        ),
      );
    }

    // Responsive Column Count
    final int crossAxisCount = ResponsiveHelper.isMobile(context) 
        ? 2 
        : ResponsiveHelper.isTablet(context) ? 3 : 4;

    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossAxisCount,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.72,
      ),
      itemCount: _characters.length,
      itemBuilder: (context, index) {
        final character = _characters[index];
        return _CharacterCard(
          character: character,
          currencyType: widget.currencyType,
          onPurchase: character.isOwned ? null : () => _purchaseCharacter(character),
          onSelect: character.isOwned ? () => _selectCharacter(character) : null,
        ).animate().fadeIn(duration: 400.ms, delay: (index * 50).ms).scale(begin: const Offset(0.9, 0.9));
      },
    );
  }
}

class _CharacterCard extends StatefulWidget {
  final CharacterAvatarModel character;
  final String currencyType;
  final VoidCallback? onPurchase;
  final VoidCallback? onSelect;

  const _CharacterCard({
    required this.character,
    required this.currencyType,
    this.onPurchase,
    this.onSelect,
  });

  @override
  State<_CharacterCard> createState() => _CharacterCardState();
}

class _CharacterCardState extends State<_CharacterCard> {
  bool _isHovered = false;

  @override
  Widget build(BuildContext context) {
    final color = widget.currencyType == 'points' ? Colors.amber : Colors.blue;
    
    return MouseRegion(
      onEnter: (_) => setState(() => _isHovered = true),
      onExit: (_) => setState(() => _isHovered = false),
      child: AnimatedScale(
        scale: _isHovered ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: widget.character.isSelected ? Colors.green : Colors.white,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: (widget.character.isSelected ? Colors.green : Colors.black).withOpacity(0.08),
                blurRadius: 15,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image Section
                Expanded(
                  child: Stack(
                    children: [
                      Container(
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [color.withOpacity(0.05), Colors.white],
                          ),
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Image.asset(
                              widget.character.assetPath,
                              fit: BoxFit.contain,
                            ),
                          ),
                        ),
                      ),
                      if (!widget.character.isOwned)
                        Positioned(
                          top: 12,
                          right: 12,
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(color: Colors.black45, shape: BoxShape.circle),
                            child: const Icon(Icons.lock_rounded, color: Colors.white, size: 16),
                          ),
                        ),
                      if (widget.character.isSelected)
                        Positioned(
                          top: 12,
                          left: 12,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                            decoration: BoxDecoration(color: Colors.green, borderRadius: BorderRadius.circular(12)),
                            child: Text('ACTIVE', style: GoogleFonts.fredoka(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ),
                        ),
                    ],
                  ),
                ),
                // Info Section
                Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    children: [
                      Text(
                        widget.character.name,
                        style: GoogleFonts.fredoka(fontWeight: FontWeight.bold, fontSize: 15),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      _buildActionButton(color),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(Color color) {
    if (widget.character.isSelected) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: Colors.green.shade50,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          'Selected',
          style: GoogleFonts.nunito(color: Colors.green.shade700, fontWeight: FontWeight.bold, fontSize: 12),
          textAlign: TextAlign.center,
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        onPressed: widget.character.isOwned ? widget.onSelect : widget.onPurchase,
        style: ElevatedButton.styleFrom(
          backgroundColor: widget.character.isOwned ? Colors.green : color,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(vertical: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (!widget.character.isOwned) ...[
              Icon(widget.currencyType == 'points' ? Icons.stars_rounded : Icons.diamond_rounded, size: 16),
              const SizedBox(width: 4),
              Text('${widget.character.price}', style: GoogleFonts.fredoka(fontWeight: FontWeight.bold)),
            ] else
              Text('Select', style: GoogleFonts.fredoka(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

