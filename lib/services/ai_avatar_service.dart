import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AiAvatarService {
  AiAvatarService._();

  static const _kCustomAvatarsKey = 'prism_custom_avatars_map';
  static const _kApiKeyPref = 'prism_gemini_api_key';
  static const _kModelPref = 'prism_gemini_avatar_model';
  static const _timeout = Duration(seconds: 60);

  static const List<String> availableModels = [
    'gemini-nano-banana-2.1',
    'gemini-nano-banana-3',
  ];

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

  static Future<String?> getApiKey() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = prefs.getString(_kApiKeyPref);
      if (key == null || key.trim().isEmpty) return null;
      return key.trim();
    } catch (_) {
      return null;
    }
  }

  static Future<void> setApiKey(String key) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final trimmed = key.trim();
      if (trimmed.isEmpty) {
        await prefs.remove(_kApiKeyPref);
      } else {
        await prefs.setString(_kApiKeyPref, trimmed);
      }
    } catch (_) {}
  }

  static Future<String> getSelectedModel() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(_kModelPref);
      if (saved != null && availableModels.contains(saved)) {
        return saved;
      }
    } catch (_) {}
    return availableModels.first;
  }

  static Future<void> setSelectedModel(String model) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final safeModel =
          availableModels.contains(model) ? model : availableModels.first;
      await prefs.setString(_kModelPref, safeModel);
    } catch (_) {}
  }

  static String? _extractBase64Image(Map<String, dynamic> decoded) {
    final steps = decoded['steps'];
    if (steps is List) {
      for (final step in steps) {
        if (step is! Map) continue;
        if (step['type'] != 'model_output') continue;
        final content = step['content'];
        if (content is List) {
          for (final item in content) {
            if (item is Map && item['type'] == 'image' && item['data'] is String) {
              return item['data'] as String;
            }
          }
        }
        final outputs = step['outputs'];
        if (outputs is List) {
          for (final item in outputs) {
            if (item is Map && item['type'] == 'image' && item['data'] is String) {
              return item['data'] as String;
            }
          }
        }
      }
    }

    final outputImage = decoded['output_image'];
    if (outputImage is Map && outputImage['data'] is String) {
      return outputImage['data'] as String;
    }

    final outputs = decoded['outputs'];
    if (outputs is List) {
      for (final item in outputs) {
        if (item is Map && item['type'] == 'image' && item['data'] is String) {
          return item['data'] as String;
        }
      }
    }

    return null;
  }

  static Future<String> generateAvatar({
    required String contactId,
    required String prompt,
    String style = '3D Toy',
    String? model,
    String? apiKey,
  }) async {
    final resolvedKey = (apiKey?.trim().isNotEmpty ?? false)
        ? apiKey!.trim()
        : await getApiKey();
    if (resolvedKey == null || resolvedKey.isEmpty) {
      throw Exception(
        'Missing Gemini API key. Add your key from aistudio.google.com/apikey.',
      );
    }

    final resolvedModel = (model != null && availableModels.contains(model))
        ? model
        : await getSelectedModel();
    final fullPrompt = _buildStyledPrompt(prompt, style);

    final url = Uri.parse(
      'https://generativelanguage.googleapis.com/v1beta/interactions',
    );
    final payload = {
      'model': resolvedModel,
      'input': fullPrompt,
      'response_modalities': ['text', 'image'],
      'response_format': {
        'type': 'image',
        'aspect_ratio': '3:4',
        'image_size': '1K',
        'mime_type': 'image/png',
      },
    };

    final http.Response response;
    try {
      response = await http
          .post(
            url,
            headers: {
              'Content-Type': 'application/json',
              'x-goog-api-key': resolvedKey,
            },
            body: jsonEncode(payload),
          )
          .timeout(_timeout);
    } catch (e) {
      throw Exception('Network error while calling Gemini Nano Banana: $e');
    }

    if (response.statusCode < 200 || response.statusCode >= 300) {
      String detail = 'HTTP ${response.statusCode}';
      try {
        final err = jsonDecode(response.body);
        if (err is Map && err['error'] is Map) {
          final msg = err['error']['message'];
          if (msg is String && msg.isNotEmpty) {
            detail = '$detail: $msg';
          }
        }
      } catch (_) {}
      throw Exception('Gemini Nano Banana error ($detail).');
    }

    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception('Unexpected response format from Gemini API.');
    }

    final b64 = _extractBase64Image(decoded);
    if (b64 == null || b64.isEmpty) {
      throw Exception(
        'Gemini Nano Banana did not return an image. Try adjusting your prompt.',
      );
    }

    final cleanB64 = b64.contains(',') ? b64.split(',').last : b64;
    final bytes = base64Decode(cleanB64);
    if (bytes.isEmpty) {
      throw Exception('Decoded avatar image is empty.');
    }

    final docsDir = await getApplicationDocumentsDirectory();
    final avatarsDir = Directory('${docsDir.path}/ai_avatars');
    if (!await avatarsDir.exists()) {
      await avatarsDir.create(recursive: true);
    }

    final filename =
        '${_sanitizeId(contactId)}_${DateTime.now().millisecondsSinceEpoch}.png';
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
