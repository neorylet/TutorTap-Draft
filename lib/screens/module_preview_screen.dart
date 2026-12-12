import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import '../core/theme/app_colors.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/utils/module_file_icon.dart';
import '../core/utils/pluralize.dart';
import '../models/assignment.dart';
import '../models/classroom_module.dart';
import '../models/exam.dart';
import '../models/module_file.dart';
import '../providers/classroom_provider.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/pill_button.dart';
import '../widgets/status_badge.dart';
import 'assignment_preview_screen.dart';
import 'create_assignment_screen.dart';
import 'document_view_screen.dart';
import 'exam_preview_screen.dart';
import 'screen_scaffold.dart';

class ModulePreviewScreen extends StatelessWidget {
  const ModulePreviewScreen({
    super.key,
    required this.module,
    required this.tutorId,
  });

  final ClassroomModule module;
  final String tutorId;

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: module.title,
      showBack: true,
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.edit_outlined),
          tooltip: 'Edit module',
          onPressed: () => _showEditModuleDialog(context, module, tutorId),
        ),
        PopupMenuButton<String>(
          icon: const Icon(Icons.more_vert),
          onSelected: (String value) async {
            if (value == 'delete') {
              await _showDeleteModuleDialog(context, module, tutorId);
            } else if (value == 'attach_quiz') {
              await _showAttachQuizDialog(context, module.id, tutorId);
            } else if (value == 'detach_quiz') {
              await _detachQuiz(context, module.id, tutorId);
            }
          },
          itemBuilder: (context) => <PopupMenuEntry<String>>[
            const PopupMenuItem<String>(
              value: 'attach_quiz',
              child: Row(
                children: <Widget>[
                  Icon(Icons.quiz_outlined),
                  SizedBox(width: 8),
                  Text('Attach quiz'),
                ],
              ),
            ),
            const PopupMenuItem<String>(
              value: 'detach_quiz',
              child: Row(
                children: <Widget>[
                  Icon(Icons.quiz_outlined),
                  SizedBox(width: 8),
                  Text('Detach quiz'),
                ],
              ),
            ),
            const PopupMenuItem<String>(
              value: 'delete',
              child: Row(
                children: <Widget>[
                  Icon(Icons.delete_outline),
                  SizedBox(width: 8),
                  Text('Delete'),
                ],
              ),
            ),
          ],
        ),
      ],
      body: Consumer<ClassroomProvider>(
        builder: (context, provider, child) {
          final ClassroomModule live = provider.modules.firstWhere(
            (ClassroomModule m) => m.id == module.id,
            orElse: () => module,
          );
          final Exam? attachedExam = provider.exams
              .where((e) => e.moduleId == live.id)
              .firstOrNull;
          // Fan-out writes one doc per student; collapse copies of the
          // same assignment title into a single row.
          final List<Assignment> moduleAssignments = <Assignment>[];
          final Set<String> seenTitles = <String>{};
          for (final Assignment assignment in provider.assignments.where(
            (Assignment a) => a.moduleId == live.id,
          )) {
            if (seenTitles.add(assignment.title)) {
              moduleAssignments.add(assignment);
            }
          }

          return ListView(
            padding: const EdgeInsets.all(16),
            children: <Widget>[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Description',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(live.description),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Documents',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      if (live.files.isEmpty)
                        const Text(
                          'No documents attached',
                          style: TextStyle(color: AppColors.muted),
                        )
                      else
                        ...live.files.map(
                          (ModuleFile file) => ListTile(
                            contentPadding: EdgeInsets.zero,
                            leading: Icon(iconForModuleFile(file.type)),
                            title: Text(
                              file.name,
                              overflow: TextOverflow.ellipsis,
                            ),
                            subtitle: Text(file.type.toUpperCase()),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => DocumentViewScreen(file: file),
                              ),
                            ),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: <Widget>[
                                IconButton(
                                  icon: const Icon(Icons.visibility_outlined),
                                  tooltip: 'Preview',
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) =>
                                          DocumentViewScreen(file: file),
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(Icons.delete_outline),
                                  tooltip: 'Remove document',
                                  onPressed: () =>
                                      _removeFile(context, live, file),
                                ),
                              ],
                            ),
                          ),
                        ),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        onPressed:
                            live.files.length >=
                                ClassroomProvider.maxModuleFiles
                            ? null
                            : () => _addDocuments(context, live, tutorId),
                        icon: const Icon(Icons.add),
                        label: const Text('Add documents'),
                      ),
                      if (live.files.length >= ClassroomProvider.maxModuleFiles)
                        Text(
                          'Maximum ${ClassroomProvider.maxModuleFiles} documents per module',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: AppColors.muted),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Quiz',
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                      const SizedBox(height: 8),
                      if (attachedExam != null) ...<Widget>[
                        Text(
                          '${attachedExam.title} \u00B7 ${attachedExam.questions.length} ${pluralize(attachedExam.questions.length, 'question')}',
                        ),
                        if (attachedExam.dueDate != null)
                          Text(
                            'Due ${DateFormat('d MMM, h:mm a').format(attachedExam.dueDate!)}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            FilledButton.icon(
                              onPressed: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ExamPreviewScreen(
                                    exam: attachedExam,
                                    tutorId: tutorId,
                                  ),
                                ),
                              ),
                              icon: const Icon(Icons.visibility),
                              label: const Text('View quiz'),
                            ),
                            const SizedBox(width: 8),
                            TextButton(
                              onPressed: () =>
                                  _detachQuiz(context, live.id, tutorId),
                              child: const Text('Detach'),
                            ),
                          ],
                        ),
                      ] else ...<Widget>[
                        const Text(
                          'No quiz attached',
                          style: TextStyle(color: AppColors.muted),
                        ),
                        const SizedBox(height: 12),
                        PillButton(
                          label: 'Attach quiz',
                          icon: Icons.add,
                          variant: PillButtonVariant.secondary,
                          expanded: false,
                          onPressed: () =>
                              _showAttachQuizDialog(context, live.id, tutorId),
                        ),
                      ],                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SectionCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Assignments',
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                    const SizedBox(height: 8),
                    if (moduleAssignments.isEmpty)
                      const Text(
                        'No assignments attached',
                        style: TextStyle(color: AppColors.muted),
                      )
                    else
                      for (int i = 0; i < moduleAssignments.length; i++) ...<Widget>[
                        if (i > 0)
                          const Divider(height: 1, color: AppColors.border),
                        _ModuleAssignmentRow(
                          assignment: moduleAssignments[i],
                          tutorId: tutorId,
                        ),
                      ],
                    const SizedBox(height: 12),
                    PillButton(
                      label: 'Add assignment',
                      icon: Icons.add,
                      variant: PillButtonVariant.secondary,
                      onPressed: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => CreateAssignmentScreen(
                            tutorId: tutorId,
                            preselectedCourseId: live.courseId,
                            preselectedModuleId: live.id,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Future<void> _addDocuments(
    BuildContext context,
    ClassroomModule module,
    String tutorId,
  ) async {
    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final List<PlatformFile> picked = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'ppt', 'pptx', 'doc', 'docx'],
      dialogTitle: 'Select documents',
    );
    if (picked.isEmpty) return;

    final int room = ClassroomProvider.maxModuleFiles - module.files.length;
    if (picked.length > room) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Only $room more document(s) fit in this module'),
        ),
      );
      return;
    }

    final List<ModuleFile> uploaded = await provider.uploadModuleDocuments(
      tutorId: tutorId,
      picked: picked,
      onReject: (String message) async {
        messenger.showSnackBar(SnackBar(content: Text(message)));
      },
    );
    if (uploaded.isEmpty) return;

    final bool ok = await provider.appendModuleFiles(module, uploaded);
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not save documents')),
      );
    }
  }

  Future<void> _removeFile(
    BuildContext context,
    ClassroomModule module,
    ModuleFile file,
  ) async {
    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => ConfirmDialog(
        title: 'Remove document',
        message: 'Remove "${file.name}" from this module?',
        confirmLabel: 'Remove',
      ),
    );
    if (confirmed != true) return;

    final bool ok = await provider.removeModuleFile(module, file);
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(content: Text(provider.error ?? 'Could not remove document')),
      );
      return;
    }
    messenger.showSnackBar(
      const SnackBar(content: Text('Removed from this module')),
    );
  }

  Future<void> _showEditModuleDialog(
    BuildContext context,
    ClassroomModule module,
    String tutorId,
  ) async {
    final TextEditingController titleController = TextEditingController(
      text: module.title,
    );
    final TextEditingController descriptionController = TextEditingController(
      text: module.description,
    );

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Edit Module'),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextField(
                controller: titleController,
                decoration: const InputDecoration(labelText: 'Title'),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: descriptionController,
                decoration: const InputDecoration(labelText: 'Description'),
                maxLines: 3,
              ),
            ],
          ),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Save'),
          ),
        ],
      ),
    );

    if (confirmed != true || !context.mounted) return;

    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final bool success = await provider.updateModule(
      module.copyWith(
        title: titleController.text.trim(),
        description: descriptionController.text.trim(),
      ),
    );

    if (!context.mounted) return;

    if (!success) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to update module: ${provider.error}')),
        );
      }
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _showDeleteModuleDialog(
    BuildContext context,
    ClassroomModule module,
    String tutorId,
  ) async {
    final ClassroomProvider classroomProvider = context
        .read<ClassroomProvider>();
    // ignore: use_build_context_synchronously
    final ScaffoldMessengerState scaffoldMessenger = ScaffoldMessenger.of(
      context,
    );

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDialog(
        title: 'Delete Module',
        message: 'Delete "${module.title}"? This action cannot be undone.',
        confirmLabel: 'Delete',
      ),
    );

    if (confirmed != true) return;
    if (!context.mounted) return;

    final bool success = await classroomProvider.deleteModule(
      moduleId: module.id,
    );

    if (!context.mounted) return;

    if (!success) {
      final String? error = classroomProvider.error;
      if (error != null) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text('Failed to delete module: $error')),
        );
      }
    } else {
      Navigator.of(context).pop();
    }
  }

  Future<void> _showAttachQuizDialog(
    BuildContext context,
    String moduleId,
    String tutorId,
  ) async {
    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final List<Exam> availableExams = provider.exams
        .where((e) => e.moduleId == null)
        .toList();

    if (availableExams.isEmpty) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No available quizzes to attach.')),
        );
      }
      return;
    }

    final String? selectedExamId = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Select Quiz'),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: availableExams.length,
            itemBuilder: (context, index) {
              final Exam exam = availableExams[index];
              return ListTile(
                title: Text(
                  '${exam.title} \u00B7 ${exam.questions.length} ${pluralize(exam.questions.length, 'question')}',
                ),
                onTap: () => Navigator.of(dialogContext).pop(exam.id),
              );
            },
          ),
        ),
      ),
    );

    if (selectedExamId == null || !context.mounted) return;

    final bool success = await provider.attachExamToModule(
      examId: selectedExamId,
      moduleId: moduleId,
    );

    if (!context.mounted) return;

    if (!success) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to attach: ${provider.error}')),
        );
      }
    }
  }

  Future<void> _detachQuiz(
    BuildContext context,
    String moduleId,
    String tutorId,
  ) async {
    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final Exam? attachedExam = provider.exams
        .where((e) => e.moduleId == moduleId)
        .firstOrNull;

    if (attachedExam == null) return;

    final bool success = await provider.detachExam(examId: attachedExam.id);

    if (!context.mounted) return;

    if (!success) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to detach: ${provider.error}')),
        );
      }
    }
  }
}

class _ModuleAssignmentRow extends StatelessWidget {
  const _ModuleAssignmentRow({
    required this.assignment,
    required this.tutorId,
  });

  final Assignment assignment;
  final String tutorId;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => AssignmentPreviewScreen(
            assignment: assignment,
            tutorId: tutorId,
          ),
        ),
      ),
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              assignment.title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: text.titleMedium?.copyWith(color: AppColors.ink),
            ),
            const SizedBox(height: 4),
            Row(
              children: <Widget>[
                Text(
                  'Due ${DateFormat('d MMM').format(assignment.dueDate)}',
                  style: text.bodySmall?.copyWith(color: AppColors.muted),
                ),
                const SizedBox(width: 8),
                StatusBadge.fromStatus(assignment.status.value),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
