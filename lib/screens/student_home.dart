import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/tutor_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/catalog_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/tutor_card.dart';
import 'screen_scaffold.dart';

class StudentHomeScreen extends StatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  State<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends State<StudentHomeScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    context.read<CatalogProvider>().loadInitial();
    final String? uid = context.read<AuthProvider>().currentUser?.uid;
    if (uid != null) {
      context.read<BookingProvider>().watchStudentBookings(uid);
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppUser? user = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    final List<TutorProfile> tutors =
        context.select<CatalogProvider, List<TutorProfile>>(
      (CatalogProvider provider) => provider.tutors,
    );
    final bool isLoading = context.select<CatalogProvider, bool>(
      (CatalogProvider provider) => provider.isLoading,
    );
    final List<Booking> bookings =
        context.select<BookingProvider, List<Booking>>(
      (BookingProvider provider) => provider.bookings,
    );
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final List<Booking> today = bookings
        .where(
          (Booking b) =>
              b.slotStart.year == now.year &&
              b.slotStart.month == now.month &&
              b.slotStart.day == now.day &&
              !b.isCancelled,
        )
        .toList()
      ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final List<Booking> upcoming = bookings
        .where((Booking b) => b.isUpcoming)
        .toList()
      ..sort((Booking a, Booking b) => a.slotStart.compareTo(b.slotStart));
    final Booking? next = upcoming.isEmpty ? null : upcoming.first;
    final int completed = bookings.where((Booking b) => b.isCompleted).length;
    final double hours = bookings
        .where((Booking b) => b.isCompleted || b.isUpcoming)
        .fold<double>(
          0,
          (double sum, Booking b) =>
              sum + b.slotEnd.difference(b.slotStart).inMinutes / 60.0,
        );
    final String hoursValue = hours == hours.roundToDouble()
        ? '${hours.toInt()}'
        : hours.toStringAsFixed(1);

    return ScreenScaffold(
      showBack: false,
      showAppBar: false,
      body: SingleChildScrollView(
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
                        'Hi, ${user?.displayName.split(' ').first ?? 'there'}',
                        style: text.headlineMedium?.copyWith(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        today.isEmpty
                            ? 'No sessions today. A good day to plan ahead.'
                            : 'You have ${today.length} session${today.length == 1 ? '' : 's'} today',
                        style: text.bodySmall?.copyWith(
                          fontSize: 11.5,
                          color: AppColors.muted,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                _CircleActionButton(
                  icon: Icons.search_outlined,
                  onPressed: () =>
                      Navigator.of(context).pushNamed(AppRoutes.browse),
                ),
              ],
            ),
            const SizedBox(height: 18),
            if (next != null) ...<Widget>[
              _NextSessionCard(booking: next),
              const SizedBox(height: 16),
            ],
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatTile(
                    icon: Icons.calendar_month_outlined,
                    tint: AppColors.subjectTint('science'),
                    value: '${bookings.length}',
                    label: 'Sessions booked',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    icon: Icons.schedule_outlined,
                    tint: const SubjectTint(
                      bg: AppColors.ochreSoft,
                      fg: AppColors.ochre,
                    ),
                    value: '${upcoming.length}',
                    label: 'Upcoming',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: <Widget>[
                Expanded(
                  child: _StatTile(
                    icon: Icons.check_circle_outline_rounded,
                    tint: AppColors.subjectTint('math'),
                    value: '$completed',
                    label: 'Completed',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _StatTile(
                    icon: Icons.timelapse_outlined,
                    tint: AppColors.subjectTint('english'),
                    value: hoursValue,
                    label: 'Hours',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            if (isLoading && tutors.isEmpty)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(),
                ),
              )
            else if (tutors.isNotEmpty) ...<Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text('Tutors for you', style: text.titleLarge),
                  TextButton(
                    onPressed: () =>
                        Navigator.of(context).pushNamed(AppRoutes.browse),
                    child: const Text('See all'),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 176,
                child: ShaderMask(
                  shaderCallback: (Rect bounds) {
                    return const LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: <Color>[
                        AppColors.page,
                        AppColors.page,
                        AppColors.transparent,
                      ],
                      stops: <double>[0.0, 0.9, 1.0],
                    ).createShader(bounds);
                  },
                  blendMode: BlendMode.dstOut,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.only(right: 18),
                    itemCount: tutors.take(6).length,
                    separatorBuilder: (_, _) => const SizedBox(width: 10),
                    itemBuilder: (BuildContext context, int index) {
                      final TutorProfile tutor = tutors[index];
                      return SizedBox(
                        width: 156,
                        child: TutorCard(
                          tutor: tutor,
                          compact: true,
                          onTap: () => Navigator.of(context).pushNamed(
                            AppRoutes.tutorProfile,
                            arguments: tutor.uid,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _CircleActionButton extends StatelessWidget {
  const _CircleActionButton({required this.icon, this.onPressed});

  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 36,
      height: 36,
      child: Material(
        color: AppColors.card,
        shape: const CircleBorder(side: BorderSide(color: AppColors.border)),
        child: InkWell(
          onTap: onPressed,
          customBorder: const CircleBorder(),
          child: Icon(icon, size: 18, color: AppColors.ink),
        ),
      ),
    );
  }
}

class _NextSessionCard extends StatelessWidget {
  const _NextSessionCard({required this.booking});

  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final DateTime now = DateTime.now();
    final Duration diff = booking.slotStart.difference(now);
    final String when = diff.isNegative
        ? 'Now'
        : diff.inMinutes < 60
            ? 'in ${diff.inMinutes} min'
            : diff.inHours < 24
                ? 'in ${diff.inHours} hr${diff.inHours == 1 ? '' : 's'}'
                : DateFormat('EEE, d MMM').format(booking.slotStart);

    return SectionCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 44,
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: AppColors.ochreSoft,
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(
                  DateFormat('d').format(booking.slotStart),
                  style: text.titleMedium?.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ochre,
                  ),
                ),
                Text(
                  DateFormat('MMM').format(booking.slotStart).toUpperCase(),
                  style: text.labelSmall?.copyWith(
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ochre,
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
                  '${booking.subject} with ${booking.tutorName}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(color: AppColors.ink),
                ),
                const SizedBox(height: 4),
                Text(
                  '${DateFormat('h:mm a').format(booking.slotStart)} · $when',
                  style: text.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          SizedBox(
            height: 34,
            child: FilledButton(
              onPressed: () => Navigator.of(context).pushNamed(
                AppRoutes.bookingDetail,
                arguments: booking,
              ),
              style: FilledButton.styleFrom(
                minimumSize: const Size(0, 34),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                textStyle: text.labelMedium?.copyWith(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              child: const Text('Join'),
            ),
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.tint,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final SubjectTint tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      height: 64,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.card,
        border: Border.all(color: AppColors.border),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: tint.bg,
              borderRadius: BorderRadius.circular(6),
            ),
            child: Icon(icon, size: 14, color: tint.fg),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleMedium?.copyWith(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppColors.ink,
                    height: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    fontSize: 11.5,
                    color: AppColors.muted,
                    height: 1.1,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
