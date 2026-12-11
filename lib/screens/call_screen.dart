import 'package:flutter/material.dart';
import 'package:jitsi_meet_wrapper/jitsi_meet_wrapper.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../widgets/pill_button.dart';
import 'screen_scaffold.dart';

class CallScreen extends StatefulWidget {
  const CallScreen({super.key, required this.booking});

  final Booking booking;

  @override
  State<CallScreen> createState() => _CallScreenState();
}

class _CallScreenState extends State<CallScreen> {
  bool _initialized = false;
  bool _joinFailed = false;
  bool _closed = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _join());
  }

  Future<void> _join() async {
    final AppUser? me = context.read<AuthProvider>().currentUser;
    final JitsiMeetingOptions options = JitsiMeetingOptions(
      roomNameOrUrl: 'tutortap-${widget.booking.id}',
      subject: '${widget.booking.subject} session',
      userDisplayName: me?.displayName ?? 'TutorTap user',
      isAudioOnly: false,
      isVideoMuted: false,
      isAudioMuted: false,
      featureFlags: const <String, Object?>{'lobby.enabled': false},
    );
    try {
      final JitsiMeetingResponse response = await JitsiMeetWrapper.joinMeeting(
        options: options,
        listener: JitsiMeetingListener(
          onOpened: () => debugPrint('[CALL] event: onOpened'),
          onConferenceWillJoin: (String url) =>
              debugPrint('[CALL] event: onConferenceWillJoin'),
          onConferenceJoined: (String url) =>
              debugPrint('[CALL] event: onConferenceJoined'),
          onConferenceTerminated: (String url, Object? error) {
            debugPrint('[CALL] event: onConferenceTerminated error=$error');
            _close();
          },
          onAudioMutedChanged: (bool isMuted) =>
              debugPrint('[CALL] event: onAudioMutedChanged isMuted=$isMuted'),
          onVideoMutedChanged: (bool isMuted) =>
              debugPrint('[CALL] event: onVideoMutedChanged isMuted=$isMuted'),
          onScreenShareToggled: (String participantId, bool isSharing) =>
              debugPrint('[CALL] event: onScreenShareToggled'),
          onParticipantJoined: (
            String? email,
            String? name,
            String? role,
            String? participantId,
          ) => debugPrint('[CALL] event: onParticipantJoined name=$name'),
          onParticipantLeft: (String? participantId) =>
              debugPrint('[CALL] event: onParticipantLeft'),
          onParticipantsInfoRetrieved: (
            Map<String, dynamic> participantsInfo,
            String requestId,
          ) => debugPrint('[CALL] event: onParticipantsInfoRetrieved'),
          onChatMessageReceived: (
            String senderId,
            String message,
            bool isPrivate,
          ) => debugPrint('[CALL] event: onChatMessageReceived'),
          onChatToggled: (bool isOpen) =>
              debugPrint('[CALL] event: onChatToggled isOpen=$isOpen'),
          onClosed: () {
            debugPrint('[CALL] event: onClosed');
            _close();
          },
        ),
      );
      debugPrint(
        '[CALL] response: isSuccess=${response.isSuccess} '
        'message=${response.message} error=${response.error}',
      );
      if (!response.isSuccess) {
        if (mounted) setState(() => _joinFailed = true);
        return;
      }
      _close();
    } catch (error) {
      debugPrint('[CALL] join failed: $error');
      if (!mounted) return;
      setState(() => _joinFailed = true);
    }
  }

  void _close() {
    if (_closed || !mounted) return;
    _closed = true;
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    if (_joinFailed) {
      return Scaffold(
        backgroundColor: AppColors.page,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  const EmptyHint(message: 'Could not start the session.'),
                  const SizedBox(height: 16),
                  PillButton(
                    label: 'Back',
                    expanded: false,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.page,
      body: Center(
        child: Text(
          'Starting session…',
          style: Theme.of(context).textTheme.bodyMedium
              ?.copyWith(color: AppColors.muted),
        ),
      ),
    );
  }
}
