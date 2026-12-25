import 'package:material_ui/material_ui.dart';
import '../models/contact.dart';
import '../theme/app_theme.dart';
import 'living_avatar.dart';

class EditContactSheet extends StatefulWidget {
  final Contact contact;
  final ValueChanged<Contact> onSave;

  const EditContactSheet({
    super.key,
    required this.contact,
    required this.onSave,
  });

  static Future<void> show(
    BuildContext context, {
    required Contact contact,
    required ValueChanged<Contact> onSave,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => EditContactSheet(contact: contact, onSave: onSave),
    );
  }

  @override
  State<EditContactSheet> createState() => _EditContactSheetState();
}

class _EditContactSheetState extends State<EditContactSheet> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _phoneCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _roleCtrl;
  late final TextEditingController _notesCtrl;
  late int _selectedPresetIndex;
  late String _category;

  static const _categories = ['Friends', 'Work', 'Family'];

  @override
  void initState() {
    super.initState();
    final c = widget.contact;
    _nameCtrl = TextEditingController(text: c.name);
    _phoneCtrl = TextEditingController(text: c.phone);
    _emailCtrl = TextEditingController(text: c.email);
    _roleCtrl = TextEditingController(text: c.role);
    _notesCtrl = TextEditingController(text: c.notes ?? '');
    _selectedPresetIndex = c.avatarPresetIndex.clamp(0, avatarPresets.length - 1);
    _category = _categories.contains(c.category) ? c.category : 'Friends';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _emailCtrl.dispose();
    _roleCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _save() {
    final name = _nameCtrl.text.trim();
    if (name.isEmpty) return;

    final preset = avatarPresets[_selectedPresetIndex];
    final cleanNotes = _notesCtrl.text.trim();

    final updated = widget.contact.copyWith(
      name: name,
      phone: _phoneCtrl.text.trim().isEmpty
          ? widget.contact.phone
          : _phoneCtrl.text.trim(),
      email: _emailCtrl.text.trim().isEmpty
          ? widget.contact.email
          : _emailCtrl.text.trim(),
      role: _roleCtrl.text.trim().isEmpty
          ? widget.contact.role
          : _roleCtrl.text.trim(),
      category: _category,
      notes: cleanNotes,
      avatarAsset: preset.avatarAsset,
      gradientColors: preset.gradientColors,
      motionSpeed: preset.motionSpeed,
      bobAmplitude: preset.bobAmplitude,
      avatarPresetIndex: _selectedPresetIndex,
    );

    widget.onSave(updated);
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
              'Edit Contact',
              style: TextStyle(
                color: AppTheme.textPrimary,
                fontSize: 20,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Update details, notes, or swap the living 3D avatar',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 82,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: avatarPresets.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final preset = avatarPresets[idx];
                  final preview = widget.contact.copyWith(
                    avatarAsset: preset.avatarAsset,
                    gradientColors: preset.gradientColors,
                    motionSpeed: preset.motionSpeed,
                    bobAmplitude: preset.bobAmplitude,
                    avatarPresetIndex: idx,
                  );
                  final selected = idx == _selectedPresetIndex;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      LivingAvatarCircle(
                        contact: preview,
                        size: selected ? 60 : 50,
                        isSelected: selected,
                        onTap: () => setState(() => _selectedPresetIndex = idx),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        preset.label,
                        style: TextStyle(
                          color: selected
                              ? AppTheme.textPrimary
                              : AppTheme.textMuted,
                          fontSize: 10.5,
                          fontWeight:
                              selected ? FontWeight.w600 : FontWeight.w400,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            _EditGlassField(controller: _nameCtrl, hint: 'Full name'),
            const SizedBox(height: 10),
            _EditGlassField(
              controller: _phoneCtrl,
              hint: 'Phone number',
              keyboardType: TextInputType.phone,
            ),
            const SizedBox(height: 10),
            _EditGlassField(
              controller: _emailCtrl,
              hint: 'Email address',
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 10),
            _EditGlassField(controller: _roleCtrl, hint: 'Role or nickname'),
            const SizedBox(height: 10),
            _EditGlassField(
              controller: _notesCtrl,
              hint: 'Personal notes',
              maxLines: 3,
            ),
            const SizedBox(height: 14),
            Row(
              children: _categories.map((cat) {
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
                    'Save Changes',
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

class _EditGlassField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final TextInputType keyboardType;
  final int maxLines;

  const _EditGlassField({
    required this.controller,
    required this.hint,
    this.keyboardType = TextInputType.text,
    this.maxLines = 1,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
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
