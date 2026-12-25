import 'package:material_ui/material_ui.dart';
import '../models/contact.dart';
import '../services/contacts_service.dart';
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
  bool _saveToDevice = true;
  bool _saving = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _roleCtrl.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty || _saving) return;

    setState(() => _saving = true);

    final preset = avatarPresets[_selectedAvatarIndex];
    final cleanHandle =
        '@${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}';
    var contact = Contact(
      id: 'c_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      handle: cleanHandle.length > 1 ? cleanHandle : '@newcontact',
      phone: _phoneCtrl.text.trim().isEmpty
          ? '+1 (555) 019-2834'
          : _phoneCtrl.text.trim(),
      email: '${name.toLowerCase().split(' ').first}@prism.app',
      role: _roleCtrl.text.trim().isEmpty ? 'Friend' : _roleCtrl.text.trim(),
      category: _category,
      avatarAsset: preset.avatarAsset,
      status: 'Online',
      lastCall: 'Just added',
      timezone: 'Local Time',
      utcOffsetHours: 0,
      bio: 'Added to your animated Prism Contacts circle.',
      gradientColors: preset.gradientColors,
      motionSpeed: preset.motionSpeed,
      bobAmplitude: preset.bobAmplitude,
      phaseOffset: (_selectedAvatarIndex * 0.9) % 6.28,
      isFavorite: true,
      avatarPresetIndex: _selectedAvatarIndex,
    );

    if (_saveToDevice) {
      final saved = await ContactsService.saveNewContactToDevice(contact);
      if (saved) {
        contact = contact.copyWith(isDeviceContact: true);
      }
    }

    if (!mounted) return;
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
                itemCount: avatarPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final preset = avatarPresets[idx];
                  final preview = initialContacts[idx % initialContacts.length]
                      .copyWith(
                    avatarAsset: preset.avatarAsset,
                    gradientColors: preset.gradientColors,
                    motionSpeed: preset.motionSpeed,
                    bobAmplitude: preset.bobAmplitude,
                    avatarPresetIndex: idx,
                  );
                  return Center(
                    child: LivingAvatarCircle(
                      contact: preview,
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
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: AppTheme.cardDark.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.perm_contact_calendar_rounded,
                    color: AppTheme.accentCyan,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Save to device contacts',
                          style: TextStyle(
                            color: AppTheme.textPrimary,
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          'Syncs with your phone address book',
                          style: TextStyle(
                            color: AppTheme.textMuted,
                            fontSize: 11.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: _saveToDevice,
                    activeThumbColor: AppTheme.accentMint,
                    onChanged: (v) => setState(() => _saveToDevice = v),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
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
                  onPressed: _saving ? null : _save,
                  child: _saving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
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
