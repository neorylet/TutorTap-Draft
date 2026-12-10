import 'dart:async';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

import '../core/constants/cloudinary_config.dart';
import '../models/assignment.dart';
import '../models/classroom_module.dart';
import '../models/course.dart';
import '../models/exam.dart';
import '../models/module_file.dart';
import '../services/cloudinary_service.dart';
import '../services/firestore_service.dart';

enum UploadPurpose {
  avatar,
  credential,
  module,
  assignmentAttachment,
  submission,
}

class PendingUpload {
  const PendingUpload({
    required this.filePath,
    required this.fileName,
    required this.folder,
    required this.purpose,
    required this.ownerId,
    this.assignmentId,
    this.error,
  });

  final String filePath;
  final String fileName;
  final String folder;
  final UploadPurpose purpose;
  final String ownerId;
  final String? assignmentId;
  final String? error;

  PendingUpload copyWith({String? error}) => PendingUpload(
    filePath: filePath,
    fileName: fileName,
    folder: folder,
    purpose: purpose,
    ownerId: ownerId,
    assignmentId: assignmentId,
    error: error ?? this.error,
  );
}

/// Keep the picked file in `pendingUpload` so a failed upload is retryable
/// with one tap. A Cloudinary widget only needs `context.select<ClassroomProvider, bool>((p) => p.isUploading)`.
class ClassroomProvider extends ChangeNotifier {
  ClassroomProvider(this._firestoreService, this._cloudinaryService);

  final FirestoreService _firestoreService;
  final CloudinaryService _cloudinaryService;
  StreamSubscription<List<ClassroomModule>>? _modulesSubscription;
  StreamSubscription<List<Assignment>>? _assignmentsSubscription;
  StreamSubscription<List<Exam>>? _examsSubscription;
  StreamSubscription<List<Course>>? _coursesSubscription;

  List<ClassroomModule> _modules = <ClassroomModule>[];
  List<Assignment> _assignments = <Assignment>[];
  List<Exam> _exams = <Exam>[];
  List<Course> _courses = <Course>[];
  PendingUpload? _pendingUpload;
  bool _isUploading = false;
  String? _error;
  bool _disposed = false;

  List<ClassroomModule> get modules => _modules;
  List<Assignment> get assignments => _assignments;
  List<Exam> get exams => _exams;
  List<Course> get courses => _courses;
  PendingUpload? get pendingUpload => _pendingUpload;
  bool get isUploading => _isUploading;
  String? get error => _error;

  void watchTutorClassroom(String tutorId) {
    _cancelSubscriptions();
    watchCoursesForTutor(tutorId);
    _modulesSubscription = _firestoreService
        .watchModules(tutorId)
        .listen(
          (items) {
            _modules = items;
            _notify();
          },
          onError: (Object error) {
            _error = error.toString();
            _notify();
            debugPrint('watchModules error: $error');
          },
        );
    _assignmentsSubscription = _firestoreService
        .watchAssignmentsForTutor(tutorId)
        .listen(
          (items) {
            _assignments = items;
            _notify();
          },
          onError: (Object error) {
            _error = error.toString();
            _notify();
            debugPrint('watchAssignmentsForTutor error: $error');
          },
        );
    _examsSubscription = _firestoreService
        .watchExams(tutorId)
        .listen(
          (items) {
            _exams = items;
            _notify();
          },
          onError: (Object error) {
            _error = error.toString();
            _notify();
            debugPrint('watchExams error: $error');
          },
        );
  }

  void watchStudentAssignments(String studentId) {
    _assignmentsSubscription?.cancel();
    _assignmentsSubscription = _firestoreService
        .watchAssignmentsForStudent(studentId)
        .listen(
          (items) {
            _assignments = items;
            _notify();
          },
          onError: (Object error) {
            _error = error.toString();
            _notify();
            debugPrint('watchAssignmentsForStudent error: $error');
          },
        );
  }

  void watchCoursesForTutor(String tutorId) {
    _coursesSubscription?.cancel();
    _coursesSubscription = _firestoreService
        .watchCoursesForTutor(tutorId)
        .listen(
          (items) {
            _courses = items;
            _notify();
          },
          onError: (Object error) {
            _error = error.toString();
            _notify();
            debugPrint('watchCoursesForTutor error: $error');
          },
        );
  }

  Future<CloudinaryUploadResult?> uploadFile({
    required String filePath,
    required UploadPurpose purpose,
    required String ownerId,
    String? assignmentId,
    String? fileName,
  }) async {
    final String folder = switch (purpose) {
      UploadPurpose.avatar => CloudinaryConfig.avatarFolder(ownerId),
      UploadPurpose.credential => CloudinaryConfig.credentialFolder(ownerId),
      UploadPurpose.module => CloudinaryConfig.moduleFolder(ownerId),
      UploadPurpose.assignmentAttachment =>
        CloudinaryConfig.assignmentAttachmentFolder(ownerId),
      UploadPurpose.submission => CloudinaryConfig.submissionFolder(
        assignmentId ?? ownerId,
      ),
    };

    final PendingUpload pending = PendingUpload(
      filePath: filePath,
      fileName: fileName ?? filePath.split(RegExp(r'[\\/]')).last,
      folder: folder,
      purpose: purpose,
      ownerId: ownerId,
      assignmentId: assignmentId,
    );

    _pendingUpload = pending;
    _isUploading = true;
    _error = null;
    _notify();

    try {
      final CloudinaryUploadResult result = await _cloudinaryService.uploadFile(
        path: filePath,
        folder: folder,
      );
      _pendingUpload = null;
      return result;
    } catch (error) {
      _error = error.toString();
      _pendingUpload = pending.copyWith(error: error.toString());
      return null;
    } finally {
      _isUploading = false;
      _notify();
    }
  }

  Future<CloudinaryUploadResult?> retryPendingUpload() async {
    final PendingUpload? pending = _pendingUpload;
    if (pending == null) return null;
    return uploadFile(
      filePath: pending.filePath,
      purpose: pending.purpose,
      ownerId: pending.ownerId,
      assignmentId: pending.assignmentId,
      fileName: pending.fileName,
    );
  }

  void discardPendingUpload() {
    _pendingUpload = null;
    _error = null;
    _notify();
  }

  static const int maxModuleFiles = 10;

  Future<List<ModuleFile>> uploadModuleDocuments({
    required String tutorId,
    required List<PlatformFile> picked,
    required Future<void> Function(String message) onReject,
  }) async {
    final List<ModuleFile> uploaded = <ModuleFile>[];
    for (final PlatformFile file in picked) {
      final String? path = file.path;
      if (path == null) continue;
      if (await File(path).length() > CloudinaryConfig.maxFileSizeBytes) {
        await onReject('${file.name} exceeds 20MB limit');
        continue;
      }
      final CloudinaryUploadResult? result = await uploadFile(
        filePath: path,
        purpose: UploadPurpose.module,
        ownerId: tutorId,
        fileName: file.name,
      );
      if (result == null) {
        await onReject('${file.name}: ${error ?? 'upload failed'}');
        continue;
      }
      uploaded.add(
        ModuleFile(
          url: result.secureUrl,
          type: file.name.split('.').last.toLowerCase(),
          name: file.name,
          publicId: result.publicId,
        ),
      );
    }
    return uploaded;
  }

  Future<void> createCourse({
    required String tutorId,
    required String title,
    required String description,
    required String subject,
  }) async {
    try {
      await _firestoreService.createCourse(
        tutorId: tutorId,
        title: title,
        description: description,
        subject: subject,
      );
      _error = null;
      _notify();
    } catch (error) {
      _error = error.toString();
      _notify();
    }
  }

  Future<void> createModuleInCourse({
    required String tutorId,
    required String courseId,
    required String title,
    required String description,
    List<ModuleFile> files = const <ModuleFile>[],
    required int orderIndex,
  }) async {
    try {
      final DateTime now = DateTime.now();
      await _firestoreService.addModule(
        ClassroomModule(
          id: '',
          tutorId: tutorId,
          title: title,
          description: description,
          files: files,
          createdAt: now,
          courseId: courseId,
          orderIndex: orderIndex,
        ),
      );
      _error = null;
      _notify();
    } catch (error) {
      _error = error.toString();
      _notify();
    }
  }

  Future<bool> deleteCourse({required String courseId}) async {
    try {
      await _firestoreService.deleteCourse(courseId);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> deleteModule({required String moduleId}) async {
    try {
      await _firestoreService.deleteModule(moduleId);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> updateModule(ClassroomModule module) async {
    try {
      await _firestoreService.updateModule(module.id, module.toMap());
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> appendModuleFiles(
    ClassroomModule module,
    List<ModuleFile> files,
  ) async {
    if (files.isEmpty) return true;
    final List<ModuleFile> merged = <ModuleFile>[
      ...module.files,
      ...files.where(
        (ModuleFile f) => module.files.every((ModuleFile e) => e.url != f.url),
      ),
    ];
    return updateModule(module.copyWith(files: merged));
  }

  // Reference-only removal: unsigned uploads cannot delete Cloudinary
  // assets (Admin API destroy needs API key + secret, or a delete token
  // that expires 10 minutes after upload). The asset stays in
  // tutortap/modules/<tutorId>/. Tracked as the Cloudinary cleanup task.
  Future<bool> removeModuleFile(ClassroomModule module, ModuleFile file) async {
    final List<ModuleFile> remaining = module.files
        .where((ModuleFile f) => f.url != file.url)
        .toList(growable: false);
    return updateModule(module.copyWith(files: remaining));
  }

  Future<bool> deleteExam({required String examId}) async {
    try {
      await _firestoreService.deleteExam(examId);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> deleteAssignment({required String assignmentId}) async {
    try {
      await _firestoreService.deleteAssignment(assignmentId);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> updateAssignmentsForGroup({
    required List<String> ids,
    required Map<String, dynamic> changes,
  }) async {
    try {
      await _firestoreService.updateAssignmentsForGroup(ids, changes);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> deleteAssignmentsForGroup({required List<String> ids}) async {
    try {
      await _firestoreService.deleteAssignmentsForGroup(ids);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<void> createAssignment({
    required String tutorId,
    required String studentId,
    required String title,
    required String instructions,
    required DateTime dueDate,
    double maxScore = 10,
    String? attachmentUrl,
    String? attachmentType,
  }) async {
    await _firestoreService.addAssignment(
      Assignment(
        id: '',
        tutorId: tutorId,
        studentId: studentId,
        title: title,
        instructions: instructions,
        dueDate: dueDate,
        maxScore: maxScore,
        status: AssignmentStatus.assigned,
        attachmentUrl: attachmentUrl,
        attachmentType: attachmentType,
      ),
    );
  }

  Future<List<Assignment>> createAssignmentsForStudents({
    required String tutorId,
    required String tutorName,
    required List<({String uid, String name})> students,
    required String title,
    required String instructions,
    required DateTime dueDate,
    double? maxScore,
    String? attachmentUrl,
    String? attachmentType,
    String? courseId,
    String? moduleId,
  }) {
    return _firestoreService.createAssignmentsForStudents(
      tutorId: tutorId,
      tutorName: tutorName,
      students: students,
      title: title,
      instructions: instructions,
      dueDate: dueDate,
      maxScore: maxScore,
      attachmentUrl: attachmentUrl,
      attachmentType: attachmentType,
      courseId: courseId,
      moduleId: moduleId,
    );
  }

  Future<List<({String uid, String name})>> fetchStudentsForTutor(
    String tutorId,
  ) {
    return _firestoreService.fetchStudentsForTutor(tutorId);
  }

  Future<List<Assignment>> fetchAssignmentsForTutor(String tutorId) {
    return _firestoreService.fetchAssignmentsForTutor(tutorId);
  }

  Future<void> submitAssignment({
    required Assignment assignment,
    String? submissionText,
    String? submissionUrl,
  }) async {
    await _firestoreService.updateAssignment(assignment.id, <String, dynamic>{
      'submissionText': submissionText ?? assignment.submissionText,
      'submissionUrl': submissionUrl ?? assignment.submissionUrl,
      'submittedAt': DateTime.now().toIso8601String(),
      'status': AssignmentStatus.submitted.value,
    });
  }

  Future<void> gradeAssignment({
    required String assignmentId,
    required double grade,
    required String feedback,
  }) async {
    await _firestoreService.updateAssignment(assignmentId, <String, dynamic>{
      'grade': grade,
      'feedback': feedback,
      'status': AssignmentStatus.graded.value,
    });
  }

  Future<bool> updateAssignment(Assignment assignment) async {
    try {
      await _firestoreService.updateAssignment(
        assignment.id,
        assignment.toMap(),
      );
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> createExam(Exam exam) async {
    try {
      await _firestoreService.addExam(exam);
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> updateExam(Exam exam) async {
    try {
      await _firestoreService.updateExam(exam.id, exam.toMap());
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> attachExamToModule({
    required String examId,
    required String moduleId,
  }) async {
    try {
      await _firestoreService.updateExam(examId, <String, dynamic>{
        'moduleId': moduleId,
      });
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  Future<bool> detachExam({required String examId}) async {
    try {
      await _firestoreService.updateExam(examId, <String, dynamic>{
        'moduleId': null,
      });
      _error = null;
      _notify();
      return true;
    } catch (error) {
      _error = error.toString();
      _notify();
      return false;
    }
  }

  void clearError() {
    if (_error == null) return;
    _error = null;
    _notify();
  }

  void stopWatching() {
    _cancelSubscriptions();
    _modulesSubscription = null;
    _assignmentsSubscription = null;
    _examsSubscription = null;
    _coursesSubscription = null;
    _modules = <ClassroomModule>[];
    _assignments = <Assignment>[];
    _exams = <Exam>[];
    _courses = <Course>[];
    _error = null;
    _notify();
  }

  void _cancelSubscriptions() {
    _modulesSubscription?.cancel();
    _assignmentsSubscription?.cancel();
    _examsSubscription?.cancel();
    _coursesSubscription?.cancel();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _cancelSubscriptions();
    _disposed = true;
    super.dispose();
  }
}
