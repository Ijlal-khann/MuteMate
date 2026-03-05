import 'lib/services/game_logic_service.dart';
import 'lib/models/game_card.dart';

void main() {
  print('--- Sign Matcher: Level 1 Generation Test ---');
  final cards = GameLogicService.generateLevel(1);
  
  print('Total Cards: ${cards.length}');
  final order = cards.map((c) => '${c.matchId} (${c.type.name})').join(', ');
  print('Shuffled Order: $order');
}
