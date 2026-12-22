import 'package:flutter/material.dart';
import 'package:school_erp_app/features/academics/data/academics_models.dart';

class HomeworkTabView extends StatelessWidget {
  const HomeworkTabView({super.key, required this.items, required this.isStudent});

  final List<HomeworkItem> items;
  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isStudent
                ? 'No homework assigned for your class in this session.'
                : 'No homework found for your assigned classes & subjects.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final hw = items[index];
        final statusLabel = hw.recipientStatus.isNotEmpty ? hw.recipientStatus : hw.status;
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        hw.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ),
                    _Pill(statusLabel),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (hw.subjectName.isNotEmpty) hw.subjectName,
                    if (hw.classLabel.isNotEmpty) hw.classLabel,
                    if (hw.dueDate.isNotEmpty) 'Due ${hw.dueDate}',
                  ].join(' · '),
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                ),
                if (!isStudent && hw.assignedCount > 0) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Submitted: ${hw.submittedCount} / ${hw.assignedCount}',
                    style: TextStyle(color: colors.primary, fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class SyllabusTabView extends StatelessWidget {
  const SyllabusTabView({super.key, required this.items, required this.isStudent});

  final List<SyllabusItem> items;
  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isStudent
                ? 'No approved syllabus published for your class yet.'
                : 'No syllabus assigned to your classes yet.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final syl = items[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        syl.title,
                        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15),
                      ),
                    ),
                    _Pill(syl.status),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  [
                    if (syl.subjectName.isNotEmpty) syl.subjectName,
                    if (syl.classLabel.isNotEmpty) syl.classLabel,
                    if (syl.term.isNotEmpty) syl.term,
                  ].join(' · '),
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                ),
                const SizedBox(height: 10),
                LinearProgressIndicator(
                  value: (syl.completionPct / 100).clamp(0.0, 1.0),
                  borderRadius: BorderRadius.circular(8),
                ),
                const SizedBox(height: 6),
                Text(
                  '${syl.completionPct}% complete (${syl.completedTopics}/${syl.topicCount} topics)',
                  style: TextStyle(color: colors.onSurfaceVariant, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class LessonPlansTabView extends StatelessWidget {
  const LessonPlansTabView({super.key, required this.items, required this.isStudent});

  final List<LessonPlanItem> items;
  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isStudent
                ? 'No lesson plans scheduled for your class this month.'
                : 'No personal lesson plans found for this month.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final plan = items[index];
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: ListTile(
            title: Text(plan.title, style: const TextStyle(fontWeight: FontWeight.w600)),
            subtitle: Text(
              [
                if (plan.lessonDate.isNotEmpty) plan.lessonDate,
                if (plan.subjectName.isNotEmpty) plan.subjectName,
                if (plan.classLabel.isNotEmpty) plan.classLabel,
                if (plan.periodLabel.isNotEmpty) plan.periodLabel,
              ].join(' · '),
            ),
            trailing: _Pill(plan.status),
          ),
        );
      },
    );
  }
}

class ExamsTabView extends StatelessWidget {
  const ExamsTabView({super.key, required this.items, required this.isStudent});

  final List<ExamSummaryItem> items;
  final bool isStudent;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    if (items.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            isStudent
                ? 'No exams or published results found for your account yet.'
                : 'No exams found for your assigned classes.',
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      itemCount: items.length,
      separatorBuilder: (_, _) => const SizedBox(height: 10),
      itemBuilder: (context, index) {
        final exam = items[index];
        final scoreLabel = isStudent
            ? (exam.published
                  ? (exam.absent
                        ? 'ABSENT'
                        : '${exam.score ?? 0} / ${exam.maxMarks ?? 0}')
                  : 'Scheduled')
            : exam.status;
        return Card(
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: colors.outlineVariant),
          ),
          child: ListTile(
            title: Text(
              isStudent && exam.subject.isNotEmpty
                  ? '${exam.name} · ${exam.subject}'
                  : exam.name,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
            subtitle: Text(
              [
                if (exam.classLabel.isNotEmpty) exam.classLabel,
                if (exam.type.isNotEmpty) exam.type,
                if (exam.examDate.isNotEmpty) exam.examDate.split('T').first,
              ].join(' · '),
            ),
            trailing: _Pill(scoreLabel),
          ),
        );
      },
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill(this.label);

  final String label;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.primaryContainer,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: colors.onPrimaryContainer,
          fontSize: 11,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
