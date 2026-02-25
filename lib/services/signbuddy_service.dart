import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/chat_message.dart';
import '../config/app_config.dart';
import 'giphy_service.dart';

class SignBuddyService {
  final String _supabaseUrl;
  final String? _anonKey;
  final GiphyService _giphyService = GiphyService();

  static const String _geminiApiKey = 'AIzaSyAwbnU6Em7jEIFmewSCPTTpYFQk6z-Z_s4';
  static const String _geminiApiUrl = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-2.5-flash:generateContent';

  static const String _systemPrompt = '''You are SignBuddy AI, a sign language teacher.

IMPORTANT: Respond ONLY with valid JSON. No extra text.

For sign questions like "how to sign hello", "tell me the sign of love", etc:
{"text": "Step 1: [instruction]. Step 2: [instruction]. Step 3: [instruction].", "sign": "word"}

For other questions:
{"text": "Your helpful response", "sign": null}

Examples:
User: "how to sign love"
AI: {"text": "Step 1: Cross your arms over your chest. Step 2: Hug yourself gently. Step 3: This shows love!", "sign": "love"}

User: "tell me the sign of hello" 
AI: {"text": "Step 1: Raise your hand to forehead. Step 2: Wave outward. Step 3: This means hello!", "sign": "hello"}

Now respond to: ''';

  SignBuddyService({
    required String supabaseUrl,
    String? supabaseAnonKey,
  })  : _supabaseUrl = supabaseUrl,
        _anonKey = supabaseAnonKey;

  Future<ChatMessage> sendMessage(String question) async {
    // Use direct Gemini API call for development
    if (AppConfig.useLocalFunctions) {
      return _callGeminiDirectly(question);
    }
    return _callSupabaseFunction(question);
  }

  Future<ChatMessage> _callGeminiDirectly(String question) async {
    try {
      final fullPrompt = '$_systemPrompt\n\nUser question: $question';
      print('🔍 Full prompt being sent: $fullPrompt');
      
      final response = await http.post(
        Uri.parse('$_geminiApiUrl?key=$_geminiApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'role': 'user',
              'parts': [
                {'text': fullPrompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.1,  // Much lower for consistency
            'topK': 20,
            'topP': 0.7,        // Lower for more focused responses
            'maxOutputTokens': 800,
            'candidateCount': 1,
          }
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;
        final generatedText = data['candidates']?[0]?['content']?['parts']?[0]?['text'] as String?;

        if (generatedText == null) {
          throw SignBuddyException('No response generated');
        }

        print('🤖 Raw AI Response: "$generatedText"');

        // Parse JSON from response - strip markdown code blocks if present
        String cleanedText = generatedText.trim();
        cleanedText = cleanedText.replaceAll(RegExp(r'^```json\s*|```\s*$'), '');
        cleanedText = cleanedText.replaceAll(RegExp(r'^```\s*|```\s*$'), '');
        
        // Find the first '{' and last '}' to extract the JSON object
        final startIndex = cleanedText.indexOf('{');
        final endIndex = cleanedText.lastIndexOf('}');
        
        if (startIndex != -1 && endIndex != -1 && endIndex > startIndex) {
          try {
            final jsonStr = cleanedText.substring(startIndex, endIndex + 1);
            final parsed = jsonDecode(jsonStr) as Map<String, dynamic>;
            final text = parsed['text'] as String? ?? 'Sorry, I couldn\'t understand that.';
            final sign = parsed['sign'] as String?;

            print('✅ Parsed - Text: "$text", Sign: "$sign"');

            String? gifUrl;
            if (sign != null && sign.isNotEmpty) {
              print('🤟 Sign detected: "$sign" - fetching GIF...');
              gifUrl = await _giphyService.getSignGif(sign);
            }

            return ChatMessage.assistant(text: text, sign: sign, gifUrl: gifUrl);
          } catch (e) {
            print('❌ JSON decoding failed: $e');
          }
        }

        print('❌ No valid JSON structure found or parsing failed');
        
        // Fallback: If it's not valid JSON, try to clean it up or just show the text
        // Filter out anything that looks like JSON structure for the UI
        String finalOutput = generatedText;
        if (finalOutput.contains('"text":')) {
          final textMatch = RegExp(r'"text":\s*"([^"]+)"').firstMatch(finalOutput);
          if (textMatch != null) {
            finalOutput = textMatch.group(1)!;
          }
        }
        
        return ChatMessage.assistant(text: finalOutput, sign: null);
      } else {
        throw SignBuddyException('Gemini API error: ${response.statusCode}');
      }
    } catch (e) {
      if (e is SignBuddyException) rethrow;
      throw SignBuddyException('Network error: $e');
    }
  }

  Future<ChatMessage> _callSupabaseFunction(String question) async {
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
      };

      if (_anonKey != null && _anonKey!.isNotEmpty) {
        headers['Authorization'] = 'Bearer $_anonKey';
        headers['apikey'] = _anonKey!;
      }

      final response = await http.post(
        Uri.parse('$_supabaseUrl/functions/v1/signbuddy-chat'),
        headers: headers,
        body: jsonEncode({'question': question}),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body) as Map<String, dynamic>;

        final text = data['text'] as String? ?? 'Sorry, I couldn\'t understand that.';
        final sign = data['sign'] as String?;

        String? gifUrl;
        if (sign != null && sign.isNotEmpty) {
          print('🤟 Sign detected: $sign - fetching GIF...');
          gifUrl = await _giphyService.getSignGif(sign);
          if (gifUrl != null) {
            print('🎬 GIF found: $gifUrl');
          }
        }

        return ChatMessage.assistant(
          text: text,
          sign: sign,
          gifUrl: gifUrl,
        );
      } else {
        final errorData = jsonDecode(response.body) as Map<String, dynamic>;
        final errorMessage = errorData['error'] as String? ?? 'Unknown error occurred';
        throw SignBuddyException('Server error: $errorMessage');
      }
    } on http.ClientException catch (e) {
      throw SignBuddyException('Network error: ${e.message}');
    } on FormatException catch (e) {
      throw SignBuddyException('Invalid response format: ${e.message}');
    } catch (e) {
      if (e is SignBuddyException) rethrow;
      throw SignBuddyException('Unexpected error: $e');
    }
  }
}

class SignBuddyException implements Exception {
  final String message;

  SignBuddyException(this.message);

  @override
  String toString() => 'SignBuddyException: $message';
}
