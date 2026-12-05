import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import '../core/constants/cloudinary_config.dart';
import '../core/theme/app_colors.dart';
import '../models/tutor_profile.dart';

class TutorCard extends StatefulWidget {
  const TutorCard({
    super.key,
    required this.tutor,
    this.grid = false,
    this.compact = false,
    this.onTap,
  });

  final TutorProfile tutor;
  final bool grid;
  final bool compact;
  final VoidCallback? onTap;

  @override
  State<TutorCard> createState() => _TutorCardState();
}

class _TutorCardState extends State<TutorCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final TutorProfile tutor = widget.tutor;
    final TextTheme text = Theme.of(context).textTheme;
    final String primarySubject =
        tutor.subjects.isNotEmpty ? tutor.subjects.first : 'Tutor';
    final String meta = <String>[
      primarySubject,
      if (tutor.experienceYears > 0) '${tutor.experienceYears} yrs',
    ].join(' · ');

    final Widget avatar = Hero(
      tag: 'tutor-avatar-${tutor.uid}',
      child: Container(
        width: widget.compact ? 30 : 38,
        height: widget.compact ? 30 : 38,
        decoration: BoxDecoration(
          color: AppColors.cardAlt,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: AppColors.borderSoft),
        ),
        clipBehavior: Clip.antiAlias,
        alignment: Alignment.center,
        child: tutor.avatarUrl == null || tutor.avatarUrl!.isEmpty
            ? Text(
                tutor.initials,
                style: text.labelMedium?.copyWith(
                  color: AppColors.inkSoft,
                  fontWeight: FontWeight.w600,
                ),
              )
            : CachedNetworkImage(
                imageUrl: CloudinaryConfig.avatarUrl(tutor.avatarUrl!),
                width: widget.compact ? 30 : 38,
                height: widget.compact ? 30 : 38,
                fit: BoxFit.cover,
                placeholder: (BuildContext context, String url) => Text(
                  tutor.initials,
                  style: text.labelSmall?.copyWith(color: AppColors.inkSoft),
                ),
                errorWidget:
                    (BuildContext context, String url, Object error) => Text(
                      tutor.initials,
                      style:
                          text.labelSmall?.copyWith(color: AppColors.inkSoft),
                    ),
              ),
      ),
    );

    if (widget.compact) {
      return GestureDetector(
        onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
        onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
        onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
        onTap: widget.onTap,
        behavior: HitTestBehavior.opaque,
        child: AnimatedScale(
          scale: _pressed ? 0.985 : 1.0,
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.card,
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                avatar,
                const SizedBox(height: 10),
                Text(
                  tutor.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodyMedium?.copyWith(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.ink,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$primarySubject · ${tutor.rating.toStringAsFixed(1)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall?.copyWith(
                    fontSize: 11,
                    color: AppColors.muted,
                  ),
                ),
                const Spacer(),
                Text(
                  '₱${tutor.hourlyRate.toStringAsFixed(0)}/hr',
                  style: text.bodySmall?.copyWith(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.forest,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final Widget topRow = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        avatar,
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Flexible(
                    child: Text(
                      tutor.displayName,
                      overflow: TextOverflow.ellipsis,
                      style: text.bodyMedium?.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.ink,
                      ),
                    ),
                  ),
                  if (tutor.verificationStatus ==
                      VerificationStatus.verified) ...<Widget>[
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.verified_rounded,
                      size: 14,
                      color: AppColors.forest,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                meta,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: text.bodySmall?.copyWith(
                  fontSize: 10,
                  color: AppColors.muted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              '₱${tutor.hourlyRate.toStringAsFixed(0)}',
              style: text.bodyMedium?.copyWith(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: AppColors.forest,
              ),
            ),
            Text(
              'per hour',
              style: text.bodySmall?.copyWith(
                fontSize: 8.5,
                color: AppColors.faint,
              ),
            ),
          ],
        ),
      ],
    );

    final Widget subjectRow = Wrap(
      spacing: 6,
      runSpacing: 6,
      children: tutor.subjects
          .map((String subject) {
            final SubjectTint tint = AppColors.subjectTint(subject);
            return Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
              decoration: BoxDecoration(
                color: tint.bg,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                subject,
                style: text.labelSmall?.copyWith(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: tint.fg,
                ),
              ),
            );
          })
          .toList(growable: false),
    );

    final Widget bottomRow = Row(
      children: <Widget>[
        const Icon(Icons.star_rounded, size: 13, color: AppColors.ochre),
        const SizedBox(width: 3),
        Text(
          tutor.rating.toStringAsFixed(1),
          style: text.bodySmall?.copyWith(
            fontSize: 10.5,
            fontWeight: FontWeight.w600,
            color: AppColors.ink,
          ),
        ),
        Text(
          ' (${tutor.ratingCount})',
          style: text.bodySmall?.copyWith(
            fontSize: 10.5,
            color: AppColors.muted,
          ),
        ),
        const Spacer(),
        Container(
          width: 5,
          height: 5,
          decoration: const BoxDecoration(
            color: AppColors.forest,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 5),
        Text(
          'Available',
          style: text.bodySmall?.copyWith(
            fontSize: 10.5,
            color: AppColors.muted,
          ),
        ),
      ],
    );

    final Widget card = AnimatedScale(
      scale: _pressed ? 0.985 : 1.0,
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: AppColors.card,
          border: Border.all(color: AppColors.border),
          borderRadius: BorderRadius.circular(16),
        ),
        child: widget.grid
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  topRow,
                  if (tutor.subjects.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    subjectRow,
                  ],
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  bottomRow,
                ],
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  topRow,
                  if (tutor.subjects.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 10),
                    subjectRow,
                  ],
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 10),
                  bottomRow,
                ],
              ),
      ),
    );

    return GestureDetector(
      onTapDown: widget.onTap == null ? null : (_) => _setPressed(true),
      onTapCancel: widget.onTap == null ? null : () => _setPressed(false),
      onTapUp: widget.onTap == null ? null : (_) => _setPressed(false),
      onTap: widget.onTap,
      behavior: HitTestBehavior.opaque,
      child: card,
    );
  }
}
