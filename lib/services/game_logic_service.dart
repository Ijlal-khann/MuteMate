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
    // Level 6: Review Mix 1
    6: ['me', 'happy', 'cat'],
    // Level 7: Review Mix 2
    7: ['you', 'bored', 'dog'],
    // Level 8: Review Mix 3
    8: ['friend', 'shocked', 'bird'],
    // Level 9: Review Mix 4
    9: ['help', 'please', 'orange'],
    // Level 10: Marathon (5 matches)
    10: ['me', 'happy', 'cat', 'help', 'bed'],
  };

  static const Map<int, String> levelTitles = {
    1: 'First Steps',
    2: 'Rising Feelings',
    3: 'Wild Friends',
    4: 'Kind Words',
    5: 'Home Cosmos',
    6: 'Review: Mix I',
    7: 'Review: Mix II',
    8: 'Review: Mix III',
    9: 'Review: Mix IV',
    10: 'The Marathon',
  };

  static List<GameCard> generateLevel(int levelNumber) {
    final keys = levelRegistry[levelNumber] ?? [];
    List<GameCard> cards = [];

    for (final key in keys) {
      final String signPath = 'assets/signs/$key.gif';
      final String imagePath = 'assets/images/$key.jpg';

      // Sign card (GIF of the sign)
      cards.add(GameCard(
        id: '${key}_sign',
        matchId: key,
        assetPath: signPath,
        type: CardType.sign,
      ));

      // Image card (JPG picture)
      cards.add(GameCard(
        id: '${key}_image',
        matchId: key,
        assetPath: imagePath,
        type: CardType.image,
      ));
    }

    cards.shuffle(Random());
    return cards;
  }
}
