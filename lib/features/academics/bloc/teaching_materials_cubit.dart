import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/network/api_exception.dart';
import 'package:school_erp_app/core/session/session.dart';
import 'package:school_erp_app/features/academics/data/teaching_material_models.dart';
import 'package:school_erp_app/features/academics/repository/teaching_materials_repository.dart';
import 'package:school_erp_app/features/academics/services/material_file_picker.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

class TeachingMaterialsState extends Equatable {
  const TeachingMaterialsState({
    this.loading = false,
    this.mutating = false,
    this.error = '',
    this.noticeMessage = '',
    this.className = '',
    this.sectionName = '',
    this.academicYearId = '',
    this.folderId = '',
    this.subjectId = '',
    this.search = '',
    this.driveData,
  });

  final bool loading;
  final bool mutating;
  final String error;
  final String noticeMessage;
  final String className;
  final String sectionName;
  final String academicYearId;
  final String folderId;
  final String subjectId;
  final String search;
  final TeachingMaterialsBrowseData? driveData;

  TeachingMaterialsState copyWith({
    bool? loading,
    bool? mutating,
    String? error,
    String? noticeMessage,
    String? className,
    String? sectionName,
    String? academicYearId,
    String? folderId,
    String? subjectId,
    String? search,
    TeachingMaterialsBrowseData? driveData,
  }) {
    return TeachingMaterialsState(
      loading: loading ?? this.loading,
      mutating: mutating ?? this.mutating,
      error: error ?? this.error,
      noticeMessage: noticeMessage ?? this.noticeMessage,
      className: className ?? this.className,
      sectionName: sectionName ?? this.sectionName,
      academicYearId: academicYearId ?? this.academicYearId,
      folderId: folderId ?? this.folderId,
      subjectId: subjectId ?? this.subjectId,
      search: search ?? this.search,
      driveData: driveData ?? this.driveData,
    );
  }

  @override
  List<Object?> get props => [
        loading,
        mutating,
        error,
        noticeMessage,
        className,
        sectionName,
        academicYearId,
        folderId,
        subjectId,
        search,
        driveData,
      ];
}

class TeachingMaterialsCubit extends Cubit<TeachingMaterialsState> {
  TeachingMaterialsCubit({
    required TeachingMaterialsRepository repository,
    required Session session,
    required UserProfile profile,
  }) : this._internal(repository: repository, session: session, profile: profile);

  TeachingMaterialsCubit._internal({
    required this._repository,
    required this._session,
    required this._profile,
  }) : super(const TeachingMaterialsState());

  final TeachingMaterialsRepository _repository;
  final Session _session;
  final UserProfile _profile;
  bool _studentAutoDrilled = false;

  Future<void> load({bool silent = false}) async {
    if (!silent) {
      emit(state.copyWith(loading: true, error: ''));
    }
    try {
      final hasSearch = state.search.trim().isNotEmpty;
      var data = await _repository.browse(
        _session,
        className: hasSearch ? null : state.className,
        sectionName: hasSearch ? null : state.sectionName,
        academicYearId: hasSearch ? null : state.academicYearId,
        folderId: hasSearch ? null : state.folderId,
        subjectId: state.subjectId,
        search: state.search,
      );

      // For Students, automatically drill from ROOT -> Class -> Section -> Active Academic Year once
      // so their exact Class & Section materials load immediately.
      if (_profile.isStudent && !_studentAutoDrilled && !hasSearch) {
        _studentAutoDrilled = true;
        var nextClass = state.className;
        var nextSection = state.sectionName;
        var nextYear = state.academicYearId;

        for (var step = 0; step < 3; step++) {
          if (data.level == 'ROOT' &&
              data.folders.length == 1 &&
              data.folders.first.kind == 'CLASS') {
            nextClass = data.folders.first.name;
          } else if (data.level == 'CLASS' &&
              data.folders.length == 1 &&
              data.folders.first.kind == 'SECTION') {
            nextClass = data.folders.first.className;
            nextSection = data.folders.first.sectionName;
          } else if (data.level == 'SECTION' && data.folders.isNotEmpty) {
            final yearFolder = data.folders.firstWhere(
              (f) => f.isCurrent,
              orElse: () => data.folders.first,
            );
            nextClass = yearFolder.className;
            nextSection = yearFolder.sectionName;
            nextYear = yearFolder.academicYearId;
          } else {
            break;
          }
          data = await _repository.browse(
            _session,
            className: nextClass,
            sectionName: nextSection,
            academicYearId: nextYear,
            subjectId: state.subjectId,
          );
        }

        emit(
          state.copyWith(
            loading: false,
            error: '',
            className: nextClass,
            sectionName: nextSection,
            academicYearId: nextYear,
            folderId: '',
            driveData: data,
          ),
        );
        return;
      }

      emit(state.copyWith(loading: false, error: '', driveData: data));
    } on ApiException catch (err) {
      emit(state.copyWith(loading: false, error: err.message));
    } catch (_) {
      emit(state.copyWith(loading: false, error: 'Unable to load teaching materials.'));
    }
  }

  Future<void> openFolder(TeachingMaterialFolderItem folder) async {
    switch (folder.kind) {
      case 'CLASS':
        emit(
          state.copyWith(
            search: '',
            className: folder.name,
            sectionName: '',
            academicYearId: '',
            folderId: '',
          ),
        );
      case 'SECTION':
        emit(
          state.copyWith(
            search: '',
            className: folder.className,
            sectionName: folder.sectionName,
            academicYearId: '',
            folderId: '',
          ),
        );
      case 'YEAR':
        emit(
          state.copyWith(
            search: '',
            className: folder.className,
            sectionName: folder.sectionName,
            academicYearId: folder.academicYearId,
            folderId: '',
          ),
        );
      case 'FOLDER':
        emit(
          state.copyWith(
            search: '',
            className: folder.className,
            sectionName: folder.sectionName,
            academicYearId: folder.academicYearId,
            folderId: folder.id,
          ),
        );
    }
    await load();
  }

  Future<void> selectBreadcrumb(TeachingMaterialBreadcrumb crumb) async {
    switch (crumb.level) {
      case 'ROOT':
        emit(
          state.copyWith(
            search: '',
            className: '',
            sectionName: '',
            academicYearId: '',
            folderId: '',
          ),
        );
      case 'CLASS':
        emit(
          state.copyWith(
            search: '',
            className: crumb.className,
            sectionName: '',
            academicYearId: '',
            folderId: '',
          ),
        );
      case 'SECTION':
        emit(
          state.copyWith(
            search: '',
            className: crumb.className,
            sectionName: crumb.sectionName,
            academicYearId: '',
            folderId: '',
          ),
        );
      case 'YEAR':
        emit(
          state.copyWith(
            search: '',
            className: crumb.className,
            sectionName: crumb.sectionName,
            academicYearId: crumb.academicYearId,
            folderId: '',
          ),
        );
      case 'FOLDER':
        emit(
          state.copyWith(
            search: '',
            className: crumb.className,
            sectionName: crumb.sectionName,
            academicYearId: crumb.academicYearId,
            folderId: crumb.folderId,
          ),
        );
    }
    await load();
  }

  Future<void> goBackFolder() async {
    final crumbs = state.driveData?.breadcrumbs ?? const [];
    if (crumbs.length >= 2) {
      await selectBreadcrumb(crumbs[crumbs.length - 2]);
      return;
    }
    emit(
      state.copyWith(
        search: '',
        className: '',
        sectionName: '',
        academicYearId: '',
        folderId: '',
      ),
    );
    await load();
  }

  Future<void> setSearch(String query) async {
    emit(state.copyWith(search: query));
    await load();
  }

  Future<void> setSubjectFilter(String subjectId) async {
    emit(state.copyWith(subjectId: subjectId));
    await load();
  }

  void clearNotice() {
    if (state.noticeMessage.isEmpty) return;
    emit(state.copyWith(noticeMessage: ''));
  }

  Future<TeachingMaterialAccessUrl?> fetchFileUrl(
    String materialId, {
    bool download = false,
  }) async {
    try {
      return await _repository.getFileUrl(_session, materialId, download: download);
    } on ApiException catch (err) {
      emit(state.copyWith(noticeMessage: err.message));
      return null;
    } catch (_) {
      emit(state.copyWith(noticeMessage: 'Unable to open teaching material link.'));
      return null;
    }
  }

  Future<bool> createFolder(String name) async {
    final loc = state.driveData?.locationContext;
    if (loc == null || loc.classId.isEmpty || name.trim().isEmpty) return false;
    emit(state.copyWith(mutating: true, noticeMessage: ''));
    try {
      await _repository.createFolder(
        _session,
        classId: loc.classId,
        academicYearId: loc.academicYearId,
        parentId: loc.folderId.isEmpty ? null : loc.folderId,
        name: name,
      );
      emit(state.copyWith(mutating: false, noticeMessage: 'Folder created'));
      await load(silent: true);
      return true;
    } on ApiException catch (err) {
      emit(state.copyWith(mutating: false, noticeMessage: err.message));
      return false;
    } catch (_) {
      emit(state.copyWith(mutating: false, noticeMessage: 'Failed to create folder.'));
      return false;
    }
  }

  Future<bool> uploadFiles({
    required List<PickedMaterialFile> files,
    String? subjectId,
    String? title,
    String? description,
    String visibility = 'PRIVATE',
  }) async {
    final loc = state.driveData?.locationContext;
    if (loc == null || loc.classId.isEmpty || files.isEmpty) return false;
    emit(state.copyWith(mutating: true, noticeMessage: ''));
    try {
      await _repository.uploadMaterials(
        _session,
        classId: loc.classId,
        academicYearId: loc.academicYearId,
        folderId: loc.folderId.isEmpty ? null : loc.folderId,
        subjectId: (subjectId != null && subjectId.isNotEmpty) ? subjectId : null,
        title: title,
        description: description,
        visibility: visibility,
        files: files,
      );
      emit(
        state.copyWith(
          mutating: false,
          noticeMessage: '${files.length} material${files.length == 1 ? '' : 's'} uploaded',
        ),
      );
      await load(silent: true);
      return true;
    } on ApiException catch (err) {
      emit(state.copyWith(mutating: false, noticeMessage: err.message));
      return false;
    } catch (_) {
      emit(state.copyWith(mutating: false, noticeMessage: 'Failed to upload teaching material.'));
      return false;
    }
  }

  Future<void> deleteMaterial(String materialId) async {
    emit(state.copyWith(mutating: true, noticeMessage: ''));
    try {
      await _repository.deleteMaterial(_session, materialId);
      emit(state.copyWith(mutating: false, noticeMessage: 'Material deleted'));
      await load(silent: true);
    } on ApiException catch (err) {
      emit(state.copyWith(mutating: false, noticeMessage: err.message));
    } catch (_) {
      emit(state.copyWith(mutating: false, noticeMessage: 'Failed to delete material.'));
    }
  }

  Future<void> deleteFolder(String folderId) async {
    emit(state.copyWith(mutating: true, noticeMessage: ''));
    try {
      await _repository.deleteFolder(_session, folderId);
      emit(state.copyWith(mutating: false, noticeMessage: 'Folder deleted'));
      await load(silent: true);
    } on ApiException catch (err) {
      emit(state.copyWith(mutating: false, noticeMessage: err.message));
    } catch (_) {
      emit(state.copyWith(mutating: false, noticeMessage: 'Failed to delete folder.'));
    }
  }
}
