enum MessageRole { user, assistant }

class ChatMessage {
  final String id;
  final String text;
  final MessageRole role;
  final String? sign;
  final String? gifUrl;
  final DateTime timestamp;

  ChatMessage({
    required this.id,
    required this.text,
    required this.role,
    this.sign,
    this.gifUrl,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  factory ChatMessage.user({required String text}) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      role: MessageRole.user,
      sign: null,
      gifUrl: null,
    );
  }

  factory ChatMessage.assistant({
    required String text,
    String? sign,
    String? gifUrl,
  }) {
    return ChatMessage(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      text: text,
      role: MessageRole.assistant,
      sign: sign,
      gifUrl: gifUrl,
    );
  }

  factory ChatMessage.fromJson(Map<String, dynamic> json) {
    return ChatMessage(
      id: json['id'] as String? ?? DateTime.now().millisecondsSinceEpoch.toString(),
      text: json['text'] as String,
      role: json['role'] == 'user' ? MessageRole.user : MessageRole.assistant,
      sign: json['sign'] as String?,
      gifUrl: json['gifUrl'] as String?,
      timestamp: json['timestamp'] != null
          ? DateTime.parse(json['timestamp'] as String)
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text': text,
      'role': role == MessageRole.user ? 'user' : 'assistant',
      'sign': sign,
      'gifUrl': gifUrl,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  bool get hasSign => sign != null && sign!.isNotEmpty;
  bool get hasGif => gifUrl != null && gifUrl!.isNotEmpty;

  @override
  String toString() {
    return 'ChatMessage(id: $id, role: $role, text: $text, sign: $sign)';
  }
}
