import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

class AvatarPreset {
  final String label;
  final String avatarAsset;
  final List<Color> gradientColors;
  final double motionSpeed;
  final double bobAmplitude;

  const AvatarPreset({
    required this.label,
    required this.avatarAsset,
    required this.gradientColors,
    required this.motionSpeed,
    required this.bobAmplitude,
  });
}

const List<AvatarPreset> avatarPresets = [
  AvatarPreset(
    label: 'Solar Puffer',
    avatarAsset: 'assets/avatars/yellow_puffer.jpg',
    gradientColors: [Color(0xFFD9F99D), Color(0xFFFACC15), Color(0xFF2DD4BF)],
    motionSpeed: 1.0,
    bobAmplitude: 7.0,
  ),
  AvatarPreset(
    label: 'Alpine Pastel',
    avatarAsset: 'assets/avatars/ski_pastel.jpg',
    gradientColors: [Color(0xFFF472B6), Color(0xFFFB923C), Color(0xFF38BDF8)],
    motionSpeed: 1.15,
    bobAmplitude: 6.5,
  ),
  AvatarPreset(
    label: 'Cyber Goggles',
    avatarAsset: 'assets/avatars/cyber_goggles.jpg',
    gradientColors: [Color(0xFFC084FC), Color(0xFFF472B6), Color(0xFF67E8F9)],
    motionSpeed: 0.92,
    bobAmplitude: 8.0,
  ),
  AvatarPreset(
    label: 'Spatial Smile',
    avatarAsset: 'assets/avatars/vr_smile.jpg',
    gradientColors: [Color(0xFFFDBA74), Color(0xFF6EE7B7), Color(0xFF2DD4BF)],
    motionSpeed: 1.08,
    bobAmplitude: 6.0,
  ),
  AvatarPreset(
    label: 'Neon Cat',
    avatarAsset: 'assets/avatars/neon_cat.jpg',
    gradientColors: [Color(0xFF7C3AED), Color(0xFFEC4899), Color(0xFF38BDF8)],
    motionSpeed: 1.22,
    bobAmplitude: 7.5,
  ),
  AvatarPreset(
    label: 'Astro Mint',
    avatarAsset: 'assets/avatars/astro_mint.jpg',
    gradientColors: [Color(0xFF5EEAD4), Color(0xFF38BDF8), Color(0xFFC4B5FD)],
    motionSpeed: 0.96,
    bobAmplitude: 6.8,
  ),
];

class Contact {
  final String id;
  final String name;
  final String handle;
  final String phone;
  final String email;
  final String role;
  final String category; // Favorites, Work, Family, Friends
  final String avatarAsset;
  final String status; // Online, Busy, Away
  final String lastCall;
  final String timezone;
  final int utcOffsetHours;
  final String bio;
  final List<Color> gradientColors;
  final double motionSpeed;
  final double bobAmplitude;
  final double phaseOffset;
  final bool isFavorite;
  final bool isDeviceContact;
  final Uint8List? photoBytes;
  final int avatarPresetIndex;
  final String? notes;
  final String? customAvatarPath;

  const Contact({
    required this.id,
    required this.name,
    required this.handle,
    required this.phone,
    required this.email,
    required this.role,
    required this.category,
    required this.avatarAsset,
    required this.status,
    required this.lastCall,
    required this.timezone,
    required this.utcOffsetHours,
    required this.bio,
    required this.gradientColors,
    required this.motionSpeed,
    required this.bobAmplitude,
    required this.phaseOffset,
    this.isFavorite = false,
    this.isDeviceContact = false,
    this.photoBytes,
    this.avatarPresetIndex = 0,
    this.notes,
    this.customAvatarPath,
  });

  Contact copyWith({
    String? name,
    String? handle,
    String? phone,
    String? email,
    String? role,
    String? category,
    String? avatarAsset,
    String? status,
    String? notes,
    String? bio,
    List<Color>? gradientColors,
    int? avatarPresetIndex,
    bool? isFavorite,
    String? lastCall,
    double? motionSpeed,
    double? bobAmplitude,
    bool? isDeviceContact,
    Uint8List? photoBytes,
    String? customAvatarPath,
    bool clearCustomAvatarPath = false,
  }) {
    return Contact(
      id: id,
      name: name ?? this.name,
      handle: handle ?? this.handle,
      phone: phone ?? this.phone,
      email: email ?? this.email,
      role: role ?? this.role,
      category: category ?? this.category,
      avatarAsset: avatarAsset ?? this.avatarAsset,
      status: status ?? this.status,
      lastCall: lastCall ?? this.lastCall,
      timezone: timezone,
      utcOffsetHours: utcOffsetHours,
      bio: bio ?? this.bio,
      gradientColors: gradientColors ?? this.gradientColors,
      motionSpeed: motionSpeed ?? this.motionSpeed,
      bobAmplitude: bobAmplitude ?? this.bobAmplitude,
      phaseOffset: phaseOffset,
      isFavorite: isFavorite ?? this.isFavorite,
      isDeviceContact: isDeviceContact ?? this.isDeviceContact,
      photoBytes: photoBytes ?? this.photoBytes,
      avatarPresetIndex: avatarPresetIndex ?? this.avatarPresetIndex,
      notes: notes ?? this.notes,
      customAvatarPath: clearCustomAvatarPath
          ? null
          : (customAvatarPath ?? this.customAvatarPath),
    );
  }

  Color get statusColor {
    switch (status) {
      case 'Online':
        return const Color(0xFF34D399);
      case 'Busy':
        return const Color(0xFFF43F5E);
      default:
        return const Color(0xFFFBBF24);
    }
  }
}

final List<Contact> initialContacts = [
  const Contact(
    id: 'c1',
    name: 'Leo Carter',
    handle: '@leocarter',
    phone: '+1 (415) 892-3104',
    email: 'leo.carter@studio.io',
    role: 'Creative Lead',
    category: 'Friends',
    avatarAsset: 'assets/avatars/yellow_puffer.jpg',
    status: 'Online',
    lastCall: '12m ago',
    timezone: 'PST · San Francisco',
    utcOffsetHours: -8,
    bio:
        'Always down for coffee chats, weekend hikes, and late-night design sprints. Building playful interactive mobile experiences together.',
    gradientColors: [Color(0xFFD9F99D), Color(0xFFFACC15), Color(0xFF2DD4BF)],
    motionSpeed: 1.0,
    bobAmplitude: 7.0,
    phaseOffset: 0.0,
    isFavorite: true,
  ),
  const Contact(
    id: 'c2',
    name: 'Maya Lin',
    handle: '@mayalin',
    phone: '+1 (212) 550-7421',
    email: 'maya.lin@alpine.co',
    role: 'Product Manager',
    category: 'Work',
    avatarAsset: 'assets/avatars/ski_pastel.jpg',
    status: 'Online',
    lastCall: '1h ago',
    timezone: 'EST · New York',
    utcOffsetHours: -5,
    bio:
        'Keeps every launch calm, crisp, and on schedule. Loves winter ski trips, matcha lattes, and rapid prototyping sessions.',
    gradientColors: [Color(0xFFF472B6), Color(0xFFFB923C), Color(0xFF38BDF8)],
    motionSpeed: 1.15,
    bobAmplitude: 6.5,
    phaseOffset: 1.2,
    isFavorite: true,
  ),
  const Contact(
    id: 'c3',
    name: 'Kai Sterling',
    handle: '@kaininja',
    phone: '+44 20 7946 0958',
    email: 'kai@pixeltoon.art',
    role: '3D Motion Artist',
    category: 'Work',
    avatarAsset: 'assets/avatars/cyber_goggles.jpg',
    status: 'Online',
    lastCall: '07:52 PM',
    timezone: 'GMT · London',
    utcOffsetHours: 0,
    bio:
        'Dive into a world of animated wonders. Crafts expressive 3D characters, lighting rigs, and shader experiments for mobile apps.',
    gradientColors: [Color(0xFFC084FC), Color(0xFFF472B6), Color(0xFF67E8F9)],
    motionSpeed: 0.92,
    bobAmplitude: 8.0,
    phaseOffset: 2.4,
    isFavorite: true,
  ),
  const Contact(
    id: 'c4',
    name: 'Noah Vance',
    handle: '@noahvr',
    phone: '+1 (310) 641-2280',
    email: 'noah.vance@hololab.dev',
    role: 'Spatial Engineer',
    category: 'Work',
    avatarAsset: 'assets/avatars/vr_smile.jpg',
    status: 'Busy',
    lastCall: 'Yesterday',
    timezone: 'PST · Los Angeles',
    utcOffsetHours: -8,
    bio:
        'Usually inside a headset testing AR demos and low-latency audio rooms. Ping on chat if you need a quick sync before Friday.',
    gradientColors: [Color(0xFFFDBA74), Color(0xFF6EE7B7), Color(0xFF2DD4BF)],
    motionSpeed: 1.08,
    bobAmplitude: 6.0,
    phaseOffset: 3.6,
    isFavorite: false,
  ),
  const Contact(
    id: 'c5',
    name: 'Yuki Sato',
    handle: '@yukineko',
    phone: '+81 3 5550 1982',
    email: 'yuki.sato@melody.jp',
    role: 'Sound Designer',
    category: 'Family',
    avatarAsset: 'assets/avatars/neon_cat.jpg',
    status: 'Online',
    lastCall: '2d ago',
    timezone: 'JST · Tokyo',
    utcOffsetHours: 9,
    bio:
        'Designs warm UI chimes, lo-fi beats, and playful voice filters. Calls every Sunday morning with fresh playlist recommendations.',
    gradientColors: [Color(0xFF7C3AED), Color(0xFFEC4899), Color(0xFF38BDF8)],
    motionSpeed: 1.22,
    bobAmplitude: 7.5,
    phaseOffset: 4.5,
    isFavorite: true,
  ),
  const Contact(
    id: 'c6',
    name: 'Sami Brooks',
    handle: '@samibrooks',
    phone: '+213 555 014 892',
    email: 'sami@horizon.app',
    role: 'Mobile Architect',
    category: 'Friends',
    avatarAsset: 'assets/avatars/astro_mint.jpg',
    status: 'Away',
    lastCall: '3d ago',
    timezone: 'CET · Algiers',
    utcOffsetHours: 1,
    bio:
        'Obsessed with silky 120fps Flutter animations, clean architecture, and street photography around the Mediterranean coast.',
    gradientColors: [Color(0xFF5EEAD4), Color(0xFF38BDF8), Color(0xFFC4B5FD)],
    motionSpeed: 0.96,
    bobAmplitude: 6.8,
    phaseOffset: 5.3,
    isFavorite: false,
  ),
];
