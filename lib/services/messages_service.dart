import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class ChatMessage {
  final String id;
  final String contactId;
  final String text;
  final bool isMe;
  final DateTime timestamp;
  final bool sentViaSms;

  const ChatMessage({
    required this.id,
    required this.contactId,
    required this.text,
    required this.isMe,
    required this.timestamp,
    this.sentViaSms = false,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'contactId': contactId,
        'text': text,
        'isMe': isMe,
        'timestamp': timestamp.toIso8601String(),
        'sentViaSms': sentViaSms,
      };

  static ChatMessage fromJson(Map<String, dynamic> json) => ChatMessage(
        id: json['id'] as String? ?? '',
        contactId: json['contactId'] as String? ?? '',
        text: json['text'] as String? ?? '',
        isMe: json['isMe'] as bool? ?? true,
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
        sentViaSms: json['sentViaSms'] as bool? ?? false,
      );
}

class MessagesService {
  MessagesService._();

  static String _keyFor(String contactId) => 'prism_chat_thread_$contactId';

  static Future<List<ChatMessage>> getMessages(String contactId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_keyFor(contactId));
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(ChatMessage.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<ChatMessage> sendMessage({
    required String contactId,
    required String text,
    bool sentViaSms = false,
  }) async {
    final trimmed = text.trim();
    final message = ChatMessage(
      id: 'm_${DateTime.now().microsecondsSinceEpoch}',
      contactId: contactId,
      text: trimmed,
      isMe: true,
      timestamp: DateTime.now(),
      sentViaSms: sentViaSms,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await getMessages(contactId);
      final updated = [...current, message];
      await prefs.setString(
        _keyFor(contactId),
        jsonEncode(updated.map((m) => m.toJson()).toList()),
      );
    } catch (_) {}

    return message;
  }

  static Future<void> clearThread(String contactId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_keyFor(contactId));
    } catch (_) {}
  }
}
