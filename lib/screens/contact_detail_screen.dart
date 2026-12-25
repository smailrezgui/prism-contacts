import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../theme/app_theme.dart';
import '../widgets/calling_overlay.dart';
import '../widgets/grid_background.dart';
import '../widgets/living_avatar.dart';
import '../widgets/slide_to_call.dart';

class ContactDetailScreen extends StatefulWidget {
  final Contact contact;
  final ValueChanged<Contact> onToggleFavorite;

  const ContactDetailScreen({
    super.key,
    required this.contact,
    required this.onToggleFavorite,
  });

  @override
  State<ContactDetailScreen> createState() => _ContactDetailScreenState();
}

class _ContactDetailScreenState extends State<ContactDetailScreen> {
  late Contact _contact;
  bool _expandedBio = false;

  @override
  void initState() {
    super.initState();
    _contact = widget.contact;
  }

  void _toggleFav() {
    setState(() {
      _contact = _contact.copyWith(isFavorite: !_contact.isFavorite);
    });
    widget.onToggleFavorite(_contact);
    HapticFeedback.selectionClick();
  }

  void _copyPhone() {
    Clipboard.setData(ClipboardData(text: _contact.phone));
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Copied ${_contact.phone}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = _contact;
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

                            // Top-right favorite button
                            Positioned(
                              top: 14,
                              right: 14,
                              child: _CircleGlassButton(
                                icon: c.isFavorite
                                    ? Icons.bookmark_rounded
                                    : Icons.bookmark_border_rounded,
                                iconColor: c.isFavorite
                                    ? const Color(0xFFFDE047)
                                    : Colors.white,
                                onTap: _toggleFav,
                              ),
                            ),

                            // Bottom-left handle pill (matching @NFTNinja)
                            Positioned(
                              bottom: 14,
                              left: 14,
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(24),
                                child: BackdropFilter(
                                  filter:
                                      ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                                  child: Container(
                                    padding: const EdgeInsets.fromLTRB(
                                        6, 5, 14, 5),
                                    decoration: BoxDecoration(
                                      color:
                                          Colors.black.withValues(alpha: 0.38),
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
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 14),

                      // Phone strip (matching "Current Bid   4.2 ETH")
                      GestureDetector(
                        onTap: _copyPhone,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 18,
                            vertical: 15,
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
                              const SizedBox(width: 6),
                              const Icon(
                                Icons.copy_rounded,
                                color: AppTheme.textMuted,
                                size: 14,
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Split info card (matching Name | End in + description)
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
                            const SizedBox(height: 4),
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

                      // Quick action row
                      Row(
                        children: [
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.chat_bubble_rounded,
                              label: 'Message',
                              onTap: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(SnackBar(
                                      content: Text('Messaging ${c.name}...'))),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.videocam_rounded,
                              label: 'Video',
                              onTap: () => CallingOverlay.show(
                                context,
                                c,
                                modeLabel: 'Video Call',
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _QuickActionChip(
                              icon: Icons.mail_rounded,
                              label: 'Email',
                              onTap: () => ScaffoldMessenger.of(context)
                                  .showSnackBar(
                                      SnackBar(content: Text(c.email))),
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
                  onSlideComplete: () => CallingOverlay.show(context, c),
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
