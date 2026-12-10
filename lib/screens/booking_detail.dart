import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/constants/cancellation_reasons.dart';
import '../core/constants/reschedule_reasons.dart';
import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/review.dart';
import '../models/chat_args.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/chat_provider.dart';
import '../routing/app_routes.dart';
import '../services/firestore_service.dart';
import '../widgets/cancel_booking_sheet.dart';
import '../widgets/meeting_link_box.dart';
import '../widgets/pill_button.dart';
import '../widgets/review_sheet.dart';
import '../widgets/star_rating.dart';
import '../widgets/status_badge.dart';
import 'screen_scaffold.dart';

class BookingDetailScreen extends StatefulWidget {
  const BookingDetailScreen({super.key});

  @override
  State<BookingDetailScreen> createState() => _BookingDetailScreenState();
}

class _BookingDetailScreenState extends State<BookingDetailScreen> {
  bool _completing = false;
  bool _cancelling = false;
  bool _reviewed = false;
  bool _argumentsLoaded = false;
  Booking? _booking;
  Review? _myReview;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argumentsLoaded) return;
    _argumentsLoaded = true;

    final Booking? booking =
        ModalRoute.of(context)?.settings.arguments as Booking?;
    _booking = booking;
    if (booking == null || !booking.isCompleted) return;
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid == null || uid == booking.tutorId) return;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadReview());
  }

  Future<void> _loadReview() async {
    final Booking? booking = _booking;
    if (booking == null || !mounted) return;
    try {
      final Review? review = await FirestoreService().fetchReviewForBooking(
        booking.id,
      );
      if (!mounted) return;
      setState(() {
        _myReview = review;
        _reviewed = review != null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _myReview = null;
        _reviewed = false;
      });
    }
  }

  Future<void> _markComplete(Booking booking) async {
    if (_completing) return;
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: const Text('Mark session complete?'),
        content: const Text(
          'Earnings are recorded immediately and this cannot be undone.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Mark complete'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _completing = true);
    final BookingProvider provider = context.read<BookingProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final bool ok = await provider.completeBooking(booking);
    if (!mounted) return;
    setState(() => _completing = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Session marked complete.'
              : provider.error ?? 'Could not complete session.',
        ),
      ),
    );
    if (ok) navigator.pop();
  }

  Future<void> _openChat(Booking booking, bool isTutor) async {
    final AppUser? me = context.read<AuthProvider>().currentUser;
    if (me == null) return;
    final String peerUid = isTutor ? booking.studentId : booking.tutorId;
    final String peerName = isTutor ? booking.studentName : booking.tutorName;
    final ChatProvider chatProvider = context.read<ChatProvider>();
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await chatProvider.ensureChat(
      myUid: me.uid,
      myName: me.displayName,
      myAvatar: me.photoUrl,
      peerUid: peerUid,
      peerName: peerName,
    );
    if (!mounted) return;
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(
          content: Text(chatProvider.error ?? 'Could not start conversation.'),
        ),
      );
      return;
    }
    navigator.pushNamed(
      AppRoutes.chat,
      arguments: ChatArgs(peerUid: peerUid, peerName: peerName),
    );
  }

  Future<void> _cancel(Booking booking, bool isTutor) async {
    if (_cancelling) return;
    final ({String reason, String note})? result = await showCancelBookingSheet(
      context,
      isTutor: isTutor,
    );
    if (result == null || !mounted) return;
    setState(() => _cancelling = true);
    final BookingProvider provider = context.read<BookingProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final NavigatorState navigator = Navigator.of(context);
    final bool ok = await provider.cancelBooking(
      booking,
      cancelledBy: isTutor ? 'tutor' : 'student',
      reason: result.reason,
      note: result.note,
    );
    if (!mounted) return;
    setState(() => _cancelling = false);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Booking cancelled.'
              : provider.error ?? 'Could not cancel booking.',
        ),
      ),
    );
    if (ok) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    final Booking? booking = _booking;
    final TextTheme text = Theme.of(context).textTheme;
    if (booking == null) {
      return const ScreenScaffold(
        title: 'Booking',
        body: EmptyHint(message: 'No booking to show.'),
      );
    }

    final String? uid = context.select<AuthProvider, String?>(
      (AuthProvider p) => p.currentUser?.uid,
    );
    final bool isTutor = uid == booking.tutorId;
    final bool canModify =
        (booking.status == BookingStatus.confirmed ||
            booking.status == BookingStatus.pending) &&
        !booking.isPast;
    final DateTime now = DateTime.now();
    final DateTime joinOpensAt = booking.slotStart.subtract(
      const Duration(minutes: 15),
    );
    final bool joinWindow =
        booking.status == BookingStatus.confirmed &&
        !booking.isCancelled &&
        !now.isBefore(joinOpensAt) &&
        now.isBefore(booking.slotEnd);
    final bool joinPending =
        booking.status == BookingStatus.confirmed &&
        !booking.isCancelled &&
        now.isBefore(joinOpensAt);

    return ScreenScaffold(
      title: booking.tutorName,
      subtitle: booking.subject,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              DateFormat('EEEE, d MMMM')
                                  .format(booking.slotStart),
                              style: text.titleMedium?.copyWith(
                                color: AppColors.ink,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${DateFormat('h:mm a').format(booking.slotStart)} - ${DateFormat('h:mm a').format(booking.slotEnd)}',
                              style: text.bodySmall?.copyWith(
                                color: AppColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      StatusBadge.fromStatus(booking.status.value),
                    ],
                  ),
                  const SizedBox(height: 12),
                  CardRow(label: 'Student', value: booking.studentName),
                  CardRow(label: 'Subject', value: booking.subject),
                  CardRow(
                    label: 'Session type',
                    value: 'Online',
                    showDivider: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Online session', style: text.titleMedium),
                  const SizedBox(height: 10),
                  if (joinWindow) ...<Widget>[
                    PillButton(
                      label: 'Join session',
                      icon: Icons.videocam_outlined,
                      onPressed: () =>
                          Navigator.of(context)
                              .pushNamed(AppRoutes.call, arguments: booking),
                    ),
                  ] else if (joinPending) ...<Widget>[
                    Text(
                      'Join opens 15 minutes before your session.',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                  ],
                  if (booking.onlineSession.link.isNotEmpty) ...<Widget>[
                    if (joinWindow || joinPending) const SizedBox(height: 10),
                    Text(
                      'External meeting link',
                      style: text.labelSmall?.copyWith(color: AppColors.muted),
                    ),
                    const SizedBox(height: 6),
                    MeetingLinkBox(
                      link: booking.onlineSession.link,
                      note: booking.onlineSession.note,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (booking.isRescheduled) ...<Widget>[
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Session changes', style: text.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      isTutor
                          ? '${booking.studentName} rescheduled this session'
                          : 'You rescheduled this session',
                      style: text.bodySmall?.copyWith(color: AppColors.inkSoft),
                    ),
                    if (booking.previousSlotStart != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        'From ${DateFormat('EEE d MMM · h:mm a').format(booking.previousSlotStart!)} to ${DateFormat('EEE d MMM · h:mm a').format(booking.slotStart)}',
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    if ((booking.rescheduleReason ?? '')
                        .isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        RescheduleReasons.labelFor(
                          booking.rescheduleReason ?? '',
                        ),
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    if ((booking.rescheduleNote ?? '').isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        booking.rescheduleNote!,
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    if (booking.rescheduledAt != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('d MMM, h:mm a')
                            .format(booking.rescheduledAt!),
                        style: text.bodySmall?.copyWith(color: AppColors.faint),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (booking.isCancelled)
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Cancellation', style: text.titleMedium),
                    const SizedBox(height: 8),
                    Text(
                      booking.cancelledBy == (isTutor ? 'tutor' : 'student')
                          ? 'Cancelled by you'
                          : 'Cancelled by ${isTutor ? booking.studentName : booking.tutorName}',
                      style: text.bodySmall?.copyWith(color: AppColors.inkSoft),
                    ),
                    if (booking.cancellationReason.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        CancellationReasons.labelFor(
                          booking.cancellationReason,
                        ),
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    if (booking.cancellationNote.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        booking.cancellationNote,
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                    if (booking.cancelledAt != null) ...<Widget>[
                      const SizedBox(height: 4),
                      Text(
                        DateFormat('d MMM, h:mm a')
                            .format(booking.cancelledAt!),
                        style: text.bodySmall?.copyWith(color: AppColors.faint),
                      ),
                    ],
                  ],
                ),
              )
            else
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Payment', style: text.titleMedium),
                    const SizedBox(height: 4),
                    CardRow(
                      label: 'Total charged',
                      value: 'PHP ${booking.totalCharged.toStringAsFixed(2)}',
                    ),
                    CardRow(label: 'Platform fee', value: 'Included'),
                    CardRow(
                      label: 'Payment mode',
                      value: booking.paymentMode,
                      showDivider: false,
                    ),
                  ],
                ),
              ),
            if (booking.isCompleted && booking.completedAt != null) ...<Widget>[
              const SizedBox(height: 12),
              SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Session completed', style: text.titleMedium),
                    const SizedBox(height: 6),
                    Text(
                      'Completed on ${DateFormat('d MMM, h:mm a').format(booking.completedAt!)}',
                      style: text.bodySmall?.copyWith(color: AppColors.muted),
                    ),
                    if (!isTutor) ...<Widget>[
                      const SizedBox(height: 10),
                      if (!_reviewed)
                        PillButton(
                          label: 'Rate this session',
                          variant: PillButtonVariant.secondary,
                          onPressed: () async {
                            final ScaffoldMessengerState messenger =
                                ScaffoldMessenger.of(context);
                            final bool? rated = await showReviewSheet(
                              context,
                              booking: booking,
                            );
                            if (!mounted || rated != true) return;
                            await _loadReview();
                            if (!mounted) return;
                            messenger.showSnackBar(
                              const SnackBar(
                                content: Text('Thanks for the review.'),
                              ),
                            );
                          },
                        )
                      else ...<Widget>[
                        Row(
                          children: <Widget>[
                            StarRating(value: _myReview!.stars.toDouble()),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'You rated this session ${_myReview!.stars}/5',
                                style: text.bodySmall?.copyWith(
                                  color: AppColors.muted,
                                ),
                              ),
                            ),
                          ],
                        ),
                        if (_myReview!.hasComment) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            _myReview!.comment,
                            style: text.bodySmall?.copyWith(
                              color: AppColors.muted,
                            ),
                          ),
                        ],
                      ],
                    ],
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            if (isTutor && booking.canBeCompleted) ...<Widget>[
              PillButton(
                label: _completing ? 'Saving...' : 'Mark session complete',
                onPressed: _completing ? null : () => _markComplete(booking),
              ),
              const SizedBox(height: 8),
            ],
            if (!booking.isCancelled) ...<Widget>[
              PillButton(
                label: isTutor ? 'Message student' : 'Message tutor',
                variant: PillButtonVariant.secondary,
                onPressed: () => _openChat(booking, isTutor),
              ),
              const SizedBox(height: 8),
            ],
            if (!booking.isCompleted && !booking.isCancelled) ...<Widget>[
              if (!isTutor) ...<Widget>[
                PillButton(
                  label: 'Reschedule',
                  variant: PillButtonVariant.secondary,
                  onPressed: !canModify
                      ? null
                      : () async {
                          final NavigatorState navigator = Navigator.of(
                            context,
                          );
                          final ScaffoldMessengerState messenger =
                              ScaffoldMessenger.of(context);
                          final dynamic rescheduled = await navigator.pushNamed(
                            AppRoutes.reschedule,
                            arguments: booking,
                          );
                          if (!mounted || rescheduled != true) return;
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Booking rescheduled.'),
                            ),
                          );
                          navigator.pop();
                        },
                ),
                const SizedBox(height: 8),
              ],
              PillButton(
                label: _cancelling ? 'Cancelling...' : 'Cancel booking',
                variant: PillButtonVariant.text,
                onPressed: !canModify || _cancelling
                    ? null
                    : () => _cancel(booking, isTutor),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
