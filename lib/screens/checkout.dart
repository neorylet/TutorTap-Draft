import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/constants/app_constants.dart';
import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../models/booking.dart';
import '../models/time_slot.dart';
import '../models/tutor_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/app_form_field.dart';
import '../widgets/pill_button.dart';
import 'screen_scaffold.dart';

class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({super.key});

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  final TextEditingController _roomController =
      TextEditingController(text: 'tutortap-online-room');

  @override
  void dispose() {
    _roomController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final CommissionBreakdown breakdown =
        context.select<BookingProvider, CommissionBreakdown>(
      (BookingProvider provider) => provider.breakdown,
    );
    final TutorProfile? tutor = context.select<BookingProvider, TutorProfile?>(
      (BookingProvider provider) => provider.selectedTutor,
    );
    final TimeSlot? slot = context.select<BookingProvider, TimeSlot?>(
      (BookingProvider provider) => provider.selectedSlot,
    );
    final bool isCheckingOut = context.select<BookingProvider, bool>(
      (BookingProvider provider) => provider.isCheckingOut,
    );
    final String? error = context.select<BookingProvider, String?>(
      (BookingProvider provider) => provider.error,
    );
    final AppUser? user = context.select<AuthProvider, AppUser?>(
      (AuthProvider provider) => provider.currentUser,
    );
    final TextTheme text = Theme.of(context).textTheme;

    return ScreenScaffold(
      title: 'Confirm booking',
      subtitle: 'Review the details before you confirm.',
      body: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SectionCard(
              child: Row(
                children: <Widget>[
                  Container(
                    width: 44,
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.cardAlt,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.borderSoft),
                    ),
                    child: Text(
                      tutor?.initials ?? '?',
                      style: text.labelLarge?.copyWith(color: AppColors.inkSoft),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          tutor?.displayName ?? 'Tutor',
                          style: text.titleMedium?.copyWith(color: AppColors.ink),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          slot == null
                              ? 'No slot selected'
                              : DateFormat('EEE d MMM · h:mm a').format(slot.start),
                          style: text.bodySmall?.copyWith(color: AppColors.muted),
                        ),
                        if (tutor != null && tutor.subjects.isNotEmpty) ...<Widget>[
                          const SizedBox(height: 2),
                          Text(
                            tutor.subjects.first,
                            style: text.bodySmall?.copyWith(color: AppColors.muted),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              child: Column(
                children: <Widget>[
                  const CardRow(label: 'Platform fee', value: 'Included'),
                  const CardRow(label: 'Payment', value: 'Simulated payment'),
                  CardRow(
                    label: 'Total due',
                    value: 'PHP ${breakdown.totalCharged.toStringAsFixed(2)}',
                    showDivider: false,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            AppFormField(
              controller: _roomController,
              label: 'Online room name',
              hint: 'tutortap-online-room',
              prefixIcon: Icons.videocam_outlined,
            ),
            if (error != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                error,
                style: text.bodySmall?.copyWith(color: AppColors.danger),
              ),
            ],
            const SizedBox(height: 18),
            PillButton(
              label: isCheckingOut ? 'Confirming...' : 'Confirm booking',
              onPressed: isCheckingOut ||
                      user == null ||
                      tutor == null ||
                      slot == null
                  ? null
                  : _confirm,
            ),
            const SizedBox(height: 10),
            Text(
              'This is a simulated checkout. No real payment is taken.',
              textAlign: TextAlign.center,
              style: text.bodySmall?.copyWith(fontSize: 10, color: AppColors.faint),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirm() async {
    final AppUser? currentUser = context.read<AuthProvider>().currentUser;
    if (currentUser == null) return;
    final Booking? booking = await context.read<BookingProvider>().checkout(
          studentUid: currentUser.uid,
          studentName: currentUser.displayName,
          onlineSession: OnlineSession(
            room: _roomController.text.trim(),
            note: 'Generated for this simulated session.',
          ),
        );
    if (!mounted || booking == null) return;
    Navigator.of(context).pushNamed(AppRoutes.confirmation, arguments: booking);
  }
}
