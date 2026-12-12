import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/module_file.dart';
import '../models/verification_request.dart';
import '../providers/auth_provider.dart';
import '../services/firestore_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/pill_button.dart';
import '../widgets/status_badge.dart';
import 'document_view_screen.dart';
import 'screen_scaffold.dart';

class AdminReviewScreen extends StatefulWidget {
  const AdminReviewScreen({super.key});

  @override
  State<AdminReviewScreen> createState() => _AdminReviewScreenState();
}

class _AdminReviewScreenState extends State<AdminReviewScreen> {
  bool _initialized = false;
  late Stream<List<VerificationRequest>> _stream;
  final Set<String> _busy = <String>{};

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;
    _stream = context.read<FirestoreService>().watchPendingVerificationRequests();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ScreenScaffold(
      title: 'Verification queue',
      showBack: false,
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.logout),
          tooltip: 'Sign out',
          onPressed: () => context.read<AuthProvider>().signOut(),
        ),
      ],
      body: StreamBuilder<List<VerificationRequest>>(
        stream: _stream,
        builder: (BuildContext context, AsyncSnapshot<List<VerificationRequest>> snap) {
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snap.hasError) {
            debugPrint('[ADMIN] verification queue stream failed: ${snap.error}');
            return const EmptyHint(
              center: true,
              icon: Icons.error_outline,
              title: 'Could not load the queue',
              message: 'Check your connection and try again.',
            );
          }
          final List<VerificationRequest> items = snap.data ?? const <VerificationRequest>[];
          if (items.isEmpty) {
            return const EmptyHint(
              title: 'Queue is clear',
              message: 'No tutor applications are waiting for review.',
              subtitle: 'New applications will appear here as soon as a tutor submits one.',
              icon: Icons.verified_outlined,
              center: true,
            );
          }
          return ListView.separated(
            itemCount: items.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (BuildContext context, int index) {
              final VerificationRequest request = items[index];
              final bool busy = _busy.contains(request.uid);
              return SectionCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            request.displayName.isEmpty ? 'Tutor' : request.displayName,
                            style: text.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                          ),
                        ),
                        StatusBadge.fromStatus(request.status),
                      ],
                    ),
                    if (request.subjects.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(request.subjects.join(', '), style: text.bodySmall?.copyWith(color: AppColors.inkSoft)),
                    ],
                    if (request.headline.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 6),
                      Text(request.headline, maxLines: 2, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: AppColors.muted)),
                    ],
                    const SizedBox(height: 6),
                    Text('Email: ${request.recipientEmail}', style: text.bodySmall?.copyWith(color: AppColors.muted)),
                    const SizedBox(height: 4),
                    Text('Rate: €${request.hourlyRate.toStringAsFixed(request.hourlyRate % 1 == 0 ? 0 : 2)}/hr', style: text.bodySmall?.copyWith(color: AppColors.muted)),
                    if (request.bio.isNotEmpty) ...<Widget>[
                      const SizedBox(height: 8),
                      Text(request.bio, maxLines: 4, overflow: TextOverflow.ellipsis, style: text.bodySmall?.copyWith(color: AppColors.inkSoft)),
                    ],
                    const SizedBox(height: 10),
                    _IdDocumentStrip(request: request),
                    const SizedBox(height: 12),
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: PillButton(
                            label: busy ? 'Please wait…' : 'Approve',
                            onPressed: busy ? null : () => _review(request, approved: true),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: PillButton(
                            label: busy ? 'Please wait…' : 'Reject',
                            variant: PillButtonVariant.secondary,
                            onPressed: busy ? null : () => _review(request, approved: false),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Future<void> _review(VerificationRequest request, {required bool approved}) async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => ConfirmDialog(
        title: approved ? 'Approve application' : 'Reject application',
        message: approved
            ? 'Approve ${request.displayName.isEmpty ? 'this tutor' : request.displayName}? This will mark their tutor profile as verified.'
            : 'Reject ${request.displayName.isEmpty ? 'this tutor' : request.displayName}? This will mark their tutor profile as rejected.',
        confirmLabel: approved ? 'Approve' : 'Reject',
      ),
    );
    if (confirmed != true || !mounted) return;
    final String? adminUid = context.read<AuthProvider>().currentUser?.uid;
    if (adminUid == null) return;
    setState(() => _busy.add(request.uid));
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    try {
      await context.read<FirestoreService>().reviewVerificationRequest(
            requestId: request.uid,
            tutorUid: request.uid,
            adminUid: adminUid,
            approved: approved,
          );
    } catch (e) {
      debugPrint('[ADMIN] review failed: $e');
      if (mounted) {
        messenger.showSnackBar(SnackBar(content: Text('Review failed: $e')));
      }
    } finally {
      if (mounted) setState(() => _busy.remove(request.uid));
    }
  }
}

class _IdDocumentStrip extends StatelessWidget {
  const _IdDocumentStrip({required this.request});
  final VerificationRequest request;

  bool get _isImage {
    final String type = (request.idDocumentType ?? '').toLowerCase();
    return type == 'jpg' || type == 'jpeg' || type == 'png' || type == 'image';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    if (!request.hasIdDocument) {
      return Row(
        children: <Widget>[
          const Icon(Icons.badge_outlined, size: 16, color: AppColors.muted),
          const SizedBox(width: 8),
          Text('No ID attached', style: text.bodySmall?.copyWith(color: AppColors.muted)),
        ],
      );
    }
    if (_isImage) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text('ID document', style: text.labelMedium?.copyWith(color: AppColors.inkSoft)),
          const SizedBox(height: 6),
          GestureDetector(
            onTap: () {
              showDialog<void>(
                context: context,
                builder: (BuildContext dialogContext) => Dialog(
                  child: InteractiveViewer(
                    child: Image.network(request.idDocumentUrl!, fit: BoxFit.contain),
                  ),
                ),
              );
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: Image.network(
                request.idDocumentUrl!,
                height: 120,
                width: double.infinity,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => Container(
                  height: 120,
                  color: AppColors.cardAlt,
                  alignment: Alignment.center,
                  child: const Icon(Icons.broken_image_outlined, color: AppColors.muted),
                ),
              ),
            ),
          ),
        ],
      );
    }
    return InkWell(
      onTap: () {
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DocumentViewScreen(
              file: ModuleFile(
                url: request.idDocumentUrl!,
                type: 'pdf',
                name: 'ID document',
              ),
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.cardAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.border),
        ),
        child: Row(
          children: <Widget>[
            const Icon(Icons.picture_as_pdf_outlined, color: AppColors.forest),
            const SizedBox(width: 10),
            Expanded(
              child: Text('ID document (PDF)', style: text.bodySmall?.copyWith(color: AppColors.ink)),
            ),
            const Icon(Icons.open_in_new, size: 16, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
