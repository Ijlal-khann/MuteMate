import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:mutemate/models/avatar_models.dart';
import 'package:mutemate/services/avatar_service.dart';
import 'package:mutemate/services/supabase_service.dart';
import 'package:mutemate/services/reward_service.dart';

/// Grid widget to display character avatars for purchase
class CharacterAvatarGrid extends StatefulWidget {
  final String currencyType; // 'points' or 'gems'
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
    if (user == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please sign in to purchase characters'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    // Check balance
    final rewards = await RewardService.getUserRewards(user.id);
    if (rewards == null) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Unable to check balance'),
            backgroundColor: Colors.red,
          ),
        );
      }
      return;
    }

    final hasEnough = widget.currencyType == 'points'
        ? rewards.totalPoints >= character.priceCoins
        : rewards.totalGems >= character.priceGems;

    if (!hasEnough) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Not enough ${widget.currencyType == 'points' ? 'points' : 'gems'}',
            ),
            backgroundColor: Colors.orange,
          ),
        );
      }
      return;
    }

    // Show confirmation dialog
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Purchase ${character.name}?'),
        content: Text(
          'This will cost ${character.price} ${widget.currencyType == 'points' ? 'points' : 'gems'}.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Purchase'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Show loading
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
              SizedBox(width: 16),
              Text('Purchasing...'),
            ],
          ),
          duration: Duration(seconds: 30),
        ),
      );
    }

    // Purchase character
    final success = await AvatarService.purchaseCharacter(
      userId: user.id,
      characterId: character.id,
    );

    if (mounted) {
      ScaffoldMessenger.of(context).removeCurrentSnackBar();

      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${character.name} purchased successfully! 🎉'),
            backgroundColor: Colors.green,
          ),
        );
        // Reload characters
        await _loadCharacters();
        widget.onPurchaseComplete?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchase failed. Please try again.'),
            backgroundColor: Colors.red,
          ),
        );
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

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${character.name} selected as avatar!'),
            backgroundColor: Colors.green,
          ),
        );
        await _loadCharacters();
        widget.onPurchaseComplete?.call();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Failed to select character'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (_errorMessage != null) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              _errorMessage!,
              style: GoogleFonts.nunito(color: Colors.grey[600]),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _loadCharacters,
              child: const Text('Retry'),
            ),
          ],
        ),
      );
    }

    if (_characters.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.shopping_bag_outlined, size: 48, color: Colors.grey[400]),
            const SizedBox(height: 16),
            Text(
              'No characters available',
              style: GoogleFonts.nunito(
                fontSize: 18,
                color: Colors.grey[600],
              ),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.75,
      ),
      itemCount: _characters.length,
      itemBuilder: (context, index) {
        final character = _characters[index];
        return _CharacterCard(
          character: character,
          currencyType: widget.currencyType,
          onPurchase: character.isOwned ? null : () => _purchaseCharacter(character),
          onSelect: character.isOwned ? () => _selectCharacter(character) : null,
        );
      },
    );
  }
}

class _CharacterCard extends StatelessWidget {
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
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Character Image
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
              ),
              child: Stack(
                children: [
                  // Character Image (always in color)
                  Center(
                    child: Image.asset(
                      character.assetPath,
                      fit: BoxFit.contain,
                      errorBuilder: (context, error, stackTrace) {
                        return Icon(
                          Icons.image_not_supported,
                          size: 48,
                          color: Colors.grey[400],
                        );
                      },
                    ),
                  ),
                  // Lock overlay in bottom right for locked characters
                  if (!character.isOwned)
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.black.withOpacity(0.7),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lock,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  // Selected indicator
                  if (character.isSelected)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.all(4),
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.check,
                          color: Colors.white,
                          size: 16,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          // Character Info
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  character.name,
                  style: GoogleFonts.nunito(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 4),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Icon(
                          currencyType == 'points' ? Icons.star : Icons.diamond,
                          size: 16,
                          color: currencyType == 'points'
                              ? Colors.amber
                              : Colors.blue,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${character.price}',
                          style: GoogleFonts.nunito(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: currencyType == 'points'
                                ? Colors.amber[700]
                                : Colors.blue[700],
                          ),
                        ),
                      ],
                    ),
                    if (character.isOwned)
                      Text(
                        character.isSelected ? 'Selected' : 'Owned',
                        style: GoogleFonts.nunito(
                          fontSize: 10,
                          color: Colors.green[700],
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: character.isOwned
                      ? (character.isSelected
                          ? OutlinedButton(
                              onPressed: null,
                              child: Text(
                                'Selected',
                                style: GoogleFonts.nunito(fontSize: 12),
                              ),
                            )
                          : ElevatedButton(
                              onPressed: onSelect,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.green,
                                padding: const EdgeInsets.symmetric(vertical: 8),
                              ),
                              child: Text(
                                'Select',
                                style: GoogleFonts.nunito(
                                  fontSize: 12,
                                  color: Colors.white,
                                ),
                              ),
                            ))
                      : ElevatedButton(
                          onPressed: onPurchase,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: currencyType == 'points'
                                ? Colors.amber[700]
                                : Colors.blue[700],
                            padding: const EdgeInsets.symmetric(vertical: 8),
                          ),
                          child: Text(
                            'Buy',
                            style: GoogleFonts.nunito(
                              fontSize: 12,
                              color: Colors.white,
                            ),
                          ),
                        ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

