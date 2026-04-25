import '../data/fingerspelling_map.dart';
import '../models/sign_entry.dart';

/// Resolves normalized words into [SignEntry] objects.
/// Every word is fingerspelled letter-by-letter using Lifeprint.com GIFs.
class AslLookupService {
  Future<List<SignEntry>> resolve(
    List<String> words, {
    void Function(List<SignEntry> soFar)? onProgress,
  }) async {
    final List<SignEntry> entries = [];
    for (final word in words) {
      final wordEntries = _fingerspell(word);
      entries.addAll(wordEntries);
      onProgress?.call(List.unmodifiable(entries));
    }
    return entries;
  }

  List<SignEntry> _fingerspell(String word) {
    return word.split('').map((char) {
      final url = fingerspellingUrl(char);
      if (url != null) {
        return SignEntry(
          word: char.toUpperCase(),
          gifUrl: url,
          source: 'lifeprint',
          duration: const Duration(milliseconds: 1200),
        );
      }
      return null;
    }).whereType<SignEntry>().toList();
  }
}
