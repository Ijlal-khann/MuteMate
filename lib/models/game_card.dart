enum CardType { sign, image }

class GameCard {
  final String id;
  final String matchId;
  final String assetPath;
  final CardType type;
  bool isFlipped;
  bool isMatched;

  GameCard({
    required this.id,
    required this.matchId,
    required this.assetPath,
    required this.type,
    this.isFlipped = false,
    this.isMatched = false,
  });

  @override
  String toString() => 'GameCard(id: $id, matchId: $matchId, type: $type)';
}
