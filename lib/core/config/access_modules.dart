import 'package:flutter/material.dart';
import 'package:school_erp_app/features/auth/data/user_profile.dart';

enum ModuleAudience { all, schoolUser, platformAdmin }

/// One submodule item inside a module group, gated by the same permission rules as the web app.
class AccessModuleItem {
  const AccessModuleItem({
    required this.key,
    required this.label,
    required this.description,
    required this.icon,
    this.audience = ModuleAudience.schoolUser,
    this.staffOnly = false,
    this.excludeCentralAdmin = false,
    this.permission,
    this.anyPermissions = const [],
    this.resourcePrefixes = const [],
  });

  final String key;
  final String label;
  final String description;
  final IconData icon;
  final ModuleAudience audience;
  final bool staffOnly;
  final bool excludeCentralAdmin;
  final String? permission;
  final List<String> anyPermissions;

  /// Resource prefixes (e.g. `students:`) or exact codes used to show granted actions.
  final List<String> resourcePrefixes;

  bool isVisibleTo(UserProfile profile) {
    if (key == 'employee-attendance') return profile.isEmployee;
    if (key == 'my-fees') return !profile.isPlatformAdmin && profile.isStudent;
    if (key == 'teaching-materials') {
      return !profile.isPlatformAdmin &&
          (profile.isStudent || profile.hasPermission('teaching_materials:read'));
    }
    if (key == 'leave-holidays') {
      return !profile.isPlatformAdmin &&
          (profile.isStudent || profile.hasAnyPermission(anyPermissions));
    }
    if (audience == ModuleAudience.platformAdmin && !profile.isPlatformAdmin) return false;
    if (audience == ModuleAudience.schoolUser && profile.isPlatformAdmin) return false;
    if (staffOnly && profile.userType.isNotEmpty && !profile.isStaff) return false;
    if (excludeCentralAdmin && profile.isCentralAdmin) return false;
    if (permission != null && !profile.hasPermission(permission!)) return false;
    if (anyPermissions.isNotEmpty && !profile.hasAnyPermission(anyPermissions)) return false;
    return true;
  }

  /// Returns the subset of [profile.permissions] that apply to this module item.
  List<String> grantedPermissions(UserProfile profile) {
    if (resourcePrefixes.isEmpty) {
      return permission != null && profile.hasPermission(permission!)
          ? [permission!]
          : const [];
    }
    return [
      for (final code in profile.permissions)
        if (_matchesAnyPrefix(code)) code,
    ];
  }

  bool _matchesAnyPrefix(String code) {
    for (final prefix in resourcePrefixes) {
      if (prefix.endsWith(':') ? code.startsWith(prefix) : code == prefix) {
        return true;
      }
    }
    return false;
  }
}

/// Top-level module section (Main, Master, User, Leave Management, Academics, Finance, etc.).
class AccessModuleGroup {
  const AccessModuleGroup({
    required this.key,
    required this.label,
    required this.icon,
    required this.items,
  });

  final String key;
  final String label;
  final IconData icon;
  final List<AccessModuleItem> items;
}

/// Formats a permission code like `attendance:mark` into `Mark` or `Students — List / View`.
String formatPermissionActionLabel(String code, {bool includeResource = false}) {
  final parts = code.split(':');
  final resource = parts.first;
  final action = parts.length > 1 ? parts[1] : code;
  final actionLabel = switch (action) {
    'read' => 'List / View',
    'create' => 'Create / Add',
    'update' => 'Edit / Update',
    'delete' => 'Delete',
    'status' => 'Activate / Deactivate',
    'send_credentials' => 'Send Credentials',
    'change_requests' => 'Change Requests',
    'form_builder' => 'Form Builder',
    'self' => 'Self Service',
    'holiday_view' => 'View Holidays',
    'holidays' => 'Manage Holidays',
    _ => _titleCase(action.replaceAll('_', ' ')),
  };
  if (!includeResource) return actionLabel;
  return '${_titleCase(resource.replaceAll('_', ' '))}: $actionLabel';
}

String _titleCase(String text) {
  final words = text.split(' ').where((w) => w.isNotEmpty);
  return [
    for (final word in words) '${word[0].toUpperCase()}${word.substring(1)}',
  ].join(' ');
}

const List<AccessModuleGroup> _moduleCatalog = [
  AccessModuleGroup(
    key: 'main',
    label: 'Main',
    icon: Icons.dashboard_outlined,
    items: [
      AccessModuleItem(
        key: 'schools',
        label: 'Schools',
        description: 'Manage registered schools and onboarding',
        icon: Icons.domain_outlined,
        audience: ModuleAudience.platformAdmin,
      ),
      AccessModuleItem(
        key: 'school-profile',
        label: 'School Profile',
        description: 'View school details, branding and profile',
        icon: Icons.apartment_outlined,
        permission: 'school_profile:read',
        resourcePrefixes: ['school_profile:'],
      ),
      AccessModuleItem(
        key: 'locations',
        label: 'Locations',
        description: 'Manage school campuses and branches',
        icon: Icons.location_on_outlined,
        permission: 'locations:read',
        resourcePrefixes: ['locations:'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'master',
    label: 'Master',
    icon: Icons.layers_outlined,
    items: [
      AccessModuleItem(
        key: 'master-classes',
        label: 'Classes & Sections',
        description: 'Classes, sections and branch mappings',
        icon: Icons.class_outlined,
        anyPermissions: ['master_classes:read', 'master_classes:manage'],
        resourcePrefixes: ['master_classes:'],
      ),
      AccessModuleItem(
        key: 'master-academics',
        label: 'Academic Years & Subjects',
        description: 'Academic sessions and core/elective subjects',
        icon: Icons.date_range_outlined,
        anyPermissions: ['master_academics:read', 'master_academics:manage'],
        resourcePrefixes: ['master_academics:'],
      ),
      AccessModuleItem(
        key: 'master-designations',
        label: 'Designation',
        description: 'Staff job designations across the school',
        icon: Icons.badge_outlined,
        anyPermissions: ['master_designations:read', 'master_designations:manage'],
        resourcePrefixes: ['master_designations:'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'access',
    label: 'Permission Management',
    icon: Icons.verified_user_outlined,
    items: [
      AccessModuleItem(
        key: 'roles',
        label: 'Permission Groups',
        description: 'Create and assign module permissions to roles',
        icon: Icons.admin_panel_settings_outlined,
        permission: 'roles:read',
        resourcePrefixes: ['roles:'],
      ),
      AccessModuleItem(
        key: 'permissions',
        label: 'Permission Category',
        description: 'Inspect available module permission categories',
        icon: Icons.vpn_key_outlined,
        audience: ModuleAudience.all,
        permission: 'permissions:read',
        resourcePrefixes: ['permissions:'],
      ),
      AccessModuleItem(
        key: 'users',
        label: 'Staff & Role Assign',
        description: 'Manage user accounts, roles and location access',
        icon: Icons.manage_accounts_outlined,
        permission: 'users:read',
        resourcePrefixes: ['users:'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'user',
    label: 'User',
    icon: Icons.people_outline,
    items: [
      AccessModuleItem(
        key: 'admissions',
        label: 'Admissions',
        description: 'Admission applications, review stages and enrollment',
        icon: Icons.person_add_alt_1_outlined,
        permission: 'admissions:read',
        resourcePrefixes: ['admissions:'],
      ),
      AccessModuleItem(
        key: 'students',
        label: 'Students',
        description: 'Student directory, electives and change requests',
        icon: Icons.school_outlined,
        permission: 'students:read',
        resourcePrefixes: ['students:'],
      ),
      AccessModuleItem(
        key: 'student-insights',
        label: 'Student Insights',
        description: 'Attendance and academic activity overview',
        icon: Icons.lightbulb_outline,
        permission: 'student_insights:read',
        resourcePrefixes: ['student_insights:'],
      ),
      AccessModuleItem(
        key: 'student-portfolio',
        label: 'Student Portfolio',
        description: 'Student timelines, achievements and milestones',
        icon: Icons.folder_shared_outlined,
        permission: 'student_portfolio:read',
        resourcePrefixes: ['student_portfolio:'],
      ),
      AccessModuleItem(
        key: 'id-cards',
        label: 'ID Cards',
        description: 'Student and staff ID card management',
        icon: Icons.credit_card_outlined,
        permission: 'id_cards:read',
        resourcePrefixes: ['id_cards:'],
      ),
      AccessModuleItem(
        key: 'employees',
        label: 'Employees',
        description: 'Unified school staff and designation directory',
        icon: Icons.work_outline,
        permission: 'employees:read',
        resourcePrefixes: ['employees:'],
      ),
      AccessModuleItem(
        key: 'teachers',
        label: 'Teachers',
        description: 'Teaching faculty and class/subject assignments',
        icon: Icons.co_present_outlined,
        permission: 'teachers:read',
        resourcePrefixes: ['teachers:'],
      ),
      AccessModuleItem(
        key: 'my-payroll',
        label: 'My Payroll',
        description: 'View personal payslips and salary details',
        icon: Icons.receipt_long_outlined,
        excludeCentralAdmin: true,
        permission: 'payroll:self',
        resourcePrefixes: ['payroll:self'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'leave-management',
    label: 'Leave Management',
    icon: Icons.event_available_outlined,
    items: [
      AccessModuleItem(
        key: 'leave-history',
        label: 'My Leave History',
        description: 'Track your submitted leave applications',
        icon: Icons.history_outlined,
        anyPermissions: ['leaves:self'],
        resourcePrefixes: ['leaves:self'],
      ),
      AccessModuleItem(
        key: 'leave-apply',
        label: 'Apply Leave',
        description: 'Submit leave requests',
        icon: Icons.event_note_outlined,
        anyPermissions: ['leaves:apply', 'leaves:create'],
        resourcePrefixes: ['leaves:apply', 'leaves:create'],
      ),
      AccessModuleItem(
        key: 'leave-requests',
        label: 'Leave Requests',
        description: 'Review and approve staff leave applications',
        icon: Icons.fact_check_outlined,
        anyPermissions: ['leaves:read', 'leaves:approve'],
        resourcePrefixes: ['leaves:read', 'leaves:approve'],
      ),
      AccessModuleItem(
        key: 'leave-balances',
        label: 'Leave Balance',
        description: 'View and adjust staff leave quotas',
        icon: Icons.balance_outlined,
        anyPermissions: ['leaves:balances'],
        resourcePrefixes: ['leaves:balances'],
      ),
      AccessModuleItem(
        key: 'leave-types',
        label: 'Leave Types & Policies',
        description: 'Configure leave categories and school policies',
        icon: Icons.tune_outlined,
        anyPermissions: ['leaves:configure'],
        resourcePrefixes: ['leaves:configure'],
      ),
      AccessModuleItem(
        key: 'leave-calendar',
        label: 'Leave Calendar',
        description: 'Monthly staff leave schedule overview',
        icon: Icons.calendar_month_outlined,
        anyPermissions: ['leaves:calendar'],
        resourcePrefixes: ['leaves:calendar'],
      ),
      AccessModuleItem(
        key: 'leave-holidays',
        label: 'Holidays',
        description: 'School holiday calendar',
        icon: Icons.celebration_outlined,
        anyPermissions: ['leaves:holiday_view', 'leaves:holidays'],
        resourcePrefixes: ['leaves:holiday_view', 'leaves:holidays'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'hostel',
    label: 'Hostel Management',
    icon: Icons.king_bed_outlined,
    items: [
      AccessModuleItem(
        key: 'hostel-overview',
        label: 'Hostel Overview',
        description: 'Bed availability and occupancy by block',
        icon: Icons.dashboard_customize_outlined,
        anyPermissions: ['hostel_overview:read'],
        resourcePrefixes: ['hostel_overview:'],
      ),
      AccessModuleItem(
        key: 'hostel-blocks',
        label: 'Blocks & Rooms',
        description: 'Hostel buildings, rooms and capacity',
        icon: Icons.meeting_room_outlined,
        anyPermissions: [
          'hostel_rooms:read',
          'hostel_rooms:create',
          'hostel_rooms:update',
          'hostel_rooms:delete',
        ],
        resourcePrefixes: ['hostel_rooms:'],
      ),
      AccessModuleItem(
        key: 'hostel-beds',
        label: 'Beds',
        description: 'Bed allocation and maintenance status',
        icon: Icons.bed_outlined,
        anyPermissions: ['hostel_beds:read', 'hostel_beds:manage'],
        resourcePrefixes: ['hostel_beds:'],
      ),
      AccessModuleItem(
        key: 'hostel-residents',
        label: 'Residents',
        description: 'Student hostel admissions and transfers',
        icon: Icons.groups_outlined,
        anyPermissions: [
          'hostel_residents:read',
          'hostel_residents:admit',
          'hostel_residents:transfer',
          'hostel_residents:vacate',
        ],
        resourcePrefixes: ['hostel_residents:'],
      ),
      AccessModuleItem(
        key: 'hostel-wardens',
        label: 'Wardens',
        description: 'Block wardens and caretakers',
        icon: Icons.shield_outlined,
        anyPermissions: ['hostel_wardens:read', 'hostel_wardens:manage'],
        resourcePrefixes: ['hostel_wardens:'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'finance',
    label: 'Finance',
    icon: Icons.account_balance_wallet_outlined,
    items: [
      AccessModuleItem(
        key: 'my-fees',
        label: 'My Fees',
        description: 'View monthly fee installments, receipts and pay online',
        icon: Icons.account_balance_wallet_outlined,
      ),
      AccessModuleItem(
        key: 'fee-management',
        label: 'Fee Management',
        description: 'Fee structures, collection, plans and invoices',
        icon: Icons.payments_outlined,
        permission: 'fees:read',
        resourcePrefixes: ['fees:'],
      ),
      AccessModuleItem(
        key: 'gst-tally',
        label: 'GST & Tally',
        description: 'GST mapping, Tally export and reconciliation',
        icon: Icons.calculate_outlined,
        staffOnly: true,
        permission: 'gst:read',
        resourcePrefixes: ['gst:'],
      ),
      AccessModuleItem(
        key: 'expense-claims',
        label: 'Expense Claims',
        description: 'Submit, review and pay staff expense claims',
        icon: Icons.receipt_outlined,
        staffOnly: true,
        anyPermissions: [
          'expenses:self',
          'expenses:read',
          'expenses:approve',
          'expenses:pay',
        ],
        resourcePrefixes: ['expenses:'],
      ),
      AccessModuleItem(
        key: 'assets-stock',
        label: 'Assets & Stock',
        description: 'Fixed assets and consumable inventory',
        icon: Icons.inventory_2_outlined,
        staffOnly: true,
        permission: 'assets:read',
        resourcePrefixes: ['assets:'],
      ),
      AccessModuleItem(
        key: 'ledger',
        label: 'Ledger',
        description: 'Chart of accounts, journal entries and trial balance',
        icon: Icons.menu_book_outlined,
        staffOnly: true,
        permission: 'ledger:read',
        resourcePrefixes: ['ledger:'],
      ),
      AccessModuleItem(
        key: 'payables',
        label: 'Payables',
        description: 'Vendors, bills and supplier payments',
        icon: Icons.request_quote_outlined,
        staffOnly: true,
        permission: 'payables:read',
        resourcePrefixes: ['payables:'],
      ),
      AccessModuleItem(
        key: 'compliance',
        label: 'Compliance (TDS · GST)',
        description: 'TDS deductions, challans and GST returns',
        icon: Icons.gavel_outlined,
        staffOnly: true,
        permission: 'compliance:read',
        resourcePrefixes: ['compliance:'],
      ),
      AccessModuleItem(
        key: 'hr-payroll',
        label: 'HR & Payroll',
        description: 'Salary structures, payroll runs and payouts',
        icon: Icons.account_balance_outlined,
        permission: 'payroll:read',
        resourcePrefixes: ['payroll:'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'academics',
    label: 'Academics',
    icon: Icons.auto_stories_outlined,
    items: [
      AccessModuleItem(
        key: 'employee-attendance',
        label: 'My Attendance',
        description: 'Review shifts and punch history',
        icon: Icons.more_time,
        staffOnly: true,
      ),
      AccessModuleItem(
        key: 'attendance',
        label: 'Attendance',
        description: 'Mark class attendance and inspect reports',
        icon: Icons.how_to_reg_outlined,
        permission: 'attendance:read',
        resourcePrefixes: ['attendance:'],
      ),
      AccessModuleItem(
        key: 'homework',
        label: 'Homework',
        description: 'Create, publish and grade class homework',
        icon: Icons.assignment_outlined,
        permission: 'homework:read',
        resourcePrefixes: ['homework:'],
      ),
      AccessModuleItem(
        key: 'exams',
        label: 'Exams & Results',
        description: 'View exam schedules, marks and results',
        icon: Icons.grading_outlined,
        permission: 'exams:read',
        resourcePrefixes: ['exams:'],
      ),
      AccessModuleItem(
        key: 'certificates',
        label: 'Certificates',
        description: 'Generate and issue student certificates',
        icon: Icons.workspace_premium_outlined,
        permission: 'certificates:read',
        resourcePrefixes: ['certificates:'],
      ),
      AccessModuleItem(
        key: 'standards',
        label: 'Standards',
        description: 'Curriculum competency standards',
        icon: Icons.fact_check_outlined,
        staffOnly: true,
        permission: 'standards:read',
        resourcePrefixes: ['standards:'],
      ),
      AccessModuleItem(
        key: 'library',
        label: 'Library',
        description: 'Catalog books, issue/return copies and reservations',
        icon: Icons.local_library_outlined,
        staffOnly: true,
        permission: 'library:read',
        resourcePrefixes: ['library:'],
      ),
      AccessModuleItem(
        key: 'timetable',
        label: 'Timetable',
        description: 'Class schedules and teacher substitutions',
        icon: Icons.schedule_outlined,
        staffOnly: true,
        permission: 'timetable:read',
        resourcePrefixes: ['timetable:'],
      ),
      AccessModuleItem(
        key: 'syllabus',
        label: 'Syllabus',
        description: 'Academic syllabus, chapters and topic progress',
        icon: Icons.menu_book_outlined,
        permission: 'syllabus:read',
        resourcePrefixes: ['syllabus:'],
      ),
      AccessModuleItem(
        key: 'lesson-planner',
        label: 'Lesson Planner',
        description: 'Lesson calendar and daily teaching plans',
        icon: Icons.edit_calendar_outlined,
        permission: 'lesson_planner:read',
        resourcePrefixes: ['lesson_planner:'],
      ),
      AccessModuleItem(
        key: 'teaching-materials',
        label: 'Teaching Materials',
        description: 'Class notes, handouts and period study files',
        icon: Icons.folder_copy_outlined,
        permission: 'teaching_materials:read',
        resourcePrefixes: ['teaching_materials:'],
      ),
    ],
  ),
  AccessModuleGroup(
    key: 'governance',
    label: 'Governance',
    icon: Icons.security_outlined,
    items: [
      AccessModuleItem(
        key: 'audit-logs',
        label: 'Audit Logs',
        description: 'Inspect recorded school activity logs',
        icon: Icons.manage_search_outlined,
        audience: ModuleAudience.all,
        permission: 'audit_logs:read',
        resourcePrefixes: ['audit_logs:'],
      ),
      AccessModuleItem(
        key: 'security-events',
        label: 'Security Events',
        description: 'Review authentication and access security alerts',
        icon: Icons.shield_outlined,
        audience: ModuleAudience.all,
        permission: 'security_events:read',
        resourcePrefixes: ['security_events:'],
      ),
    ],
  ),
];

/// Returns only the module groups and submodules that [profile] is permitted to access.
List<AccessModuleGroup> filterAccessModules(UserProfile profile) {
  final groups = <AccessModuleGroup>[];
  for (final group in _moduleCatalog) {
    final visibleItems = [
      for (final item in group.items)
        if (item.isVisibleTo(profile)) item,
    ];
    if (visibleItems.isNotEmpty) {
      groups.add(
        AccessModuleGroup(
          key: group.key,
          label: group.label,
          icon: group.icon,
          items: visibleItems,
        ),
      );
    }
  }
  return groups;
}
