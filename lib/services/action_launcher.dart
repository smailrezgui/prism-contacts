import 'package:url_launcher/url_launcher.dart';

class ActionLauncher {
  ActionLauncher._();

  static Future<bool> launchCall(String phone) async {
    final sanitized = phone.replaceAll(RegExp(r'[^0-9+#*]'), '');
    if (sanitized.isEmpty) return false;
    final uri = Uri(scheme: 'tel', path: sanitized);
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> launchSms(String phone, {String? body}) async {
    final sanitized = phone.replaceAll(RegExp(r'[^0-9+#*]'), '');
    if (sanitized.isEmpty) return false;
    final uri = Uri(
      scheme: 'sms',
      path: sanitized,
      queryParameters: (body != null && body.isNotEmpty)
          ? {'body': body}
          : null,
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }

  static Future<bool> launchEmail(String email, {String? subject}) async {
    final trimmed = email.trim();
    if (trimmed.isEmpty) return false;
    final uri = Uri(
      scheme: 'mailto',
      path: trimmed,
      queryParameters: (subject != null && subject.isNotEmpty)
          ? {'subject': subject}
          : null,
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
