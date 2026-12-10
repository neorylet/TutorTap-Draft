import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/theme/app_colors.dart';
import '../models/assignment.dart';
import '../providers/classroom_provider.dart';
import '../routing/app_routes.dart';
import '../widgets/status_badge.dart';
import '../screens/assignment_preview_screen.dart';

class ModuleAssignmentChecklist extends StatefulWidget {
  const ModuleAssignmentChecklist({
    super.key,
    required this.assignment,
    required this.tutorId,
  });

  final Assignment assignment;
  final String tutorId;

  @override
  State<ModuleAssignmentChecklist> createState() =>
      _ModuleAssignmentChecklistState();
}

class _ModuleAssignmentChecklistState
    extends State<ModuleAssignmentChecklist> {
  bool _expanded = false;
  bool _loading = false;
  bool _loaded = false;
  List<({String uid, String name})> _students = <({String uid, String name})>[];
  List<Assignment> _copies = <Assignment>[];

  Future<void> _toggle() async {
    setState(() => _expanded = !_expanded);
    if (!_expanded || _loaded || _loading) return;
    setState(() => _loading = true);
    final ClassroomProvider classroom = context.read<ClassroomProvider>();
    final List<({String uid, String name})> students =
        await classroom.fetchStudentsForTutor(widget.tutorId);
    final List<Assignment> all =
        await classroom.fetchAssignmentsForTutor(widget.tutorId);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _loaded = true;
      _students = students;
      _copies = all
          .where(
            (Assignment a) =>
                a.courseId == widget.assignment.courseId &&
                a.moduleId == widget.assignment.moduleId &&
                a.title == widget.assignment.title,
          )
          .toList(growable: false);
    });
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Assignment assignment = widget.assignment;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        InkWell(
          onTap: _toggle,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: <Widget>[
                const Icon(
                  Icons.assignment_outlined,
                  size: 18,
                  color: AppColors.inkSoft,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        assignment.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: text.bodyMedium?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: AppColors.ink,
                        ),
                      ),
                      Text(
                        'Due ${DateFormat('d MMM').format(assignment.dueDate)}',
                        style: text.bodySmall?.copyWith(color: AppColors.muted),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(
                    Icons.open_in_new,
                    size: 16,
                    color: AppColors.faint,
                  ),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => AssignmentPreviewScreen(
                        assignment: assignment,
                        tutorId: widget.tutorId,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  _expanded ? Icons.expand_less : Icons.expand_more,
                  size: 18,
                  color: AppColors.faint,
                ),
              ],
            ),
          ),
        ),
        if (_expanded)
          _loading
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                )
              : AssignmentChecklistBody(students: _students, copies: _copies),
      ],
    );
  }
}

class AssignmentChecklistBody extends StatelessWidget {
  const AssignmentChecklistBody({
    super.key,
    required this.students,
    required this.copies,
  });

  final List<({String uid, String name})> students;
  final List<Assignment> copies;

  Assignment? _copyFor(String uid) {
    for (final Assignment copy in copies) {
      if (copy.studentId == uid) return copy;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    if (students.isEmpty) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: Text(
          'No students yet.',
          style: text.bodySmall?.copyWith(color: AppColors.muted),
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 28),
      child: Column(
        children: <Widget>[
          for (final ({String uid, String name}) student in students)
            _StudentAssignmentRow(
              name: student.name,
              copy: _copyFor(student.uid),
            ),
        ],
      ),
    );
  }
}

class _StudentAssignmentRow extends StatelessWidget {
  const _StudentAssignmentRow({required this.name, required this.copy});

  final String name;
  final Assignment? copy;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Assignment? copy = this.copy;
    if (copy == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                name,
                style: text.bodySmall?.copyWith(color: AppColors.ink),
              ),
            ),
            Text(
              'Not assigned',
              style: text.bodySmall?.copyWith(color: AppColors.muted),
            ),
          ],
        ),
      );
    }
    final String gradeLabel = copy.grade == null
        ? ''
        : ' · ${copy.grade! % 1 == 0 ? copy.grade!.toInt() : copy.grade}'
              '/${copy.maxScore % 1 == 0 ? copy.maxScore.toInt() : copy.maxScore}';
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => Navigator.of(context).pushNamed(
        AppRoutes.grading,
        arguments: copy,
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Text(
                name,
                style: text.bodySmall?.copyWith(color: AppColors.ink),
              ),
            ),
            if (copy.status == AssignmentStatus.graded)
              Text(
                gradeLabel.trim(),
                style: text.bodySmall?.copyWith(
                  color: AppColors.forest,
                  fontWeight: FontWeight.w600,
                ),
              ),
            const SizedBox(width: 8),
            StatusBadge.fromStatus(copy.status.value),
            const SizedBox(width: 6),
            const Icon(Icons.chevron_right, size: 16, color: AppColors.faint),
          ],
        ),
      ),
    );
  }
}
