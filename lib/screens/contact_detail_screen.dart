import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../services/action_launcher.dart';
import '../services/contacts_service.dart';
import '../services/telephony_service.dart';
import '../theme/app_theme.dart';
import '../widgets/ai_avatar_sheet.dart';
import '../widgets/calling_overlay.dart';
import '../widgets/edit_contact_sheet.dart';
import '../widgets/grid_background.dart';
import '../widgets/living_avatar.dart';
import '../widgets/slide_to_call.dart';
import 'chat_screen.dart';

class ContactDetailScreen extends StatefulWidget {
  final Contact contact;
  final ValueChanged<Contact> onToggleFavorite;
  final ValueChanged<Contact>? onUpdateContact;
  final ValueChanged<String>? onDeleteContact;

  const ContactDetailScreen({
    super.key,
    required this.contact,
    required this.onToggleFavorite,
    this.onUpdateContact,
    this.onDeleteContact,
  });

  @override
  State<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends State<ContactDetailScreen> {
  late Contact _contact;
  bool _expandedBio = false;
  List<SimCard> _simCards = const [];
  int? _selectedSimId;

  @override
  void initState() {
    super.initState();
    _contact = widget.contact;
    _loadSims();
  }

  Future<void> _loadSims() async {
    final sims = await TelephonyService.getSimCards();
    final preferredId = await TelephonyService.getPreferredSimId();
    if (!mounted) return;
    int? chosen = preferredId;
    if (sims.isNotEmpty &&
        (chosen == null || !sims.any((s) => s.subscriptionId == chosen))) {
      chosen = sims.first.subscriptionId;
    }
    setState(() {
      _simCards = sims;
      _selectedSimId = chosen;
    });
  }

  Future<void> _selectSim(SimCard sim) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedSimId = sim.subscriptionId);
    await TelephonyService.setPreferredSimId(sim.subscriptionId);
  }

  void _emitUpdate(Contact updated) {
    setState(() => _contact = updated);
    widget.onToggleFavorite(updated);
    widget.onUpdateContact?.call(updated);
  }

  Future<void> _toggleFav() async {
    final nextFav = !_contact.isFavorite;
    HapticFeedback.selectionClick();
    _emitUpdate(_contact.copyWith(isFavorite: nextFav));
    await ContactsService.toggleFavorite(_contact.id, nextFav);
  }

  void _copyPhone() {
    Clipboard.setData(ClipboardData(text: _contact.phone));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied ${_contact.phone}')),
    );
  }

  Future<void> _launchVoiceCall() async {
    HapticFeedback.selectionClick();
    await ContactsService.logCall(_contact, 'Dialer');
    if (mounted) {
      _emitUpdate(_contact.copyWith(lastCall: 'Just now'));
    }
    final ok = await TelephonyService.makeCallWithSim(
      phone: _contact.phone,
      subscriptionId: _selectedSimId,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open dialer for ${_contact.phone}'),
        ),
      );
    }
  }

  Future<void> _launchVideoCall() async {
    await ContactsService.logCall(_contact, 'Video Call');
    if (mounted) {
      _emitUpdate(_contact.copyWith(lastCall: 'Just now'));
      await CallingOverlay.show(context, _contact, modeLabel: 'Video Call');
    }
  }

  void _openChat() {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => ChatScreen(contact: _contact)),
    );
  }

  Future<void> _launchEmail() async {
    final ok = await ActionLauncher.launchEmail(_contact.email);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(_contact.email)),
      );
    }
  }

  void _openAiAvatarSheet() {
    HapticFeedback.selectionClick();
    AiAvatarSheet.show(
      context,
      contact: _contact,
      onAvatarChanged: (newPath) {
        final updated = newPath == null
            ? _contact.copyWith(clearCustomAvatarPath: true)
            : _contact.copyWith(customAvatarPath: newPath);
        _emitUpdate(updated);
      },
    );
  }

  Future<void> _openAvatarPicker() async {
    HapticFeedback.selectionClick();
    final selectedIndex = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        decoration: const BoxDecoration(
          color: AppTheme.bgSurface,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(
            top: BorderSide(color: AppTheme.cardBorder, width: 1.2),
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: Colors.white24,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Choose Living 3D Avatar',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 19,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Saved automatically for this contact',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 18),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 12,
                mainAxisSpacing: 14,
                childAspectRatio: 0.92,
              ),
              itemCount: avatarPresets.length,
              itemBuilder: (_, idx) {
                final preset = avatarPresets[idx];
                final preview = _contact.copyWith(
                  avatarAsset: preset.avatarAsset,
                  gradientColors: preset.gradientColors,
                  motionSpeed: preset.motionSpeed,
                  bobAmplitude: preset.bobAmplitude,
                  avatarPresetIndex: idx,
                );
                final isActive = _contact.avatarPresetIndex == idx ||
                    _contact.avatarAsset == preset.avatarAsset;
                return GestureDetector(
                  onTap: () => Navigator.of(ctx).pop(idx),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      LivingAvatarCircle(
                        contact: preview,
                        size: 68,
                        isSelected: isActive,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        preset.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isActive
                              ? AppTheme.textPrimary
                              : AppTheme.textSecondary,
                          fontSize: 12,
                          fontWeight:
                              isActive ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );

    if (selectedIndex == null || !mounted) return;
    final preset = avatarPresets[selectedIndex];
    final updated = _contact.copyWith(
      avatarAsset: preset.avatarAsset,
      gradientColors: preset.gradientColors,
      motionSpeed: preset.motionSpeed,
      bobAmplitude: preset.bobAmplitude,
      avatarPresetIndex: selectedIndex,
    );
    _emitUpdate(updated);
    await ContactsService.setAvatarPreset(_contact.id, selectedIndex);
  }

  void _openEditSheet() {
    EditContactSheet.show(
      context,
      contact: _contact,
      onSave: (updated) async {
        final notesChanged = updated.notes != _contact.notes;
        final presetChanged =
            updated.avatarPresetIndex != _contact.avatarPresetIndex;
        _emitUpdate(updated);
        if (notesChanged) {
          await ContactsService.setContactNote(
            updated.id,
            updated.notes ?? '',
          );
        }
        if (presetChanged) {
          await ContactsService.setAvatarPreset(
            updated.id,
            updated.avatarPresetIndex,
          );
        }
      },
    );
  }

  Future<void> _confirmDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(22),
          side: const BorderSide(color: AppTheme.cardBorder),
        ),
        title: const Text(
          'Delete Contact?',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: Text(
          _contact.isDeviceContact
              ? 'Remove ${_contact.name} from Prism Contacts and your device address book?'
              : 'Remove ${_contact.name} from your Prism Contacts circle?',
          style: const TextStyle(color: AppTheme.textSecondary),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text(
              'Cancel',
              style: TextStyle(color: AppTheme.textSecondary),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text(
              'Delete',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;
    if (_contact.isDeviceContact) {
      await ContactsService.deleteDeviceContact(_contact.id);
    }
    widget.onDeleteContact?.call(_contact.id);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final c = _contact;
    final hasNotes = c.notes != null && c.notes!.trim().isNotEmpty;

    return Scaffold(
      body: GridBackground(
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: Column(
                    children: [
                      // Hero card matching Screen 2 of the reference
                      SizedBox(
                        height: 390,
                        child: Stack(
                          children: [
                            Positioned.fill(
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(32),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.16),
                                    width: 1.2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: c.gradientColors.first
                                          .withValues(alpha: 0.30),
                                      blurRadius: 28,
                                      offset: const Offset(0, 14),
                                    ),
                                  ],
                                ),
                                child: Hero(
                                  tag: 'avatar_${c.id}',
                                  child: LivingAvatarCard(
                                    contact: c,
                                    borderRadius: BorderRadius.circular(31),
                                    zoomScale: 1.06,
                                    showStatusPulse: false,
                                  ),
                                ),
                              ),
                            ),

                            // Top-left back button
                            Positioned(
                              top: 14,
                              left: 14,
                              child: _CircleGlassButton(
                                icon: Icons.arrow_back_rounded,
                                onTap: () => Navigator.of(context).pop(),
                              ),
                            ),

                            // Top-right AI generate + favorite + Edit/Delete menu
                            Positioned(
                              top: 14,
                              right: 14,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _CircleGlassButton(
                                    icon: Icons.auto_awesome_rounded,
                                    iconColor: AppTheme.accentCyan,
                                    onTap: _openAiAvatarSheet,
                                  ),
                                  const SizedBox(width: 8),
                                  _CircleGlassButton(
                                    icon: c.isFavorite
                                        ? Icons.bookmark_rounded
                                        : Icons.bookmark_border_rounded,
                                    iconColor: c.isFavorite
                                        ? const Color(0xFFFDE047)
                                        : Colors.white,
                                    onTap: _toggleFav,
                                  ),
                                  const SizedBox(width: 8),
                                  ClipOval(
                                    child: BackdropFilter(
                                      filter: ImageFilter.blur(
                                          sigmaX: 10, sigmaY: 10),
                                      child: Container(
                                        width: 44,
                                        height: 44,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.black
                                              .withValues(alpha: 0.36),
                                          border: Border.all(
                                            color: Colors.white
                                                .withValues(alpha: 0.24),
                                          ),
                                        ),
                                        child: PopupMenuButton<String>(
                                          icon: const Icon(
                                            Icons.more_horiz_rounded,
                                            color: Colors.white,
                                            size: 21,
                                          ),
                                          color: AppTheme.bgSurface,
                                          shape: RoundedRectangleBorder(
                                            borderRadius:
                                                BorderRadius.circular(16),
                                            side: const BorderSide(
                                              color: AppTheme.cardBorder,
                                            ),
                                          ),
                                          onSelected: (value) {
                                            if (value == 'edit') {
                                              _openEditSheet();
                                            } else if (value == 'ai_avatar') {
                                              _openAiAvatarSheet();
                                            } else if (value == 'avatar') {
                                              _openAvatarPicker();
                                            } else if (value == 'delete') {
                                              _confirmDelete();
                                            }
                                          },
                                          itemBuilder: (_) => const [
                                            PopupMenuItem(
                                              value: 'edit',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.edit_rounded,
                                                    color: AppTheme.textPrimary,
                                                    size: 18,
                                                  ),
                                                  SizedBox(width: 10),
                                                  Text(
                                                    'Edit contact',
                                                    style: TextStyle(
                                                      color:
                                                          AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'ai_avatar',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.auto_awesome_rounded,
                                                    color: AppTheme.accentPink,
                                                    size: 18,
                                                  ),
                                                  SizedBox(width: 10),
                                                  Text(
                                                    'Generate AI avatar',
                                                    style: TextStyle(
                                                      color:
                                                          AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'avatar',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons.style_rounded,
                                                    color: AppTheme.accentCyan,
                                                    size: 18,
                                                  ),
                                                  SizedBox(width: 10),
                                                  Text(
                                                    'Preset 3D avatars',
                                                    style: TextStyle(
                                                      color:
                                                          AppTheme.textPrimary,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            PopupMenuItem(
                                              value: 'delete',
                                              child: Row(
                                                children: [
                                                  Icon(
                                                    Icons
                                                        .delete_outline_rounded,
                                                    color: Color(0xFFEF4444),
                                                    size: 18,
                                                  ),
                                                  SizedBox(width: 10),
                                                  Text(
                                                    'Delete contact',
                                                    style: TextStyle(
                                                      color: Color(0xFFEF4444),
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),

                            // Bottom-left handle pill (tappable to change living 3D avatar)
                            Positioned(
                              bottom: 14,
                              left: 14,
                              child: GestureDetector(
                                onTap: _openAvatarPicker,
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(24),
                                  child: BackdropFilter(
                                    filter: ImageFilter.blur(
                                        sigmaX: 12, sigmaY: 12),
                                    child: Container(
                                      padding: const EdgeInsets.fromLTRB(
                                          6, 5, 12, 5),
                                      decoration: BoxDecoration(
                                        color: Colors.black
                                            .withValues(alpha: 0.42),
                                        borderRadius: BorderRadius.circular(24),
                                        border: Border.all(
                                          color: Colors.white
                                              .withValues(alpha: 0.25),
                                        ),
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          LivingAvatarCircle(
                                            contact: c,
                                            size: 28,
                                            isSelected: false,
                                          ),
                                          const SizedBox(width: 8),
                                          Text(
                                            c.handle,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w600,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.auto_awesome_rounded,
                                            color: Colors.white
                                                .withValues(alpha: 0.8),
                                            size: 13,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Phone strip (tap to copy, trailing dial icon for direct tel: launch)
                      GestureDetector(
                        onTap: _copyPhone,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 14,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.cardDark.withValues(alpha: 0.9),
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: AppTheme.cardBorder),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.phone_rounded,
                                color: AppTheme.accentCyan,
                                size: 19,
                              ),
                              const SizedBox(width: 10),
                              const Text(
                                'Mobile',
                                style: TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const Spacer(),
                              Text(
                                c.phone,
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 14.5,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(
                                Icons.copy_rounded,
                                color: AppTheme.textMuted,
                                size: 14,
                              ),
                              const SizedBox(width: 10),
                              GestureDetector(
                                onTap: _launchVoiceCall,
                                child: Container(
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: AppTheme.accentMint
                                        .withValues(alpha: 0.16),
                                  ),
                                  child: const Icon(
                                    Icons.call_made_rounded,
                                    color: AppTheme.accentMint,
                                    size: 14,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (_simCards.isNotEmpty) ...[
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 36,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            itemCount: _simCards.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, idx) {
                              final sim = _simCards[idx];
                              final active =
                                  sim.subscriptionId == _selectedSimId;
                              return GestureDetector(
                                onTap: () => _selectSim(sim),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    gradient: active
                                        ? AppTheme.activePillGradient
                                        : null,
                                    color: active
                                        ? null
                                        : AppTheme.cardDark
                                            .withValues(alpha: 0.88),
                                    borderRadius: BorderRadius.circular(18),
                                    border: Border.all(
                                      color: active
                                          ? Colors.transparent
                                          : AppTheme.cardBorder,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.sim_card_rounded,
                                        size: 14,
                                        color: active
                                            ? Colors.white
                                            : AppTheme.accentCyan,
                                      ),
                                      const SizedBox(width: 5),
                                      Text(
                                        sim.label,
                                        style: TextStyle(
                                          color: active
                                              ? Colors.white
                                              : AppTheme.textSecondary,
                                          fontSize: 12,
                                          fontWeight: active
                                              ? FontWeight.w700
                                              : FontWeight.w500,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Split info card (Name | Status + description + notes)
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Name',
                                        style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(
                                        c.name,
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  width: 1,
                                  height: 36,
                                  margin: const EdgeInsets.symmetric(
                                      horizontal: 14),
                                  color: Colors.white.withValues(alpha: 0.14),
                                ),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        'Status',
                                        style: TextStyle(
                                          color: AppTheme.textMuted,
                                          fontSize: 12,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Row(
                                        children: [
                                          Container(
                                            width: 8,
                                            height: 8,
                                            decoration: BoxDecoration(
                                              shape: BoxShape.circle,
                                              color: c.statusColor,
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            c.status,
                                            style: const TextStyle(
                                              color: AppTheme.textPrimary,
                                              fontSize: 17,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 12),
                            Text(
                              c.bio,
                              maxLines: _expandedBio ? 5 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppTheme.textSecondary,
                                fontSize: 13,
                                height: 1.45,
                              ),
                            ),
                            if (hasNotes) ...[
                              const SizedBox(height: 10),
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.05),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.08),
                                  ),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(
                                      Icons.sticky_note_2_outlined,
                                      color: AppTheme.accentCyan,
                                      size: 15,
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        c.notes!.trim(),
                                        style: const TextStyle(
                                          color: AppTheme.textPrimary,
                                          fontSize: 12.5,
                                          height: 1.35,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            GestureDetector(
                              onTap: () =>
                                  setState(() => _expandedBio = !_expandedBio),
                              child: Text(
                                _expandedBio
                                    ? 'Show Less'
                                    : '${c.role} · ${c.timezone} · Read More..',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Quick action row (in-app Chat / Video Overlay / real Email)
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.chat_bubble_rounded,
                              label: 'Message',
                              onTap: _openChat,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.videocam_rounded,
                              label: 'Video',
                              onTap: _launchVideoCall,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.mail_rounded,
                              label: 'Email',
                              onTap: _launchEmail,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              // Bottom Slide-to-Call bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
                child: SlideToCall(
                  label: 'Slide Call',
                  onSlideComplete: _launchVoiceCall,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CircleGlassButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final VoidCallback onTap;

  const _CircleGlassButton({
    required this.icon,
    this.iconColor = Colors.white,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.black.withValues(alpha: 0.36),
              border: Border.all(
                color: Colors.white.withValues(alpha: 0.24),
              ),
            ),
            child: Icon(icon, color: iconColor, size: 21),
          ),
        ),
      ),
    );
  }
}

class _QuickActionChip extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  const _QuickActionChip({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: AppTheme.cardDark.withValues(alpha: 0.78),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: AppTheme.cardBorder),
        ),
        child: Column(
          children: [
            Icon(icon, color: AppTheme.textPrimary, size: 20),
            const SizedBox(height: 4),
            Text(
              label,
              style: const TextStyle(
                color: AppTheme.textSecondary,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
