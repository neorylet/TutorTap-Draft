import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../widgets/status_badge.dart';
import 'screen_scaffold.dart';

class TutorEarningsScreen extends StatefulWidget {
  const TutorEarningsScreen({super.key});

  @override
  State<TutorEarningsScreen> createState() => _TutorEarningsScreenState();
}

class _TutorEarningsScreenState extends State<TutorEarningsScreen> {
  StreamSubscription<List<Booking>>? _subscription;
  List<Booking> _bookings = <Booking>[];
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid != null) {
      _subscription = context
          .read<FirestoreService>()
          .watchBookingsForTutor(uid)
          .listen(
            (List<Booking> bookings) {
              if (mounted) setState(() => _bookings = bookings);
            },
            onError: (Object error) {
              debugPrint('[STREAM] tutor_earnings failed: $error');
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

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final List<Booking> completed = _bookings
        .where((Booking b) => b.isCompleted)
        .toList(growable: false)
      ..sort((Booking a, Booking b) => b.slotStart.compareTo(a.slotStart));
    final double earned = completed.fold<double>(
      0,
      (double sum, Booking b) => sum + b.tutorPayout,
    );
    final double commission = completed.fold<double>(
      0,
      (double sum, Booking b) => sum + b.commissionAmount,
    );
    final double avg = completed.isEmpty ? 0 : earned / completed.length;

    return ScreenScaffold(
      title: 'Earnings',
      subtitle: 'Paid sessions, after platform commission.',
      showBack: false,
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          _EarningsCard(
            earned: earned,
            sessions: completed.length,
            commission: commission,
            average: avg,
          ),
          const SizedBox(height: 18),
          Text('Completed sessions', style: text.titleLarge),
          const SizedBox(height: 10),
          Expanded(
            child: completed.isEmpty
                ? const EmptyHint(
                    icon: Icons.payments_outlined,
                    title: 'No completed sessions yet',
                    message:
                        'Sessions appear here once you mark them complete.',
                  )
                : ListView.separated(
                    itemCount: completed.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (BuildContext context, int index) {
                      final Booking booking = completed[index];
                      return SectionCard(
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Text(
                                    booking.studentName,
                                    style: text.titleMedium?.copyWith(
                                      color: AppColors.ink,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    DateFormat('d MMM · h:mm a')
                                        .format(booking.slotStart),
                                    style: text.bodySmall?.copyWith(
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: <Widget>[
                                Text(
                                  'PHP ${booking.tutorPayout.toStringAsFixed(2)}',
                                  style: text.labelMedium?.copyWith(
                                    color: AppColors.forest,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                StatusBadge.fromStatus(booking.status.value),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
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
      color: AppColors.onForest.withValues(alpha: 0.6),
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
