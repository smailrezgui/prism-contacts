import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiAvatarService {
  AiAvatarService._();

  static const _kCustomAvatarsKey = 'prism_custom_avatars_map';
  static const _timeout = Duration(seconds: 45);

  static String _sanitizeId(String id) {
    final cleaned = id.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    return cleaned.isEmpty ? 'contact' : cleaned;
  }

  static String _buildStyledPrompt(String userPrompt, String style) {
    final base = userPrompt.trim().isEmpty
        ? 'friendly modern portrait character'
        : userPrompt.trim();
    return 'stylized $style character portrait, $base, centered bust, '
        'vibrant rim lighting, soft studio gradient background, clean smooth '
        'render, expressive eyes, high detail, no text, no watermark';
  }

  static Future<String> generateAvatar({
    required String contactId,
    required String prompt,
    String style = '3D Toy',
  }) async {
    final fullPrompt = _buildStyledPrompt(prompt, style);
    final encoded = Uri.encodeComponent(fullPrompt);
    final seed = DateTime.now().millisecondsSinceEpoch % 1000000;
    final url = Uri.parse(
      'https://image.pollinations.ai/prompt/$encoded'
      '?width=512&height=680&nologo=true&seed=$seed',
    );

    final http.Response response;
    try {
      response = await http.get(url).timeout(_timeout);
    } catch (e) {
      throw Exception('Network error while generating avatar: $e');
    }

    if (response.statusCode != 200) {
      throw Exception(
        'Avatar generator returned HTTP ${response.statusCode}. '
        'Please try again.',
      );
    }

    final bytes = response.bodyBytes;
    if (bytes.isEmpty) {
      throw Exception('Avatar generator returned an empty image.');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final avatarsDir = Directory('${docsDir.path}/ai_avatars');
    if (!await avatarsDir.exists()) {
      await avatarsDir.create(recursive: true);
    }

    final filename =
        '${_sanitizeId(contactId)}_${DateTime.now().millisecondsSinceEpoch}.jpg';
    final file = File('${avatarsDir.path}/$filename');
    await file.writeAsBytes(bytes, flush: true);

    final prefs = await SharedPreferences.getInstance();
    final map = await getAllCustomAvatarPaths();
    map[contactId] = file.path;
    await prefs.setString(_kCustomAvatarsKey, jsonEncode(map));

    return file.path;
  }

  static Future<String?> getCustomAvatarPath(String contactId) async {
    final map = await getAllCustomAvatarPaths();
    return map[contactId];
  }

  static Future<Map<String, String>> getAllCustomAvatarPaths() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kCustomAvatarsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  static Future<void> clearCustomAvatar(String contactId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = await getAllCustomAvatarPaths();
      final removedPath = map.remove(contactId);
      await prefs.setString(_kCustomAvatarsKey, jsonEncode(map));
      if (removedPath != null && removedPath.isNotEmpty) {
        final file = File(removedPath);
        if (await file.exists()) {
          await file.delete();
        }
      }
    } catch (_) {}
  }
}
