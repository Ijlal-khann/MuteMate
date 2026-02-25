import 'dart:convert';
import 'package:http/http.dart' as http;

class GiphyService {
  // GIPHY Public Beta API Key (for development)
  // For production, get your own key at https://developers.giphy.com/
  static const String _apiKey = '8TEwlhn1mxEK2OOzMeuMOBLDmHoQzb02';
  static const String _baseUrl = 'https://api.giphy.com/v1/gifs/search';

  /// Fetches an ASL sign language GIF for the given word
  Future<String?> getSignGif(String word) async {
    try {
      // Search for ASL sign language GIF
      final searchQuery = 'ASL sign language $word';
      
      final uri = Uri.parse(_baseUrl).replace(queryParameters: {
        'api_key': _apiKey,
        'q': searchQuery,
        'limit': '10',
        'rating': 'g',
        'lang': 'en',
      });

      final response = await http.get(uri);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final results = data['data'] as List<dynamic>?;

        if (results != null && results.isNotEmpty) {
          // Try to find the best match - prefer ones with "asl" or "sign" in title
          for (final gif in results) {
            final title = (gif['title'] as String? ?? '').toLowerCase();
            if (title.contains('asl') || title.contains('sign')) {
              return _extractGifUrl(gif);
            }
          }
          // If no specific match, return the first result
          return _extractGifUrl(results.first);
        }
      }
      
      return null;
    } catch (e) {
      print('Error fetching GIF: $e');
      return null;
    }
  }

  String? _extractGifUrl(dynamic gif) {
    try {
      // Get the fixed height version for consistent display
      final images = gif['images'] as Map<String, dynamic>?;
      if (images != null) {
        // Prefer fixed_height for good quality and reasonable size
        final fixedHeight = images['fixed_height'] as Map<String, dynamic>?;
        if (fixedHeight != null) {
          return fixedHeight['url'] as String?;
        }
        // Fallback to original
        final original = images['original'] as Map<String, dynamic>?;
        if (original != null) {
          return original['url'] as String?;
        }
      }
    } catch (e) {
      print('Error extracting GIF URL: $e');
    }
    return null;
  }
}
