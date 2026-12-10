import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/app_form_field.dart';
import '../widgets/pill_button.dart';
import '../widgets/stat_tile.dart';
import 'screen_scaffold.dart';

class StudentProfileScreen extends StatefulWidget {
  const StudentProfileScreen({super.key});

  @override
  State<StudentProfileScreen> createState() => _StudentProfileScreenState();
}

class _StudentProfileScreenState extends State<StudentProfileScreen> {
  bool _initialized = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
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
    final List<Booking> bookings = context.select<BookingProvider, List<Booking>>(
      (BookingProvider provider) => provider.bookings,
    );
    final String displayName = user?.displayName ?? 'Student';
    final String email = user?.email ?? '';
    final String initials = _getInitials(displayName, email);
    final TextTheme text = Theme.of(context).textTheme;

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
      title: 'Profile',
      showBack: false,
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            const SizedBox(height: 8),
            Center(
              child: CircleAvatar(
                radius: 36,
                backgroundColor: AppColors.forestSoft,
                backgroundImage: (user?.photoUrl != null && user!.photoUrl!.isNotEmpty)
                    ? CachedNetworkImageProvider(user.photoUrl!)
                    : null,
                child: (user?.photoUrl == null || user!.photoUrl!.isEmpty)
                    ? Text(
                        initials,
                        style: text.titleLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: AppColors.forest,
                        ),
                      )
                    : null,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              displayName,
              style: text.displaySmall?.copyWith(color: AppColors.ink),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              email,
              style: text.bodySmall?.copyWith(color: AppColors.muted),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            Row(
              children: <Widget>[
                Expanded(
                  child: StatTile(
                    icon: Icons.check_circle_outline_rounded,
                    tint: AppColors.subjectTint('math'),
                    value: '$completed',
                    label: 'Sessions completed',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: StatTile(
                    icon: Icons.timelapse_outlined,
                    tint: AppColors.subjectTint('english'),
                    value: hoursValue,
                    label: 'Hours learned',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            SectionCard(
              child: Column(
                children: <Widget>[
                  _AccountRow(
                    icon: Icons.person_outline,
                    label: 'Edit profile',
                    onTap: () => _editProfile(context, user),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _AccountRow(
                    icon: Icons.calendar_today_outlined,
                    label: 'My bookings',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.bookings),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _AccountRow(
                    icon: Icons.school_outlined,
                    label: 'Classroom',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.studentClassroom),
                  ),
                  const Divider(height: 1, color: AppColors.border),
                  _AccountRow(
                    icon: Icons.auto_stories_outlined,
                    label: 'Study studio',
                    onTap: () => Navigator.of(context).pushNamed(AppRoutes.study),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            PillButton(
              label: 'Sign out',
              icon: Icons.logout,
              variant: PillButtonVariant.danger,
              onPressed: () => context.read<AuthProvider>().signOut(),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _editProfile(BuildContext context, AppUser? user) async {
    if (user == null) return;
    final TextEditingController controller =
        TextEditingController(text: user.displayName);
    final String? result = await showDialog<String>(
      context: context,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          title: const Text('Edit profile'),
          content: AppFormField(
            controller: controller,
            label: 'Display name',
            hint: 'Your name',
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () =>
                  Navigator.of(dialogContext).pop(controller.text.trim()),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
    controller.dispose();
    if (result == null || result.isEmpty || result == user.displayName) return;
    if (!context.mounted) return;
    await context.read<AuthProvider>().updateDisplayName(result);
  }

  String _getInitials(String displayName, String email) {
    if (displayName.isNotEmpty && displayName != 'Student') {
      final List<String> parts = displayName.trim().split(RegExp(r'\s+'));
      if (parts.length >= 2 && parts[0].isNotEmpty && parts[1].isNotEmpty) {
        return ''.toUpperCase();
      }
      return displayName[0].toUpperCase();
    }
    if (email.isNotEmpty) {
      return email[0].toUpperCase();
    }
    return 'S';
  }
}

class _AccountRow extends StatelessWidget {
  const _AccountRow({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: AppColors.inkSoft),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                style: text.bodyMedium?.copyWith(color: AppColors.ink),
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.faint),
          ],
        ),
      ),
    );
  }
}
