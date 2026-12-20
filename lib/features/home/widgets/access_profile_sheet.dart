import 'package:flutter/material.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

class AccessProfileSheet extends StatelessWidget {
  const AccessProfileSheet({
    super.key,
    required this.profile,
    required this.refreshing,
    required this.onRefresh,
    required this.onSignOut,
  });

  final UserProfile profile;
  final bool refreshing;
  final VoidCallback onRefresh;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: colors.primary,
                  foregroundColor: colors.onPrimary,
                  child: Text(
                    profile.initials,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: colors.onPrimary,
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
                        style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      if (profile.email.isNotEmpty)
                        Text(
                          profile.email,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                      if (profile.schoolName.isNotEmpty)
                        Text(
                          profile.schoolCode.isEmpty
                              ? profile.schoolName
                              : '${profile.schoolName} (${profile.schoolCode})',
                          style: theme.textTheme.labelSmall?.copyWith(color: colors.primary),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            if (profile.designation.isNotEmpty || profile.employeeId.isNotEmpty) ...[
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  if (profile.designation.isNotEmpty)
                    _TagChip(
                      icon: Icons.badge_outlined,
                      label: profile.designation,
                      background: colors.secondaryContainer,
                      foreground: colors.onSecondaryContainer,
                    ),
                  if (profile.employeeId.isNotEmpty)
                    _TagChip(
                      icon: Icons.tag,
                      label: profile.employeeId,
                      background: colors.surfaceContainerHighest,
                      foreground: colors.onSurfaceVariant,
                    ),
                ],
              ),
            ],
            if (profile.roles.isNotEmpty || profile.roleNames.isNotEmpty) ...[
              const SizedBox(height: 14),
              Text(
                'Permission Groups',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: profile.roles.isNotEmpty
                    ? [
                        for (final role in profile.roles)
                          _TagChip(
                            icon: Icons.verified_user_outlined,
                            label: '${role.name} (${role.formattedKind})',
                            background: colors.primaryContainer,
                            foreground: colors.onPrimaryContainer,
                          ),
                      ]
                    : [
                        for (final roleName in profile.roleNames)
                          _TagChip(
                            icon: Icons.verified_user_outlined,
                            label: roleName,
                            background: colors.primaryContainer,
                            foreground: colors.onPrimaryContainer,
                          ),
                      ],
              ),
            ],
            if (profile.locations.isNotEmpty || profile.isCentralAdmin) ...[
              const SizedBox(height: 14),
              Text(
                'Assigned Locations',
                style: theme.textTheme.labelSmall?.copyWith(color: colors.onSurfaceVariant),
              ),
              const SizedBox(height: 6),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: profile.locations.isNotEmpty
                    ? [
                        for (final loc in profile.locations)
                          _TagChip(
                            icon: Icons.location_on_outlined,
                            label: loc.code.isEmpty ? loc.name : '${loc.name} (${loc.code})',
                            background: colors.surfaceContainerHighest,
                            foreground: colors.onSurfaceVariant,
                          ),
                      ]
                    : [
                        _TagChip(
                          icon: Icons.location_on_outlined,
                          label: 'All School Locations',
                          background: colors.surfaceContainerHighest,
                          foreground: colors.onSurfaceVariant,
                        ),
                      ],
              ),
            ],
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: refreshing
                        ? null
                        : () {
                            Navigator.of(context).pop();
                            onRefresh();
                          },
                    icon: const Icon(Icons.refresh, size: 18),
                    label: const Text('Refresh Access'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: () {
                      Navigator.of(context).pop();
                      onSignOut();
                    },
                    icon: const Icon(Icons.logout, size: 18),
                    label: const Text('Sign Out'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _TagChip extends StatelessWidget {
  const _TagChip({
    required this.icon,
    required this.label,
    required this.background,
    required this.foreground,
  });

  final IconData icon;
  final String label;
  final Color background;
  final Color foreground;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: foreground),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: theme.textTheme.labelMedium?.copyWith(color: foreground),
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}
