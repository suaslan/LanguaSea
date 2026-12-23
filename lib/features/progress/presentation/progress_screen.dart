import '../../skills/domain/skill_level.dart';

import 'package:material_ui/material_ui.dart';

import '../../../core/network/friendly_error.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../onboarding/data/profile_repository.dart';
import '../../../app/router/app_routes.dart';
import 'providers/progress_provider.dart';
import 'progress_activity_sections.dart';
import 'widgets/weekly_progress_dashboard.dart';

class ProgressScreen extends ConsumerWidget {
  const ProgressScreen({super.key});

  static const Color background = Color(0xFF071B26);
  static const Color surface = Color(0xFF102D3A);
  static const Color accent = Color(0xFF76D9D4);
  static const Color primaryText = Color(0xFFE8F5F4);
  static const Color secondaryText = Color(0xFFA4C4CA);

  static const List<Map<String, dynamic>> skills = [
    {
      'skill': Skill.grammar,
      'name': 'Dil Bilgisi',
      'icon': Icons.menu_book_rounded,
    },
    {
      'skill': Skill.vocabulary,
      'name': 'Kelime Bilgisi',
      'icon': Icons.bookmark_rounded,
    },
    {
      'skill': Skill.reading,
      'name': 'Okuma',
      'icon': Icons.auto_stories_rounded,
    },
    {
      'skill': Skill.listening,
      'name': 'Dinleme',
      'icon': Icons.headphones_rounded,
    },
    {'skill': Skill.writing, 'name': 'Yazma', 'icon': Icons.edit_note_rounded},
    {
      'skill': Skill.speaking,
      'name': 'Konuşma',
      'icon': Icons.record_voice_over_rounded,
    },
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(myProfileProvider);
    final activityAsync = ref.watch(progressReportProvider);

    return SafeArea(
      child: profileAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: accent)),
        error: (error, stack) => Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              'Gelişim bilgileri yüklenemedi.\n${friendlyError(error)}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: primaryText),
            ),
          ),
        ),
        data: (profile) {
          final evaluatedSkills = profile.skillLevels;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 125),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const WeeklyProgressDashboard(),
                const SizedBox(height: 30),
                const Text(
                  'Gelişimim',
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 28,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'İngilizce öğrenme yolculuğundaki mevcut durumun.',
                  style: TextStyle(color: secondaryText, fontSize: 14),
                ),
                const SizedBox(height: 26),

                _summaryCard(
                  evaluatedCount: evaluatedSkills.length,
                  selfAssessedLevel: profile.selfAssessedLevel,
                ),

                const SizedBox(height: 30),

                const Text(
                  'Beceri Durumun',
                  style: TextStyle(
                    color: primaryText,
                    fontSize: 19,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Her becerinin değerlendirme sonucunu inceleyebilirsin.',
                  style: TextStyle(color: secondaryText, fontSize: 13),
                ),
                const SizedBox(height: 16),

                ...skills.map((skill) {
                  final result = evaluatedSkills
                      .where(
                        (item) =>
                            item.skill.toLowerCase() ==
                            (skill['skill'] as Skill).name,
                      )
                      .firstOrNull;

                  return _skillCard(
                    name: skill['name'] as String,
                    icon: skill['icon'] as IconData,
                    level: result?.currentLevel,
                    isEvaluated: result != null,
                    onTap: () {
                      context.push(
                        AppRoutes.skillDetailPath(
                          (skill['skill'] as Skill).name,
                        ),
                      );
                    },
                  );
                }),

                const SizedBox(height: 20),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent.withValues(alpha: 0.15)),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(Icons.info_outline_rounded, color: accent),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Seviye bilgileri tamamlanan değerlendirmelere göre gösterilir. Henüz değerlendirilmemiş beceriler için seviye tahmini yapılmaz.',
                          style: TextStyle(
                            color: secondaryText,
                            fontSize: 12,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                activityAsync.when(
                  loading: () => const Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                      child: CircularProgressIndicator(color: accent),
                    ),
                  ),
                  error: (error, stack) => ProgressActivityError(
                    onRetry: () => ref.invalidate(progressReportProvider),
                  ),
                  data: (report) => ProgressActivitySections(report: report),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _summaryCard({
    required int evaluatedCount,
    required String? selfAssessedLevel,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF164653), Color(0xFF102D3A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: accent.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Değerlendirilen Beceriler',
            style: TextStyle(color: secondaryText, fontSize: 13),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$evaluatedCount',
                style: const TextStyle(
                  color: accent,
                  fontSize: 42,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(bottom: 8, left: 7),
                child: Text(
                  '/ 6 beceri',
                  style: TextStyle(color: secondaryText, fontSize: 14),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            height: 7,
            decoration: BoxDecoration(
              color: background,
              borderRadius: BorderRadius.circular(10),
            ),
            child: FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: (evaluatedCount / 6).clamp(0.0, 1.0),
              child: Container(
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ),
          const SizedBox(height: 18),
          const Divider(color: Color(0x334F8991)),
          const SizedBox(height: 12),
          const Text(
            'Kendi belirlediğin İngilizce seviyesi',
            style: TextStyle(color: secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 5),
          Text(
            selfAssessedLevel ?? 'Belirtilmedi',
            style: const TextStyle(
              color: primaryText,
              fontSize: 20,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _skillCard({
    required String name,
    required IconData icon,
    required String? level,
    required bool isEvaluated,
    required VoidCallback onTap,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: surface,
        borderRadius: BorderRadius.circular(17),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(17),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 17),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
            ),
            child: Row(
              children: [
                Container(
                  width: 45,
                  height: 45,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(icon, color: accent, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      color: primaryText,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: isEvaluated
                        ? accent.withValues(alpha: 0.12)
                        : Colors.white.withValues(alpha: 0.06),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    isEvaluated ? level! : 'Değerlendirilmedi',
                    style: TextStyle(
                      color: isEvaluated ? accent : secondaryText,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: secondaryText,
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
