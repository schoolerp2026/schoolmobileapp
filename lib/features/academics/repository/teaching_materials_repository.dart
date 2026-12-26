import 'package:dio/dio.dart';
import 'package:school_erp_app/core/network/api_client.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/academics/data/teaching_material_models.dart';
import 'package:school_erp_app/features/academics/services/material_file_picker.dart';

class TeachingMaterialsRepository {
  TeachingMaterialsRepository(this._api);

  final ApiClient _api;

  Future<TeachingMaterialsBrowseData> browse(
    Session session, {
    String? className,
    String? sectionName,
    String? academicYearId,
    String? folderId,
    String? subjectId,
    String? search,
  }) async {
    final data = await _api.get(
      'teaching-materials/browse',
      session: session,
      queryParameters: {
        if (className != null && className.isNotEmpty) 'className': className,
        if (sectionName != null && sectionName.isNotEmpty) 'sectionName': sectionName,
        if (academicYearId != null && academicYearId.isNotEmpty) 'academicYearId': academicYearId,
        if (folderId != null && folderId.isNotEmpty) 'folderId': folderId,
        if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
        if (search != null && search.trim().isNotEmpty) 'search': search.trim(),
      },
    );
    return TeachingMaterialsBrowseData.fromJson(_asMap(data));
  }

  Future<TeachingMaterialAccessUrl> getFileUrl(
    Session session,
    String materialId, {
    bool download = false,
  }) async {
    final data = await _api.get(
      'teaching-materials/$materialId/url',
      session: session,
      queryParameters: download ? const {'download': '1'} : null,
    );
    return TeachingMaterialAccessUrl.fromJson(_asMap(data));
  }

  Future<void> createFolder(
    Session session, {
    required String classId,
    required String academicYearId,
    String? parentId,
    required String name,
  }) async {
    await _api.post(
      'teaching-materials/folders',
      session: session,
      body: {
        'classId': classId,
        'academicYearId': academicYearId,
        if (parentId != null && parentId.isNotEmpty) 'parentId': parentId,
        'name': name.trim(),
      },
    );
  }

  Future<void> renameFolder(
    Session session, {
    required String folderId,
    required String name,
  }) async {
    await _api.patch(
      'teaching-materials/folders/$folderId',
      session: session,
      body: {'name': name.trim()},
    );
  }

  Future<void> deleteFolder(Session session, String folderId) async {
    await _api.delete('teaching-materials/folders/$folderId', session: session);
  }

  Future<void> uploadMaterials(
    Session session, {
    required String classId,
    required String academicYearId,
    String? folderId,
    String? subjectId,
    String? title,
    String? description,
    String visibility = 'PRIVATE',
    required List<PickedMaterialFile> files,
  }) async {
    final multipartFiles = <MultipartFile>[];
    for (final file in files) {
      if (file.bytes != null) {
        multipartFiles.add(MultipartFile.fromBytes(file.bytes!, filename: file.name));
      } else if (file.path != null && file.path!.isNotEmpty) {
        multipartFiles.add(await MultipartFile.fromFile(file.path!, filename: file.name));
      }
    }

    final formData = FormData.fromMap({
      'classId': classId,
      'academicYearId': academicYearId,
      if (folderId != null && folderId.isNotEmpty) 'folderId': folderId,
      if (subjectId != null && subjectId.isNotEmpty) 'subjectId': subjectId,
      if (title != null && title.trim().isNotEmpty) 'title': title.trim(),
      if (description != null && description.trim().isNotEmpty) 'description': description.trim(),
      'visibility': visibility,
      'files': multipartFiles,
    });

    await _api.postMultipart('teaching-materials/upload', formData: formData, session: session);
  }

  Future<void> deleteMaterial(Session session, String materialId) async {
    await _api.delete('teaching-materials/$materialId', session: session);
  }

  Map<String, Object?> _asMap(Object? value) =>
      value is Map<String, Object?> ? value : const {};
}
