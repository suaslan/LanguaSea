import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../onboarding/data/profile_repository.dart';
import '../../progress/presentation/providers/progress_provider.dart';
import '../../vocabulary/data/vocabulary_word.dart';
import '../../vocabulary/presentation/providers/vocabulary_provider.dart';
import '../domain/skill_level.dart';
import 'skill_detail_screen.dart';

class SkillExpeditionRouteScreen extends ConsumerWidget {
  const SkillExpeditionRouteScreen({super.key, required this.skill});

  final Skill skill;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(myProfileProvider)
        .when(
          loading: () => const Scaffold(
            backgroundColor: SkillDetailScreen.background,
            body: Center(
              child: CircularProgressIndicator(color: SkillDetailScreen.accent),
            ),
          ),
          error: (error, stack) => Scaffold(
            backgroundColor: SkillDetailScreen.background,
            appBar: AppBar(
              backgroundColor: SkillDetailScreen.background,
              foregroundColor: SkillDetailScreen.primaryText,
              title: const Text('Keşif rotası'),
            ),
            body: Center(
              child: TextButton.icon(
                onPressed: () => ref.invalidate(myProfileProvider),
                icon: const Icon(Icons.refresh_rounded),
                label: const Text('Beceri bilgilerini yeniden yükle'),
              ),
            ),
          ),
          data: (profile) {
            final result = profile.skillLevels
                .where((item) => item.skill.toLowerCase() == skill.name)
                .firstOrNull;
            return _SkillExpeditionData(
              skill: skill,
              level: result?.currentLevel,
            );
          },
        );
  }
}

class _SkillExpeditionData extends ConsumerWidget {
  const _SkillExpeditionData({required this.skill, this.level});

  final Skill skill;
  final String? level;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressReportProvider);
    return progress.when(
      loading: () => SkillExpeditionScreen(
        skill: skill,
        level: level,
        extra: skill == Skill.vocabulary ? _VocabularyMap(level: level) : null,
        loadingTopics: true,
      ),
      error: (error, stack) => SkillExpeditionScreen(
        skill: skill,
        level: level,
        extra: skill == Skill.vocabulary ? _VocabularyMap(level: level) : null,
        topicError: true,
        onRetry: () => ref.invalidate(progressReportProvider),
      ),
      data: (report) => SkillExpeditionScreen(
        skill: skill,
        level: level,
        extra: skill == Skill.vocabulary ? _VocabularyMap(level: level) : null,
        topicMasteries: report.topicMasteries
            .where(
              (item) => item['skill']?.toString().toLowerCase() == skill.name,
            )
            .toList(),
      ),
    );
  }
}

class SkillExpeditionScreen extends StatelessWidget {
  const SkillExpeditionScreen({
    super.key,
    required this.skill,
    this.level,
    this.topicMasteries = const [],
    this.loadingTopics = false,
    this.topicError = false,
    this.onRetry,
    this.extra,
  });

  final Widget? extra;
  final Skill skill;
  final String? level;
  final List<Map<String, dynamic>> topicMasteries;
  final bool loadingTopics;
  final bool topicError;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SkillDetailScreen.background,
      appBar: AppBar(
        backgroundColor: SkillDetailScreen.background,
        foregroundColor: SkillDetailScreen.primaryText,
        leading: IconButton(
          tooltip: 'Geri',
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
          icon: const Icon(Icons.arrow_back_rounded),
        ),
        title: Text('${skill.localizedLabel} · Keşif rotası'),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: SkillDetailScreen.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: SkillDetailScreen.accent.withValues(alpha: .2),
                ),
              ),
              child: Row(
                children: [
                  Icon(skill.icon, color: SkillDetailScreen.accent, size: 30),
                  const SizedBox(width: 15),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          skill.label,
                          style: const TextStyle(
                            color: SkillDetailScreen.primaryText,
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(
                          level == null || level!.isEmpty
                              ? 'Henüz değerlendirilmedi'
                              : 'Mevcut seviye: ${level!.toUpperCase()}',
                          style: const TextStyle(
                            color: SkillDetailScreen.secondaryText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            if (extra != null) ...[extra!, const SizedBox(height: 24)],
            if (skill != Skill.vocabulary || topicMasteries.isNotEmpty) ...[
              const Text(
                'Dalış rotası',
                style: TextStyle(
                  color: SkillDetailScreen.primaryText,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (loadingTopics)
              const Center(
                child: CircularProgressIndicator(
                  color: SkillDetailScreen.accent,
                ),
              )
            else if (topicError)
              Column(
                children: [
                  const Text(
                    'Konu ilerlemesi yüklenemedi.',
                    style: TextStyle(color: SkillDetailScreen.secondaryText),
                  ),
                  if (onRetry != null)
                    TextButton(
                      onPressed: onRetry,
                      child: const Text('Tekrar dene'),
                    ),
                ],
              )
            else if (topicMasteries.isEmpty)
              skill == Skill.vocabulary
                  ? const SizedBox.shrink()
                  : const _NoTopicData()
            else
              for (final item in topicMasteries) _TopicMasteryCard(item: item),
            if (skill == Skill.listening || skill == Skill.speaking)
              const Padding(
                padding: EdgeInsets.only(top: 20),
                child: Text(
                  'Alıştırmalar yakında',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: SkillDetailScreen.accent),
                ),
              ),
            if (skill == Skill.writing)
              const _PracticeButton(
                label: 'Writing görevlerini aç',
                icon: Icons.edit_note_rounded,
                path: AppRoutes.writing,
              ),
            if (skill == Skill.reading)
              const _PracticeButton(
                label: 'Okuma alıştırmasını aç',
                icon: Icons.menu_book_rounded,
                path: AppRoutes.reading,
              ),
            if (skill == Skill.vocabulary)
              const _PracticeButton(
                label: 'Kelime çalışmasını aç',
                icon: Icons.style_rounded,
                path: AppRoutes.vocabulary,
              ),
          ],
        ),
      ),
    );
  }
}

class _PracticeButton extends StatelessWidget {
  const _PracticeButton({
    required this.label,
    required this.icon,
    required this.path,
  });

  final String label;
  final IconData icon;
  final String path;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 20),
    child: FilledButton.icon(
      onPressed: () => context.push(path),
      icon: Icon(icon),
      label: Text(label),
      style: FilledButton.styleFrom(
        backgroundColor: SkillDetailScreen.accent,
        foregroundColor: SkillDetailScreen.background,
        minimumSize: const Size.fromHeight(50),
      ),
    ),
  );
}

class _NoTopicData extends StatelessWidget {
  const _NoTopicData();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(22),
    decoration: BoxDecoration(
      color: SkillDetailScreen.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: const Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(Icons.water_outlined, color: SkillDetailScreen.accent),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            'Bu beceri için henüz kayıtlı konu veya ilerleme verisi yok. '
            'İlerleme oluştuğunda gerçek konu ustalıkları burada görünür.',
            style: TextStyle(
              color: SkillDetailScreen.secondaryText,
              height: 1.5,
            ),
          ),
        ),
      ],
    ),
  );
}

class _TopicMasteryCard extends StatelessWidget {
  const _TopicMasteryCard({required this.item});

  final Map<String, dynamic> item;

  // Konunun alıştırma sayfası.
  String? get _practicePath => switch (item['skill']) {
    'grammar' => Uri(
      path: AppRoutes.grammarCoach,
      queryParameters: {'topic': '${item['topic']}'},
    ).toString(),
    'vocabulary' => AppRoutes.vocabulary,
    'reading' => AppRoutes.reading,
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    final path = _practicePath;
    return GestureDetector(
      onTap: path == null ? null : () => context.push(path),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SkillDetailScreen.surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.menu_book_rounded,
              color: SkillDetailScreen.accent,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${item['topic'] ?? '—'}',
                    style: const TextStyle(
                      color: SkillDetailScreen.primaryText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${item['observations'] ?? 0} gözlem',
                    style: const TextStyle(
                      color: SkillDetailScreen.secondaryText,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              item['enough_data'] == true && item['mastery'] is num
                  ? '%${((item['mastery'] as num) * 100).round()}'
                  : 'Henüz yeterli veri yok',
              style: const TextStyle(
                color: SkillDetailScreen.accent,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (path != null) ...[
              const SizedBox(width: 6),
              const Icon(
                Icons.chevron_right_rounded,
                color: SkillDetailScreen.accent,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _VocabularyMap extends ConsumerWidget {
  const _VocabularyMap({this.level});

  final String? level;

  static const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
  static const _title = TextStyle(
    color: SkillDetailScreen.primaryText,
    fontSize: 20,
    fontWeight: FontWeight.w800,
  );
  static const _body = TextStyle(
    color: SkillDetailScreen.secondaryText,
    height: 1.5,
  );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final words = ref.watch(vocabularyPoolProvider(null)).value;
    final stats = ref.watch(vocabularyStatsProvider).value;
    if (words == null || words.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Kelime haritası', style: _title),
        const SizedBox(height: 8),
        const Text(
          "Kelimeler seviyelerine göre A1'den C2'ye ayrılır. Yeni kelimeler "
          'senin seviyenden ve bir üst seviyeden gelir; seçtiğin hedeflere '
          'uyan kelimeler öne alınır.',
          style: _body,
        ),
        const SizedBox(height: 14),
        for (final item in _levels)
          if (words.any((word) => word.cefrLevel == item))
            _levelRow(item, words),
        const Text(
          'Çubuklar, her seviyede çalışmaya başladığın kelimeleri gösterir.',
          style: TextStyle(
            color: SkillDetailScreen.secondaryText,
            fontSize: 12,
          ),
        ),
        if (stats != null) ...[
          const SizedBox(height: 22),
          const Text('Kelime durumun', style: _title),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              _stat('Yeni', stats.newWords),
              _stat('Öğreniyor', stats.learning),
              _stat('Pekişti', stats.strengthened),
              _stat('Tekrar gerek', stats.reviewNeeded),
            ],
          ),
          if (stats.due > 0) ...[
            const SizedBox(height: 10),
            Text(
              'Bugün tekrar edilecek ${stats.due} kelime var.',
              style: _body,
            ),
          ],
        ],
      ],
    );
  }

  Widget _levelRow(String item, List<VocabularyWord> words) {
    final inLevel = words.where((word) => word.cefrLevel == item).toList();
    final started = inLevel.where((word) => word.savedStatus != null).length;
    final current = level?.toUpperCase() == item;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          SizedBox(
            width: 36,
            child: Text(
              item,
              style: TextStyle(
                color: current
                    ? SkillDetailScreen.accent
                    : SkillDetailScreen.primaryText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: LinearProgressIndicator(
              value: started / inLevel.length,
              minHeight: 8,
              borderRadius: BorderRadius.circular(8),
              backgroundColor: SkillDetailScreen.surface,
              color: SkillDetailScreen.accent,
            ),
          ),
          const SizedBox(width: 12),
          Text(
            '$started / ${inLevel.length}',
            style: const TextStyle(
              color: SkillDetailScreen.secondaryText,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, int value) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    decoration: BoxDecoration(
      color: SkillDetailScreen.surface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [
        Text(
          '$value',
          style: const TextStyle(
            color: SkillDetailScreen.accent,
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            color: SkillDetailScreen.secondaryText,
            fontSize: 12,
          ),
        ),
      ],
    ),
  );
}
