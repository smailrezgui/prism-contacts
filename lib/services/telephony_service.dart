import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SimCard {
  final int subscriptionId;
  final int slotIndex;
  final String displayName;
  final String carrierName;
  final String number;

  const SimCard({
    required this.subscriptionId,
    required this.slotIndex,
    required this.displayName,
    required this.carrierName,
    required this.number,
  });

  String get label {
    final name = carrierName.trim().isNotEmpty
        ? carrierName.trim()
        : displayName.trim();
    if (name.isEmpty) return 'SIM ${slotIndex + 1}';
    return 'SIM ${slotIndex + 1} · $name';
  }

  factory SimCard.fromMap(Map<dynamic, dynamic> map) {
    return SimCard(
      subscriptionId: (map['subscriptionId'] as num?)?.toInt() ?? -1,
      slotIndex: (map['slotIndex'] as num?)?.toInt() ?? 0,
      displayName: (map['displayName'] as String?) ?? '',
      carrierName: (map['carrierName'] as String?) ?? '',
      number: (map['number'] as String?) ?? '',
    );
  }
}

class SmsSendResult {
  final bool sent;
  final String? error;
  final int? subscriptionId;

  const SmsSendResult({
    required this.sent,
    this.error,
    this.subscriptionId,
  });
}

class TelephonyService {
  TelephonyService._();

  static const _channel = MethodChannel('com.prism.contacts/telephony');
  static const _kPreferredSimIdKey = 'prism_preferred_sim_id';

  static Future<bool> requestPermissions() async {
    try {
      final results = await [
        Permission.sms,
        Permission.phone,
      ].request();
      final smsGranted = results[Permission.sms]?.isGranted ?? false;
      final phoneGranted = results[Permission.phone]?.isGranted ?? false;
      return smsGranted || phoneGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<List<SimCard>> getSimCards() async {
    try {
      final raw = await _channel.invokeMethod<List<dynamic>>('getSimCards');
      if (raw == null) return [];
      return raw
          .whereType<Map<dynamic, dynamic>>()
          .map(SimCard.fromMap)
          .where((s) => s.subscriptionId >= 0)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<int?> getPreferredSimId() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getInt(_kPreferredSimIdKey);
    } catch (_) {
      return null;
    }
  }

  static Future<void> setPreferredSimId(int? subscriptionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (subscriptionId == null) {
        await prefs.remove(_kPreferredSimIdKey);
      } else {
        await prefs.setInt(_kPreferredSimIdKey, subscriptionId);
      }
    } catch (_) {}
  }

  static Future<SmsSendResult> sendRealSms({
    required String phone,
    required String message,
    int? subscriptionId,
  }) async {
    try {
      final result = await _channel.invokeMethod<Map<dynamic, dynamic>>(
        'sendSms',
        {
          'phone': phone,
          'message': message,
          'subscriptionId': subscriptionId,
        },
      );
      if (result == null) {
        return const SmsSendResult(sent: false, error: 'No response from SMS');
      }
      return SmsSendResult(
        sent: result['sent'] == true,
        error: result['error'] as String?,
        subscriptionId: (result['subscriptionId'] as num?)?.toInt(),
      );
    } catch (e) {
      return SmsSendResult(sent: false, error: e.toString());
    }
  }

  static Future<bool> makeCallWithSim({
    required String phone,
    int? subscriptionId,
  }) async {
    try {
      final ok = await _channel.invokeMethod<bool>(
        'makeCall',
        {
          'phone': phone,
          'subscriptionId': subscriptionId,
        },
      );
      return ok ?? false;
    } catch (_) {
      return false;
    }
  }
}
