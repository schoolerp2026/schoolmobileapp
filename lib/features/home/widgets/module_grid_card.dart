import 'package:flutter/material.dart';
import 'package:school_erp_app/core/config/access_modules.dart';

class ModuleEntry {
  const ModuleEntry({required this.group, required this.item});

  final AccessModuleGroup group;
  final AccessModuleItem item;
}

class ModuleBadgePalette {
  const ModuleBadgePalette({
    required this.background,
    required this.foreground,
  });

  final Color background;
  final Color foreground;
}

const _highlightedKeys = <String>{
  'leave-apply',
  'timetable',
  'attendance',
  'homework',
};

const _warmKeys = <String>{
  'leave-calendar',
  'leave-holidays',
};

ModuleBadgePalette moduleBadgePalette(
  BuildContext context,
  String groupKey,
  String itemKey,
) {
  final colors = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;

  if (_highlightedKeys.contains(itemKey)) {
    return ModuleBadgePalette(
      background: colors.primary,
      foreground: colors.onPrimary,
    );
  }
  if (groupKey == 'finance' || itemKey == 'my-payroll' || _warmKeys.contains(itemKey)) {
    return ModuleBadgePalette(
      background: isDark ? const Color(0xFF4A2B20) : const Color(0xFFFBE6DC),
      foreground: isDark ? const Color(0xFFFFCFC0) : const Color(0xFF6B2D18),
    );
  }
  return ModuleBadgePalette(
    background: colors.primaryContainer,
    foreground: colors.onPrimaryContainer,
  );
}

class ModuleGridCard extends StatelessWidget {
  const ModuleGridCard({
    super.key,
    required this.entry,
    required this.onTap,
  });

  final ModuleEntry entry;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final palette = moduleBadgePalette(context, entry.group.key, entry.item.key);

    return Material(
      color: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.outlineVariant.withValues(alpha: 0.7)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: palette.background,
                  shape: BoxShape.circle,
                ),
                child: Icon(entry.item.icon, size: 22, color: palette.foreground),
              ),
              const SizedBox(height: 8),
              Text(
                entry.item.label,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: theme.textTheme.labelMedium?.copyWith(
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ModulePermissionsSheet extends StatelessWidget {
  const ModulePermissionsSheet({
    super.key,
    required this.group,
    required this.item,
    required this.grantedPermissions,
  });

  final AccessModuleGroup group;
  final AccessModuleItem item;
  final List<String> grantedPermissions;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: colors.primaryContainer,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.icon, color: colors.onPrimaryContainer),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        group.label,
                        style: theme.textTheme.labelMedium?.copyWith(color: colors.primary),
                      ),
                      Text(
                        item.label,
                        style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.description,
              style: theme.textTheme.bodyMedium?.copyWith(color: colors.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            Text(
              'Granted Access (${grantedPermissions.length})',
              style: theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            if (grantedPermissions.isEmpty)
              Text(
                'Access is enabled for your account.',
                style: theme.textTheme.bodySmall?.copyWith(color: colors.onSurfaceVariant),
              )
            else
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 280),
                child: ListView.separated(
                  shrinkWrap: true,
                  itemCount: grantedPermissions.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 6),
                  itemBuilder: (_, index) {
                    final code = grantedPermissions[index];
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: colors.surfaceContainerHighest,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.check_circle_outline, size: 18, color: colors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              formatPermissionActionLabel(code, includeResource: true),
                              style: theme.textTheme.bodyMedium,
                            ),
                          ),
                          Text(
                            code,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: colors.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}
