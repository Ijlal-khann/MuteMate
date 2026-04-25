class WordNormalizer {
  // Multi-word phrases detected BEFORE splitting (order matters — longer first)
  static final List<MapEntry<RegExp, String>> _phrases = [
    MapEntry(RegExp(r'\bthank\s+you\b'), 'thank_you'),
    MapEntry(RegExp(r'\bgood\s*bye\b'), 'goodbye'),
    MapEntry(RegExp(r'\bi\s+am\b'), 'i am'),   // keep "i" + drop "am" via stop words
    MapEntry(RegExp(r"\bi'm\b"), 'i'),
    MapEntry(RegExp(r'\bwanna\b'), 'want'),
    MapEntry(RegExp(r'\bgonna\b'), 'go'),
  ];

  // Single-word normalisations applied after splitting
  static const Map<String, String> _wordMap = {
    // pronouns / contractions
    "im": "i",
    "ill": "i",

    // verb forms → base verb (only for verbs that have a video)
    "eating": "eat",
    "ate": "eat",
    "drinking": "drink",
    "drank": "drink",
    "playing": "play",
    "played": "play",
    "going": "go",
    "went": "go",
    "coming": "come",
    "came": "come",
    "sleeping": "sleep",
    "slept": "sleep",
    "giving": "give",
    "gave": "give",
    "washing": "wash",
    "washed": "wash",
    "stopping": "stop",
    "stopped": "stop",
    "helping": "help",
    "helped": "help",
    "loving": "love",
    "loved": "love",
    "wanting": "want",
    "wanted": "want",

    // common alternate forms
    "bye": "goodbye",
    "hi": "hello",
    "hey": "hello",
    "mommy": "mom",
    "mummy": "mom",
    "mama": "mom",
    "daddy": "dad",
    "papa": "dad",
    "friends": "friend",
    "books": "book",
    "cookies": "cookie",
    "apples": "apple",
    "waters": "water",
    "milks": "milk",
    "schools": "school",
    "homes": "home",
    "loves": "love",
    "wants": "want",
    "thankyou": "thank_you",
    "thanks": "thank_you",
    "scared": "scared",
    "afraid": "scared",
    "mad": "angry",
  };

  // Words that carry no sign video and should be dropped
  static const Set<String> _stopWords = {
    "the", "a", "an",
    "um", "uh", "hmm", "like", "so",
    "and", "or", "but",
    "is", "are", "am", "was", "were", "be", "been", "being",
    "it", "its",
    "to", "of", "in", "on", "at", "for", "by", "with", "from",
    "me", "my", "him", "her", "his", "our", "us", "we", "they",
    "this", "that", "these", "those",
    "do", "does", "did",
    "have", "has", "had",
    "will", "would", "can", "could", "should",
    "just", "very", "really", "here", "there",
    "what", "when", "where", "how", "why", "who",
    "up", "down", "out",
    "now", "then",
  };

  static String normalize(String word) {
    final lower = word.toLowerCase().trim().replaceAll(RegExp(r"[^\w_]"), '');
    if (lower.isEmpty) return '';
    return _wordMap[lower] ?? lower;
  }

  /// Takes the full speech transcript and returns an ordered list of
  /// normalised, meaningful words — each of which should map to a video.
  static List<String> filterAndNormalize(String transcript) {
    if (transcript.trim().isEmpty) return [];

    // Step 1 — lowercase the whole transcript
    String processed = transcript.toLowerCase().trim();

    // Step 2 — replace known multi-word phrases before splitting
    for (final entry in _phrases) {
      processed = processed.replaceAll(entry.key, entry.value);
    }

    // Step 3 — split, normalise each token, remove stop words and empties
    return processed
        .split(RegExp(r'\s+'))
        .map(normalize)
        .where((w) => w.isNotEmpty && !_stopWords.contains(w))
        .toList();
  }
}
