import 'dart:ui';
import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import '../models/contact.dart';
import '../services/action_launcher.dart';
import '../services/contacts_service.dart';
import '../services/messages_service.dart';
import '../services/telephony_service.dart';
import '../theme/app_theme.dart';
import '../widgets/grid_background.dart';
import '../widgets/living_avatar.dart';

class ChatScreen extends StatefulWidget {
  final Contact contact;

  const ChatScreen({super.key, required this.contact});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _inputCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  List<ChatMessage> _messages = const [];
  List<SimCard> _simCards = const [];
  int? _selectedSimId;
  bool _loading = true;
  bool _sending = false;
  bool _requestingSim = false;

  static const _quickReplies = [
    'On my way!',
    'Call me when free',
    'Sounds great',
    'Thanks!',
  ];

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _inputCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    final msgs = await MessagesService.getMessages(widget.contact.id);
    final sims = await TelephonyService.getSimCards();
    final preferredId = await TelephonyService.getPreferredSimId();
    if (!mounted) return;
    int? chosen = preferredId;
    if (sims.isNotEmpty &&
        (chosen == null || !sims.any((s) => s.subscriptionId == chosen))) {
      chosen = sims.first.subscriptionId;
    }
    setState(() {
      _messages = msgs;
      _simCards = sims;
      _selectedSimId = chosen;
      _loading = false;
    });
    _scrollToBottom();
  }

  Future<void> _requestSimAccess() async {
    if (_requestingSim) return;
    setState(() => _requestingSim = true);
    HapticFeedback.selectionClick();
    final granted = await TelephonyService.requestPermissions();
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
      _requestingSim = false;
    });
    if (!granted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'SMS & Phone permissions needed for direct in-app sending',
          ),
        ),
      );
    }
  }

  Future<void> _selectSim(SimCard sim) async {
    HapticFeedback.selectionClick();
    setState(() => _selectedSimId = sim.subscriptionId);
    await TelephonyService.setPreferredSimId(sim.subscriptionId);
  }

  String _simShortLabel() {
    if (_simCards.isEmpty) return 'SIM';
    for (final s in _simCards) {
      if (s.subscriptionId == _selectedSimId) return 'SIM ${s.slotIndex + 1}';
    }
    return 'SIM 1';
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _sendMessage({
    String? overrideText,
    bool forceExternalSms = false,
  }) async {
    final text = (overrideText ?? _inputCtrl.text).trim();
    if (text.isEmpty || _sending) return;

    HapticFeedback.lightImpact();
    setState(() => _sending = true);

    if (overrideText == null) {
      _inputCtrl.clear();
    }

    if (forceExternalSms) {
      final msg = await MessagesService.sendMessage(
        contactId: widget.contact.id,
        text: text,
        sentViaSms: true,
      );
      if (mounted) {
        setState(() {
          _messages = [..._messages, msg];
          _sending = false;
        });
        _scrollToBottom();
      }
      final launched = await ActionLauncher.launchSms(
        widget.contact.phone,
        body: text,
      );
      if (!launched && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Saved in chat (could not open SMS app for ${widget.contact.phone})',
            ),
          ),
        );
      }
      return;
    }

    // Attempt direct real SMS sending via selected SIM
    if (_simCards.isEmpty) {
      await TelephonyService.requestPermissions();
      final refreshedSims = await TelephonyService.getSimCards();
      if (mounted && refreshedSims.isNotEmpty) {
        setState(() {
          _simCards = refreshedSims;
          _selectedSimId ??= refreshedSims.first.subscriptionId;
        });
      }
    }

    final result = await TelephonyService.sendRealSms(
      phone: widget.contact.phone,
      message: text,
      subscriptionId: _selectedSimId,
    );

    final msg = await MessagesService.sendMessage(
      contactId: widget.contact.id,
      text: text,
      sentViaSms: result.sent,
    );

    if (mounted) {
      setState(() {
        _messages = [..._messages, msg];
        _sending = false;
      });
      _scrollToBottom();

      if (!result.sent) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              result.error ?? 'Could not send SMS directly — saved in chat',
            ),
            action: SnackBarAction(
              label: 'SMS App',
              textColor: AppTheme.accentCyan,
              onPressed: () => ActionLauncher.launchSms(
                widget.contact.phone,
                body: text,
              ),
            ),
          ),
        );
      }
    }
  }

  Future<void> _callDialer() async {
    HapticFeedback.selectionClick();
    await ContactsService.logCall(widget.contact, 'Dialer');
    final ok = await TelephonyService.makeCallWithSim(
      phone: widget.contact.phone,
      subscriptionId: _selectedSimId,
    );
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not open dialer for ${widget.contact.phone}'),
        ),
      );
    }
  }

  Future<void> _clearThread() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.bgSurface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: AppTheme.cardBorder),
        ),
        title: const Text(
          'Clear Conversation?',
          style: TextStyle(color: AppTheme.textPrimary),
        ),
        content: Text(
          'Remove all saved in-app messages with ${widget.contact.name}?',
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
              'Clear',
              style: TextStyle(color: Color(0xFFEF4444)),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await MessagesService.clearThread(widget.contact.id);
    if (!mounted) return;
    setState(() => _messages = const []);
  }

  String _formatTime(DateTime ts) {
    final h = ts.hour.toString().padLeft(2, '0');
    final m = ts.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.contact;
    final simLabel = _simShortLabel();

    return Scaffold(
      body: GridBackground(
        child: SafeArea(
          child: Column(
            children: [
              // Top bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(24),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(6, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark.withValues(alpha: 0.88),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Row(
                        children: [
                          IconButton(
                            onPressed: () => Navigator.of(context).pop(),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                            ),
                          ),
                          LivingAvatarCircle(
                            contact: c,
                            size: 40,
                            isSelected: true,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  c.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: AppTheme.textPrimary,
                                    fontSize: 15,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Row(
                                  children: [
                                    Container(
                                      width: 6,
                                      height: 6,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: c.statusColor,
                                      ),
                                    ),
                                    const SizedBox(width: 5),
                                    Expanded(
                                      child: Text(
                                        c.phone,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          color: AppTheme.textSecondary,
                                          fontSize: 11.5,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          IconButton(
                            onPressed: _callDialer,
                            tooltip: 'Call in dialer ($simLabel)',
                            icon: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color:
                                    AppTheme.accentMint.withValues(alpha: 0.16),
                                border: Border.all(
                                  color: AppTheme.accentMint
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Icon(
                                Icons.call_rounded,
                                color: AppTheme.accentMint,
                                size: 17,
                              ),
                            ),
                          ),
                          PopupMenuButton<String>(
                            icon: const Icon(
                              Icons.more_vert_rounded,
                              color: AppTheme.textSecondary,
                            ),
                            color: AppTheme.bgSurface,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(14),
                              side: const BorderSide(
                                color: AppTheme.cardBorder,
                              ),
                            ),
                            onSelected: (v) {
                              if (v == 'clear') _clearThread();
                            },
                            itemBuilder: (_) => const [
                              PopupMenuItem(
                                value: 'clear',
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.delete_sweep_rounded,
                                      color: Color(0xFFEF4444),
                                      size: 18,
                                    ),
                                    SizedBox(width: 8),
                                    Text(
                                      'Clear thread',
                                      style: TextStyle(
                                        color: Color(0xFFEF4444),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              // Dual-SIM selector strip
              SizedBox(
                height: 38,
                child: _simCards.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        child: Align(
                          alignment: Alignment.centerLeft,
                          child: GestureDetector(
                            onTap: _requestSimAccess,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppTheme.cardDark.withValues(alpha: 0.85),
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: AppTheme.accentCyan
                                      .withValues(alpha: 0.4),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  _requestingSim
                                      ? const SizedBox(
                                          width: 12,
                                          height: 12,
                                          child: CircularProgressIndicator(
                                            strokeWidth: 1.8,
                                            color: AppTheme.accentCyan,
                                          ),
                                        )
                                      : const Icon(
                                          Icons.sim_card_outlined,
                                          color: AppTheme.accentCyan,
                                          size: 14,
                                        ),
                                  const SizedBox(width: 6),
                                  const Text(
                                    'Request SIM Access',
                                    style: TextStyle(
                                      color: AppTheme.accentCyan,
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        itemCount: _simCards.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final sim = _simCards[idx];
                          final active = sim.subscriptionId == _selectedSimId;
                          return Center(
                            child: GestureDetector(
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
                                          .withValues(alpha: 0.85),
                                  borderRadius: BorderRadius.circular(16),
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
                                      size: 13,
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
                                        fontSize: 11.5,
                                        fontWeight: active
                                            ? FontWeight.w700
                                            : FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      ),
              ),

              // Message thread
              Expanded(
                child: _loading
                    ? const Center(
                        child: CircularProgressIndicator(
                          color: AppTheme.accentCyan,
                        ),
                      )
                    : _messages.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: Container(
                                padding: const EdgeInsets.all(22),
                                decoration: BoxDecoration(
                                  color:
                                      AppTheme.cardDark.withValues(alpha: 0.8),
                                  borderRadius: BorderRadius.circular(24),
                                  border:
                                      Border.all(color: AppTheme.cardBorder),
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    LivingAvatarCircle(
                                      contact: c,
                                      size: 62,
                                      isSelected: true,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Message ${c.name.split(' ').first}',
                                      style: const TextStyle(
                                        color: AppTheme.textPrimary,
                                        fontSize: 16,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    const Text(
                                      'Send a real SMS directly from here using your selected SIM card, or tap the SMS icon to open your messaging app.',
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
                            ),
                          )
                        : ListView.builder(
                            controller: _scrollCtrl,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                            itemCount: _messages.length,
                            itemBuilder: (_, idx) {
                              final msg = _messages[idx];
                              return Align(
                                alignment: msg.isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                                child: GestureDetector(
                                  onTap: !msg.sentViaSms
                                      ? () => ActionLauncher.launchSms(
                                            c.phone,
                                            body: msg.text,
                                          )
                                      : null,
                                  child: Container(
                                    margin: const EdgeInsets.only(bottom: 10),
                                    constraints: BoxConstraints(
                                      maxWidth:
                                          MediaQuery.of(context).size.width *
                                              0.78,
                                    ),
                                    padding: const EdgeInsets.fromLTRB(
                                      14,
                                      10,
                                      14,
                                      8,
                                    ),
                                    decoration: BoxDecoration(
                                      gradient: msg.isMe
                                          ? AppTheme.activePillGradient
                                          : null,
                                      color: msg.isMe
                                          ? null
                                          : AppTheme.cardDark
                                              .withValues(alpha: 0.92),
                                      borderRadius: BorderRadius.only(
                                        topLeft: const Radius.circular(18),
                                        topRight: const Radius.circular(18),
                                        bottomLeft:
                                            Radius.circular(msg.isMe ? 18 : 4),
                                        bottomRight:
                                            Radius.circular(msg.isMe ? 4 : 18),
                                      ),
                                      border: msg.isMe
                                          ? null
                                          : Border.all(
                                              color: AppTheme.cardBorder,
                                            ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.end,
                                      children: [
                                        Text(
                                          msg.text,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 14.5,
                                            height: 1.35,
                                          ),
                                        ),
                                        const SizedBox(height: 5),
                                        Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 6,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.black
                                                    .withValues(alpha: 0.22),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Row(
                                                mainAxisSize: MainAxisSize.min,
                                                children: [
                                                  Icon(
                                                    msg.sentViaSms
                                                        ? Icons.done_all_rounded
                                                        : Icons.sms_outlined,
                                                    size: 10,
                                                    color: msg.sentViaSms
                                                        ? AppTheme.accentMint
                                                        : Colors.white70,
                                                  ),
                                                  const SizedBox(width: 3),
                                                  Text(
                                                    msg.sentViaSms
                                                        ? 'Sent · $simLabel'
                                                        : 'Saved (tap for SMS app)',
                                                    style: const TextStyle(
                                                      color: Colors.white70,
                                                      fontSize: 9.5,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              _formatTime(msg.timestamp),
                                              style: const TextStyle(
                                                color: Colors.white70,
                                                fontSize: 10.5,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
              ),

              // Quick reply chips
              SizedBox(
                height: 36,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  itemCount: _quickReplies.length,
                  separatorBuilder: (_, _) => const SizedBox(width: 8),
                  itemBuilder: (_, idx) {
                    final reply = _quickReplies[idx];
                    return GestureDetector(
                      onTap: () => _sendMessage(overrideText: reply),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: AppTheme.cardDark.withValues(alpha: 0.85),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: AppTheme.cardBorder),
                        ),
                        child: Text(
                          reply,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 8),

              // Bottom composer bar
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(28),
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                    child: Container(
                      padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
                      decoration: BoxDecoration(
                        color: AppTheme.cardDark.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(28),
                        border: Border.all(color: AppTheme.cardBorder),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextField(
                              controller: _inputCtrl,
                              style: const TextStyle(
                                color: AppTheme.textPrimary,
                                fontSize: 14,
                              ),
                              textInputAction: TextInputAction.send,
                              onSubmitted: (_) => _sendMessage(),
                              decoration: const InputDecoration(
                                hintText: 'Type an SMS message...',
                                hintStyle: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 14,
                                ),
                                border: InputBorder.none,
                                isDense: true,
                              ),
                            ),
                          ),
                          IconButton(
                            onPressed: _sending
                                ? null
                                : () => _sendMessage(forceExternalSms: true),
                            tooltip: 'Open system SMS app',
                            icon: const Icon(
                              Icons.open_in_new_rounded,
                              color: AppTheme.accentCyan,
                              size: 19,
                            ),
                          ),
                          GestureDetector(
                            onTap: _sending ? null : () => _sendMessage(),
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: const BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: AppTheme.activePillGradient,
                              ),
                              child: _sending
                                  ? const Padding(
                                      padding: EdgeInsets.all(10),
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.send_rounded,
                                      color: Colors.white,
                                      size: 18,
                                    ),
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
      ),
    );
  }
}
