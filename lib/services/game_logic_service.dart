import 'dart:math';
import '../models/game_card.dart';

class GameLogicService {
  static const Map<int, List<String>> levelRegistry = {
    // Level 1: People
    1: ['me', 'you', 'friend'],
    // Level 2: Emotions
    2: ['happy', 'bored', 'shocked'],
    // Level 3: Animals
    3: ['cat', 'dog', 'bird'],
    // Level 4: Needs
    4: ['help', 'please', 'thankyou'],
    // Level 5: Objects/Food
    5: ['bed', 'orange', 'glass'],
  };

  static List<GameCard> generateLevel(int levelNumber) {
    final keys = levelRegistry[levelNumber] ?? [];
    List<GameCard> cards = [];

    for (final key in keys) {
      final String assetPath = 'assets/images/$key.jpg';

      // Sign card (temporary: same JPG as picture)
      cards.add(GameCard(
        id: '${key}_sign',
        matchId: key,
        assetPath: assetPath,
        type: CardType.sign,
      ));

      // Image card (same JPG)
      cards.add(GameCard(
        id: '${key}_image',
        matchId: key,
        assetPath: assetPath,
        type: CardType.image,
      ));
    }

    cards.shuffle(Random());
    return cards;
  }
}
