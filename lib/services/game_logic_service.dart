import 'dart:math';
import '../models/game_card.dart';

class GameLogicService {
  static const Map<int, List<String>> levelRegistry = {
    1: ['apple', 'bed', 'glass'],
  };

  static List<GameCard> generateLevel(int levelNumber) {
    final keys = levelRegistry[levelNumber] ?? [];
    List<GameCard> cards = [];

    for (var key in keys) {
      // For now use a shared placeholder asset that exists in pubspec.
      const placeholderAsset = 'assets/logo.png';

      // Sign card
      cards.add(GameCard(
        id: '${key}_sign',
        matchId: key,
        assetPath: placeholderAsset,
        type: CardType.sign,
      ));

      // Image card
      cards.add(GameCard(
        id: '${key}_image',
        matchId: key,
        assetPath: placeholderAsset,
        type: CardType.image,
      ));
    }

    cards.shuffle(Random());
    return cards;
  }
}
