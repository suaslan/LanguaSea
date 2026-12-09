import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../data/vocabulary_repository.dart';
import '../data/vocabulary_word.dart';
import 'providers/vocabulary_provider.dart';
import 'vocabulary_speech.dart';

class VocabularyColors {
  static const background = Color(0xFF071B26);
  static const surface = Color(0xFF102D3A);
  static const surfaceLight = Color(0xFF163B48);
  static const accent = Color(0xFF76D9D4);
  static const primaryText = Color(0xFFE8F5F4);
  static const secondaryText = Color(0xFFA4C4CA);
}

class VocabularyScreen extends ConsumerStatefulWidget {
  const VocabularyScreen({super.key});

  @override
  ConsumerState<VocabularyScreen> createState() => _VocabularyScreenState();
}

class _VocabularyScreenState extends ConsumerState<VocabularyScreen> {
  String? _level;

  @override
  Widget build(BuildContext context) {
    final stats = ref.watch(vocabularyStatsProvider);
    final words = ref.watch(vocabularyPoolProvider(_level));
    return Scaffold(
      backgroundColor: VocabularyColors.background,
      body: SafeArea(
        child: RefreshIndicator(
          color: VocabularyColors.accent,
          onRefresh: () async {
            ref.invalidate(vocabularyStatsProvider);
            ref.invalidate(vocabularyPoolProvider(_level));
          },
          child: ListView(
            padding: const EdgeInsets.fromLTRB(22, 24, 22, 32),
            children: [
              const Text(
                'Kelime keşfi',
                style: TextStyle(
                  color: VocabularyColors.primaryText,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 7),
              const Text(
                'Kelime havuzundan seç, kendi listene ekle ve tekrar aralıklarıyla öğren.',
                style: TextStyle(
                  color: VocabularyColors.secondaryText,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 20),
              stats.when(
                loading: () => const _LoadingCard(),
                error: (error, stack) => _MessageCard(
                  text: 'Kelime ilerlemesi yüklenemedi. Bağlantını kontrol edip yenile.',
                ),
                data: (value) => _StatsCard(stats: value),
              ),
              const SizedBox(height: 14),
              _NavigationCard(
                icon: Icons.style_rounded,
                title: 'Bugünkü tekrar',
                subtitle: stats.asData?.value.due == 0
                    ? 'Tekrar zamanı gelen kelime yok. Havuzdan kelime ekleyebilirsin.'
                    : '${stats.asData?.value.due ?? 0} kelime tekrarını bekliyor.',
                onTap: () => context.push(AppRoutes.vocabularyReview),
              ),
              const SizedBox(height: 10),
              _NavigationCard(
                icon: Icons.bookmarks_rounded,
                title: 'Kişisel kelime listem',
                subtitle: 'Kaydettiğin ve öğrendiğin kelimeleri görüntüle.',
                onTap: () => context.push(AppRoutes.vocabularyMine),
              ),
              const SizedBox(height: 10),
              _NavigationCard(
                icon: Icons.history_rounded,
                title: 'Tekrar geçmişi',
                subtitle: 'Önceki yanıtlarını ve tekrar adımlarını görüntüle.',
                onTap: () => context.push(AppRoutes.vocabularyHistory),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kelime havuzu',
                      style: TextStyle(
                        color: VocabularyColors.primaryText,
                        fontSize: 19,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  DropdownButton<String?>(
                    value: _level,
                    dropdownColor: VocabularyColors.surfaceLight,
                    underline: const SizedBox.shrink(),
                    style: const TextStyle(color: VocabularyColors.accent),
                    items: [
                      const DropdownMenuItem(value: null, child: Text('Tümü')),
                      for (final level in _levels)
                        DropdownMenuItem(value: level, child: Text(level)),
                    ],
                    onChanged: (value) => setState(() => _level = value),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              words.when(
                loading: () => const _LoadingCard(),
                error: (error, stack) => const _MessageCard(
                  text: 'Kelime havuzu yüklenemedi. Aşağı çekip tekrar dene.',
                ),
                data: (items) => items.isEmpty
                    ? const _MessageCard(text: 'Bu seviyede henüz kelime yok.')
                    : Column(
                        children: [
                          for (final word in items)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 10),
                              child: _WordCard(
                                word: word,
                                trailing: word.savedStatus == null
                                    ? IconButton(
                                        tooltip: 'Kişisel listeye ekle',
                                        onPressed: () => _save(word),
                                        icon: const Icon(
                                          Icons.add_circle_outline_rounded,
                                          color: VocabularyColors.accent,
                                        ),
                                      )
                                    : const Icon(
                                        Icons.check_circle_rounded,
                                        color: VocabularyColors.accent,
                                      ),
                              ),
                            ),
                        ],
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _save(VocabularyWord word) async {
    try {
      await ref.read(vocabularyRepositoryProvider).save(word.id);
      ref.invalidate(vocabularyPoolProvider(_level));
      ref.invalidate(vocabularyStatsProvider);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('“${word.word}” kişisel listene eklendi.')),
        );
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kelime kaydedilemedi. Tekrar dene.')),
        );
      }
    }
  }
}

class VocabularyListScreen extends ConsumerStatefulWidget {
  const VocabularyListScreen({super.key});

  @override
  ConsumerState<VocabularyListScreen> createState() =>
      _VocabularyListScreenState();
}

class _VocabularyListScreenState extends ConsumerState<VocabularyListScreen> {
  String? _level;
  String? _status;

  @override
  Widget build(BuildContext context) {
    final words = ref.watch(
      myVocabularyProvider((level: _level, status: _status)),
    );
    return Scaffold(
      backgroundColor: VocabularyColors.background,
      appBar: AppBar(
        backgroundColor: VocabularyColors.background,
        foregroundColor: VocabularyColors.primaryText,
        title: const Text('Kişisel kelime listem'),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
        children: [
          Wrap(
            spacing: 8,
            children: [
              _FilterChip(
                label: 'Tüm durumlar',
                selected: _status == null,
                onTap: () => setState(() => _status = null),
              ),
              _FilterChip(
                label: 'Yeni',
                selected: _status == 'new',
                onTap: () => setState(() => _status = 'new'),
              ),
              _FilterChip(
                label: 'Öğreniliyor',
                selected: _status == 'learning',
                onTap: () => setState(() => _status = 'learning'),
              ),
              _FilterChip(
                label: 'Güçlendirildi',
                selected: _status == 'strengthened',
                onTap: () => setState(() => _status = 'strengthened'),
              ),
              _FilterChip(
                label: 'Tekrar gerekli',
                selected: _status == 'review_needed',
                onTap: () => setState(() => _status = 'review_needed'),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            children: [
              _FilterChip(
                label: 'Tüm seviyeler',
                selected: _level == null,
                onTap: () => setState(() => _level = null),
              ),
              for (final level in _levels)
                _FilterChip(
                  label: level,
                  selected: _level == level,
                  onTap: () => setState(() => _level = level),
                ),
            ],
          ),
          const SizedBox(height: 14),
          words.when(
            loading: () => const _LoadingCard(),
            error: (error, stack) => const _MessageCard(
              text: 'Kişisel kelime listen yüklenemedi. Tekrar dene.',
            ),
            data: (items) => items.isEmpty
                ? const _MessageCard(
                    text: 'Bu filtrelerde kayıtlı kelime bulunmuyor.',
                  )
                : Column(
                    children: [
                      for (final word in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _WordCard(
                            word: word,
                            trailing: IconButton(
                              tooltip: 'Kişisel listeden çıkar',
                              onPressed: () => _remove(word),
                              icon: const Icon(
                                Icons.delete_outline_rounded,
                                color: VocabularyColors.secondaryText,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }

  Future<void> _remove(VocabularyWord word) async {
    try {
      await ref.read(vocabularyRepositoryProvider).remove(word.id);
      ref.invalidate(myVocabularyProvider((level: _level, status: _status)));
      ref.invalidate(vocabularyStatsProvider);
      ref.invalidate(vocabularyPoolProvider(null));
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Kelime listeden çıkarılamadı.')),
        );
      }
    }
  }
}

class _StatsCard extends StatelessWidget {
  const _StatsCard({required this.stats});

  final VocabularyStats stats;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: VocabularyColors.surface,
      borderRadius: BorderRadius.circular(17),
      border: Border.all(color: VocabularyColors.accent.withValues(alpha: .18)),
    ),
    child: Wrap(
      alignment: WrapAlignment.spaceAround,
      runSpacing: 14,
      spacing: 12,
      children: [
        _Stat(label: 'Listede', value: stats.total),
        _Stat(label: 'Tekrarı gelen', value: stats.due),
        _Stat(label: 'Yeni', value: stats.newWords),
        _Stat(label: 'Öğreniliyor', value: stats.learning),
        _Stat(label: 'Güçlendirildi', value: stats.strengthened),
        _Stat(label: 'Tekrar gerekli', value: stats.reviewNeeded),
      ],
    ),
  );
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Text(
        '$value',
        style: const TextStyle(
          color: VocabularyColors.accent,
          fontSize: 22,
          fontWeight: FontWeight.w800,
        ),
      ),
      Text(
        label,
        style: const TextStyle(color: VocabularyColors.secondaryText),
      ),
    ],
  );
}

class _NavigationCard extends StatelessWidget {
  const _NavigationCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: VocabularyColors.surface,
    borderRadius: BorderRadius.circular(15),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      leading: Icon(icon, color: VocabularyColors.accent),
      title: Text(
        title,
        style: const TextStyle(
          color: VocabularyColors.primaryText,
          fontWeight: FontWeight.w700,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(color: VocabularyColors.secondaryText),
      ),
      trailing: const Icon(
        Icons.chevron_right_rounded,
        color: VocabularyColors.accent,
      ),
      onTap: onTap,
    ),
  );
}

class _WordCard extends StatelessWidget {
  const _WordCard({required this.word, required this.trailing});

  final VocabularyWord word;
  final Widget trailing;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(15, 11, 8, 12),
    decoration: BoxDecoration(
      color: VocabularyColors.surface,
      borderRadius: BorderRadius.circular(15),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                word.word,
                style: const TextStyle(
                  color: VocabularyColors.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            _LevelBadge(level: word.cefrLevel),
            trailing,
          ],
        ),
        Row(
          children: [
            if (word.pronunciationLine case final phonetic?)
              Expanded(
                child: Text(
                  phonetic,
                  style: const TextStyle(color: VocabularyColors.secondaryText),
                ),
              )
            else
              const Spacer(),
            IconButton(
              tooltip: 'Telaffuzu dinle',
              visualDensity: VisualDensity.compact,
              onPressed: () async {
                try {
                  await VocabularySpeech.instance.speak(word.word);
                } catch (_) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Ses hizmeti şu anda kullanılamıyor.'),
                      ),
                    );
                  }
                }
              },
              icon: const Icon(
                Icons.volume_up_rounded,
                color: VocabularyColors.accent,
                size: 20,
              ),
            ),
          ],
        ),
        Text(
          word.meaning ?? 'Türkçe anlam bilgisi yok.',
          style: TextStyle(
            color: word.meaning == null
                ? VocabularyColors.secondaryText
                : VocabularyColors.accent,
          ),
        ),
        if (word.exampleSentence case final example?) ...[
          const SizedBox(height: 7),
          Text(
            example,
            style: const TextStyle(
              color: VocabularyColors.primaryText,
              height: 1.4,
            ),
          ),
        ],
        if (word.exampleTranslation case final translation?)
          Text(
            translation,
            style: const TextStyle(
              color: VocabularyColors.secondaryText,
              height: 1.4,
            ),
          ),
        if (word.savedStatus != null) ...[
          const SizedBox(height: 7),
          Text(
            _statusLabel(word.savedStatus!),
            style: const TextStyle(
              color: VocabularyColors.accent,
              fontSize: 12,
            ),
          ),
        ],
      ],
    ),
  );
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.level});

  final String level;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
    decoration: BoxDecoration(
      color: VocabularyColors.accent.withValues(alpha: .12),
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(
      level,
      style: const TextStyle(
        color: VocabularyColors.accent,
        fontSize: 11,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _FilterChip extends StatelessWidget {
  const _FilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => FilterChip(
    label: Text(label),
    selected: selected,
    onSelected: (_) => onTap(),
    backgroundColor: VocabularyColors.surface,
    selectedColor: VocabularyColors.accent.withValues(alpha: .2),
    labelStyle: TextStyle(
      color: selected
          ? VocabularyColors.accent
          : VocabularyColors.secondaryText,
    ),
    side: BorderSide(
      color: selected ? VocabularyColors.accent : VocabularyColors.surfaceLight,
    ),
    checkmarkColor: VocabularyColors.accent,
  );
}

class _MessageCard extends StatelessWidget {
  const _MessageCard({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: VocabularyColors.surface,
      borderRadius: BorderRadius.circular(14),
    ),
    child: Text(
      text,
      style: const TextStyle(color: VocabularyColors.secondaryText),
    ),
  );
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) => const Padding(
    padding: EdgeInsets.all(22),
    child: Center(
      child: CircularProgressIndicator(color: VocabularyColors.accent),
    ),
  );
}

String _statusLabel(String status) => switch (status) {
  'new' => 'Yeni',
  'learning' => 'Öğreniliyor',
  'strengthened' => 'Güçlendirildi',
  'review_needed' => 'Tekrar gerekli',
  _ => 'Kişisel listede',
};

const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
