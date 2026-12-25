import 'dart:convert';

import 'package:flutter_contacts/flutter_contacts.dart' as fc;
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/contact.dart';
import 'ai_avatar_service.dart';

class RecentCallEntry {
  final String contactId;
  final String name;
  final String phone;
  final String avatarAsset;
  final String mode;
  final DateTime timestamp;

  const RecentCallEntry({
    required this.contactId,
    required this.name,
    required this.phone,
    required this.avatarAsset,
    required this.mode,
    required this.timestamp,
  });

  Map<String, dynamic> toJson() => {
        'contactId': contactId,
        'name': name,
        'phone': phone,
        'avatarAsset': avatarAsset,
        'mode': mode,
        'timestamp': timestamp.toIso8601String(),
      };

  static RecentCallEntry fromJson(Map<String, dynamic> json) => RecentCallEntry(
        contactId: json['contactId'] as String? ?? '',
        name: json['name'] as String? ?? 'Unknown',
        phone: json['phone'] as String? ?? '',
        avatarAsset: json['avatarAsset'] as String? ??
            avatarPresets.first.avatarAsset,
        mode: json['mode'] as String? ?? 'Audio Call',
        timestamp: DateTime.tryParse(json['timestamp'] as String? ?? '') ??
            DateTime.now(),
      );
}

class ContactsService {
  ContactsService._();

  static const _kFavoritesKey = 'prism_favorites_map';
  static const _kAvatarPresetsKey = 'prism_avatar_presets_map';
  static const _kNotesKey = 'prism_notes_map';
  static const _kRecentCallsKey = 'prism_recent_calls';
  static const _kMaxRecentCalls = 25;

  static Future<bool> hasPermission() async {
    try {
      final status = await Permission.contacts.status;
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> requestPermission() async {
    try {
      final status = await Permission.contacts.request();
      return status.isGranted;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, bool>> _loadFavoritesMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kFavoritesKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v == true));
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, int>> _loadAvatarPresetsMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kAvatarPresetsKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, (v as num).toInt()));
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, String>> _loadNotesMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kNotesKey);
      if (raw == null || raw.isEmpty) return {};
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {
      return {};
    }
  }

  static Contact _applyOverrides(
    Contact contact, {
    required Map<String, bool> favorites,
    required Map<String, int> presetOverrides,
    required Map<String, String> notesMap,
    required Map<String, String> lastCalls,
    required Map<String, String> customAvatarPaths,
  }) {
    var updated = contact;
    if (favorites.containsKey(contact.id)) {
      updated = updated.copyWith(isFavorite: favorites[contact.id]);
    }
    if (presetOverrides.containsKey(contact.id)) {
      final idx = presetOverrides[contact.id]! % avatarPresets.length;
      final safeIdx = idx < 0 ? 0 : idx;
      final preset = avatarPresets[safeIdx];
      updated = updated.copyWith(
        avatarPresetIndex: safeIdx,
        avatarAsset: preset.avatarAsset,
        gradientColors: preset.gradientColors,
        motionSpeed: preset.motionSpeed,
        bobAmplitude: preset.bobAmplitude,
      );
    }
    if (notesMap.containsKey(contact.id)) {
      updated = updated.copyWith(notes: notesMap[contact.id]);
    }
    if (lastCalls.containsKey(contact.id)) {
      updated = updated.copyWith(lastCall: lastCalls[contact.id]);
    }
    if (customAvatarPaths.containsKey(contact.id)) {
      updated = updated.copyWith(
        customAvatarPath: customAvatarPaths[contact.id],
      );
    }
    return updated;
  }

  static String _formatRelativeTime(DateTime time) {
    final diff = DateTime.now().difference(time);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays == 1) return 'Yesterday';
    return '${diff.inDays}d ago';
  }

  static Future<Map<String, String>> _loadLastCallLabels() async {
    final entries = await getRecentCalls();
    final map = <String, String>{};
    for (final entry in entries) {
      map.putIfAbsent(entry.contactId, () => _formatRelativeTime(entry.timestamp));
    }
    return map;
  }

  static String _buildHandle(String name) {
    final cleaned = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
    if (cleaned.isEmpty) return '@contact';
    return '@$cleaned';
  }

  static Future<List<Contact>> loadDeviceContacts() async {
    final granted = await hasPermission();
    if (!granted) return [];

    try {
      final deviceContacts = await fc.FlutterContacts.getAll(
        properties: {
          fc.ContactProperty.name,
          fc.ContactProperty.phone,
          fc.ContactProperty.email,
          fc.ContactProperty.organization,
          fc.ContactProperty.note,
          fc.ContactProperty.favorite,
          fc.ContactProperty.photoThumbnail,
        },
      );

      final favorites = await _loadFavoritesMap();
      final presetOverrides = await _loadAvatarPresetsMap();
      final notesMap = await _loadNotesMap();
      final lastCalls = await _loadLastCallLabels();
      final customAvatarPaths =
          await AiAvatarService.getAllCustomAvatarPaths();

      final result = <Contact>[];
      for (var i = 0; i < deviceContacts.length; i++) {
        final dc = deviceContacts[i];
        final id = dc.id ?? 'device_$i';
        final displayName = (dc.displayName ?? '').trim();
        final fullName = displayName.isNotEmpty
            ? displayName
            : [dc.name?.first ?? '', dc.name?.last ?? '']
                .where((s) => s.trim().isNotEmpty)
                .join(' ')
                .trim();
        final phone = dc.phones.isNotEmpty ? dc.phones.first.number : '';
        if (fullName.isEmpty && phone.isEmpty) continue;

        final name = fullName.isNotEmpty ? fullName : phone;
        final email = dc.emails.isNotEmpty ? dc.emails.first.address : '';
        final org = dc.organizations.isNotEmpty ? dc.organizations.first : null;
        final role = (org?.jobTitle?.trim().isNotEmpty ?? false)
            ? org!.jobTitle!.trim()
            : (org?.name?.trim().isNotEmpty ?? false)
                ? org!.name!.trim()
                : 'Device Contact';
        final noteText = dc.notes.isNotEmpty ? dc.notes.first.note : null;

        final presetIdx = id.hashCode.abs() % avatarPresets.length;
        final preset = avatarPresets[presetIdx];

        final base = Contact(
          id: id,
          name: name,
          handle: _buildHandle(name),
          phone: phone,
          email: email,
          role: role,
          category: (org?.name?.trim().isNotEmpty ?? false) ? 'Work' : 'Friends',
          avatarAsset: preset.avatarAsset,
          status: 'Online',
          lastCall: 'Never',
          timezone: 'Local',
          utcOffsetHours: DateTime.now().timeZoneOffset.inHours,
          bio: noteText?.trim().isNotEmpty == true
              ? noteText!.trim()
              : 'Synced from your device contacts.',
          gradientColors: preset.gradientColors,
          motionSpeed: preset.motionSpeed,
          bobAmplitude: preset.bobAmplitude,
          phaseOffset: (i * 0.85) % 6.28,
          isFavorite: dc.android?.isFavorite ?? false,
          isDeviceContact: true,
          photoBytes: dc.photo?.thumbnail,
          avatarPresetIndex: presetIdx,
          notes: noteText,
        );

        result.add(
          _applyOverrides(
            base,
            favorites: favorites,
            presetOverrides: presetOverrides,
            notesMap: notesMap,
            lastCalls: lastCalls,
            customAvatarPaths: customAvatarPaths,
          ),
        );
      }

      return result;
    } catch (_) {
      return [];
    }
  }

  static Future<List<Contact>> loadMergedContacts() async {
    final deviceContacts = await loadDeviceContacts();
    if (deviceContacts.isNotEmpty) {
      return deviceContacts;
    }

    final favorites = await _loadFavoritesMap();
    final presetOverrides = await _loadAvatarPresetsMap();
    final notesMap = await _loadNotesMap();
    final lastCalls = await _loadLastCallLabels();
    final customAvatarPaths =
        await AiAvatarService.getAllCustomAvatarPaths();

    return initialContacts.asMap().entries.map((entry) {
      final idx = entry.key;
      final c = entry.value.copyWith(avatarPresetIndex: idx % avatarPresets.length);
      return _applyOverrides(
        c,
        favorites: favorites,
        presetOverrides: presetOverrides,
        notesMap: notesMap,
        lastCalls: lastCalls,
        customAvatarPaths: customAvatarPaths,
      );
    }).toList();
  }

  static Future<bool> saveNewContactToDevice(Contact contact) async {
    try {
      var granted = await hasPermission();
      if (!granted) {
        granted = await requestPermission();
      }
      if (!granted) return false;

      final parts = contact.name.trim().split(RegExp(r'\s+'));
      final first = parts.isNotEmpty ? parts.first : contact.name.trim();
      final last = parts.length > 1 ? parts.sublist(1).join(' ') : null;

      final fcContact = fc.Contact(
        name: fc.Name(first: first, last: last),
        phones: contact.phone.trim().isNotEmpty
            ? [fc.Phone(number: contact.phone.trim())]
            : const [],
        emails: contact.email.trim().isNotEmpty
            ? [fc.Email(address: contact.email.trim())]
            : const [],
        organizations: contact.role.trim().isNotEmpty
            ? [fc.Organization(jobTitle: contact.role.trim())]
            : const [],
        notes: (contact.notes?.trim().isNotEmpty ?? false)
            ? [fc.Note(note: contact.notes!.trim())]
            : contact.bio.trim().isNotEmpty
                ? [fc.Note(note: contact.bio.trim())]
                : const [],
      );

      await fc.FlutterContacts.create(fcContact);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> deleteDeviceContact(String id) async {
    try {
      final granted = await hasPermission();
      if (!granted) return false;
      await fc.FlutterContacts.delete(id);
      return true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> toggleFavorite(String id, bool isFav) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = await _loadFavoritesMap();
      map[id] = isFav;
      await prefs.setString(_kFavoritesKey, jsonEncode(map));
    } catch (_) {}
  }

  static Future<void> setAvatarPreset(String id, int presetIndex) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = await _loadAvatarPresetsMap();
      final safeIdx = presetIndex < 0 ? 0 : presetIndex % avatarPresets.length;
      map[id] = safeIdx;
      await prefs.setString(_kAvatarPresetsKey, jsonEncode(map));
    } catch (_) {}
  }

  static Future<void> setContactNote(String id, String note) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = await _loadNotesMap();
      map[id] = note;
      await prefs.setString(_kNotesKey, jsonEncode(map));
    } catch (_) {}
  }

  static Future<void> logCall(Contact contact, String mode) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final current = await getRecentCalls();
      final entry = RecentCallEntry(
        contactId: contact.id,
        name: contact.name,
        phone: contact.phone,
        avatarAsset: contact.avatarAsset,
        mode: mode,
        timestamp: DateTime.now(),
      );
      final updated = [entry, ...current].take(_kMaxRecentCalls).toList();
      await prefs.setString(
        _kRecentCallsKey,
        jsonEncode(updated.map((e) => e.toJson()).toList()),
      );
    } catch (_) {}
  }

  static Future<List<RecentCallEntry>> getRecentCalls() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kRecentCallsKey);
      if (raw == null || raw.isEmpty) return [];
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .whereType<Map<String, dynamic>>()
          .map(RecentCallEntry.fromJson)
          .toList();
    } catch (_) {
      return [];
    }
  }
}
