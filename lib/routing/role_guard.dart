import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/app_user.dart';
import '../providers/auth_provider.dart';
import '../screens/screen_scaffold.dart';
import '../widgets/pill_button.dart';

/// Wraps a route builder's child so tutor-only screens render a calm
/// not-available page for anyone whose role is not [UserRole.tutor].
Widget roleGuard(
  BuildContext context,
  Widget child, {
  bool tutorOnly = true,
}) {
  if (!tutorOnly) return child;
  final UserRole? role = context.select<AuthProvider, UserRole?>(
    (AuthProvider provider) => provider.role,
  );
  if (role == UserRole.tutor) return child;
  return Scaffold(
    backgroundColor: AppColors.page,
    body: Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const EmptyHint(
              title: 'Not available for your account',
              message: 'This area is for tutor accounts.',
            ),
            PillButton(
              label: 'Back',
              onPressed: () => Navigator.of(context).maybePop(),
            ),
          ],
        ),
      ),
    ),
  );
}
