import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/chat_args.dart';
import '../models/message.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../services/firestore_service.dart';
import '../widgets/custom_app_bar.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key, required this.args});

  final ChatArgs args;

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  final FocusNode _focusNode = FocusNode();

  bool _initialized = false;
  bool _sending = false;
  bool _chatReady = false;
  String? _lastMarkedId;
  String _chatId = '';
  String _myUid = '';

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final AppUser? me = context.read<AuthProvider>().currentUser;
    if (me == null) return;
    _myUid = me.uid;
    _chatId = Chat.idFor(_myUid, widget.args.peerUid);
    context.read<ChatProvider>().watchMessages(_chatId, _myUid);
    _ensureChat(me);
  }

  Future<void> _markRead() async {
    if (!mounted || !_chatReady || _chatId.isEmpty || _myUid.isEmpty) return;
    try {
      await context.read<FirestoreService>().markChatRead(_chatId, _myUid);
    } on Object catch (_) {}
  }

  Future<void> _ensureChat(AppUser me) async {
    final ChatProvider provider = context.read<ChatProvider>();
    final bool ok = await provider.ensureChat(
      myUid: me.uid,
      myName: me.displayName,
      myAvatar: me.photoUrl,
      peerUid: widget.args.peerUid,
      peerName: widget.args.peerName,
      peerAvatar: widget.args.peerAvatarUrl,
    );
    if (!mounted) return;
    if (!ok) {
      final String message = provider.error ?? 'Could not start conversation.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
      return;
    }
    setState(() => _chatReady = true);
    await _markRead();
  }

  void _maybeMarkRead(List<Message> messages) {
    if (_myUid.isEmpty || _chatId.isEmpty || messages.isEmpty) return;
    if (!_chatReady) return;
    final String latestId = messages.first.id;
    if (latestId == _lastMarkedId) return;
    _lastMarkedId = latestId;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _markRead();
    });
  }

  Future<void> _send() async {
    final String text = _controller.text.trim();
    if (text.isEmpty || _sending) return;
    setState(() => _sending = true);
    _controller.clear();
    final ChatProvider provider = context.read<ChatProvider>();
    final bool ok = await provider.sendMessage(text);
    if (!mounted) return;
    setState(() => _sending = false);
    if (!ok) {
      final String message = provider.error ?? 'Could not send message.';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? me = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    if (me == null) {
      return const Scaffold(body: Center(child: Text('Conversation not found')));
    }

    final List<Message> messages = context.select<ChatProvider, List<Message>>(
      (ChatProvider provider) => provider.messages,
    );
    final bool isLoading = context.select<ChatProvider, bool>(
      (ChatProvider provider) => provider.isLoading,
    );
    final String? error = context.select<ChatProvider, String?>(
      (ChatProvider provider) => provider.error,
    );
    _maybeMarkRead(messages);

    return Scaffold(
      backgroundColor: AppColors.page,
      appBar: CustomAppBar(title: widget.args.peerName, showBack: true),
      body: Column(
        children: <Widget>[
          Expanded(
            child: _buildBody(messages: messages, isLoading: isLoading, error: error),
          ),
          _Composer(
            controller: _controller,
            focusNode: _focusNode,
            sending: _sending,
            ready: _chatReady,
            onChanged: () => setState(() {}),
            onSend: _send,
          ),
        ],
      ),
    );
  }

  Widget _buildBody({
    required List<Message> messages,
    required bool isLoading,
    required String? error,
  }) {
    if (isLoading && messages.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (error != null && messages.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            error,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.muted),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    if (messages.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.chat_bubble_outline, size: 28, color: AppColors.faint),
            const SizedBox(height: 10),
            Text(
              'No messages yet',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    color: AppColors.ink,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 4),
            Text(
              'Say hello to ${widget.args.peerName}.',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      reverse: true,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      itemCount: messages.length,
      itemBuilder: (BuildContext context, int index) {
        final Message message = messages[index];
        final Message? newer = index > 0 ? messages[index - 1] : null;
        final Message? older = index + 1 < messages.length ? messages[index + 1] : null;
        final bool mine = message.senderId == _myUid;
        final bool isLastOfGroup = newer == null ||
            newer.senderId != message.senderId ||
            !_sameDay(newer.createdAt, message.createdAt);
        final bool isFirstOfGroup = older == null ||
            older.senderId != message.senderId ||
            !_sameDay(older.createdAt, message.createdAt);
        final bool showDaySeparator = older == null || !_sameDay(older.createdAt, message.createdAt);
        final double topGap = isFirstOfGroup ? 12 : 3;

        return Column(
          children: <Widget>[
            if (showDaySeparator) _DaySeparator(date: message.createdAt),
            SizedBox(height: showDaySeparator ? 10 : topGap),
            _Bubble(
              message: message,
              mine: mine,
              showTime: isLastOfGroup,
            ),
          ],
        );
      },
    );
  }

  bool _sameDay(DateTime? a, DateTime? b) {
    if (a == null || b == null) return false;
    final DateTime la = a.toLocal();
    final DateTime lb = b.toLocal();
    return la.year == lb.year && la.month == lb.month && la.day == lb.day;
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.mine, required this.showTime});

  final Message message;
  final bool mine;
  final bool showTime;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final BorderRadius radius = BorderRadius.only(
      topLeft: const Radius.circular(14),
      topRight: const Radius.circular(14),
      bottomLeft: Radius.circular(mine ? 14 : 4),
      bottomRight: Radius.circular(mine ? 4 : 14),
    );
    final Alignment alignment = mine ? Alignment.centerRight : Alignment.centerLeft;
    final Color bg = mine ? AppColors.forest : AppColors.card;
    final Color fg = mine ? AppColors.onForest : AppColors.ink;
    final Border? border = mine ? null : Border.all(color: AppColors.border);

    return Align(
      alignment: alignment,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
        child: Column(
          crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(color: bg, borderRadius: radius, border: border),
              child: Text(
                message.text,
                style: text.bodyMedium?.copyWith(fontSize: 13, height: 1.4, color: fg),
              ),
            ),
            if (showTime) ...<Widget>[
              const SizedBox(height: 2),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  message.bubbleTime,
                  style: text.bodySmall?.copyWith(fontSize: 9, color: AppColors.faint),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DaySeparator extends StatelessWidget {
  const _DaySeparator({required this.date});

  final DateTime? date;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Center(
        child: Text(
          _label(date),
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
                fontSize: 10,
                color: AppColors.faint,
                fontWeight: FontWeight.w600,
                letterSpacing: 0.2,
              ),
        ),
      ),
    );
  }

  String _label(DateTime? value) {
    if (value == null) return '';
    final DateTime local = value.toLocal();
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(local.year, local.month, local.day);
    if (day == today) return 'TODAY';
    if (day == today.subtract(const Duration(days: 1))) return 'YESTERDAY';
    return DateFormat('d MMMM').format(local).toUpperCase();
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.focusNode,
    required this.sending,
    required this.ready,
    required this.onChanged,
    required this.onSend,
  });

  final TextEditingController controller;
  final FocusNode focusNode;
  final bool sending;
  final bool ready;
  final VoidCallback onChanged;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    final bool canSend = controller.text.trim().isNotEmpty && !sending && ready;
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.card,
        border: Border(top: BorderSide(color: AppColors.border)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Expanded(
                child: TextField(
                  controller: controller,
                  focusNode: focusNode,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.newline,
                  onChanged: (_) => onChanged(),
                  decoration: InputDecoration(
                    hintText: 'Write a message\u2026',
                    filled: true,
                    fillColor: AppColors.cardAlt,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              SizedBox(
                width: 44,
                height: 44,
                child: Material(
                  color: canSend ? AppColors.forest : AppColors.cardAlt,
                  shape: const CircleBorder(),
                  child: InkWell(
                    onTap: canSend ? onSend : null,
                    customBorder: const CircleBorder(),
                    child: Icon(
                      Icons.send_rounded,
                      size: 20,
                      color: canSend ? AppColors.onForest : AppColors.faint,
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
