import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../core/utils/pluralize.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/chat_provider.dart';
import '../routing/app_routes.dart';
import '../services/firestore_service.dart';
import '../widgets/pill_button.dart';
import '../widgets/status_badge.dart';
import 'screen_scaffold.dart';

class TutorDashboardScreen extends StatefulWidget {
  const TutorDashboardScreen({super.key});

  @override
  State<TutorDashboardScreen> createState() => _TutorDashboardScreenState();
}

class _TutorDashboardScreenState extends State<TutorDashboardScreen> {
  StreamSubscription<List<Booking>>? _subscription;
  List<Booking> _bookings = <Booking>[];
  bool _initialized = false;
  final Set<String> _completing = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid != null) {
      context.read<ChatProvider>().watchChats(uid);
      _subscription = context
          .read<FirestoreService>()
          .watchBookingsForTutor(uid)
          .listen(
            (List<Booking> bookings) {
              if (mounted) setState(() => _bookings = bookings);
            },
            onError: (Object error) {
              debugPrint('[STREAM] tutor_dashboard failed: $error');
              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;
                setState(() {
                  _bookings = <Booking>[];
                });
              });
            },
          );
    }
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _markComplete(Booking booking) async {
    if (_completing.contains(booking.id)) return;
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
    setState(() => _completing.add(booking.id));
    final BookingProvider provider = context.read<BookingProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool ok = await provider.completeBooking(booking);
    if (!mounted) return;
    setState(() => _completing.remove(booking.id));
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Session marked complete.'
              : provider.error ?? 'Could not complete session.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    final TextTheme text = Theme.of(context).textTheme;
    final List<Booking> pending = _bookings
        .where((Booking b) => b.status == BookingStatus.pending)
        .toList(growable: false)
      ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final List<Booking> upcoming = _bookings
        .where((Booking b) => b.isUpcoming && b.status != BookingStatus.pending)
        .toList(growable: false)
      ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final DateTime now = DateTime.now();
    final List<Booking> today = upcoming
        .where(
          (Booking b) =>
              b.slotStart.year == now.year &&
              b.slotStart.month == now.month &&
              b.slotStart.day == now.day,
        )
        .toList(growable: false);
    final List<Booking> completed = _bookings
        .where((Booking b) => b.isCompleted)
        .toList(growable: false);
    final double earned = completed.fold<double>(
      0,
      (double sum, Booking b) => sum + b.tutorPayout,
    );
    final double commission = completed.fold<double>(
      0,
      (double sum, Booking b) => sum + b.commissionAmount,
    );
    final double avg = completed.isEmpty ? 0 : earned / completed.length;
    final int unreadChatCount = context.select<ChatProvider, int>(
      (ChatProvider provider) => provider.unreadChatCount,
    );

    return ScreenScaffold(
      title: 'Hi, ${user?.displayName.split(' ').first ?? 'tutor'}',
      subtitle: today.isEmpty
          ? 'No sessions today.'
          : 'You have ${today.length} ${pluralize(today.length, 'session')} today',
      showBack: false,
      actions: <Widget>[
        Stack(
          clipBehavior: Clip.none,
          children: <Widget>[
            IconButton(
              icon: const Icon(Icons.chat_bubble_outline),
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.chats),
            ),
            if (unreadChatCount > 0)
              Positioned(
                top: 8,
                right: 8,
                child: IgnorePointer(
                  child: Container(
                    width: 9,
                    height: 9,
                    decoration: BoxDecoration(
                      color: AppColors.forest,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.page, width: 1.5),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ],
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            _EarningsCard(
              earned: earned,
              sessions: completed.length,
              commission: commission,
              average: avg,
            ),
            const SizedBox(height: 18),
            if (upcoming.isEmpty) ...<Widget>[
              Text('Upcoming', style: text.titleLarge),
              const SizedBox(height: 10),
              const EmptyHint(
                icon: Icons.event_available_outlined,
                title: 'No upcoming sessions',
                message: 'Your booked sessions will appear here.',
                center: true,
              ),
            ] else ...<Widget>[
              Text('Today\'s sessions', style: text.titleLarge),
              const SizedBox(height: 10),
              if (today.isEmpty)
                const EmptyHint(
                  icon: Icons.event_available_outlined,
                  title: 'No sessions today',
                  message: 'Upcoming sessions will appear here.',
                )
              else
                ...today.map(
                  (Booking booking) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SessionRow(
                      booking: booking,
                      trailing: booking.canBeCompleted
                          ? _SmallAction(
                              label: _completing.contains(booking.id)
                                  ? 'Saving...'
                                  : 'Complete',
                              primary: true,
                              onTap: _completing.contains(booking.id)
                                  ? null
                                  : () => _markComplete(booking),
                            )
                          : StatusBadge.fromStatus(booking.status.value),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.bookingDetail,
                        arguments: booking,
                      ),
                    ),
                  ),
                ),
              if (pending.isNotEmpty) ...<Widget>[
                const SizedBox(height: 10),
                Text('Pending requests', style: text.titleLarge),
                const SizedBox(height: 10),
                ...pending.map(
                  (Booking booking) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: _SessionRow(
                      booking: booking,
                      trailing: StatusBadge.fromStatus(booking.status.value),
                      onTap: () => Navigator.of(context).pushNamed(
                        AppRoutes.bookingDetail,
                        arguments: booking,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 10),
              Text('Upcoming', style: text.titleLarge),
              const SizedBox(height: 10),
              ...upcoming.take(6).map(
                    (Booking booking) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: _SessionRow(
                        booking: booking,
                        trailing: StatusBadge.fromStatus(booking.status.value),
                        onTap: () => Navigator.of(context).pushNamed(
                          AppRoutes.bookingDetail,
                          arguments: booking,
                        ),
                      ),
                    ),
                  ),
            ],
            const SizedBox(height: 12),
            PillButton(
              label: 'Open classroom',
              variant: PillButtonVariant.secondary,
              onPressed: () => Navigator.of(context).pushNamed(AppRoutes.tutorClassroom),
            ),
          ],
        ),
      ),
    );
  }
}

class _EarningsCard extends StatelessWidget {
  const _EarningsCard({
    required this.earned,
    required this.sessions,
    required this.commission,
    required this.average,
  });

  final double earned;
  final int sessions;
  final double commission;
  final double average;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle label = text.bodySmall!.copyWith(
      fontSize: 8.5,
      letterSpacing: 0.6,
      fontWeight: FontWeight.w600,
      color: AppColors.onForest.withValues(alpha: 0.72),
    );
    final TextStyle value = text.titleMedium!.copyWith(
      fontSize: 13,
      fontWeight: FontWeight.w700,
      color: AppColors.onForest,
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.forest,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('EARNINGS', style: label),
          const SizedBox(height: 6),
          Text(
            'PHP ${earned.toStringAsFixed(0)}',
            style: text.headlineLarge?.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w700,
              color: AppColors.onForest,
            ),
          ),
          const SizedBox(height: 14),
          Container(height: 1, color: AppColors.onForest.withValues(alpha: 0.2)),
          const SizedBox(height: 12),
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('SESSIONS', style: label),
                    const SizedBox(height: 4),
                    Text('$sessions', style: value),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('PLATFORM FEE (12%)', style: label),
                    const SizedBox(height: 4),
                    Text('PHP ${commission.toStringAsFixed(0)}', style: value),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('AVG / SESSION', style: label),
                    const SizedBox(height: 4),
                    Text('PHP ${average.toStringAsFixed(0)}', style: value),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SessionRow extends StatelessWidget {
  const _SessionRow({
    required this.booking,
    required this.trailing,
    required this.onTap,
  });

  final Booking booking;
  final Widget trailing;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: SectionCard(
        child: Row(
          children: <Widget>[
            Container(
              width: 52,
              padding: const EdgeInsets.symmetric(vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.cardAlt,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    DateFormat('h:mm').format(booking.slotStart),
                    style: text.labelMedium?.copyWith(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    DateFormat('a').format(booking.slotStart),
                    style: text.bodySmall?.copyWith(
                      fontSize: 9,
                      color: AppColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    booking.studentName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleMedium?.copyWith(color: AppColors.ink),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    booking.subject,
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            trailing,
          ],
        ),
      ),
    );
  }
}

class _SmallAction extends StatelessWidget {
  const _SmallAction({
    required this.label,
    required this.primary,
    required this.onTap,
  });

  final String label;
  final bool primary;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final TextStyle style = Theme.of(context).textTheme.labelMedium!.copyWith(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: primary ? AppColors.onForest : AppColors.forest,
        );
    return SizedBox(
      height: 36,
      child: primary
          ? FilledButton(
              onPressed: onTap,
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                textStyle: style,
              ),
              child: Text(label),
            )
          : OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                side: const BorderSide(color: AppColors.border),
                foregroundColor: AppColors.forest,
                textStyle: style,
              ),
              child: Text(label),
            ),
    );
  }
}
