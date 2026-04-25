/// Converts raw speech recognition output into a normalized list of words
/// suitable for ASL sign lookup.
class TextNormalizer {
  static const Map<String, String> _contractions = {
    "don't": 'do not',
    "doesn't": 'does not',
    "didn't": 'did not',
    "can't": 'cannot',
    "cannot": 'cannot',
    "won't": 'will not',
    "wouldn't": 'would not',
    "shouldn't": 'should not',
    "couldn't": 'could not',
    "isn't": 'is not',
    "aren't": 'are not',
    "wasn't": 'was not',
    "weren't": 'were not',
    "haven't": 'have not',
    "hasn't": 'has not',
    "hadn't": 'had not',
    "i'm": 'i am',
    "i've": 'i have',
    "i'll": 'i will',
    "i'd": 'i would',
    "it's": 'it is',
    "he's": 'he is',
    "she's": 'she is',
    "they're": 'they are',
    "we're": 'we are',
    "you're": 'you are',
    "that's": 'that is',
    "there's": 'there is',
    "what's": 'what is',
    "where's": 'where is',
    "who's": 'who is',
    "how's": 'how is',
    "let's": 'let us',
    "gonna": 'going to',
    "wanna": 'want to',
    "gotta": 'got to',
    "kinda": 'kind of',
    "sorta": 'sort of',
  };

  /// Normalizes [text] and returns a list of individual words.
  static List<String> normalize(String text) {
    if (text.trim().isEmpty) return [];

    String normalized = text.toLowerCase().trim();

    _contractions.forEach((contraction, expansion) {
      normalized = normalized.replaceAll(contraction, expansion);
    });

    normalized = normalized.replaceAll(RegExp(r"[^a-z0-9\s]"), ' ');

    final words = normalized
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty)
        .toList();

    return words;
  }

  static bool isNumeric(String word) => RegExp(r'^\d+$').hasMatch(word);

  static List<String> expandDigits(String numericWord) =>
      numericWord.split('').toList();
}
