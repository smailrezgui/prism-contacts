import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../services/contacts_service.dart';
import '../theme/app_theme.dart';
import '../widgets/calling_overlay.dart';
import '../widgets/grid_background.dart';
import '../widgets/living_avatar.dart';

/// Matches Screen 3 of the reference ("Add And Compare Your NFTs.")
/// adapted for pairing, comparing, and group-calling contacts.
class CompareContactsScreen extends StatefulWidget {
  final List<Contact> contacts;
  final bool showBackButton;

  const CompareContactsScreen({
    super.key,
    required this.contacts,
    this.showBackButton = true,
  });

  @override
  State<CompareContactsScreen> createState() => _CompareContactsScreenState();
}

class _CompareContactsScreenState extends State<CompareContactsScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _arrowController;
  Contact? _leftContact;
  Contact? _rightContact;
  int _selectedArcIndex = 1;
  bool _pickingLeft = false;
  bool _showSearch = false;
  String _searchQuery = '';

  @override
  void initState() {
    super.initState();
    _arrowController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )..repeat();
    if (widget.contacts.length >= 4) {
      _leftContact = widget.contacts[3]; // Noah VR smile matches screenshot
    } else if (widget.contacts.isNotEmpty) {
      _leftContact = widget.contacts.first;
    }
  }

  @override
  void dispose() {
    _arrowController.dispose();
    super.dispose();
  }

  void _swapSlots() {
    HapticFeedback.lightImpact();
    setState(() {
      final temp = _leftContact;
      _leftContact = _rightContact;
      _rightContact = temp;
    });
  }

  void _selectFromArc(Contact c, int index) {
    HapticFeedback.selectionClick();
    setState(() {
      _selectedArcIndex = index;
      if (_pickingLeft) {
        _leftContact = c;
        _pickingLeft = false;
      } else {
        _rightContact = c;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.contacts.where((c) {
      if (_searchQuery.isEmpty) return true;
      final q = _searchQuery.toLowerCase();
      return c.name.toLowerCase().contains(q) ||
          c.handle.toLowerCase().contains(q) ||
          c.role.toLowerCase().contains(q);
    }).toList();

    final tzDiff = (_leftContact != null && _rightContact != null)
        ? (_rightContact!.utcOffsetHours - _leftContact!.utcOffsetHours).abs()
        : null;

    return Scaffold(
      body: GridBackground(
        child: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 8),
                child: Row(
                  children: [
                    if (widget.showBackButton)
                      GestureDetector(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: AppTheme.cardDark.withValues(alpha: 0.85),
                            border: Border.all(color: AppTheme.cardBorder),
                          ),
                          child: const Icon(
                            Icons.arrow_back_rounded,
                            color: Colors.white,
                            size: 20,
                          ),
                        ),
                      ),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => setState(() => _showSearch = !_showSearch),
                      child: Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: AppTheme.cardDark.withValues(alpha: 0.85),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Icon(
                          _showSearch
                              ? Icons.close_rounded
                              : Icons.search_rounded,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              if (_showSearch)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                  child: TextField(
                    autofocus: true,
                    onChanged: (v) => setState(() => _searchQuery = v),
                    style: const TextStyle(color: Colors.white, fontSize: 14),
                    decoration: InputDecoration(
                      hintText: 'Search contacts to compare...',
                      hintStyle: const TextStyle(color: AppTheme.textMuted),
                      prefixIcon: const Icon(Icons.search_rounded,
                          color: AppTheme.textMuted, size: 20),
                      filled: true,
                      fillColor: AppTheme.cardDark.withValues(alpha: 0.9),
                      contentPadding: const EdgeInsets.symmetric(vertical: 12),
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
                    ),
                  ),
                ),

              // Title matching "Add And Compare Your NFTs."
              const Padding(
                padding: EdgeInsets.fromLTRB(20, 12, 20, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add And Compare',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 29,
                        fontWeight: FontWeight.w400,
                        height: 1.15,
                      ),
                    ),
                    Text(
                      'Your Contacts.',
                      style: TextStyle(
                        color: AppTheme.textPrimary,
                        fontSize: 29,
                        fontWeight: FontWeight.w700,
                        height: 1.15,
                      ),
                    ),
                  ],
                ),
              ),

              // Tilted dual card comparison zone
              Expanded(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    child: SizedBox(
                      height: 260,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: Transform.rotate(
                                  angle: -0.075,
                                  child: _CompareSlotCard(
                                    contact: _leftContact,
                                    isFocused: _pickingLeft,
                                    onTap: () =>
                                        setState(() => _pickingLeft = true),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Transform.rotate(
                                  angle: 0.075,
                                  child: _CompareSlotCard(
                                    contact: _rightContact,
                                    isFocused: !_pickingLeft,
                                    onTap: () =>
                                        setState(() => _pickingLeft = false),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          // Floating center swap button
                          Positioned(
                            top: 10,
                            child: GestureDetector(
                              onTap: _swapSlots,
                              child: Container(
                                width: 46,
                                height: 46,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFF1F2A47),
                                  border: Border.all(
                                    color: Colors.white.withValues(alpha: 0.25),
                                    width: 1.5,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color:
                                          Colors.black.withValues(alpha: 0.45),
                                      blurRadius: 14,
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.swap_horiz_rounded,
                                  color: Colors.white,
                                  size: 22,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Pair comparison summary pill
              if (_leftContact != null && _rightContact != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppTheme.cardDark.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: AppTheme.cardBorder),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '${_leftContact!.name.split(' ').first} & ${_rightContact!.name.split(' ').first}',
                                style: const TextStyle(
                                  color: AppTheme.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${_leftContact!.category == _rightContact!.category ? 'Same circle (${_leftContact!.category})' : '${_leftContact!.category} · ${_rightContact!.category}'}  •  ${tzDiff}h gap',
                                style: const TextStyle(
                                  color: AppTheme.textSecondary,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ),
                        GestureDetector(
                          onTap: () {
                            final right = _rightContact;
                            if (right == null) return;
                            ContactsService.logCall(right, 'Group Call');
                            CallingOverlay.show(
                              context,
                              right,
                              modeLabel: 'Group Call',
                            );
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              gradient: AppTheme.activePillGradient,
                              borderRadius: BorderRadius.circular(18),
                            ),
                            child: const Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.group_add_rounded,
                                    color: Colors.white, size: 15),
                                SizedBox(width: 5),
                                Text(
                                  'Call Both',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Curved bottom avatar carousel in glass capsule tracks
              SizedBox(
                height: 156,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: filtered.length,
                  itemBuilder: (context, idx) {
                    final contact = filtered[idx];
                    final isSelected = idx == _selectedArcIndex;
                    // Gentle arc curve like the screenshot
                    final curveOffset =
                        (math.sin((idx / math.max(1, filtered.length - 1)) * math.pi)) *
                            16;

                    return GestureDetector(
                      onTap: () => _selectFromArc(contact, idx),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        width: 72,
                        margin: EdgeInsets.only(
                          left: 4,
                          right: 4,
                          top: (isSelected ? 4 : 26) + (16 - curveOffset),
                          bottom: 8,
                        ),
                        padding: const EdgeInsets.fromLTRB(6, 6, 6, 12),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(40),
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isSelected
                                ? [
                                    const Color(0xFF283459),
                                    const Color(0xFF141C33),
                                  ]
                                : [
                                    AppTheme.cardDark.withValues(alpha: 0.9),
                                    AppTheme.bgSurface.withValues(alpha: 0.35),
                                  ],
                          ),
                          border: Border.all(
                            color: isSelected
                                ? Colors.white.withValues(alpha: 0.35)
                                : AppTheme.cardBorder,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            LivingAvatarCircle(
                              contact: contact,
                              size: isSelected ? 54 : 46,
                              isSelected: isSelected,
                            ),
                            AnimatedBuilder(
                              animation: _arrowController,
                              builder: (_, _) {
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: List.generate(
                                    isSelected ? 3 : 2,
                                    (a) {
                                      final wave =
                                          (_arrowController.value * 3 + a) % 3;
                                      final op = wave < 1.2
                                          ? (1.0 - wave / 1.2) * 0.8 + 0.15
                                          : 0.2;
                                      return Icon(
                                        Icons.keyboard_arrow_up_rounded,
                                        size: 13,
                                        color: Colors.white.withValues(
                                          alpha: isSelected ? op : op * 0.55,
                                        ),
                                      );
                                    },
                                  ),
                                );
                              },
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _CompareSlotCard extends StatelessWidget {
  final Contact? contact;
  final bool isFocused;
  final VoidCallback onTap;

  const _CompareSlotCard({
    required this.contact,
    required this.isFocused,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        height: 224,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          color: AppTheme.cardDark.withValues(alpha: 0.86),
          border: Border.all(
            color: isFocused
                ? AppTheme.accentPink.withValues(alpha: 0.75)
                : Colors.white.withValues(alpha: 0.14),
            width: isFocused ? 2.0 : 1.2,
          ),
          boxShadow: [
            BoxShadow(
              color: contact != null
                  ? contact!.gradientColors.first.withValues(alpha: 0.28)
                  : Colors.black.withValues(alpha: 0.35),
              blurRadius: 20,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: contact == null
            ? Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.add_photo_alternate_outlined,
                    color: Colors.white.withValues(alpha: 0.38),
                    size: 32,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Tap avatar\nbelow',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.48),
                      fontSize: 12,
                    ),
                  ),
                ],
              )
            : Stack(
                fit: StackFit.expand,
                children: [
                  LivingAvatarCard(
                    contact: contact!,
                    borderRadius: BorderRadius.circular(22),
                    zoomScale: 1.12,
                  ),
                  Positioned(
                    left: 10,
                    right: 10,
                    bottom: 10,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.48),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Text(
                        contact!.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
