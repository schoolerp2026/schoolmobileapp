import 'package:flutter/material.dart';
import 'package:school_erp_app/core/config/access_modules.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';
import 'package:school_erp_app/features/home/widgets/module_grid_card.dart';

const _shortcutOrder = <String>[
  'my-fees',
  'teaching-materials',
  'leave-holidays',
  'leave-balances',
  'leave-calendar',
  'leave-apply',
  'leave-history',
  'leave-requests',
  'timetable',
  'attendance',
  'homework',
];

class PortalDrawer extends StatelessWidget {
  const PortalDrawer({
    super.key,
    required this.profile,
    required this.groups,
    required this.selectedGroupKey,
    required this.onSelectGroup,
    required this.onOpenItem,
    required this.onSignOut,
  });

  final UserProfile profile;
  final List<AccessModuleGroup> groups;
  final String? selectedGroupKey;
  final ValueChanged<String?> onSelectGroup;
  final void Function(AccessModuleGroup group, AccessModuleItem item) onOpenItem;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final totalModules = groups.fold<int>(0, (sum, group) => sum + group.items.length);
    final allEntries = [
      for (final group in groups)
        for (final item in group.items) ModuleEntry(group: group, item: item),
    ];
    final byKey = {for (final entry in allEntries) entry.item.key: entry};
    final shortcuts = [
      for (final key in _shortcutOrder)
        if (byKey.containsKey(key)) byKey[key]!,
    ];

    final subtitleParts = [
      if (profile.employeeId.isNotEmpty) profile.employeeId,
      if (profile.designation.isNotEmpty) profile.designation,
      if (profile.employeeId.isEmpty && profile.designation.isEmpty && profile.email.isNotEmpty)
        profile.email,
    ];

    final locationLabel = profile.locations.isNotEmpty
        ? (profile.locations.first.code.isEmpty
              ? profile.locations.first.name
              : '${profile.locations.first.name} (${profile.locations.first.code})')
        : 'All School Locations';

    return Drawer(
      backgroundColor: colors.surface,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.zero),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            color: colors.primary,
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 14,
              10,
              14,
            ),
            child: Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: colors.onPrimary.withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.school_outlined, size: 20, color: colors.primary),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        profile.schoolName.isEmpty ? 'Educript School' : profile.schoolName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: colors.onPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (profile.schoolCode.isNotEmpty)
                        Text(
                          profile.schoolCode,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: colors.onPrimary.withValues(alpha: 0.8),
                          ),
                        ),
                    ],
                  ),
                ),
                IconButton(
                  tooltip: 'Close menu',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(Icons.close, color: colors.onPrimary, size: 20),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 20,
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
                        profile.fullName.isEmpty ? profile.email : profile.fullName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (subtitleParts.isNotEmpty)
                        Text(
                          subtitleParts.join(' · '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
              children: [
                const _SectionHeading('PORTAL NAVIGATION'),
                const SizedBox(height: 6),
                _DrawerNavTile(
                  icon: Icons.grid_view_outlined,
                  label: 'All Modules',
                  trailingCount: totalModules,
                  selected: selectedGroupKey == null,
                  onTap: () {
                    Navigator.of(context).pop();
                    onSelectGroup(null);
                  },
                ),
                for (final group in groups)
                  _DrawerNavTile(
                    icon: group.icon,
                    label: group.label,
                    trailingCount: group.items.length,
                    selected: selectedGroupKey == group.key,
                    onTap: () {
                      Navigator.of(context).pop();
                      onSelectGroup(group.key);
                    },
                  ),
                if (shortcuts.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  const _SectionHeading('QUICK SHORTCUTS'),
                  const SizedBox(height: 6),
                  for (final entry in shortcuts)
                    _DrawerActionTile(
                      icon: entry.item.icon,
                      label: entry.item.label,
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenItem(entry.group, entry.item);
                      },
                    ),
                ],
                if (allEntries.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  const Divider(height: 1),
                  const SizedBox(height: 12),
                  const _SectionHeading('ALL PERMITTED MODULES'),
                  const SizedBox(height: 6),
                  for (final entry in allEntries)
                    _DrawerActionTile(
                      icon: entry.item.icon,
                      label: entry.item.label,
                      onTap: () {
                        Navigator.of(context).pop();
                        onOpenItem(entry.group, entry.item);
                      },
                    ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: colors.surfaceContainerHighest.withValues(alpha: 0.55),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 16,
                          color: colors.primary,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            locationLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () {
                        Navigator.of(context).pop();
                        onSignOut();
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: colors.surfaceContainerHighest.withValues(alpha: 0.7),
                        foregroundColor: colors.onSurface,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      icon: const Icon(Icons.logout, size: 18),
                      label: const Text('Sign Out'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Text(
        text,
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 0.7,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _DrawerNavTile extends StatelessWidget {
  const _DrawerNavTile({
    required this.icon,
    required this.label,
    required this.trailingCount,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final int trailingCount;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: selected ? colors.primaryContainer.withValues(alpha: 0.75) : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                Icon(
                  icon,
                  size: 19,
                  color: selected ? colors.primary : colors.onSurfaceVariant,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                      color: selected ? colors.primary : colors.onSurface,
                    ),
                  ),
                ),
                Text(
                  '$trailingCount',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: selected ? colors.primary : colors.onSurfaceVariant,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DrawerActionTile extends StatelessWidget {
  const _DrawerActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
            child: Row(
              children: [
                Icon(icon, size: 18, color: colors.onSurfaceVariant),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colors.onSurface,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
