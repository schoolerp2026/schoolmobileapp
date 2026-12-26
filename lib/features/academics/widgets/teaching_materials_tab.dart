import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/features/academics/bloc/teaching_materials_cubit.dart';
import 'package:school_erp_app/features/academics/data/teaching_material_models.dart';
import 'package:school_erp_app/features/academics/repository/teaching_materials_repository.dart';
import 'package:school_erp_app/features/academics/services/material_file_picker.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

class TeachingMaterialsTabView extends StatelessWidget {
  const TeachingMaterialsTabView({
    super.key,
    required this.profile,
    this.repository,
    this.fileService,
  });

  final UserProfile profile;
  final TeachingMaterialsRepository? repository;
  final MaterialFileService? fileService;

  @override
  Widget build(BuildContext context) {
    final session = context.select((AuthSessionCubit c) => c.state.session);
    if (session == null) {
      return const Center(child: CircularProgressIndicator());
    }

    return BlocProvider(
      create: (ctx) => TeachingMaterialsCubit(
        repository: repository ?? ctx.read<TeachingMaterialsRepository>(),
        session: session,
        profile: profile,
      )..load(),
      child: _TeachingMaterialsBody(
        profile: profile,
        fileService: fileService ?? MaterialFileService(),
      ),
    );
  }
}

class _TeachingMaterialsBody extends StatefulWidget {
  const _TeachingMaterialsBody({
    required this.profile,
    required this.fileService,
  });

  final UserProfile profile;
  final MaterialFileService fileService;

  @override
  State<_TeachingMaterialsBody> createState() => _TeachingMaterialsBodyState();
}

class _TeachingMaterialsBodyState extends State<_TeachingMaterialsBody> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openMaterial(
    BuildContext context,
    TeachingMaterialsCubit cubit,
    TeachingMaterialFileItem item, {
    bool download = false,
  }) async {
    final access = await cubit.fetchFileUrl(item.id, download: download);
    if (!context.mounted || access == null || access.url.isEmpty) return;

    if (!download && item.isImage) {
      await showDialog<void>(
        context: context,
        builder: (dialogCtx) => AlertDialog(
          title: Text(item.title, maxLines: 2, overflow: TextOverflow.ellipsis),
          content: ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 360),
            child: Image.network(
              access.url,
              fit: BoxFit.contain,
              errorBuilder: (_, _, _) => Text('Preview unavailable: ${item.originalFilename}'),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(),
              child: const Text('Close'),
            ),
            FilledButton.icon(
              onPressed: () async {
                Navigator.of(dialogCtx).pop();
                await widget.fileService.openExternalUrl(access.url);
              },
              icon: const Icon(Icons.open_in_new, size: 16),
              label: const Text('Open / Save'),
            ),
          ],
        ),
      );
      return;
    }

    final opened = await widget.fileService.openExternalUrl(access.url);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text('Link ready for ${access.originalFilename}')),
        );
    }
  }

  Future<void> _showCreateFolderDialog(
    BuildContext context,
    TeachingMaterialsCubit cubit,
  ) async {
    final controller = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('New Folder'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(
            labelText: 'Folder Name',
            hintText: 'e.g. Chapter 1 Notes',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogCtx).pop(true),
            child: const Text('Create'),
          ),
        ],
      ),
    );
    if (ok == true && controller.text.trim().isNotEmpty) {
      await cubit.createFolder(controller.text.trim());
    }
  }

  Future<void> _showUploadSheet(
    BuildContext context,
    TeachingMaterialsCubit cubit,
    TeachingMaterialsBrowseData data,
  ) async {
    final loc = data.locationContext;
    if (loc == null) return;
    final periodsForClass = data.context.assignedPeriods
        .where((p) => p.schoolClassId == loc.classId)
        .toList(growable: false);

    String selectedPeriodId = '';
    String selectedSubjectId = cubit.state.subjectId;
    String visibility = 'PRIVATE';
    final titleController = TextEditingController();
    final descController = TextEditingController();
    List<PickedMaterialFile> picked = const [];
    bool submitting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (modalCtx, setModalState) {
          final theme = Theme.of(modalCtx);
          final colors = theme.colorScheme;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              8,
              16,
              MediaQuery.viewInsetsOf(modalCtx).bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Upload to ${loc.className}${loc.sectionName == '__GENERAL__' || loc.sectionName.isEmpty ? '' : ' - ${loc.sectionName}'}',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Visible only to students in this class & section (${loc.academicYearName}).',
                    style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  if (periodsForClass.isNotEmpty) ...[
                    DropdownButtonFormField<String>(
                      isExpanded: true,
                      initialValue: selectedPeriodId.isEmpty ? null : selectedPeriodId,
                      decoration: const InputDecoration(
                        isDense: true,
                        labelText: 'Assigned Period (Auto-selects Subject)',
                      ),
                      items: [
                        for (final p in periodsForClass)
                          DropdownMenuItem(
                            value: p.id,
                            child: Text(p.displayLabel, overflow: TextOverflow.ellipsis),
                          ),
                      ],
                      onChanged: submitting
                          ? null
                          : (val) {
                              setModalState(() {
                                selectedPeriodId = val ?? '';
                                final match = periodsForClass
                                    .where((p) => p.id == selectedPeriodId)
                                    .firstOrNull;
                                if (match != null && match.subjectId.isNotEmpty) {
                                  selectedSubjectId = match.subjectId;
                                }
                              });
                            },
                    ),
                    const SizedBox(height: 10),
                  ],
                  DropdownButtonFormField<String>(
                    isExpanded: true,
                    initialValue: selectedSubjectId.isEmpty ? null : selectedSubjectId,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Subject (Optional)',
                    ),
                    items: [
                      for (final s in data.context.subjects)
                        DropdownMenuItem(value: s.id, child: Text(s.name)),
                    ],
                    onChanged: submitting
                        ? null
                        : (val) => setModalState(() => selectedSubjectId = val ?? ''),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: titleController,
                    enabled: !submitting,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Material Title (Optional for single file)',
                      hintText: 'e.g. Algebra Chapter 4 Notes',
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    controller: descController,
                    enabled: !submitting,
                    maxLines: 2,
                    decoration: const InputDecoration(
                      isDense: true,
                      labelText: 'Description / Instructions (Optional)',
                    ),
                  ),
                  const SizedBox(height: 10),
                  SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'PRIVATE', label: Text('Class Signed Only')),
                      ButtonSegment(value: 'PUBLIC', label: Text('Shared Link')),
                    ],
                    selected: {visibility},
                    onSelectionChanged: submitting
                        ? null
                        : (val) => setModalState(() => visibility = val.first),
                  ),
                  const SizedBox(height: 12),
                  OutlinedButton.icon(
                    onPressed: submitting
                        ? null
                        : () async {
                            final files = await widget.fileService.pickFiles();
                            if (files.isNotEmpty) {
                              setModalState(() => picked = files);
                            }
                          },
                    icon: const Icon(Icons.attach_file),
                    label: Text(
                      picked.isEmpty
                          ? 'Choose Files (PDF, Image, Word, Excel)'
                          : '${picked.length} file${picked.length == 1 ? '' : 's'} selected (${picked.map((f) => f.name).join(', ')})',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(height: 14),
                  FilledButton.icon(
                    onPressed: (submitting || picked.isEmpty)
                        ? null
                        : () async {
                            setModalState(() => submitting = true);
                            final ok = await cubit.uploadFiles(
                              files: picked,
                              subjectId: selectedSubjectId,
                              title: titleController.text,
                              description: descController.text,
                              visibility: visibility,
                            );
                            if (modalCtx.mounted) {
                              if (ok) {
                                Navigator.of(modalCtx).pop();
                              } else {
                                setModalState(() => submitting = false);
                              }
                            }
                          },
                    icon: submitting
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.upload_file),
                    label: const Text('Upload Material'),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return BlocConsumer<TeachingMaterialsCubit, TeachingMaterialsState>(
      listenWhen: (p, n) => p.noticeMessage != n.noticeMessage,
      listener: (context, state) {
        if (state.noticeMessage.isNotEmpty) {
          ScaffoldMessenger.of(context)
            ..hideCurrentSnackBar()
            ..showSnackBar(SnackBar(content: Text(state.noticeMessage)));
          context.read<TeachingMaterialsCubit>().clearNotice();
        }
      },
      builder: (context, state) {
        final cubit = context.read<TeachingMaterialsCubit>();
        final data = state.driveData;

        if (state.loading && data == null) {
          return const Center(child: CircularProgressIndicator());
        }

        if (state.error.isNotEmpty && data == null) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.error_outline, size: 36, color: colors.error),
                  const SizedBox(height: 8),
                  Text(state.error, textAlign: TextAlign.center),
                  const SizedBox(height: 12),
                  OutlinedButton(onPressed: cubit.load, child: const Text('Retry')),
                ],
              ),
            ),
          );
        }

        final drive = data ?? const TeachingMaterialsBrowseData(level: 'ROOT');
        final ctx = drive.context;
        final allowUploadHere =
            drive.isInsideYearOrFolder && ctx.canUpload && drive.locationContext != null;

        return RefreshIndicator(
          onRefresh: cubit.load,
          child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: colors.primaryContainer.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            ctx.isStudent ? Icons.school_outlined : Icons.verified_user_outlined,
                            size: 16,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              ctx.isStudent
                                  ? 'Your Class & Section Materials'
                                  : (ctx.teacherRestricted
                                      ? 'My Created Materials · Assigned Periods'
                                      : 'All School Teaching Materials'),
                              style: theme.textTheme.labelMedium?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: colors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: cubit.setSearch,
                onChanged: (value) {
                  if (value.isEmpty && state.search.isNotEmpty) {
                    cubit.setSearch('');
                  }
                },
                decoration: InputDecoration(
                  isDense: true,
                  hintText: ctx.isStudent ? 'Search class materials...' : 'Search my materials...',
                  prefixIcon: const Icon(Icons.search, size: 20),
                  suffixIcon: IconButton(
                    tooltip: 'Search',
                    icon: const Icon(Icons.arrow_forward, size: 18),
                    onPressed: () => cubit.setSearch(_searchController.text),
                  ),
                ),
              ),
              if (drive.breadcrumbs.length > 1 || drive.isInsideYearOrFolder) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    IconButton(
                      tooltip: 'Back folder',
                      onPressed: cubit.goBackFolder,
                      icon: const Icon(Icons.arrow_back, size: 18),
                    ),
                    Expanded(
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: Row(
                          children: [
                            for (var i = 0; i < drive.breadcrumbs.length; i++) ...[
                              if (i > 0)
                                Icon(Icons.chevron_right, size: 16, color: colors.onSurfaceVariant),
                              TextButton(
                                onPressed: i == drive.breadcrumbs.length - 1
                                    ? null
                                    : () => cubit.selectBreadcrumb(drive.breadcrumbs[i]),
                                style: TextButton.styleFrom(
                                  visualDensity: VisualDensity.compact,
                                  padding: const EdgeInsets.symmetric(horizontal: 6),
                                ),
                                child: Text(drive.breadcrumbs[i].label),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ],
              if (drive.isInsideYearOrFolder && ctx.subjects.isNotEmpty) ...[
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: state.subjectId.isEmpty ? '' : state.subjectId,
                  decoration: const InputDecoration(isDense: true, labelText: 'Filter by Subject'),
                  items: [
                    const DropdownMenuItem(value: '', child: Text('All Subjects')),
                    for (final sub in ctx.subjects)
                      DropdownMenuItem(value: sub.id, child: Text(sub.name)),
                  ],
                  onChanged: (val) => cubit.setSubjectFilter(val ?? ''),
                ),
              ],
              if (allowUploadHere) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: state.mutating ? null : () => _showCreateFolderDialog(context, cubit),
                        icon: const Icon(Icons.create_new_folder_outlined, size: 18),
                        label: const Text('New Folder'),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: FilledButton.icon(
                        onPressed:
                            state.mutating ? null : () => _showUploadSheet(context, cubit, drive),
                        icon: const Icon(Icons.upload_file_outlined, size: 18),
                        label: const Text('Upload Material'),
                      ),
                    ),
                  ],
                ),
              ],
              const SizedBox(height: 14),
              if (drive.folders.isEmpty && drive.files.isEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      children: [
                        Icon(Icons.folder_open_outlined, size: 40, color: colors.onSurfaceVariant),
                        const SizedBox(height: 10),
                        Text(
                          drive.isInsideYearOrFolder
                              ? 'No materials in this folder yet'
                              : 'No folders available',
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          ctx.isStudent
                              ? 'Materials shared by your class & section teachers will appear here.'
                              : (allowUploadHere
                                  ? 'Tap Upload Material or New Folder above to add materials for this class.'
                                  : 'No assigned class periods match this view yet.'),
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ),
              if (drive.folders.isNotEmpty) ...[
                Text(
                  'FOLDERS',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                for (final folder in drive.folders)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: ListTile(
                        onTap: () => cubit.openFolder(folder),
                        leading: CircleAvatar(
                          backgroundColor: colors.primaryContainer,
                          foregroundColor: colors.primary,
                          child: Icon(_folderIcon(folder.kind), size: 20),
                        ),
                        title: Text(
                          folder.name,
                          style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          folder.subtitle.isEmpty ? folder.tag : folder.subtitle,
                          style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
                        ),
                        trailing: folder.kind == 'FOLDER' && folder.canDelete
                            ? IconButton(
                                tooltip: 'Delete folder',
                                icon: Icon(Icons.delete_outline, color: colors.error, size: 20),
                                onPressed: () => cubit.deleteFolder(folder.id),
                              )
                            : const Icon(Icons.chevron_right),
                      ),
                    ),
                  ),
                const SizedBox(height: 8),
              ],
              if (drive.files.isNotEmpty) ...[
                Text(
                  'MATERIALS (${drive.files.length})',
                  style: theme.textTheme.labelSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: colors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 6),
                for (final item in drive.files)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  backgroundColor: colors.secondaryContainer,
                                  foregroundColor: colors.primary,
                                  child: Icon(_fileIcon(item), size: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        item.title,
                                        style: theme.textTheme.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        [
                                          item.classLabel,
                                          if (item.subjectName.isNotEmpty) item.subjectName,
                                          _formatBytes(item.fileSize),
                                        ].join(' · '),
                                        style: theme.textTheme.bodySmall?.copyWith(
                                          color: colors.onSurfaceVariant,
                                        ),
                                      ),
                                      if (item.uploadedByName.isNotEmpty)
                                        Text(
                                          'Shared by ${item.uploadedByName}',
                                          style: theme.textTheme.labelSmall?.copyWith(
                                            color: colors.onSurfaceVariant,
                                          ),
                                        ),
                                    ],
                                  ),
                                ),
                                if (item.canDelete)
                                  IconButton(
                                    tooltip: 'Delete material',
                                    icon: Icon(Icons.delete_outline, color: colors.error, size: 20),
                                    onPressed: () => cubit.deleteMaterial(item.id),
                                  ),
                              ],
                            ),
                            if (item.description.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(item.description, style: theme.textTheme.bodySmall),
                            ],
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                TextButton.icon(
                                  onPressed: () => _openMaterial(context, cubit, item),
                                  icon: const Icon(Icons.visibility_outlined, size: 16),
                                  label: const Text('View'),
                                ),
                                const SizedBox(width: 6),
                                FilledButton.tonalIcon(
                                  onPressed: () => _openMaterial(context, cubit, item, download: true),
                                  icon: const Icon(Icons.download_outlined, size: 16),
                                  label: const Text('Download'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  IconData _folderIcon(String kind) {
    return switch (kind) {
      'CLASS' => Icons.class_outlined,
      'SECTION' => Icons.folder_shared_outlined,
      'YEAR' => Icons.calendar_month_outlined,
      _ => Icons.folder_outlined,
    };
  }

  IconData _fileIcon(TeachingMaterialFileItem item) {
    if (item.isImage) return Icons.image_outlined;
    if (item.isPdf) return Icons.picture_as_pdf_outlined;
    return Icons.description_outlined;
  }

  String _formatBytes(int bytes) {
    if (bytes <= 0) return 'File';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }
}
