import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class AslService {
  final SupabaseClient _client = Supabase.instance.client;
  static const String _bucketName = 'asl_signs';
  static const String _tableName = 'asl_signs';

  Future<String?> fetchVideoUrl(String word) async {
    try {
      debugPrint('[ASL] querying word: "$word"');
      final response = await _client
          .from(_tableName)
          .select('filename')
          .eq('word', word)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      debugPrint('[ASL] DB response for "$word": $response');

      if (response == null) return null;

      final filename = response['filename'] as String?;
      if (filename == null) return null;

      final url = _client.storage.from(_bucketName).getPublicUrl(filename);
      debugPrint('[ASL] video URL for "$word": $url');
      return url;
    } catch (e) {
      debugPrint('[ASL] ERROR for "$word": $e');
      return null;
    }
  }

  Future<List<String?>> fetchVideoUrls(List<String> words) async {
    final futures = words.map((word) => fetchVideoUrl(word));
    return Future.wait(futures);
  }
}
