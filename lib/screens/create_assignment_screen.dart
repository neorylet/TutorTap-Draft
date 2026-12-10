import 'dart:io';

import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:provider/provider.dart';

import 'package:intl/intl.dart';

import '../core/constants/cloudinary_config.dart';
import '../core/theme/app_colors.dart';
import '../models/assignment.dart';
import '../models/booking.dart';
import '../providers/auth_provider.dart';
import '../providers/booking_provider.dart';
import '../providers/classroom_provider.dart';
import '../services/cloudinary_service.dart';
import '../widgets/app_form_field.dart';
import '../widgets/course_module_picker.dart';
import '../widgets/due_date_tile.dart';
import 'screen_scaffold.dart';

class CreateAssignmentScreen extends StatefulWidget {
  const CreateAssignmentScreen({
    super.key,
    required this.tutorId,
    this.existingAssignment,
    this.groupIds,
    this.preselectedCourseId,
    this.preselectedModuleId,
  });

  final String tutorId;
  final Assignment? existingAssignment;
  final List<String>? groupIds;
  final String? preselectedCourseId;
  final String? preselectedModuleId;

  @override
  State<CreateAssignmentScreen> createState() => _CreateAssignmentScreenState();
}

class _CreateAssignmentScreenState extends State<CreateAssignmentScreen> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _instructionsController = TextEditingController();
  DateTime _dueDate = DateTime.now().add(const Duration(days: 7));
  String? _pickedFilePath;
  String? _pickedFileName;
  String? _errorMessage;
  bool _isCreating = false;
  bool _studentsRequested = false;
  String? _courseId;
  String? _moduleId;
  List<({String uid, String name})> _students =
      <({String uid, String name})>[];
  final Set<String> _selectedStudentIds = <String>{};
  Map<String, DateTime> _latestSessionByStudent = <String, DateTime>{};

  bool get _isEdit => widget.existingAssignment != null;

  @override
  void dispose() {
    _titleController.dispose();
    _instructionsController.dispose();
    super.dispose();
  }

  @override
  void initState() {
    super.initState();
    _courseId = widget.preselectedCourseId;
    _moduleId = widget.preselectedModuleId;
    if (widget.existingAssignment != null) {
      _titleController.text = widget.existingAssignment!.title;
      _instructionsController.text = widget.existingAssignment!.instructions;
      _dueDate = widget.existingAssignment!.dueDate;
      if (widget.existingAssignment!.attachmentUrl != null) {
        _pickedFilePath = null;
        _pickedFileName = widget.existingAssignment!.attachmentType != null
            ? 'existing.${widget.existingAssignment!.attachmentType}'
            : 'existing file';
      }
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_studentsRequested || _isEdit) return;
    _studentsRequested = true;
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadStudents());
  }

  Future<void> _loadStudents() async {
    if (!mounted) return;
    final ClassroomProvider classroom = context.read<ClassroomProvider>();
    final List<({String uid, String name})> students =
        await classroom.fetchStudentsForTutor(widget.tutorId);
    if (!mounted) return;
    final List<Booking> bookings = context.read<BookingProvider>().bookings;
    final Map<String, DateTime> latest = <String, DateTime>{};
    for (final Booking booking in bookings) {
      final DateTime? previous = latest[booking.studentId];
      if (previous == null || booking.slotStart.isAfter(previous)) {
        latest[booking.studentId] = booking.slotStart;
      }
    }
    setState(() {
      _students = students;
      _latestSessionByStudent = latest;
      _selectedStudentIds
        ..clear()
        ..addAll(students.map((({String uid, String name}) s) => s.uid));
    });
  }

  Future<void> _pickDestination() async {
    final ClassroomProvider classroom = context.read<ClassroomProvider>();
    final ({
      String courseId,
      String courseTitle,
      String? moduleId,
      String? moduleTitle,
    })?
    result = await showCourseModulePicker(
      context,
      courses: classroom.courses,
      modules: classroom.modules,
    );
    if (result == null || !mounted) return;
    setState(() {
      _courseId = result.courseId.isEmpty ? null : result.courseId;
      _moduleId = result.moduleId;
    });
  }

  Future<void> _pickFile() async {
    final PlatformFile? file = await FilePicker.pickFile(
      type: FileType.custom,
      allowedExtensions: <String>['pdf', 'ppt', 'pptx'],
    );
    if (file == null || file.path == null || !mounted) return;

    final String filePath = file.path!;
    final int fileSize = await File(filePath).length();
    if (!mounted) return;

    if (fileSize > CloudinaryConfig.maxFileSizeBytes) {
      setState(() {
        _errorMessage = 'File exceeds 20MB limit';
        _pickedFilePath = null;
        _pickedFileName = null;
      });
      return;
    }

    context.read<ClassroomProvider>().discardPendingUpload();
    setState(() {
      _errorMessage = null;
      _pickedFilePath = filePath;
      _pickedFileName = file.name;
    });
  }

  void _clearFile() {
    context.read<ClassroomProvider>().discardPendingUpload();
    setState(() {
      _pickedFilePath = null;
      _pickedFileName = null;
      _errorMessage = null;
    });
  }

  Future<void> _handleCreate() async {
    final String title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _errorMessage = 'Title is required');
      return;
    }

    final ClassroomProvider classroom = context.read<ClassroomProvider>();
    setState(() => _errorMessage = null);

    String? attachmentUrl;
    String? attachmentType;

    if (_pickedFilePath != null) {
      final String? fileName = _pickedFileName;
      attachmentType = fileName?.split('.').last.toLowerCase();

      final CloudinaryUploadResult? uploadResult = await classroom.uploadFile(
        filePath: _pickedFilePath!,
        purpose: UploadPurpose.assignmentAttachment,
        ownerId: widget.tutorId,
        fileName: fileName,
      );
      if (!mounted) return;

      if (uploadResult == null) {
        setState(() => _errorMessage = classroom.error ?? 'Upload failed');
        return;
      }
      attachmentUrl = uploadResult.secureUrl;
    }

    await (widget.existingAssignment != null
        ? _updateAssignment
        : _saveAssignment)(
      classroom: classroom,
      title: title,
      attachmentUrl: attachmentUrl,
      attachmentType: attachmentType,
    );
  }

  Future<void> _saveAssignment({
    required ClassroomProvider classroom,
    required String title,
    String? attachmentUrl,
    String? attachmentType,
  }) async {
    setState(() => _isCreating = true);
    final String tutorName =
        context.read<AuthProvider>().currentUser?.displayName ?? '';
    final List<({String uid, String name})> recipients = _students
        .where(
          (({String uid, String name}) student) =>
              _selectedStudentIds.contains(student.uid),
        )
        .toList(growable: false);
    int created = 0;
    try {
      created = (await classroom.createAssignmentsForStudents(
        tutorId: widget.tutorId,
        tutorName: tutorName,
        students: recipients,
        title: title,
        instructions: _instructionsController.text.trim(),
        dueDate: _dueDate,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentType,
        courseId: _courseId,
        moduleId: _moduleId,
      ))
          .length;
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isCreating = false;
        _errorMessage = 'Failed to create assignment: $error';
      });
      return;
    }
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Assigned to $created students')),
    );
    Navigator.of(context).pop();
  }

  Future<void> _updateAssignment({
    required ClassroomProvider classroom,
    required String title,
    String? attachmentUrl,
    String? attachmentType,
  }) async {
    setState(() => _isCreating = true);
    try {
      final Map<String, dynamic> changes = <String, dynamic>{
        'title': title,
        'instructions': _instructionsController.text.trim(),
        'dueDate': _dueDate,
      };
      if (_pickedFilePath != null) {
        changes['attachmentUrl'] = attachmentUrl;
        changes['attachmentType'] = attachmentType;
      }
      final List<String> ids =
          widget.groupIds ?? <String>[widget.existingAssignment!.id];
      final bool ok = await classroom.updateAssignmentsForGroup(
        ids: ids,
        changes: changes,
      );
      if (!ok) {
        throw Exception(classroom.error ?? 'Update failed');
      }
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _isCreating = false;
        _errorMessage = 'Failed to update assignment: $error';
      });
      return;
    }
    if (!mounted) return;
    Navigator.of(context).pop();
  }

  Future<void> _retryUpload() async {
    final ClassroomProvider classroom = context.read<ClassroomProvider>();
    final CloudinaryUploadResult? result = await classroom.retryPendingUpload();
    if (!mounted) return;
    if (result == null) {
      setState(() => _errorMessage = null);
      return;
    }

    setState(() => _errorMessage = null);
    await (widget.existingAssignment != null
        ? _updateAssignment
        : _saveAssignment)(
      classroom: classroom,
      title: _titleController.text.trim(),
      attachmentUrl: result.secureUrl,
      attachmentType: _pickedFileName?.split('.').last.toLowerCase(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isUploading = context.select<ClassroomProvider, bool>(
      (ClassroomProvider provider) => provider.isUploading,
    );
    final PendingUpload? pendingUpload = context
        .select<ClassroomProvider, PendingUpload?>(
          (ClassroomProvider provider) => provider.pendingUpload,
        );
    final bool hasPendingError = pendingUpload?.error != null;
    final bool isBusy = isUploading || _isCreating;
    final String? displayedError = _errorMessage ?? pendingUpload?.error;
    final ClassroomProvider classroomProvider = context
        .read<ClassroomProvider>();
    String destinationLabel = 'No course - standalone';
    if (_courseId != null) {
      final course = classroomProvider.courses
          .where((course) => course.id == _courseId)
          .firstOrNull;
      final module = _moduleId == null
          ? null
          : classroomProvider.modules
                .where((module) => module.id == _moduleId)
                .firstOrNull;
      destinationLabel = module != null
          ? '${course?.title ?? 'Course'} · ${module.title}'
          : (course?.title ?? 'Course');
    }

    return ScreenScaffold(
      title: widget.existingAssignment != null
          ? 'Edit assignment'
          : 'New assignment',
      subtitle: _isEdit
          ? 'Edit this task - each student gets the changes.'
          : 'Pick a destination, then choose who receives it.',
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  AppFormField(
                    controller: _titleController,
                    label: 'Title',
                    hint: 'Chapter 5 practice problems',
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  AppFormField(
                    controller: _instructionsController,
                    label: 'Instructions',
                    hint: 'Explain what students need to do',
                    maxLines: 6,
                    onChanged: (_) => setState(() {}),
                  ),
                  const SizedBox(height: 14),
                  DueDateTile(
                    dueDate: _dueDate,
                    onChanged: (DateTime? value) {
                      if (value != null) {
                        setState(() => _dueDate = value);
                      }
                    },
                    isRequired: true,
                    isBusy: isBusy,
                  ),
                  if (!_isEdit) ...<Widget>[
                    const SizedBox(height: 14),
                    SectionCard(
                      child: Row(
                        children: <Widget>[
                          const Icon(
                            Icons.folder_outlined,
                            size: 20,
                            color: AppColors.inkSoft,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: <Widget>[
                                Text(
                                  'Destination',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(color: AppColors.muted),
                                ),
                                Text(
                                  destinationLabel,
                                  style: Theme.of(context).textTheme.bodyMedium
                                      ?.copyWith(
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.ink,
                                      ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: isBusy ? null : _pickDestination,
                            child: const Text('Change'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text('Recipients', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 4),
                    if (_students.isEmpty)
                      Text(
                        'No students yet - assignments can be created once a student books a session.',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: AppColors.muted,
                        ),
                      )
                    else ...<Widget>[
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '${_selectedStudentIds.length} of ${_students.length} selected',
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: AppColors.muted),
                            ),
                          ),
                          TextButton(
                            onPressed: () => setState(() {
                              _selectedStudentIds
                                ..clear()
                                ..addAll(
                                  _students.map(
                                    (({String uid, String name}) s) => s.uid,
                                  ),
                                );
                            }),
                            child: const Text('Select all'),
                          ),
                          TextButton(
                            onPressed: () =>
                                setState(_selectedStudentIds.clear),
                            child: const Text('Clear all'),
                          ),
                        ],
                      ),
                      for (final ({String uid, String name}) student
                          in _students)
                        CheckboxListTile(
                          value: _selectedStudentIds.contains(student.uid),
                          onChanged: isBusy
                              ? null
                              : (bool? checked) => setState(() {
                                  if (checked == true) {
                                    _selectedStudentIds.add(student.uid);
                                  } else {
                                    _selectedStudentIds.remove(student.uid);
                                  }
                                }),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          title: Text(student.name),
                          subtitle: () {
                            final DateTime? last =
                                _latestSessionByStudent[student.uid];
                            if (last == null) return null;
                            return Text(
                              'Last session ${DateFormat('d MMM').format(last)}',
                            );
                          }(),
                        ),
                    ],
                  ],
                  const SizedBox(height: 14),
                  if (_pickedFileName != null) ...<Widget>[
                    SectionCard(
                      child: Row(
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
                            tooltip: 'Remove attachment',
                            onPressed: isBusy ? null : _clearFile,
                          ),
                        ],
                      ),
                    ),
                  ] else
                    OutlinedButton.icon(
                      onPressed: isBusy ? null : _pickFile,
                      icon: const Icon(Icons.attach_file),
                      label: const Text('Attach file (PDF/PPT)'),
                    ),
                  if (displayedError != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      displayedError,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                    if (hasPendingError)
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton(
                          onPressed: isBusy ? null : _retryUpload,
                          child: const Text('Retry'),
                        ),
                      ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: isBusy ||
                    _titleController.text.trim().isEmpty ||
                    (!_isEdit &&
                        (_students.isEmpty || _selectedStudentIds.isEmpty))
                ? null
                : _handleCreate,
            child: isBusy
                ? SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(
                        Theme.of(context).colorScheme.onPrimary,
                      ),
                    ),
                  )
                : Text(
                    _isEdit
                        ? 'Update assignment'
                        : 'Assign to ${_selectedStudentIds.length} student${_selectedStudentIds.length == 1 ? '' : 's'}',
                  ),
          ),
        ],
      ),
    );
  }
}
