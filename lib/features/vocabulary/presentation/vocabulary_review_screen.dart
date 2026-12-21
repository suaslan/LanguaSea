import 'package:material_ui/material_ui.dart';

import '../../plan/presentation/providers/daily_plan_provider.dart';
import '../../progress/presentation/providers/progress_provider.dart';
import '../../onboarding/data/profile_repository.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/vocabulary_repository.dart';
import '../data/vocabulary_word.dart';
import 'providers/vocabulary_provider.dart';
import 'vocabulary_screen.dart';
import 'vocabulary_speech.dart';

class VocabularyReviewScreen extends ConsumerStatefulWidget {
  const VocabularyReviewScreen({super.key});

  @override
  ConsumerState<VocabularyReviewScreen> createState() =>
      _VocabularyReviewScreenState();
}

class _VocabularyReviewScreenState
    extends ConsumerState<VocabularyReviewScreen> {
  late Future<VocabularyStudySession> _sessionFuture;
  List<VocabularyWord>? _cards;
  int _index = 0;
  bool _revealed = false;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _sessionFuture = ref.read(vocabularyRepositoryProvider).getStudySession();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: VocabularyColors.background,
    appBar: AppBar(
      backgroundColor: VocabularyColors.background,
      foregroundColor: VocabularyColors.primaryText,
      title: const Text('Kelime tekrarı'),
    ),
    body: FutureBuilder<VocabularyStudySession>(
      future: _sessionFuture,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _state(
            icon: Icons.wifi_off_rounded,
            title: 'Tekrar yüklenemedi',
            message: 'Bağlantını kontrol edip yeniden deneyebilirsin.',
            action: FilledButton(
              onPressed: _loadSession,
              child: const Text('Tekrar dene'),
            ),
          );
        }
        if (!snapshot.hasData) {
          return const Center(
            child: CircularProgressIndicator(color: VocabularyColors.accent),
          );
        }
        _cards ??= snapshot.data!.cards;
        final cards = _cards!;
        if (cards.isEmpty || _index >= cards.length) {
          return _completeState(cards.length);
        }
        return _cardView(cards[_index], cards.length);
      },
    ),
  );

  Widget _cardView(VocabularyWord word, int total) => Padding(
    padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '${_index + 1} / $total',
          textAlign: TextAlign.center,
          style: const TextStyle(color: VocabularyColors.secondaryText),
        ),
        const SizedBox(height: 10),
        LinearProgressIndicator(
          value: (_index + 1) / total,
          backgroundColor: VocabularyColors.surface,
          color: VocabularyColors.accent,
          borderRadius: BorderRadius.circular(8),
        ),
        const Spacer(),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(22, 30, 22, 25),
          decoration: BoxDecoration(
            color: VocabularyColors.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: VocabularyColors.accent.withValues(alpha: .2),
            ),
          ),
          child: Column(
            children: [
              _badge(word.cefrLevel),
              const SizedBox(height: 24),
              Text(
                word.word,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: VocabularyColors.primaryText,
                  fontSize: 33,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if (word.pronunciationLine case final phonetic?)
                    Text(
                      phonetic,
                      style: const TextStyle(
                        color: VocabularyColors.secondaryText,
                      ),
                    ),
                  IconButton(
                    tooltip: 'Telaffuzu dinle',
                    onPressed: () => _speak(word.word),
                    icon: const Icon(
                      Icons.volume_up_rounded,
                      color: VocabularyColors.accent,
                    ),
                  ),
                ],
              ),
              if (_revealed) ...[
                const Divider(color: VocabularyColors.surfaceLight, height: 28),
                Text(
                  word.meaning ?? 'Anlam bilgisi bulunmuyor.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: VocabularyColors.accent,
                    fontSize: 23,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 20),
                if (word.exampleSentence case final example?) ...[
                  const SizedBox(height: 20),
                  Text(
                    example,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: VocabularyColors.primaryText,
                      height: 1.5,
                    ),
                  ),
                ],
                if (word.exampleTranslation case final translation?) ...[
                  const SizedBox(height: 6),
                  Text(
                    translation,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: VocabularyColors.secondaryText,
                      height: 1.45,
                    ),
                  ),
                ],
              ] else ...[
                const SizedBox(height: 20),
                const Text(
                  'Anlamı hatırlamaya çalış. Hazır olduğunda kartı aç.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: VocabularyColors.secondaryText),
                ),
              ],
            ],
          ),
        ),
        const Spacer(),
        if (_error != null) ...[
          Text(
            _error!,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFFFA39B)),
          ),
          const SizedBox(height: 8),
        ],
        if (!_revealed)
          FilledButton(
            onPressed: () => setState(() => _revealed = true),
            style: _primaryButtonStyle,
            child: const Text('Anlamı göster'),
          )
        else
          Row(
            children: [
              Expanded(
                child: _ratingButton(
                  'Hatırlamadım',
                  'forgot',
                  const Color(0xFFDF8B84),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ratingButton(
                  'Zorlandım',
                  'hard',
                  const Color(0xFFF0BC75),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _ratingButton('Kolay', 'easy', VocabularyColors.accent),
              ),
            ],
          ),
      ],
    ),
  );

  Widget _ratingButton(String label, String rating, Color color) =>
      FilledButton.tonal(
        onPressed: _busy ? null : () => _answer(rating),
        style: FilledButton.styleFrom(
          backgroundColor: color.withValues(alpha: .16),
          foregroundColor: color,
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 13),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(13),
          ),
        ),
        child: _busy
            ? const SizedBox.square(
                dimension: 16,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : FittedBox(fit: BoxFit.scaleDown, child: Text(label, maxLines: 1)),
      );

  Widget _completeState(int count) => _state(
    icon: Icons.check_circle_outline_rounded,
    title: count == 0 ? 'Yeni kelime yok' : 'Tekrar tamamlandı',
    message: count == 0
        ? 'Tekrar zamanı gelen kelime bulunmuyor. Kelime havuzundan bir kelime ekleyince burada görünür.'
        : '$count kelimeyi gözden geçirdin. Yanıtların tekrar aralıklarına kaydedildi.',
    action: Row(
      children: [
        Expanded(
          child: OutlinedButton(
            onPressed: () => context.pop(),
            child: const Text('Kelimelere dön'),
          ),
        ),
        if (count > 0) ...[
          const SizedBox(width: 10),
          Expanded(
            child: FilledButton(
              onPressed: _loadSession,
              style: _primaryButtonStyle,
              child: const Text('Yeni oturum'),
            ),
          ),
        ],
      ],
    ),
  );

  Widget _state({
    required IconData icon,
    required String title,
    required String message,
    required Widget action,
  }) => Center(
    child: Padding(
      padding: const EdgeInsets.all(26),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: VocabularyColors.accent, size: 42),
          const SizedBox(height: 16),
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: VocabularyColors.primaryText,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: VocabularyColors.secondaryText,
              height: 1.5,
            ),
          ),
          const SizedBox(height: 20),
          action,
        ],
      ),
    ),
  );

  Widget _badge(String level) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
    decoration: BoxDecoration(
      color: VocabularyColors.accent.withValues(alpha: .13),
      borderRadius: BorderRadius.circular(9),
    ),
    child: Text(
      level,
      style: const TextStyle(
        color: VocabularyColors.accent,
        fontWeight: FontWeight.w800,
      ),
    ),
  );

  Future<void> _answer(String rating) async {
    final word = _cards![_index];
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref.read(vocabularyRepositoryProvider).review(word.id, rating);
      ref.invalidate(vocabularyStatsProvider);
      if (!mounted) return;
      ref.invalidate(myProfileProvider);
      ref.invalidate(progressReportProvider);
      ref.invalidate(dailyPlanProvider);
      setState(() {
        _index++;
        _revealed = false;
        _busy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _error = 'Yanıt kaydedilemedi. Tekrar dene.';
      });
    }
  }

  Future<void> _speak(String word) async {
    try {
      await VocabularySpeech.instance.speak(word);
    } catch (_) {
      if (mounted) {
        setState(() => _error = 'Telaffuz şu anda kullanılamıyor.');
      }
    }
  }

  void _loadSession() {
    setState(() {
      _cards = null;
      _index = 0;
      _revealed = false;
      _error = null;
      _sessionFuture = ref.read(vocabularyRepositoryProvider).getStudySession();
    });
  }
}

final _primaryButtonStyle = FilledButton.styleFrom(
  backgroundColor: VocabularyColors.accent,
  foregroundColor: VocabularyColors.background,
  padding: const EdgeInsets.symmetric(vertical: 15),
  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
);
