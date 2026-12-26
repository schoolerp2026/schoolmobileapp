import 'package:school_erp_app/features/employee_attendance/pages/attendance_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:school_erp_app/app/routes.dart';
import 'package:school_erp_app/core/config/access_modules.dart';
import 'package:school_erp_app/core/session/auth_session_cubit.dart';
import 'package:school_erp_app/core/widgets/swipe_up_back_bar.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/home/widgets/access_profile_sheet.dart';
import 'package:school_erp_app/features/home/widgets/module_grid_card.dart';
import 'package:school_erp_app/features/home/widgets/portal_drawer.dart';

/// Landing screen after sign in. Displays a branded header, sidebar navigation drawer,
/// search bar, compact role/permission summary, and a 3-column grid of permitted modules.
class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final GlobalKey<ScaffoldState> _scaffoldKey = GlobalKey<ScaffoldState>();
  final TextEditingController _searchController = TextEditingController();

  bool _refreshing = false;
  String? _selectedGroupKey;
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _refresh() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    final error = await context.read<AuthSessionCubit>().refreshProfile();
    if (!mounted) return;
    setState(() => _refreshing = false);
    if (error != null && error.isNotEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error)),
      );
    }
  }

  void _openModule(
    BuildContext context,
    AccessModuleGroup group,
    AccessModuleItem item,
    UserProfile profile,
  ) {
    switch (item.key) {
      case 'my-fees':
        context.push(AppRoutes.myFees);
        return;
      case 'employee-attendance':
        context.push(AppRoutes.attendance);
        return;
      case 'attendance':
      case 'homework':
      case 'timetable':
      case 'syllabus':
      case 'lesson-planner':
      case 'exams':
      case 'teaching-materials':
        context.push('${AppRoutes.academics}?tab=${item.key}');
        return;
      case 'leave-apply':
        context.push(AppRoutes.leaveApply);
        return;
      case 'leave-history':
        context.push(AppRoutes.leaveHistory);
        return;
      case 'leave-requests':
        context.push(AppRoutes.leaveRequests);
        return;
      case 'leave-balances':
        context.push(AppRoutes.leaveBalances);
        return;
      case 'leave-types':
        context.push(AppRoutes.leaveTypes);
        return;
      case 'leave-calendar':
        context.push(AppRoutes.leaveCalendar);
        return;
      case 'leave-holidays':
        context.push(AppRoutes.leaveHolidays);
        return;
    }
    final granted = item.grantedPermissions(profile);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => ModulePermissionsSheet(
        group: group,
        item: item,
        grantedPermissions: granted,
      ),
    );
  }

  void _openProfileSheet(UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => AccessProfileSheet(
        profile: profile,
        refreshing: _refreshing,
        onRefresh: _refresh,
        onSignOut: () => context.read<AuthSessionCubit>().signOut(),
      ),
    );
  }

  void _handleTaskbarBack() {
    if (_scaffoldKey.currentState?.isDrawerOpen ?? false) {
      Navigator.of(context).pop();
      return;
    }
    if (_searchQuery.isNotEmpty) {
      _searchController.clear();
      setState(() => _searchQuery = '');
      return;
    }
    if (_selectedGroupKey != null) {
      setState(() => _selectedGroupKey = null);
      return;
    }
    Navigator.of(context).maybePop();
  }

  ModuleEntry? _findByKey(List<AccessModuleGroup> groups, String key) {
    for (final group in groups) {
      for (final item in group.items) {
        if (item.key == key) return ModuleEntry(group: group, item: item);
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final profile = context.select((AuthSessionCubit cubit) => cubit.state.profile);

    if (profile == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final groups = filterAccessModules(profile);
    final activeGroupKey = groups.any((g) => g.key == _selectedGroupKey) ? _selectedGroupKey : null;
    final activeGroup = activeGroupKey == null
        ? null
        : groups.firstWhere((g) => g.key == activeGroupKey);

    final allEntries = [
      for (final group in groups)
        for (final item in group.items) ModuleEntry(group: group, item: item),
    ];

    final term = _searchQuery.trim().toLowerCase();
    final filteredEntries = allEntries.where((entry) {
      if (activeGroupKey != null && entry.group.key != activeGroupKey) return false;
      if (term.isEmpty) return true;
      return entry.item.label.toLowerCase().contains(term) ||
          entry.item.description.toLowerCase().contains(term) ||
          entry.group.label.toLowerCase().contains(term);
    }).toList(growable: false);

    final timetableEntry = _findByKey(groups, 'timetable');
    final leaveShortcut = _findByKey(groups, 'leave-history') ??
        _findByKey(groups, 'leave-apply') ??
        _findByKey(groups, 'leave-requests');

    final hintExamples = allEntries.take(3).map((e) => e.item.label).join(', ');
    final searchHint = hintExamples.isEmpty
        ? 'Search modules'
        : 'Search ${allEntries.length} modules ($hintExamples...)';

    final sectionTitle = term.isNotEmpty
        ? 'Search Results'
        : (activeGroup?.label ?? 'All Modules');

    return Scaffold(
      key: _scaffoldKey,
      drawer: PortalDrawer(
        profile: profile,
        groups: groups,
        selectedGroupKey: activeGroupKey,
        onSelectGroup: (key) => setState(() => _selectedGroupKey = key),
        onOpenItem: (group, item) => _openModule(context, group, item, profile),
        onSignOut: () => context.read<AuthSessionCubit>().signOut(),
      ),
      body: Column(
        children: [
          _HomeTopBar(
            profile: profile,
            refreshing: _refreshing,
            onMenuTap: () => _scaffoldKey.currentState?.openDrawer(),
            onRefreshTap: _refresh,
          ),
          Expanded(
            child: RefreshIndicator(
              onRefresh: _refresh,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 20),
                children: [
                  TextField(
                    controller: _searchController,
                    onChanged: (value) => setState(() => _searchQuery = value),
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      hintText: searchHint,
                      prefixIcon: const Icon(Icons.search, size: 20),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              tooltip: 'Clear search',
                              icon: const Icon(Icons.close, size: 18),
                              onPressed: () {
                                _searchController.clear();
                                setState(() => _searchQuery = '');
                              },
                            )
                          : null,
                      filled: true,
                      fillColor: colors.surface,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide(color: colors.outlineVariant),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(28),
                        borderSide: BorderSide(color: colors.outlineVariant),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (profile.isEmployee && term.isEmpty && activeGroup == null) ...[
                    EmployeePunchCard(key: ValueKey(profile.employeeId)),
                    const SizedBox(height: 12),
                  ],
                  _CompactRoleCard(
                    profile: profile,
                    onTap: () => _openProfileSheet(profile),
                  ),
                  if ((profile.academicSession != null || profile.isStudent || profile.isTeacher) &&
                      term.isEmpty &&
                      activeGroup == null) ...[
                    const SizedBox(height: 10),
                    _AcademicSessionCard(
                      profile: profile,
                      onTap: () => context.push(AppRoutes.academics),
                    ),
                  ],
                  if (profile.isStudent && term.isEmpty && activeGroup == null) ...[
                    const SizedBox(height: 10),
                    _MyFeesQuickCard(
                      onTap: () => context.push(AppRoutes.myFees),
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          sectionTitle,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      if (activeGroupKey != null) ...[
                        TextButton(
                          onPressed: () => setState(() => _selectedGroupKey = null),
                          style: TextButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                          ),
                          child: const Text('Show all'),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Text(
                        '${filteredEntries.length} modules',
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (allEntries.isEmpty)
                    _EmptyAccessCard(
                      refreshing: _refreshing,
                      onRefresh: _refresh,
                    )
                  else if (filteredEntries.isEmpty)
                    Card(
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            Icon(Icons.search_off, size: 32, color: colors.onSurfaceVariant),
                            const SizedBox(height: 8),
                            Text(
                              'No modules match "$_searchQuery"',
                              style: theme.textTheme.titleSmall,
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 8),
                            OutlinedButton(
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                  _selectedGroupKey = null;
                                });
                              },
                              child: const Text('Reset Filters'),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: filteredEntries.length,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.92,
                      ),
                      itemBuilder: (context, index) {
                        final entry = filteredEntries[index];
                        return ModuleGridCard(
                          entry: entry,
                          onTap: () => _openModule(context, entry.group, entry.item, profile),
                        );
                      },
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: _HomeBottomBar(
        hasTimetable: timetableEntry != null,
        hasAcademicsShortcut: timetableEntry == null && (profile.isStudent || profile.isTeacher),
        hasLeave: leaveShortcut != null,
        hasMyFeesShortcut: profile.isStudent,
        onBackDrag: _handleTaskbarBack,
        onHomeTap: () {
          _searchController.clear();
          setState(() {
            _selectedGroupKey = null;
            _searchQuery = '';
          });
        },
        onSecondaryTap: () {
          if (timetableEntry != null) {
            _openModule(context, timetableEntry.group, timetableEntry.item, profile);
          } else if (profile.isStudent || profile.isTeacher) {
            context.push(AppRoutes.academics);
          } else {
            _scaffoldKey.currentState?.openDrawer();
          }
        },
        onLeaveTap: leaveShortcut == null
            ? null
            : () => _openModule(context, leaveShortcut.group, leaveShortcut.item, profile),
        onMyFeesTap: profile.isStudent ? () => context.push(AppRoutes.myFees) : null,
        onProfileTap: () => _openProfileSheet(profile),
      ),
    );
  }
}

class _HomeTopBar extends StatelessWidget {
  const _HomeTopBar({
    required this.profile,
    required this.refreshing,
    required this.onMenuTap,
    required this.onRefreshTap,
  });

  final UserProfile profile;
  final bool refreshing;
  final VoidCallback onMenuTap;
  final VoidCallback onRefreshTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final displayName = profile.fullName.isEmpty ? profile.email : profile.fullName;

    return Container(
      width: double.infinity,
      color: colors.primary,
      padding: EdgeInsets.fromLTRB(
        14,
        MediaQuery.paddingOf(context).top + 10,
        14,
        12,
      ),
      child: Row(
        children: [
          Material(
            color: colors.onPrimary.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: onMenuTap,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Icon(Icons.menu, color: colors.onPrimary, size: 22),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (profile.schoolName.isNotEmpty)
                  Text(
                    profile.schoolName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: colors.onPrimary.withValues(alpha: 0.85),
                    ),
                  ),
              ],
            ),
          ),
          if (profile.schoolCode.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(
                color: colors.onPrimary.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                profile.schoolCode,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: colors.onPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 8),
          ],
          Material(
            color: colors.onPrimary.withValues(alpha: 0.16),
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: refreshing ? null : onRefreshTap,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: refreshing
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: colors.onPrimary,
                        ),
                      )
                    : Icon(Icons.refresh, color: colors.onPrimary, size: 18),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompactRoleCard extends StatelessWidget {
  const _CompactRoleCard({
    required this.profile,
    required this.onTap,
  });

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    final primaryRole = profile.roles.isNotEmpty
        ? profile.roles.first.name
        : (profile.roleNames.isNotEmpty
              ? profile.roleNames.first
              : (profile.designation.isNotEmpty ? profile.designation : 'Account Access'));

    final locationSummary = profile.locations.isNotEmpty
        ? profile.locations.first.name
        : (profile.isCentralAdmin ? 'All Locations' : '');

    final metaParts = [
      if (profile.employeeId.isNotEmpty) profile.employeeId,
      if (profile.designation.isNotEmpty && profile.designation != primaryRole) profile.designation,
      if (locationSummary.isNotEmpty) locationSummary,
    ];

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.8)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              CircleAvatar(
                radius: 21,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                child: Text(
                  profile.initials,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: colors.onPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      primaryRole,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                    ),
                    if (metaParts.isNotEmpty)
                      Text(
                        metaParts.join(' · '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colors.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              if (profile.permissions.isNotEmpty) ...[
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    '${profile.permissions.length} perms',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: colors.onPrimaryContainer,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyAccessCard extends StatelessWidget {
  const _EmptyAccessCard({
    required this.refreshing,
    required this.onRefresh,
  });

  final bool refreshing;
  final VoidCallback onRefresh;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Icon(Icons.lock_outline, size: 36, color: colors.onSurfaceVariant),
            const SizedBox(height: 8),
            Text(
              'No module access assigned yet',
              style: theme.textTheme.titleSmall,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              'Ask your School Administrator to assign a Permission Group to your account.',
              style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: refreshing ? null : onRefresh,
              icon: const Icon(Icons.refresh, size: 18),
              label: const Text('Refresh Access'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AcademicSessionCard extends StatelessWidget {
  const _AcademicSessionCard({
    required this.profile,
    required this.onTap,
  });

  final UserProfile profile;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final sessionLabel = profile.academicSession?.name.isNotEmpty == true
        ? 'Academic Session · ${profile.academicSession!.name}'
        : 'Academic Session';

    final subtitle = profile.isStudent
        ? [
            if (profile.studentProfile?.classLabel.isNotEmpty == true)
              profile.studentProfile!.classLabel,
            'My Timetable, Homework & Results',
          ].join(' · ')
        : profile.isTeacher
            ? '${profile.teacherProfile!.assignedClasses.length} classes · ${profile.teacherProfile!.assignedSubjects.length} subjects (My Scope)'
            : 'View academic schedule and session';

    return Material(
      color: colors.primaryContainer.withValues(alpha: 0.35),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                child: const Icon(Icons.auto_stories_outlined, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sessionLabel,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _MyFeesQuickCard extends StatelessWidget {
  const _MyFeesQuickCard({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Material(
      color: colors.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.primary.withValues(alpha: 0.25)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          child: Row(
            children: [
              CircleAvatar(
                radius: 18,
                backgroundColor: colors.primary,
                foregroundColor: colors.onPrimary,
                child: const Icon(Icons.account_balance_wallet_outlined, size: 18),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'My Fees & Online Payment',
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: colors.primary,
                      ),
                    ),
                    Text(
                      'Pay monthly fee installments via Razorpay & view receipts',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: colors.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.primary),
            ],
          ),
        ),
      ),
    );
  }
}

class _HomeBottomBar extends StatelessWidget {
  const _HomeBottomBar({
    required this.hasTimetable,
    this.hasAcademicsShortcut = false,
    required this.hasLeave,
    this.hasMyFeesShortcut = false,
    required this.onBackDrag,
    required this.onHomeTap,
    required this.onSecondaryTap,
    required this.onLeaveTap,
    this.onMyFeesTap,
    required this.onProfileTap,
  });

  final bool hasTimetable;
  final bool hasAcademicsShortcut;
  final bool hasLeave;
  final bool hasMyFeesShortcut;
  final VoidCallback onBackDrag;
  final VoidCallback onHomeTap;
  final VoidCallback onSecondaryTap;
  final VoidCallback? onLeaveTap;
  final VoidCallback? onMyFeesTap;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final items = <_BottomItem>[
      _BottomItem(
        icon: Icons.home,
        label: 'Home',
        active: true,
        onTap: onHomeTap,
      ),
      _BottomItem(
        icon: hasTimetable
            ? Icons.schedule_outlined
            : (hasAcademicsShortcut ? Icons.auto_stories_outlined : Icons.menu_open_outlined),
        label: hasTimetable ? 'Timetable' : (hasAcademicsShortcut ? 'Academics' : 'Sidebar'),
        active: false,
        onTap: onSecondaryTap,
      ),
      if (hasMyFeesShortcut && onMyFeesTap != null)
        _BottomItem(
          icon: Icons.account_balance_wallet_outlined,
          label: 'My Fees',
          active: false,
          onTap: onMyFeesTap!,
        )
      else if (hasLeave && onLeaveTap != null)
        _BottomItem(
          icon: Icons.calendar_month_outlined,
          label: 'Leave',
          active: false,
          onTap: onLeaveTap!,
        ),
      _BottomItem(
        icon: Icons.person_outline,
        label: 'Profile',
        active: false,
        onTap: onProfileTap,
      ),
    ];

    return DecoratedBox(
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border(top: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7))),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SwipeUpBackHandle(onBack: onBackDrag),
            SizedBox(
              height: 54,
              child: Row(
                children: [
                  for (final item in items)
                    Expanded(
                      child: InkWell(
                        onTap: item.onTap,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              item.icon,
                              size: 22,
                              color: item.active ? colors.primary : colors.onSurfaceVariant,
                            ),
                            const SizedBox(height: 3),
                            Text(
                              item.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: item.active ? FontWeight.w600 : FontWeight.w500,
                                color: item.active ? colors.primary : colors.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _BottomItem {
  const _BottomItem({
    required this.icon,
    required this.label,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool active;
  final VoidCallback onTap;
}
