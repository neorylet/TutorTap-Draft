import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../models/classroom_module.dart';
import '../models/course.dart';
import '../screens/screen_scaffold.dart';

/// Two-step destination picker: course, then optional module.
/// Returns null when dismissed at any step. A standalone pick returns a
/// record with empty [courseId]/[courseTitle] and null module fields.
Future<
    ({
      String courseId,
      String courseTitle,
      String? moduleId,
      String? moduleTitle,
    })?>
showCourseModulePicker(
  BuildContext context, {
  required List<Course> courses,
  required List<ClassroomModule> modules,
}) {
  return showModalBottomSheet<
      ({
        String courseId,
        String courseTitle,
        String? moduleId,
        String? moduleTitle,
      })>(
    context: context,
    isScrollControlled: true,
    builder: (BuildContext context) =>
        _CourseModulePicker(courses: courses, modules: modules),
  );
}

typedef _PickerResult = ({
  String courseId,
  String courseTitle,
  String? moduleId,
  String? moduleTitle,
});

class _CourseModulePicker extends StatefulWidget {
  const _CourseModulePicker({required this.courses, required this.modules});

  final List<Course> courses;
  final List<ClassroomModule> modules;

  @override
  State<_CourseModulePicker> createState() => _CourseModulePickerState();
}

class _CourseModulePickerState extends State<_CourseModulePicker> {
  Course? _selectedCourse;

  void _pickStandalone() {
    Navigator.of(context).pop<_PickerResult>(
      (courseId: '', courseTitle: '', moduleId: null, moduleTitle: null),
    );
  }

  void _pickCourse(Course course) {
    if (_courseModulesFor(course).isEmpty) {
      Navigator.of(context).pop<_PickerResult>(
        (
          courseId: course.id,
          courseTitle: course.title,
          moduleId: null,
          moduleTitle: null,
        ),
      );
      return;
    }
    setState(() => _selectedCourse = course);
  }

  List<ClassroomModule> _courseModulesFor(Course course) {
    return widget.modules
        .where((ClassroomModule module) => module.courseId == course.id)
        .toList()
      ..sort((ClassroomModule a, ClassroomModule b) {
        final int byOrder = a.orderIndex.compareTo(b.orderIndex);
        return byOrder != 0 ? byOrder : a.title.compareTo(b.title);
      });
  }

  void _pickModule(ClassroomModule? module) {
    final Course course = _selectedCourse!;
    Navigator.of(context).pop<_PickerResult>(
      (
        courseId: course.id,
        courseTitle: course.title,
        moduleId: module?.id,
        moduleTitle: module?.title,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double bottom = MediaQuery.of(context).viewInsets.bottom;

    if (widget.courses.isEmpty) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
        child: const EmptyHint(
          title: 'Create a course first',
          message: 'Courses group modules and assignments for your students.',
          icon: Icons.menu_book_outlined,
        ),
      );
    }

    if (_selectedCourse == null) {
      return Padding(
        padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            Text('Choose a course', style: text.titleLarge),
            const SizedBox(height: 8),
            _PickerRow(
              icon: Icons.label_outline,
              title: 'No course - standalone',
              subtitle: 'Not attached to a course or module',
              onTap: _pickStandalone,
            ),
            const Divider(height: 24, color: AppColors.border),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                children: widget.courses
                    .map(
                      (Course course) => _PickerRow(
                        icon: Icons.menu_book_outlined,
                        title: course.title,
                        subtitle: course.subject,
                        onTap: () => _pickCourse(course),
                      ),
                    )
                    .toList(growable: false),
              ),
            ),
          ],
        ),
      );
    }

    final Course course = _selectedCourse!;
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottom),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => setState(() => _selectedCourse = null),
                visualDensity: VisualDensity.compact,
              ),
              Expanded(
                child: Text(
                  course.title,
                  style: text.titleLarge,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _PickerRow(
            icon: Icons.folder_outlined,
            title: 'Course-level - no module',
            subtitle: 'Applies to the whole course',
            onTap: () => _pickModule(null),
          ),
          const Divider(height: 24, color: AppColors.border),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              children: _courseModulesFor(course)
                  .map(
                    (ClassroomModule module) => _PickerRow(
                      icon: Icons.description_outlined,
                      title: module.title,
                      subtitle: 'Module ${module.orderIndex + 1}',
                      onTap: () => _pickModule(module),
                    ),
                  )
                  .toList(growable: false),
            ),
          ),
        ],
      ),
    );
  }
}

class _PickerRow extends StatelessWidget {
  const _PickerRow({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: <Widget>[
            Icon(icon, size: 20, color: AppColors.inkSoft),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: text.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  Text(
                    subtitle,
                    style: text.bodySmall?.copyWith(color: AppColors.muted),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, size: 18, color: AppColors.faint),
          ],
        ),
      ),
    );
  }
}
