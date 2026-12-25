import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../services/ai_avatar_service.dart';
import '../theme/app_theme.dart';
import 'living_avatar.dart';

class AiAvatarSheet extends StatefulWidget {
  final Contact contact;
  final ValueChanged<String?> onAvatarChanged;

  const AiAvatarSheet({
    super.key,
    required this.contact,
    required this.onAvatarChanged,
  });

  static Future<void> show(
    BuildContext context, {
    required Contact contact,
    required ValueChanged<String?> onAvatarChanged,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AiAvatarSheet(
        contact: contact,
        onAvatarChanged: onAvatarChanged,
      ),
    );
  }

  @override
  State<AiAvatarSheet> createState() => _AiAvatarSheetState();
}

class _AiAvatarSheetState extends State<AiAvatarSheet> {
  final _promptCtrl = TextEditingController();
  final _apiKeyCtrl = TextEditingController();
  String _selectedStyle = '3D Toy';
  String _selectedModel = AiAvatarService.availableModels.first;
  bool _generating = false;
  bool _showApiKeyEditor = true;
  bool _obscureKey = true;
  bool _hasSavedKey = false;
  String? _generatedPath;
  String? _error;

  static const _styles = [
    '3D Toy',
    'Cyberpunk',
    'Anime',
    'Pastel',
    'Space',
    'Neon',
  ];

  @override
  void initState() {
    super.initState();
    _promptCtrl.text = 'cool ${widget.contact.role.toLowerCase()} portrait';
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final savedKey = await AiAvatarService.getApiKey();
    final savedModel = await AiAvatarService.getSelectedModel();
    if (!mounted) return;
    setState(() {
      _selectedModel = AiAvatarService.availableModels.contains(savedModel)
          ? savedModel
          : AiAvatarService.availableModels.first;
      if (savedKey != null && savedKey.trim().isNotEmpty) {
        _apiKeyCtrl.text = savedKey.trim();
        _hasSavedKey = true;
        _showApiKeyEditor = false;
      }
    });
  }

  @override
  void dispose() {
    _promptCtrl.dispose();
    _apiKeyCtrl.dispose();
    super.dispose();
  }

  String _modelDisplayName(String modelId) {
    if (modelId.contains('3')) return 'Nano Banana 3';
    return 'Nano Banana 2.1';
  }

  Future<void> _selectModel(String model) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedModel = model);
    await AiAvatarService.setSelectedModel(model);
  }

  Future<void> _saveApiKeyIfPresent() async {
    final key = _apiKeyCtrl.text.trim();
    if (key.isEmpty) return;
    await AiAvatarService.setApiKey(key);
    if (!mounted) return;
    setState(() {
      _hasSavedKey = true;
    });
  }

  Future<void> _generate() async {
    final prompt = _promptCtrl.text.trim();
    final key = _apiKeyCtrl.text.trim();
    if (prompt.isEmpty || _generating) return;

    if (key.isEmpty) {
      setState(() {
        _showApiKeyEditor = true;
        _error = 'Enter your Gemini API key from aistudio.google.com/apikey';
      });
      return;
    }

    HapticFeedback.selectionClick();
    setState(() {
      _generating = true;
      _error = null;
    });

    await _saveApiKeyIfPresent();

    try {
      final path = await AiAvatarService.generateAvatar(
        contactId: widget.contact.id,
        prompt: prompt,
        style: _selectedStyle,
        model: _selectedModel,
        apiKey: key,
      );
      if (!mounted) return;
      setState(() {
        _generatedPath = path;
        _generating = false;
        _showApiKeyEditor = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _generating = false;
      });
    }
  }

  void _useAvatar() {
    final path = _generatedPath;
    if (path == null) return;
    HapticFeedback.lightImpact();
    widget.onAvatarChanged(path);
    Navigator.of(context).pop();
  }

  Future<void> _resetAvatar() async {
    HapticFeedback.selectionClick();
    await AiAvatarService.clearCustomAvatar(widget.contact.id);
    if (!mounted) return;
    widget.onAvatarChanged(null);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final hasExistingCustom = widget.contact.customAvatarPath != null &&
        widget.contact.customAvatarPath!.isNotEmpty;
    final previewContact = _generatedPath != null
        ? widget.contact.copyWith(customAvatarPath: _generatedPath)
        : widget.contact;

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
            Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: AppTheme.activePillGradient,
                  ),
                  child: const Icon(
                    Icons.auto_awesome_rounded,
                    color: Colors.white,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Gemini Nano Banana Avatar',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 18.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Render a custom living 3D portrait with Gemini',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (hasExistingCustom)
                  TextButton(
                    onPressed: _generating ? null : _resetAvatar,
                    child: const Text(
                      'Reset',
                      style: TextStyle(
                        color: AppTheme.accentPink,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 14),

            // Model selector pills (Nano Banana 2.1 / Nano Banana 3)
            Row(
              children: AiAvatarService.availableModels.map((modelId) {
                final active = _selectedModel == modelId;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      right: modelId == AiAvatarService.availableModels.first
                          ? 8
                          : 0,
                    ),
                    child: GestureDetector(
                      onTap: _generating ? null : () => _selectModel(modelId),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        decoration: BoxDecoration(
                          gradient: active ? AppTheme.activePillGradient : null,
                          color: active ? null : AppTheme.cardDark,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: active
                                ? Colors.transparent
                                : AppTheme.cardBorder,
                          ),
                        ),
                        child: Center(
                          child: Text(
                            _modelDisplayName(modelId),
                            style: TextStyle(
                              color: active
                                  ? Colors.white
                                  : AppTheme.textSecondary,
                              fontSize: 12.5,
                              fontWeight:
                                  active ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),

            // Collapsible Gemini API Key row
            if (!_showApiKeyEditor && _hasSavedKey)
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: AppTheme.cardDark.withValues(alpha: 0.85),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.cardBorder),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.verified_user_outlined,
                      color: AppTheme.accentMint,
                      size: 16,
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'Gemini API key saved',
                        style: TextStyle(
                          color: AppTheme.textSecondary,
                          fontSize: 12.5,
                        ),
                      ),
                    ),
                    GestureDetector(
                      onTap: () => setState(() => _showApiKeyEditor = true),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Text(
                          'Edit Key',
                          style: TextStyle(
                            color: AppTheme.accentCyan,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextField(
                    controller: _apiKeyCtrl,
                    enabled: !_generating,
                    obscureText: _obscureKey,
                    onChanged: (v) {
                      final trimmed = v.trim();
                      if (trimmed.isNotEmpty) {
                        AiAvatarService.setApiKey(trimmed);
                      }
                    },
                    style: const TextStyle(
                      color: AppTheme.textPrimary,
                      fontSize: 13.5,
                    ),
                    decoration: InputDecoration(
                      labelText: 'Gemini API Key',
                      labelStyle: const TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 12.5,
                      ),
                      hintText: 'Get key at aistudio.google.com/apikey',
                      hintStyle: const TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 12,
                      ),
                      prefixIcon: const Icon(
                        Icons.key_rounded,
                        color: AppTheme.accentCyan,
                        size: 18,
                      ),
                      suffixIcon: IconButton(
                        onPressed: () =>
                            setState(() => _obscureKey = !_obscureKey),
                        icon: Icon(
                          _obscureKey
                              ? Icons.visibility_rounded
                              : Icons.visibility_off_rounded,
                          color: AppTheme.textMuted,
                          size: 18,
                        ),
                      ),
                      filled: true,
                      fillColor: AppTheme.cardDark,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 11,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppTheme.cardBorder),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppTheme.cardBorder),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide:
                            const BorderSide(color: AppTheme.accentPink),
                      ),
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Padding(
                    padding: EdgeInsets.only(left: 4),
                    child: Text(
                      'Get key at aistudio.google.com/apikey',
                      style: TextStyle(
                        color: AppTheme.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ],
              ),
            const SizedBox(height: 16),

            // Living avatar preview card
            Center(
              child: SizedBox(
                width: 158,
                height: 202,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LivingAvatarCard(
                      key: ValueKey(
                        _generatedPath ?? widget.contact.avatarAsset,
                      ),
                      contact: previewContact,
                      borderRadius: BorderRadius.circular(24),
                      zoomScale: 1.06,
                      showStatusPulse: false,
                    ),
                    if (_generating)
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: 0.6),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const CircularProgressIndicator(
                              color: AppTheme.accentCyan,
                              strokeWidth: 2.8,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              'Rendering with\n${_modelDisplayName(_selectedModel)}...',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (_generatedPath != null && !_generating)
                      Positioned(
                        top: 10,
                        right: 10,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: AppTheme.accentMint.withValues(alpha: 0.92),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Text(
                            'NEW',
                            style: TextStyle(
                              color: AppTheme.bgDeep,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),

            // Prompt input
            TextField(
              controller: _promptCtrl,
              enabled: !_generating,
              maxLines: 2,
              minLines: 1,
              style: const TextStyle(color: AppTheme.textPrimary, fontSize: 14),
              decoration: InputDecoration(
                hintText: 'e.g. cool tech designer with glowing glasses',
                hintStyle: const TextStyle(color: AppTheme.textMuted),
                prefixIcon: const Icon(
                  Icons.edit_note_rounded,
                  color: AppTheme.accentCyan,
                ),
                filled: true,
                fillColor: AppTheme.cardDark,
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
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
            ),
            const SizedBox(height: 12),

            // Style chips
            SizedBox(
              height: 36,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _styles.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, idx) {
                  final style = _styles[idx];
                  final active = style == _selectedStyle;
                  return GestureDetector(
                    onTap: _generating
                        ? null
                        : () => setState(() => _selectedStyle = style),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 7,
                      ),
                      decoration: BoxDecoration(
                        gradient: active ? AppTheme.activePillGradient : null,
                        color: active ? null : AppTheme.cardDark,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: active
                              ? Colors.transparent
                              : AppTheme.cardBorder,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          style,
                          style: TextStyle(
                            color: active
                                ? Colors.white
                                : AppTheme.textSecondary,
                            fontSize: 12.5,
                            fontWeight:
                                active ? FontWeight.w600 : FontWeight.w500,
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),

            if (_error != null) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEF4444).withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.error_outline_rounded,
                      color: Color(0xFFFCA5A5),
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: const TextStyle(
                          color: Color(0xFFFECACA),
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),

            // Actions
            Row(
              children: [
                Expanded(
                  child: SizedBox(
                    height: 50,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        backgroundColor:
                            AppTheme.cardDark.withValues(alpha: 0.9),
                        side: const BorderSide(color: AppTheme.cardBorder),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(25),
                        ),
                      ),
                      onPressed: _generating ? null : _generate,
                      icon: const Icon(
                        Icons.auto_awesome_rounded,
                        color: AppTheme.accentCyan,
                        size: 18,
                      ),
                      label: Text(
                        _generatedPath != null ? 'Regenerate' : 'Generate',
                        style: const TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ),
                if (_generatedPath != null) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: SizedBox(
                      height: 50,
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: AppTheme.activePillGradient,
                          borderRadius: BorderRadius.circular(25),
                        ),
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.transparent,
                            shadowColor: Colors.transparent,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(25),
                            ),
                          ),
                          onPressed: _generating ? null : _useAvatar,
                          icon: const Icon(
                            Icons.check_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          label: const Text(
                            'Use Avatar',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }
}
