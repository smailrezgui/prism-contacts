import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../theme/app_theme.dart';
import '../widgets/add_contact_sheet.dart';
import '../widgets/calling_overlay.dart';
import '../widgets/grid_background.dart';
import '../widgets/living_avatar.dart';
import 'compare_contacts_screen.dart';
import 'contact_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final List<Contact> _contacts = List.of(initialContacts);
  String _selectedCategory = 'Favorites';
  int _navIndex = 0;

  static const _categories = ['All', 'Favorites', 'Work', 'Family', 'Friends'];

  List<Contact> get _visibleContacts {
    if (_navIndex == 1) {
      return _contacts.where((c) => c.isFavorite).toList();
    }
    switch (_selectedCategory) {
      case 'Favorites':
        return _contacts.where((c) => c.isFavorite).toList();
      case 'Work':
      case 'Family':
      case 'Friends':
        return _contacts.where((c) => c.category == _selectedCategory).toList();
      default:
        return _contacts;
    }
  }

  int get _onlineCount =>
      _contacts.where((c) => c.status == 'Online').length;

  void _updateContact(Contact updated) {
    setState(() {
      final idx = _contacts.indexWhere((c) => c.id == updated.id);
      if (idx != -1) _contacts[idx] = updated;
    });
  }

  void _openDetail(Contact contact) {
    HapticFeedback.lightImpact();
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, _, _) => ContactDetailScreen(
          contact: contact,
          onToggleFavorite: _updateContact,
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
      ),
    );
  }

  void _openAddContact() {
    HapticFeedback.selectionClick();
    AddContactSheet.show(
      context,
      onAdd: (c) {
        setState(() {
          _contacts.insert(0, c);
          _selectedCategory = 'All';
          _navIndex = 0;
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GridBackground(
        child: SafeArea(
          child: Stack(
            children: [
              // Main content depending on active bottom nav tab
              if (_navIndex == 2)
                CompareContactsScreen(
                  contacts: _contacts,
                  showBackButton: false,
                )
              else if (_navIndex == 3)
                _ProfileTab(
                  contacts: _contacts,
                  onlineCount: _onlineCount,
                  onAddContact: _openAddContact,
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header matching "Unleash Your / NFT Journey" + right pill
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Manage Your',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 22,
                                    fontWeight: FontWeight.w400,
                                    height: 1.15,
                                  ),
                                ),
                                Text(
                                  'Contact Circle',
                                  style: TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 23,
                                    fontWeight: FontWeight.w700,
                                    height: 1.15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          // Top-right white icon + count badge (taps to add!)
                          GestureDetector(
                            onTap: _openAddContact,
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
                              decoration: BoxDecoration(
                                color: AppTheme.cardDark.withValues(alpha: 0.9),
                                borderRadius: BorderRadius.circular(28),
                                border: Border.all(color: AppTheme.cardBorder),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: const BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.white,
                                    ),
                                    child: const Icon(
                                      Icons.person_add_alt_1_rounded,
                                      color: AppTheme.bgDeep,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    '$_onlineCount/${_contacts.length}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13.5,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Category filter pills (matching Recent / Trending / Art / Gaming)
                    SizedBox(
                      height: 44,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        itemCount: _categories.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 10),
                        itemBuilder: (context, idx) {
                          final cat = _categories[idx];
                          final active = _selectedCategory == cat;
                          return GestureDetector(
                            onTap: () {
                              HapticFeedback.selectionClick();
                              setState(() {
                                _selectedCategory = cat;
                                _navIndex = 0;
                              });
                            },
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 220),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 20,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                gradient:
                                    active ? AppTheme.activePillGradient : null,
                                color: active
                                    ? null
                                    : AppTheme.cardDark.withValues(alpha: 0.78),
                                borderRadius: BorderRadius.circular(24),
                                border: Border.all(
                                  color: active
                                      ? Colors.transparent
                                      : AppTheme.cardBorder,
                                ),
                                boxShadow: active
                                    ? [
                                        BoxShadow(
                                          color: AppTheme.accentPink
                                              .withValues(alpha: 0.35),
                                          blurRadius: 14,
                                          offset: const Offset(0, 4),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Center(
                                child: Text(
                                  cat,
                                  style: TextStyle(
                                    color: active
                                        ? Colors.white
                                        : AppTheme.textSecondary,
                                    fontSize: 13.5,
                                    fontWeight: active
                                        ? FontWeight.w600
                                        : FontWeight.w500,
                                  ),
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2-Column Grid of Living Avatar Contact Cards
                    Expanded(
                      child: GridView.builder(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 108),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 0.74,
                        ),
                        itemCount: _visibleContacts.length,
                        itemBuilder: (context, idx) {
                          final contact = _visibleContacts[idx];
                          return _ContactGridCard(
                            contact: contact,
                            onTap: () => _openDetail(contact),
                            onQuickCall: () =>
                                CallingOverlay.show(context, contact),
                          );
                        },
                      ),
                    ),
                  ],
                ),

              // Floating Glass Bottom Navigation Bar
              Positioned(
                left: 18,
                right: 18,
                bottom: 14,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(36),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 16, sigmaY: 16),
                    child: Container(
                      padding: const EdgeInsets.all(6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1A2238).withValues(alpha: 0.85),
                        borderRadius: BorderRadius.circular(36),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: 0.14),
                        ),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          _NavPillItem(
                            icon: Icons.home_rounded,
                            label: 'Home',
                            active: _navIndex == 0,
                            onTap: () => setState(() => _navIndex = 0),
                          ),
                          _NavPillItem(
                            icon: Icons.bookmark_border_rounded,
                            label: 'Saved',
                            active: _navIndex == 1,
                            onTap: () => setState(() => _navIndex = 1),
                          ),
                          _NavPillItem(
                            icon: Icons.swap_horiz_rounded,
                            label: 'Compare',
                            active: _navIndex == 2,
                            onTap: () => setState(() => _navIndex = 2),
                          ),
                          _NavPillItem(
                            icon: Icons.person_outline_rounded,
                            label: 'Profile',
                            active: _navIndex == 3,
                            onTap: () => setState(() => _navIndex = 3),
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
      ),
    );
  }
}

class _ContactGridCard extends StatelessWidget {
  final Contact contact;
  final VoidCallback onTap;
  final VoidCallback onQuickCall;

  const _ContactGridCard({
    required this.contact,
    required this.onTap,
    required this.onQuickCall,
  });

  @override
  Widget build(BuildContext context) {
    final c = contact;
    return GestureDetector(
      onTap: onTap,
      onLongPress: onQuickCall,
      child: Container(
        padding: const EdgeInsets.all(7),
        decoration: BoxDecoration(
          color: AppTheme.cardDark.withValues(alpha: 0.88),
          borderRadius: BorderRadius.circular(24),
          border: Border.all(color: AppTheme.cardBorder, width: 1.0),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          children: [
            // Top bar inside card (status/tag + ↗ button)
            Padding(
              padding: const EdgeInsets.fromLTRB(6, 2, 2, 7),
              child: Row(
                children: [
                  Container(
                    width: 7,
                    height: 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: c.statusColor,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      c.name.split(' ').first,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.08),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.14),
                      ),
                    ),
                    child: const Icon(
                      Icons.north_east_rounded,
                      color: Colors.white70,
                      size: 14,
                    ),
                  ),
                ],
              ),
            ),

            // Inner vibrant living avatar card
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'avatar_${c.id}',
                    child: LivingAvatarCard(
                      contact: c,
                      borderRadius: BorderRadius.circular(18),
                      zoomScale: 1.14,
                      showStatusPulse: false,
                    ),
                  ),
                  Positioned(
                    left: 7,
                    right: 7,
                    bottom: 7,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: BackdropFilter(
                        filter: ImageFilter.blur(sigmaX: 8, sigmaY: 8),
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.42),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  c.handle,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                              GestureDetector(
                                onTap: onQuickCall,
                                child: const Icon(
                                  Icons.call_rounded,
                                  color: AppTheme.accentMint,
                                  size: 14,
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
          ],
        ),
      ),
    );
  }
}

class _NavPillItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _NavPillItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: active ? 18 : 13,
          vertical: 11,
        ),
        decoration: BoxDecoration(
          gradient: active ? AppTheme.activePillGradient : null,
          color: active ? null : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(28),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: active ? Colors.white : AppTheme.textSecondary,
              size: 20,
            ),
            if (active) ...[
              const SizedBox(width: 7),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileTab extends StatelessWidget {
  final List<Contact> contacts;
  final int onlineCount;
  final VoidCallback onAddContact;

  const _ProfileTab({
    required this.contacts,
    required this.onlineCount,
    required this.onAddContact,
  });

  @override
  Widget build(BuildContext context) {
    final me = contacts.isNotEmpty ? contacts.first : initialContacts.first;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 100),
      child: Column(
        children: [
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'My Contact Card',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 24,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 220,
            width: 220,
            child: LivingAvatarCard(
              contact: me,
              borderRadius: BorderRadius.circular(110),
              zoomScale: 1.08,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Your Prism Identity',
            style: TextStyle(
              color: AppTheme.textPrimary,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '$onlineCount contacts online · ${contacts.length} total',
            style: const TextStyle(color: AppTheme.textSecondary, fontSize: 13),
          ),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: AppTheme.activePillGradient,
                borderRadius: BorderRadius.circular(26),
              ),
              child: ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                ),
                onPressed: onAddContact,
                icon: const Icon(Icons.person_add_alt_1_rounded,
                    color: Colors.white),
                label: const Text(
                  'Add New Contact',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
