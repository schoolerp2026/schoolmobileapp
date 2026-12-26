import 'package:equatable/equatable.dart';

String _str(Object? value) => value?.toString() ?? '';

int _int(Object? value, [int fallback = 0]) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  return int.tryParse(value?.toString() ?? '') ?? fallback;
}

Map<String, Object?> _map(Object? value) =>
    value is Map<String, Object?> ? value : const {};

List<Map<String, Object?>> _mapList(Object? value) {
  if (value is! List<Object?>) return const [];
  return [
    for (final item in value)
      if (item is Map<String, Object?>) item,
  ];
}

class TeachingMaterialFolderItem extends Equatable {
  const TeachingMaterialFolderItem({
    required this.id,
    required this.kind,
    required this.name,
    this.subtitle = '',
    this.tag = '',
    this.classId = '',
    this.className = '',
    this.sectionName = '',
    this.academicYearId = '',
    this.isCurrent = false,
    this.itemCount = 0,
    this.canRename = false,
    this.canDelete = false,
  });

  factory TeachingMaterialFolderItem.fromJson(Map<String, Object?> json) {
    return TeachingMaterialFolderItem(
      id: _str(json['id']),
      kind: _str(json['kind']),
      name: _str(json['name']),
      subtitle: _str(json['subtitle']),
      tag: _str(json['tag']),
      classId: _str(json['classId']),
      className: _str(json['className']),
      sectionName: _str(json['sectionName']),
      academicYearId: _str(json['academicYearId']),
      isCurrent: json['isCurrent'] == true,
      itemCount: _int(json['itemCount']),
      canRename: json['canRename'] == true,
      canDelete: json['canDelete'] == true,
    );
  }

  final String id;
  final String kind;
  final String name;
  final String subtitle;
  final String tag;
  final String classId;
  final String className;
  final String sectionName;
  final String academicYearId;
  final bool isCurrent;
  final int itemCount;
  final bool canRename;
  final bool canDelete;

  @override
  List<Object?> get props => [
        id,
        kind,
        name,
        subtitle,
        tag,
        classId,
        className,
        sectionName,
        academicYearId,
        isCurrent,
        itemCount,
        canRename,
        canDelete,
      ];
}

class TeachingMaterialFileItem extends Equatable {
  const TeachingMaterialFileItem({
    required this.id,
    required this.title,
    this.description = '',
    this.visibility = 'PRIVATE',
    this.classId = '',
    this.className = '',
    this.sectionName = '',
    this.academicYearId = '',
    this.academicYearName = '',
    this.folderId = '',
    this.subjectId = '',
    this.subjectName = '',
    this.originalFilename = '',
    this.mimeType = '',
    this.fileSize = 0,
    this.uploadedByName = '',
    this.createdAt = '',
    this.canEdit = false,
    this.canDelete = false,
  });

  factory TeachingMaterialFileItem.fromJson(Map<String, Object?> json) {
    return TeachingMaterialFileItem(
      id: _str(json['id']),
      title: _str(json['title']),
      description: _str(json['description']),
      visibility: _str(json['visibility']).isEmpty ? 'PRIVATE' : _str(json['visibility']),
      classId: _str(json['classId']),
      className: _str(json['className']),
      sectionName: _str(json['sectionName']),
      academicYearId: _str(json['academicYearId']),
      academicYearName: _str(json['academicYearName']),
      folderId: _str(json['folderId']),
      subjectId: _str(json['subjectId']),
      subjectName: _str(json['subjectName']),
      originalFilename: _str(json['originalFilename']),
      mimeType: _str(json['mimeType']),
      fileSize: _int(json['fileSize']),
      uploadedByName: _str(json['uploadedByName']),
      createdAt: _str(json['createdAt']),
      canEdit: json['canEdit'] == true,
      canDelete: json['canDelete'] == true,
    );
  }

  final String id;
  final String title;
  final String description;
  final String visibility;
  final String classId;
  final String className;
  final String sectionName;
  final String academicYearId;
  final String academicYearName;
  final String folderId;
  final String subjectId;
  final String subjectName;
  final String originalFilename;
  final String mimeType;
  final int fileSize;
  final String uploadedByName;
  final String createdAt;
  final bool canEdit;
  final bool canDelete;

  bool get isImage => mimeType.startsWith('image/');
  bool get isPdf => mimeType == 'application/pdf';

  String get classLabel => sectionName.isEmpty ? className : '$className - $sectionName';

  @override
  List<Object?> get props => [
        id,
        title,
        description,
        visibility,
        classId,
        className,
        sectionName,
        academicYearId,
        academicYearName,
        folderId,
        subjectId,
        subjectName,
        originalFilename,
        mimeType,
        fileSize,
        uploadedByName,
        createdAt,
        canEdit,
        canDelete,
      ];
}

class TeachingMaterialBreadcrumb extends Equatable {
  const TeachingMaterialBreadcrumb({
    required this.label,
    required this.level,
    this.className = '',
    this.sectionName = '',
    this.academicYearId = '',
    this.folderId = '',
  });

  factory TeachingMaterialBreadcrumb.fromJson(Map<String, Object?> json) {
    return TeachingMaterialBreadcrumb(
      label: _str(json['label']),
      level: _str(json['level']),
      className: _str(json['className']),
      sectionName: _str(json['sectionName']),
      academicYearId: _str(json['academicYearId']),
      folderId: _str(json['folderId']),
    );
  }

  final String label;
  final String level;
  final String className;
  final String sectionName;
  final String academicYearId;
  final String folderId;

  @override
  List<Object?> get props => [label, level, className, sectionName, academicYearId, folderId];
}

class TeachingMaterialLocationContext extends Equatable {
  const TeachingMaterialLocationContext({
    required this.classId,
    required this.className,
    required this.sectionName,
    required this.academicYearId,
    required this.academicYearName,
    this.folderId = '',
  });

  factory TeachingMaterialLocationContext.fromJson(Map<String, Object?> json) {
    return TeachingMaterialLocationContext(
      classId: _str(json['classId']),
      className: _str(json['className']),
      sectionName: _str(json['sectionName']),
      academicYearId: _str(json['academicYearId']),
      academicYearName: _str(json['academicYearName']),
      folderId: _str(json['folderId']),
    );
  }

  final String classId;
  final String className;
  final String sectionName;
  final String academicYearId;
  final String academicYearName;
  final String folderId;

  @override
  List<Object?> get props => [
        classId,
        className,
        sectionName,
        academicYearId,
        academicYearName,
        folderId,
      ];
}

class TeachingMaterialSubjectOption extends Equatable {
  const TeachingMaterialSubjectOption({required this.id, required this.name});

  factory TeachingMaterialSubjectOption.fromJson(Map<String, Object?> json) {
    return TeachingMaterialSubjectOption(id: _str(json['id']), name: _str(json['name']));
  }

  final String id;
  final String name;

  @override
  List<Object?> get props => [id, name];
}

class TeachingMaterialPeriodOption extends Equatable {
  const TeachingMaterialPeriodOption({
    required this.id,
    required this.schoolClassId,
    required this.className,
    required this.sectionName,
    required this.academicYearId,
    this.subjectId = '',
    this.subjectName = '',
    this.dayOfWeek = '',
    this.periodName = '',
    this.startTime = '',
    this.endTime = '',
  });

  factory TeachingMaterialPeriodOption.fromJson(Map<String, Object?> json) {
    return TeachingMaterialPeriodOption(
      id: _str(json['id']),
      schoolClassId: _str(json['schoolClassId']),
      className: _str(json['className']),
      sectionName: _str(json['sectionName']),
      academicYearId: _str(json['academicYearId']),
      subjectId: _str(json['subjectId']),
      subjectName: _str(json['subjectName']),
      dayOfWeek: _str(json['dayOfWeek']),
      periodName: _str(json['periodName']),
      startTime: _str(json['startTime']),
      endTime: _str(json['endTime']),
    );
  }

  final String id;
  final String schoolClassId;
  final String className;
  final String sectionName;
  final String academicYearId;
  final String subjectId;
  final String subjectName;
  final String dayOfWeek;
  final String periodName;
  final String startTime;
  final String endTime;

  String get displayLabel {
    final time = startTime.isNotEmpty && endTime.isNotEmpty ? ' ($startTime–$endTime)' : '';
    final subj = subjectName.isNotEmpty ? ' · $subjectName' : '';
    return '$dayOfWeek · $periodName$time$subj';
  }

  @override
  List<Object?> get props => [
        id,
        schoolClassId,
        className,
        sectionName,
        academicYearId,
        subjectId,
        subjectName,
        dayOfWeek,
        periodName,
        startTime,
        endTime,
      ];
}

class TeachingMaterialDriveContext extends Equatable {
  const TeachingMaterialDriveContext({
    this.isAdmin = false,
    this.isStudent = false,
    this.teacherRestricted = false,
    this.canUpload = false,
    this.subjects = const [],
    this.assignedPeriods = const [],
  });

  factory TeachingMaterialDriveContext.fromJson(Map<String, Object?> json) {
    return TeachingMaterialDriveContext(
      isAdmin: json['isAdmin'] == true,
      isStudent: json['isStudent'] == true,
      teacherRestricted: json['teacherRestricted'] == true,
      canUpload: json['canUpload'] == true,
      subjects: [
        for (final row in _mapList(json['subjects'])) TeachingMaterialSubjectOption.fromJson(row),
      ],
      assignedPeriods: [
        for (final row in _mapList(json['assignedPeriods']))
          TeachingMaterialPeriodOption.fromJson(row),
      ],
    );
  }

  final bool isAdmin;
  final bool isStudent;
  final bool teacherRestricted;
  final bool canUpload;
  final List<TeachingMaterialSubjectOption> subjects;
  final List<TeachingMaterialPeriodOption> assignedPeriods;

  @override
  List<Object?> get props => [
        isAdmin,
        isStudent,
        teacherRestricted,
        canUpload,
        subjects,
        assignedPeriods,
      ];
}

class TeachingMaterialsBrowseData extends Equatable {
  const TeachingMaterialsBrowseData({
    required this.level,
    this.locationContext,
    this.breadcrumbs = const [],
    this.folders = const [],
    this.files = const [],
    this.context = const TeachingMaterialDriveContext(),
  });

  factory TeachingMaterialsBrowseData.fromJson(Map<String, Object?> json) {
    final locMap = _map(json['locationContext']);
    final ctxMap = _map(json['context']);
    return TeachingMaterialsBrowseData(
      level: _str(json['level']),
      locationContext: locMap.isNotEmpty ? TeachingMaterialLocationContext.fromJson(locMap) : null,
      breadcrumbs: [
        for (final row in _mapList(json['breadcrumbs'])) TeachingMaterialBreadcrumb.fromJson(row),
      ],
      folders: [
        for (final row in _mapList(json['folders'])) TeachingMaterialFolderItem.fromJson(row),
      ],
      files: [
        for (final row in _mapList(json['files'])) TeachingMaterialFileItem.fromJson(row),
      ],
      context: ctxMap.isNotEmpty
          ? TeachingMaterialDriveContext.fromJson(ctxMap)
          : const TeachingMaterialDriveContext(),
    );
  }

  final String level;
  final TeachingMaterialLocationContext? locationContext;
  final List<TeachingMaterialBreadcrumb> breadcrumbs;
  final List<TeachingMaterialFolderItem> folders;
  final List<TeachingMaterialFileItem> files;
  final TeachingMaterialDriveContext context;

  bool get isInsideYearOrFolder => level == 'YEAR' || level == 'FOLDER';

  @override
  List<Object?> get props => [level, locationContext, breadcrumbs, folders, files, context];
}

class TeachingMaterialAccessUrl extends Equatable {
  const TeachingMaterialAccessUrl({
    required this.id,
    required this.title,
    required this.originalFilename,
    required this.mimeType,
    required this.url,
  });

  factory TeachingMaterialAccessUrl.fromJson(Map<String, Object?> json) {
    return TeachingMaterialAccessUrl(
      id: _str(json['id']),
      title: _str(json['title']),
      originalFilename: _str(json['originalFilename']),
      mimeType: _str(json['mimeType']),
      url: _str(json['url']),
    );
  }

  final String id;
  final String title;
  final String originalFilename;
  final String mimeType;
  final String url;

  @override
  List<Object?> get props => [id, title, originalFilename, mimeType, url];
}
