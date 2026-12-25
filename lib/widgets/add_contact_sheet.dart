import 'package:material_ui/material_ui.dart';
import '../models/contact.dart';
import '../theme/app_theme.dart';
import 'living_avatar.dart';

class AddContactSheet extends StatefulWidget {
  final ValueChanged<Contact> onAdd;

  const AddContactSheet({super.key, required this.onAdd});

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<Contact> onAdd,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddContactSheet(onAdd: onAdd),
    );
  }

  @override
  State<AddContactSheet> createState() => _AddContactSheetState();
}

class _AddContactSheetState extends State<AddContactSheet> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _roleCtrl = TextEditingController();
  int _selectedAvatarIndex = 0;
  String _category = 'Friends';

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _roleCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final template = initialContacts[_selectedAvatarIndex];
    final cleanHandle =
        '@${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    final contact = Contact(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      handle: cleanHandle.length > 1 ? cleanHandle : '@newcontact',
      phone: _phoneCtrl.text.trim().isEmpty
          ? '+1 (555) 019-2834'
          : _phoneCtrl.text.trim(),
      email: '${name.toLowerCase().split(' ').first}@prism.app',
      role: _roleCtrl.text.trim().isEmpty ? 'Friend' : _roleCtrl.text.trim(),
      category: _category,
      avatarAsset: template.avatarAsset,
      status: 'Online',
      lastCall: 'Just added',
      timezone: 'Local Time',
      utcOffsetHours: 0,
      bio: 'Added to your animated Prism Contacts circle.',
      gradientColors: template.gradientColors,
      motionSpeed: template.motionSpeed,
      bobAmplitude: template.bobAmplitude,
      phaseOffset: (_selectedAvatarIndex * 0.9) % 6.28,
      isFavorite: true,
    );

    widget.onAdd(contact);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 24 + bottomInset),
      decoration: const BoxDecoration(
        color: AppTheme.bgSurface,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(
          top: BorderSide(color: AppTheme.cardBorder, width: 1.2),
        ),
      ),
      child: SingleChildScrollView(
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
              'New Animated Contact',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Pick a living 3D avatar and fill in details',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 76,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: initialContacts.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  return Center(
                    child: LivingAvatarCircle(
                      contact: initialContacts[idx],
                      size: idx == _selectedAvatarIndex ? 66 : 54,
                      isSelected: idx == _selectedAvatarIndex,
                      onTap: () => setState(() => _selectedAvatarIndex = idx),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            _GlassField(controller: _nameCtrl, hint: 'Full name'),
            const SizedBox(height: 12),
            _GlassField(
              controller: _phoneCtrl,
              hint: 'Phone number',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 12),
            _GlassField(controller: _roleCtrl, hint: 'Role or nickname'),
            const SizedBox(height: 14),
            Row(
              children: ['Friends', 'Work', 'Family'].map((cat) {
                final active = _category == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: GestureDetector(
                    onTap: () => setState(() => _category = cat),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        gradient: active ? AppTheme.activePillGradient : null,
                        color: active ? null : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: active
                              ? Colors.transparent
                              : AppTheme.cardBorder,
                        ),
                      ),
                      child: Text(
                        cat,
                        style: TextStyle(
                          color: active
                              ? Colors.white
                              : AppTheme.textSecondary,
                          fontWeight:
                              active ? FontWeight.w600 : FontWeight.w400,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: AppTheme.activePillGradient,
                  borderRadius: BorderRadius.circular(26),
                ),
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(26),
                    ),
                  ),
                  onPressed: _save,
                  child: const Text(
                    'Add Contact',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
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

class _GlassField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;

  const _GlassField({
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.textMuted),
        filled: true,
        fillColor: AppTheme.cardDark,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: const BorderSide(color: AppTheme.accentPink),
        ),
      ),
    );
  }
}
