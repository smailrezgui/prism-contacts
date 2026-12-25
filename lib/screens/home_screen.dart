import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../services/action_launcher.dart';
import '../services/contacts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/add_contact_sheet.dart';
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
  List<Contact> _contacts = List.of(initialContacts);
  List<RecentCallEntry> _recentCalls = const [];
  String _selectedCategory = 'Favorites';
  int _navIndex = 0;

  bool _hasDevicePermission = false;
  bool _syncBannerDismissed = false;
  bool _isSyncing = false;
  bool _showSearch = false;
  String _searchQuery = '';
  final _searchCtrl = TextEditingController();

  static const _categories = ['All', 'Favorites', 'Work', 'Family', 'Friends'];

  @override
  void initState() {
    super.initState();
    _loadInitialData();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitialData() async {
    final hasPerm = await ContactsService.hasPermission();
    final merged = await ContactsService.loadMergedContacts();
    final recents = await ContactsService.getRecentCalls();
    if (!mounted) return;
    setState(() {
      _hasDevicePermission = hasPerm;
      if (merged.isNotEmpty) {
        _contacts = merged;
      }
      _recentCalls = recents;
    });
  }

  Future<void> _refreshContacts() async {
    final hasPerm = await ContactsService.hasPermission();
    final merged = await ContactsService.loadMergedContacts();
    final recents = await ContactsService.getRecentCalls();
    if (!mounted) return;
    setState(() {
      _hasDevicePermission = hasPerm;
      if (merged.isNotEmpty) {
        _contacts = merged;
      }
      _recentCalls = recents;
    });
  }

  Future<void> _refreshRecentCalls() async {
    final recents = await ContactsService.getRecentCalls();
    if (!mounted) return;
    setState(() => _recentCalls = recents);
  }

  Future<void> _requestSyncContacts() async {
    if (_isSyncing) return;
    setState(() => _isSyncing = true);
    HapticFeedback.selectionClick();
    final granted = await ContactsService.requestPermission();
    final merged = await ContactsService.loadMergedContacts();
    final recents = await ContactsService.getRecentCalls();
    if (!mounted) return;
    setState(() {
      _isSyncing = false;
      _hasDevicePermission = granted;
      if (merged.isNotEmpty) {
        _contacts = merged;
      }
      _recentCalls = recents;
      if (granted) {
        _syncBannerDismissed = true;
      }
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          granted
              ? 'Synced ${_contacts.length} contacts'
              : 'Contacts permission not granted — showing starter circle',
        ),
      ),
    );
  }

  List<Contact> get _visibleContacts {
    Iterable<Contact> base;
    if (_navIndex == 1) {
      base = _contacts.where((c) => c.isFavorite);
    } else {
      switch (_selectedCategory) {
        case 'Favorites':
          base = _contacts.where((c) => c.isFavorite);
        case 'Work':
        case 'Family':
        case 'Friends':
          base = _contacts.where((c) => c.category == _selectedCategory);
        default:
          base = _contacts;
      }
    }

    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return base.toList();
    return base.where((c) {
      return c.name.toLowerCase().contains(q) ||
          c.phone.toLowerCase().contains(q) ||
          c.handle.toLowerCase().contains(q) ||
          c.role.toLowerCase().contains(q);
    }).toList();
  }

  int get _onlineCount =>
      _contacts.where((c) => c.status == 'Online').length;

  void _updateContact(Contact updated) {
    setState(() {
      final idx = _contacts.indexWhere((c) => c.id == updated.id);
      if (idx != -1) _contacts[idx] = updated;
    });
  }

  void _deleteContact(String id) {
    setState(() {
      _contacts.removeWhere((c) => c.id == id);
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Contact removed')),
    );
  }

  Future<void> _quickCall(Contact contact) async {
    HapticFeedback.selectionClick();
    await ContactsService.logCall(contact, 'Dialer');
    await _refreshRecentCalls();
    final launched = await ActionLauncher.launchCall(contact.phone);
    if (!launched && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open dialer for ${contact.phone}'),
        ),
      );
    }
  }

  Future<void> _openDetail(Contact contact) async {
    HapticFeedback.lightImpact();
    await Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 340),
        pageBuilder: (_, _, _) => ContactDetailScreen(
          contact: contact,
          onToggleFavorite: _updateContact,
          onUpdateContact: _updateContact,
          onDeleteContact: _deleteContact,
        ),
        transitionsBuilder: (_, anim, _, child) => FadeTransition(
          opacity: anim,
          child: child,
        ),
      ),
    );
    await _refreshRecentCalls();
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

  void _toggleSearch() {
    HapticFeedback.selectionClick();
    setState(() {
      _showSearch = !_showSearch;
      if (!_showSearch) {
        _searchQuery = '';
        _searchCtrl.clear();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final visible = _visibleContacts;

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
                _RecentsTab(
                  contacts: _contacts,
                  recentCalls: _recentCalls,
                  onlineCount: _onlineCount,
                  isSyncing: _isSyncing,
                  onAddContact: _openAddContact,
                  onSyncContacts: _requestSyncContacts,
                  onCallContact: _quickCall,
                )
              else
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header with Search toggle + Add Contact badge
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 20, 12),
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
                          // Search toggle button
                          GestureDetector(
                            onTap: _toggleSearch,
                            child: Container(
                              width: 42,
                              height: 42,
                              margin: const EdgeInsets.only(right: 8),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: _showSearch
                                    ? AppTheme.accentPink
                                        .withValues(alpha: 0.25)
                                    : AppTheme.cardDark.withValues(alpha: 0.9),
                                border: Border.all(
                                  color: _showSearch
                                      ? AppTheme.accentPink
                                      : AppTheme.cardBorder,
                                ),
                              ),
                              child: Icon(
                                _showSearch
                                    ? Icons.close_rounded
                                    : Icons.search_rounded,
                                color: Colors.white,
                                size: 19,
                              ),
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

                    // Live search bar
                    if (_showSearch)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: TextField(
                          controller: _searchCtrl,
                          autofocus: true,
                          onChanged: (v) => setState(() => _searchQuery = v),
                          style: const TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 14,
                          ),
                          decoration: InputDecoration(
                            hintText: 'Search name, phone, handle, or role...',
                            hintStyle: const TextStyle(
                              color: AppTheme.textMuted,
                              fontSize: 13.5,
                            ),
                            prefixIcon: const Icon(
                              Icons.search_rounded,
                              color: AppTheme.textMuted,
                              size: 20,
                            ),
                            suffixIcon: _searchQuery.isNotEmpty
                                ? GestureDetector(
                                    onTap: () => setState(() {
                                      _searchQuery = '';
                                      _searchCtrl.clear();
                                    }),
                                    child: const Icon(
                                      Icons.clear_rounded,
                                      color: AppTheme.textMuted,
                                      size: 18,
                                    ),
                                  )
                                : null,
                            filled: true,
                            fillColor: AppTheme.cardDark.withValues(alpha: 0.92),
                            contentPadding:
                                const EdgeInsets.symmetric(vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide:
                                  const BorderSide(color: AppTheme.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide:
                                  const BorderSide(color: AppTheme.cardBorder),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(18),
                              borderSide:
                                  const BorderSide(color: AppTheme.accentPink),
                            ),
                          ),
                        ),
                      ),

                    // Compact dismissible "Sync Real Contacts" glass banner
                    if (!_hasDevicePermission && !_syncBannerDismissed)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(18),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                            child: Container(
                              padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                              decoration: BoxDecoration(
                                color: AppTheme.cardDark.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(18),
                                border: Border.all(
                                  color: AppTheme.accentCyan
                                      .withValues(alpha: 0.35),
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 34,
                                    height: 34,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      gradient: LinearGradient(
                                        colors: [
                                          AppTheme.accentCyan
                                              .withValues(alpha: 0.25),
                                          AppTheme.accentPink
                                              .withValues(alpha: 0.25),
                                        ],
                                      ),
                                    ),
                                    child: const Icon(
                                      Icons.sync_rounded,
                                      color: AppTheme.accentCyan,
                                      size: 18,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  const Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          'Sync Real Contacts',
                                          style: TextStyle(
                                            color: AppTheme.textPrimary,
                                            fontSize: 13,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                        Text(
                                          'Import your phone address book',
                                          style: TextStyle(
                                            color: AppTheme.textSecondary,
                                            fontSize: 11,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  GestureDetector(
                                    onTap: _requestSyncContacts,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                        vertical: 7,
                                      ),
                                      decoration: BoxDecoration(
                                        gradient: AppTheme.activePillGradient,
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: _isSyncing
                                          ? const SizedBox(
                                              width: 14,
                                              height: 14,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: Colors.white,
                                              ),
                                            )
                                          : const Text(
                                              'Sync',
                                              style: TextStyle(
                                                color: Colors.white,
                                                fontSize: 12,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () => setState(
                                      () => _syncBannerDismissed = true,
                                    ),
                                    icon: const Icon(
                                      Icons.close_rounded,
                                      color: AppTheme.textMuted,
                                      size: 16,
                                    ),
                                    visualDensity: VisualDensity.compact,
                                    padding: const EdgeInsets.all(4),
                                    constraints: const BoxConstraints(),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),

                    // Category filter pills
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

                    // 2-Column Grid of Living Avatar Contact Cards with pull-to-refresh
                    Expanded(
                      child: RefreshIndicator(
                        color: AppTheme.accentCyan,
                        backgroundColor: AppTheme.bgSurface,
                        onRefresh: _refreshContacts,
                        child: visible.isEmpty
                            ? ListView(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 24,
                                  vertical: 64,
                                ),
                                children: [
                                  Icon(
                                    Icons.person_search_rounded,
                                    color: Colors.white.withValues(alpha: 0.35),
                                    size: 48,
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'No matching contacts',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  const Text(
                                    'Try another filter or search term',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(
                                      color: AppTheme.textSecondary,
                                      fontSize: 13,
                                    ),
                                  ),
                                ],
                              )
                            : GridView.builder(
                                physics:
                                    const AlwaysScrollableScrollPhysics(),
                                padding:
                                    const EdgeInsets.fromLTRB(16, 0, 16, 108),
                                gridDelegate:
                                    const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 2,
                                  crossAxisSpacing: 12,
                                  mainAxisSpacing: 12,
                                  childAspectRatio: 0.74,
                                ),
                                itemCount: visible.length,
                                itemBuilder: (context, idx) {
                                  final contact = visible[idx];
                                  return _ContactGridCard(
                                    contact: contact,
                                    onTap: () => _openDetail(contact),
                                    onQuickCall: () => _quickCall(contact),
                                  );
                                },
                              ),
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
                            icon: Icons.history_rounded,
                            label: 'Recents',
                            active: _navIndex == 3,
                            onTap: () {
                              setState(() => _navIndex = 3);
                              _refreshRecentCalls();
                            },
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

class _RecentsTab extends StatelessWidget {
  final List<Contact> contacts;
  final List<RecentCallEntry> recentCalls;
  final int onlineCount;
  final bool isSyncing;
  final VoidCallback onAddContact;
  final VoidCallback onSyncContacts;
  final ValueChanged<Contact> onCallContact;

  const _RecentsTab({
    required this.contacts,
    required this.recentCalls,
    required this.onlineCount,
    required this.isSyncing,
    required this.onAddContact,
    required this.onSyncContacts,
    required this.onCallContact,
  });

  String _formatTimeAgo(DateTime timestamp) {
    final diff = DateTime.now().difference(timestamp);
    if (diff.inSeconds < 60) return 'Just now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Contact _resolveContact(RecentCallEntry entry) {
    for (final c in contacts) {
      if (c.id == entry.contactId) return c;
    }
    return Contact(
      id: entry.contactId,
      name: entry.name,
      handle: '@${entry.name.toLowerCase().replaceAll(' ', '')}',
      phone: entry.phone,
      email: '',
      role: 'Contact',
      category: 'Friends',
      avatarAsset: entry.avatarAsset,
      status: 'Offline',
      lastCall: _formatTimeAgo(entry.timestamp),
      timezone: 'Local Time',
      utcOffsetHours: 0,
      bio: '',
      gradientColors: avatarPresets.first.gradientColors,
      motionSpeed: avatarPresets.first.motionSpeed,
      bobAmplitude: avatarPresets.first.bobAmplitude,
      phaseOffset: 0,
      isFavorite: false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Recent Calls',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Your Prism call history & sync controls',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark.withValues(alpha: 0.9),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Text(
                  '$onlineCount/${contacts.length} online',
                  style: const TextStyle(
                    color: AppTheme.accentMint,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // Action buttons: Re-sync device contacts + Add New Contact
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      backgroundColor: AppTheme.cardDark.withValues(alpha: 0.85),
                      side: const BorderSide(color: AppTheme.cardBorder),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(23),
                      ),
                    ),
                    onPressed: isSyncing ? null : onSyncContacts,
                    icon: isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.accentCyan,
                            ),
                          )
                        : const Icon(
                            Icons.sync_rounded,
                            color: AppTheme.accentCyan,
                            size: 18,
                          ),
                    label: const Text(
                      'Sync Contacts',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 46,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: AppTheme.activePillGradient,
                      borderRadius: BorderRadius.circular(23),
                    ),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(23),
                        ),
                      ),
                      onPressed: onAddContact,
                      icon: const Icon(
                        Icons.person_add_alt_1_rounded,
                        color: Colors.white,
                        size: 18,
                      ),
                      label: const Text(
                        'Add Contact',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // Recent calls list
          Expanded(
            child: recentCalls.isEmpty
                ? Center(
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark.withValues(alpha: 0.78),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.phone_in_talk_rounded,
                            color: Colors.white.withValues(alpha: 0.4),
                            size: 40,
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'No recent calls yet',
                            style: TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Calls you start from a contact card or comparison pair appear here.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: AppTheme.textSecondary,
                              fontSize: 12.5,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    itemCount: recentCalls.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final entry = recentCalls[idx];
                      final contact = _resolveContact(entry);
                      final isVideo =
                          entry.mode.toLowerCase().contains('video');
                      final isGroup =
                          entry.mode.toLowerCase().contains('group');

                      return Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark.withValues(alpha: 0.88),
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Row(
                          children: [
                            LivingAvatarCircle(
                              contact: contact,
                              size: 46,
                              isSelected: false,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    entry.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      color: AppTheme.textPrimary,
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Row(
                                    children: [
                                      Icon(
                                        isVideo
                                            ? Icons.videocam_rounded
                                            : isGroup
                                                ? Icons.group_rounded
                                                : Icons.call_made_rounded,
                                        size: 13,
                                        color: isVideo
                                            ? AppTheme.accentCyan
                                            : AppTheme.accentMint,
                                      ),
                                      const SizedBox(width: 4),
                                      Text(
                                        '${entry.mode} · ${_formatTimeAgo(entry.timestamp)}',
                                        style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 12,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            GestureDetector(
                              onTap: () => onCallContact(contact),
                              child: Container(
                                width: 38,
                                height: 38,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: AppTheme.accentMint
                                      .withValues(alpha: 0.16),
                                  border: Border.all(
                                    color: AppTheme.accentMint
                                        .withValues(alpha: 0.4),
                                  ),
                                ),
                                child: const Icon(
                                  Icons.call_rounded,
                                  color: AppTheme.accentMint,
                                  size: 18,
                                ),
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
