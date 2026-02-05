import 'dart:convert';
import 'package:http/http.dart' as http;

class BytezService {
  static const String apiKey = '0ca43152d6a1938bd20205b71bf959ce';
  static const String baseUrl = 'https://api.bytez.com/models/v2';
  static const String model = 'openai/gpt-oss-20b';

  /// Send a message to the Bytez AI model and get a response
  static Future<BytezResponse> sendMessage(
    String userMessage,
    List<Map<String, String>> conversationHistory,
  ) async {
    try {
      // Build conversation history with the new message
      List<Map<String, String>> messages = [
        ...conversationHistory,
        {"role": "user", "content": userMessage},
      ];

      // Make API call to Bytez
      final response = await http.post(
        Uri.parse('$baseUrl/$model'),
        headers: {'Authorization': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({
          'messages': messages,
          'stream': false,
          'params': {'min_length': 10, 'max_length': 500, 'temperature': 0.7},
        }),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);

        // Extract the AI's response from Bytez API v2 format
        // The response format is: { "error": null, "output": { "role": "assistant", "content": "..." } }
        if (data['output'] != null) {
          if (data['output'] is Map && data['output']['content'] != null) {
            final aiMessage = data['output']['content'].toString().trim();
            return BytezResponse(
              success: true,
              message: aiMessage,
              error: null,
            );
          } else if (data['output'] is String) {
            final aiMessage = data['output'].toString().trim();
            return BytezResponse(
              success: true,
              message: aiMessage,
              error: null,
            );
          }
        } else if (data['generated_text'] != null) {
          final aiMessage = data['generated_text'].toString().trim();
          return BytezResponse(success: true, message: aiMessage, error: null);
        } else if (data['choices'] != null && data['choices'].isNotEmpty) {
          final aiMessage = data['choices'][0]['message']['content'];
          return BytezResponse(success: true, message: aiMessage, error: null);
        }

        return BytezResponse(
          success: false,
          message: '',
          error: 'Unexpected response format: ${response.body}',
        );
      } else {
        return BytezResponse(
          success: false,
          message: '',
          error: 'API Error: ${response.statusCode} - ${response.body}',
        );
      }
    } catch (e) {
      return BytezResponse(
        success: false,
        message: '',
        error: 'Failed to connect to AI: $e',
      );
    }
  }

  /// Send a simple message with system context for financial advice
  static Future<BytezResponse> sendFinancialMessage(String userMessage) async {
    List<Map<String, String>> messages = [
      {
        "role": "system",
        "content":
            "You are a helpful AI financial assistant. Provide clear, accurate, and actionable financial advice. Keep responses concise and friendly. Use emojis occasionally to make the conversation engaging.",
      },
      {"role": "user", "content": userMessage},
    ];

    return sendMessage(userMessage, [messages[0]]);
  }
}

class BytezResponse {
  final bool success;
  final String message;
  final String? error;

  BytezResponse({
    required this.success,
    required this.message,
    required this.error,
  });
}
