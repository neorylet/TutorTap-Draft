import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../core/constants/cloudinary_config.dart';
import '../core/theme/app_colors.dart';
import '../models/assignment.dart';
import '../models/classroom_module.dart';
import '../models/course.dart';
import '../models/exam.dart';
import '../models/module_file.dart';
import '../providers/auth_provider.dart';
import '../providers/classroom_provider.dart';
import '../services/cloudinary_service.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/status_badge.dart';
import 'assignment_preview_screen.dart';
import 'create_assignment_screen.dart';
import 'create_exam_screen.dart';
import 'exam_preview_screen.dart';
import 'module_preview_screen.dart';
import 'screen_scaffold.dart';

extension _ClassroomModuleFileAccess on ClassroomModule {
  String get fileUrl => files.isEmpty ? '' : files.first.url;

  String get fileType => files.isEmpty ? '' : files.first.type;
}

class CourseDetailScreen extends StatefulWidget {
  const CourseDetailScreen({super.key, required this.course});

  final Course course;

  @override
  State<CourseDetailScreen> createState() => _CourseDetailScreenState();
}

class _CourseDetailScreenState extends State<CourseDetailScreen> {
  @override
  Widget build(BuildContext context) {
    final String? tutorId = context.select<AuthProvider, String?>(
      (AuthProvider p) => p.currentUser?.uid,
    );
    if (tutorId == null) {
      return const Scaffold(
        body: Center(child: Text('Please sign in to view this course.')),
      );
    }

    final List<ClassroomModule> courseModules = context
        .select<ClassroomProvider, List<ClassroomModule>>(
          (ClassroomProvider p) =>
              p.modules
                  .where((module) => module.courseId == widget.course.id)
                  .toList()
                ..sort((a, b) => a.orderIndex.compareTo(b.orderIndex)),
        );

    final List<Exam> exams = context.select<ClassroomProvider, List<Exam>>(
      (ClassroomProvider p) => p.exams,
    );

    final List<Assignment> assignments = context
        .select<ClassroomProvider, List<Assignment>>(
          (ClassroomProvider p) => p.assignments,
        );

    return ScreenScaffold(
      title: widget.course.title,
      subtitle: widget.course.description,
      actions: <Widget>[
        IconButton(
          icon: const Icon(Icons.delete_outline),
          onPressed: () => _showDeleteCourseDialog(context, widget.course.id),
        ),
      ],
      body: courseModules.isEmpty
          ? const Center(child: Text('No modules yet.'))
          : ListView.builder(
              itemCount: courseModules.length,
              itemBuilder: (context, index) {
                final ClassroomModule module = courseModules[index];
                final bool hasFile = module.fileUrl.isNotEmpty;
                final IconData fileIcon = module.fileType == 'pdf'
                    ? Icons.picture_as_pdf
                    : Icons.slideshow;
                final Exam? attachedExam = exams
                    .where((exam) => exam.moduleId == module.id)
                    .firstOrNull;
                final List<Assignment> moduleAssignments = _moduleAssignments(
                  module.id,
                  assignments,
                );

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => ModulePreviewScreen(
                          module: module,
                          tutorId: tutorId,
                        ),
                      ),
                    ),
                    borderRadius: BorderRadius.circular(16),
                    child: SectionCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Row(
                            children: <Widget>[
                          if (attachedExam != null)
                            InkWell(
                              onTap: () => Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => ExamPreviewScreen(
                                    exam: attachedExam,
                                    tutorId: tutorId,
                                  ),
                                ),
                              ),
                              child: const Icon(Icons.quiz),
                            )
                          else if (hasFile)
                            Icon(fileIcon)
                          else
                            const Icon(Icons.description_outlined),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(module.title),
                                const SizedBox(height: 3),
                                Text(
                                  module.description,
                                  style: Theme.of(context).textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                          Chip(
                            label: Text('Module ${index + 1}'),
                            visualDensity: VisualDensity.compact,
                          ),
                          const SizedBox(width: 8),
                          PopupMenuButton<String>(
                            icon: const Icon(Icons.more_vert),
                            onSelected: (String value) async {
                              if (value == 'delete') {
                                _showDeleteModuleDialog(context, module.id);
                              } else if (value == 'add_assignment') {
                                if (!mounted) return;
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => CreateAssignmentScreen(
                                      tutorId: tutorId,
                                      preselectedCourseId: widget.course.id,
                                      preselectedModuleId: module.id,
                                    ),
                                  ),
                                );
                              } else if (value == 'attach_quiz') {
                                await _showAttachQuizDialog(context, module.id);
                              } else if (value == 'detach_quiz' &&
                                  attachedExam != null) {
                                await _detachQuiz(context, attachedExam.id);
                              }
                            },
                            itemBuilder: (context) => <PopupMenuEntry<String>>[
                              const PopupMenuItem<String>(
                                value: 'add_assignment',
                                child: Row(
                                  children: <Widget>[
                                    Icon(Icons.assignment_outlined),
                                    SizedBox(width: 8),
                                    Text('Add assignment'),
                                  ],
                                ),
                              ),
                              if (attachedExam == null)
                                const PopupMenuItem<String>(
                                  value: 'attach_quiz',
                                  child: Row(
                                    children: <Widget>[
                                      Icon(Icons.quiz_outlined),
                                      SizedBox(width: 8),
                                      Text('Attach quiz'),
                                    ],
                                  ),
                                )
                              else
                                PopupMenuItem<String>(
                                  value: 'detach_quiz',
                                  child: Row(
                                    children: <Widget>[
                                      const Icon(Icons.quiz),
                                      const SizedBox(width: 8),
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
                          ),
                          for (final Assignment assignment
                              in moduleAssignments)
                            _ModuleAssignmentTile(
                              assignment: assignment,
                              tutorId: tutorId,
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showAddModuleDialog(
          context,
          tutorId,
          widget.course.id,
          courseModules.length,
        ),
        child: const Icon(Icons.add),
      ),
    );
  }

  /// Fan-out writes one doc per student, so the same title appears once
  /// per recipient; collapse to one row per title for the module card.
  List<Assignment> _moduleAssignments(
    String moduleId,
    List<Assignment> all,
  ) {
    final Set<String> seenTitles = <String>{};
    return all
        .where(
          (Assignment a) =>
              a.moduleId == moduleId && a.courseId == widget.course.id,
        )
        .where((Assignment a) => seenTitles.add(a.title))
        .toList()
      ..sort((Assignment a, Assignment b) => a.dueDate.compareTo(b.dueDate));
  }

  Future<void> _showAddModuleDialog(
    BuildContext context,
    String tutorId,
    String courseId,
    int nextOrderIndex,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => _AddModuleDialog(
        tutorId: tutorId,
        courseId: courseId,
        orderIndex: nextOrderIndex,
      ),
    );
  }

  Future<void> _showDeleteCourseDialog(
    BuildContext context,
    String courseId,
  ) async {
    final ClassroomProvider classroomProvider = context
        .read<ClassroomProvider>();
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState scaffoldMessenger = ScaffoldMessenger.of(
      context,
    );

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => ConfirmDialog(
        title: 'Delete Course',
        message: 'This will delete the course and all its modules. This action cannot be undone.',
        confirmLabel: 'Delete',
        requiredText: widget.course.title,
      ),
    );

    if (confirmed != true) return;

    navigator.pop();

    if (!mounted) return;

    final bool success = await classroomProvider.deleteCourse(
      courseId: courseId,
    );

    if (!mounted) return;

    if (!success) {
      final String? error = classroomProvider.error;
      if (error != null) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text('Failed to delete course: $error')),
        );
      }
    }
  }

  Future<void> _showDeleteModuleDialog(
    BuildContext context,
    String moduleId,
  ) async {
    final ClassroomProvider classroomProvider = context
        .read<ClassroomProvider>();
    final ScaffoldMessengerState scaffoldMessenger = ScaffoldMessenger.of(
      context,
    );

    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => const ConfirmDialog(
        title: 'Delete Module',
        message: 'This module will be deleted. This action cannot be undone.',
        confirmLabel: 'Delete',
      ),
    );

    if (confirmed != true) return;
    if (!mounted) return;

    final bool success = await classroomProvider.deleteModule(
      moduleId: moduleId,
    );

    if (!mounted) return;

    if (!success) {
      final String? error = classroomProvider.error;
      if (error != null) {
        scaffoldMessenger.showSnackBar(
          SnackBar(content: Text('Failed to delete module: $error')),
        );
      }
    }
  }

  Future<void> _showAttachQuizDialog(
    BuildContext context,
    String moduleId,
  ) async {
    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final NavigatorState navigator = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final List<Exam> unattachedExams = provider.exams
        .where((exam) => exam.moduleId == null)
        .toList();

    final String? choice = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Attach Quiz'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            ListTile(
              title: const Text('Create new quiz'),
              leading: const Icon(Icons.add),
              onTap: () => Navigator.of(dialogContext).pop('create'),
            ),
            const Divider(),
            const Text('Or attach existing:'),
            const SizedBox(height: 8),
            if (unattachedExams.isEmpty)
              const Text('No unattached quizzes available.')
            else
              ...unattachedExams.map(
                (Exam exam) => ListTile(
                  title: Text(exam.title),
                  subtitle: Text('${exam.questions.length} questions'),
                  onTap: () => Navigator.of(dialogContext).pop(exam.id),
                ),
              ),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (choice == null) return;
    if (!mounted) return;

    if (choice == 'create') {
      if (!mounted) return;
      navigator.push(
        MaterialPageRoute<void>(
          builder: (_) => CreateExamScreen(
            tutorId: widget.course.tutorId,
            moduleId: moduleId,
          ),
        ),
      );
    } else {
      final bool success = await provider.attachExamToModule(
        examId: choice,
        moduleId: moduleId,
      );
      if (!mounted) return;

      if (!success) {
        if (mounted) {
          messenger.showSnackBar(
            SnackBar(content: Text('Failed to attach quiz: ${provider.error}')),
          );
        }
      }
    }
  }

  Future<void> _detachQuiz(BuildContext context, String examId) async {
    final ClassroomProvider provider = context.read<ClassroomProvider>();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool success = await provider.detachExam(examId: examId);
    if (!mounted) return;

    if (!success) {
      if (mounted) {
        messenger.showSnackBar(
          SnackBar(content: Text('Failed to detach quiz: ${provider.error}')),
        );
      }
    }
  }
}

class _AddModuleDialog extends StatefulWidget {
  const _AddModuleDialog({
    required this.tutorId,
    required this.courseId,
    required this.orderIndex,
  });

  final String tutorId;
  final String courseId;
  final int orderIndex;

  @override
  State<_AddModuleDialog> createState() => _AddModuleDialogState();
}

class _AddModuleDialogState extends State<_AddModuleDialog> {
  late final TextEditingController _titleController;
  late final TextEditingController _descriptionController;
  String? _pickedFilePath;
  String? _pickedFileName;
  String? _fileSizeError;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController();
    _descriptionController = TextEditingController();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickFile() async {
    final PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'ppt', 'pptx'],
    );

    if (file == null || file.path == null) return;

    final String filePath = file.path!;
    final File fileObj = File(filePath);
    final int fileSize = await fileObj.length();

    if (fileSize > CloudinaryConfig.maxFileSizeBytes) {
      setState(() {
        _fileSizeError = 'File exceeds 20MB limit';
        _pickedFilePath = null;
        _pickedFileName = null;
      });
    } else {
      setState(() {
        _fileSizeError = null;
        _pickedFilePath = filePath;
        _pickedFileName = file.name;
      });
    }
  }

  void _clearFile() {
    setState(() {
      _pickedFilePath = null;
      _pickedFileName = null;
      _fileSizeError = null;
    });
  }

  Future<void> _handleAdd() async {
    final ClassroomProvider classroomProvider = context
        .read<ClassroomProvider>();
    final String title = _titleController.text.trim();
    final String description = _descriptionController.text.trim();

    if (title.isEmpty) {
      setState(() {
        _fileSizeError = 'Title is required';
      });
      return;
    }

    String fileUrl = '';
    String fileType = '';

    if (_pickedFilePath != null) {
      final String extension = _pickedFileName!.split('.').last.toLowerCase();
      fileType = extension;

      final CloudinaryUploadResult? uploadResult = await classroomProvider
          .uploadFile(
            filePath: _pickedFilePath!,
            purpose: UploadPurpose.module,
            ownerId: widget.tutorId,
            fileName: _pickedFileName,
          );

      if (!mounted) return;

      if (uploadResult == null) {
        setState(() {
          _fileSizeError = classroomProvider.error ?? 'Upload failed';
        });
        return;
      }

      fileUrl = uploadResult.secureUrl;
    }

    await classroomProvider.createModuleInCourse(
      tutorId: widget.tutorId,
      courseId: widget.courseId,
      title: title,
      description: description,
      files: fileUrl.isEmpty
          ? const <ModuleFile>[]
          : <ModuleFile>[
              ModuleFile(
                url: fileUrl,
                type: fileType,
                name: _pickedFileName ?? '',
              ),
            ],
      orderIndex: widget.orderIndex,
    );

    if (!mounted) return;

    Navigator.of(context).pop();
  }

  Future<void> _retryUpload() async {
    final ClassroomProvider classroomProvider = context
        .read<ClassroomProvider>();
    final CloudinaryUploadResult? result = await classroomProvider
        .retryPendingUpload();

    if (!mounted) return;

    if (result != null) {
      setState(() {
        _fileSizeError = null;
      });
      await _handleAdd();
    }
  }

  @override
  Widget build(BuildContext context) {
    final bool isUploading = context.select<ClassroomProvider, bool>(
      (ClassroomProvider p) => p.isUploading,
    );
    final PendingUpload? pendingUpload = context
        .select<ClassroomProvider, PendingUpload?>(
          (ClassroomProvider p) => p.pendingUpload,
        );

    final bool hasPendingError = pendingUpload?.error != null;

    return AlertDialog(
      title: const Text('Add Module'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _titleController,
            decoration: const InputDecoration(labelText: 'Title'),
          ),
          TextField(
            controller: _descriptionController,
            decoration: const InputDecoration(labelText: 'Description'),
          ),
          const SizedBox(height: 12),
          if (_pickedFileName != null) ...<Widget>[
            Row(
              children: <Widget>[
                const Icon(Icons.attach_file, size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _pickedFileName!,
                    style: Theme.of(context).textTheme.bodySmall,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, size: 20),
                  onPressed: _clearFile,
                ),
              ],
            ),
          ] else
            OutlinedButton.icon(
              onPressed: _pickFile,
              icon: const Icon(Icons.attach_file),
              label: const Text('Attach file'),
            ),
          if (_fileSizeError != null || hasPendingError) ...<Widget>[
            const SizedBox(height: 8),
            Text(
              _fileSizeError ?? pendingUpload!.error!,
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: Theme.of(context).colorScheme.error),
            ),
            if (hasPendingError)
              TextButton(onPressed: _retryUpload, child: const Text('Retry')),
          ],
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () {
            if (hasPendingError) {
              context.read<ClassroomProvider>().discardPendingUpload();
            }
            Navigator.of(context).pop();
          },
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: isUploading ? null : _handleAdd,
          child: isUploading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Add'),
        ),
      ],
    );
  }
}

class _ModuleAssignmentTile extends StatefulWidget {
  const _ModuleAssignmentTile({
    required this.assignment,
    required this.tutorId,
  });

  final Assignment assignment;
  final String tutorId;

  @override
  State<_ModuleAssignmentTile> createState() => _ModuleAssignmentTileState();
}

class _ModuleAssignmentTileState extends State<_ModuleAssignmentTile> {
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
                a.title == widget.assignment.title,
          )
          .toList(growable: false);
    });
  }

  Assignment? _copyFor(String uid) {
    for (final Assignment copy in _copies) {
      if (copy.studentId == uid) return copy;
    }
    return null;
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
        if (_expanded) _buildChecklist(text),
      ],
    );
  }

  Widget _buildChecklist(TextTheme text) {
    if (_loading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 8),
        child: Center(
          child: SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
        ),
      );
    }
    if (_students.isEmpty) {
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
          for (final ({String uid, String name}) student in _students)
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
        ],
      ),
    );
  }
}
