import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/constants/cloudinary_config.dart';
import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/chat.dart';
import '../models/chat_args.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import '../routing/app_routes.dart';
import 'screen_scaffold.dart';

class ChatsScreen extends StatefulWidget {
  const ChatsScreen({super.key});

  @override
  State<ChatsScreen> createState() => _ChatsScreenState();
}

class _ChatsScreenState extends State<ChatsScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid != null) {
      context.read<ChatProvider>().watchChats(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? me = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    final String? uid = me?.uid;
    final List<Chat> chats = context.select<ChatProvider, List<Chat>>(
      (ChatProvider provider) => provider.chats,
    );
    final bool isLoading = context.select<ChatProvider, bool>(
      (ChatProvider provider) => provider.isLoading,
    );
    final String? error = context.select<ChatProvider, String?>(
      (ChatProvider provider) => provider.error,
    );
    final TextTheme text = Theme.of(context).textTheme;
    final bool isTutor = me?.role == UserRole.tutor;
    final String emptyMessage = isTutor
        ? 'Open a student from your Students tab and tap the message icon to start a conversation.'
        : 'Open a tutor profile and tap the message icon to start a conversation.';

    return ScreenScaffold(
      title: 'Messages',
      showBack: true,
      body: Builder(
        builder: (BuildContext context) {
          if (uid == null) {
            return const EmptyHint(
              title: 'No messages yet',
              message: 'Sign in to start a conversation.',
              icon: Icons.forum_outlined,
            );
          }
          if (isLoading && chats.isEmpty) {
            return const Center(child: CircularProgressIndicator());
          }
          if (error != null && chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    error,
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () =>
                        context.read<ChatProvider>().watchChats(uid),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            );
          }
          if (chats.isEmpty) {
            return EmptyHint(
              title: 'No messages yet',
              message: emptyMessage,
              icon: Icons.forum_outlined,
            );
          }
          return ListView(
            children: <Widget>[
              SectionCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: <Widget>[
                    for (int i = 0; i < chats.length; i++) ...<Widget>[
                      _ChatRow(chat: chats[i], myUid: uid),
                      if (i != chats.length - 1)
                        const Divider(
                          height: 1,
                          thickness: 1,
                          color: AppColors.border,
                        ),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ChatRow extends StatelessWidget {
  const _ChatRow({required this.chat, required this.myUid});

  final Chat chat;
  final String myUid;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final String peerUid = chat.otherUid(myUid);
    final String name = chat.nameFor(peerUid);
    final String? avatar = chat.avatarFor(peerUid);
    final bool unread = chat.hasUnreadFor(myUid);
    final String time = _timeLabel(chat.updatedAt);
    final String preview = chat.lastMessage.isEmpty
        ? 'No messages yet'
        : chat.lastMessage;

    return InkWell(
      onTap: () {
        Navigator.of(context).pushNamed(
          AppRoutes.chat,
          arguments: ChatArgs(
            peerUid: peerUid,
            peerName: name,
            peerAvatarUrl: avatar,
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
        child: Row(
          children: <Widget>[
            _Avatar(name: name, avatarUrl: avatar),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodyMedium?.copyWith(
                      fontSize: 12.5,
                      fontWeight: unread ? FontWeight.w700 : FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    preview,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      fontSize: 11,
                      color: unread ? AppColors.ink : AppColors.muted,
                      fontWeight:
                          unread ? FontWeight.w500 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                Text(
                  time,
                  style: text.bodySmall?.copyWith(
                    fontSize: 10,
                    color: AppColors.faint,
                  ),
                ),
                const SizedBox(height: 4),
                SizedBox(
                  width: 9,
                  height: 9,
                  child: unread
                      ? DecoratedBox(
                          decoration: BoxDecoration(
                            color: AppColors.forest,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.page,
                              width: 1.5,
                            ),
                          ),
                        )
                      : null,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _timeLabel(DateTime? value) {
    if (value == null) return '';
    final DateTime local = value.toLocal();
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    final DateTime day = DateTime(local.year, local.month, local.day);
    if (day == today) return DateFormat('h:mm a').format(local);
    if (day == today.subtract(const Duration(days: 1))) return 'Yesterday';
    return DateFormat('d MMM').format(local);
  }
}

class _Avatar extends StatelessWidget {
  const _Avatar({required this.name, required this.avatarUrl});

  final String name;
  final String? avatarUrl;

  @override
  Widget build(BuildContext context) {
    final String initials = _initialsFor(name);
    final String? url = avatarUrl;
    if (url != null && url.isNotEmpty) {
      return ClipOval(
        child: CachedNetworkImage(
          imageUrl: CloudinaryConfig.avatarUrl(url),
          width: 40,
          height: 40,
          fit: BoxFit.cover,
          placeholder: (BuildContext context, String _) => CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.forestSoft,
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.forest,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
          errorWidget: (BuildContext context, String _, Object _) =>
              CircleAvatar(
            radius: 20,
            backgroundColor: AppColors.forestSoft,
            child: Text(
              initials,
              style: const TextStyle(
                color: AppColors.forest,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
      );
    }
    return CircleAvatar(
      radius: 20,
      backgroundColor: AppColors.forestSoft,
      child: Text(
        initials,
        style: const TextStyle(
          color: AppColors.forest,
          fontWeight: FontWeight.w700,
          fontSize: 15,
        ),
      ),
    );
  }

  String _initialsFor(String value) {
    final List<String> parts = value
        .trim()
        .split(RegExp(r'\s+'))
        .where((String part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }
}
