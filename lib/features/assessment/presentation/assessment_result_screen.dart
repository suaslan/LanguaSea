import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';

class AssessmentResultScreen extends StatelessWidget {
  const AssessmentResultScreen({super.key, required this.result});

  final Map<String, dynamic> result;

  static const _background = Color(0xFF071B26);
  static const _surface = Color(0xFF102D3A);
  static const _accent = Color(0xFF76D9D4);
  static const _text = Color(0xFFE8F5F4);
  static const _muted = Color(0xFFA4C4CA);

  static List<String> _names(Object? value) =>
      (value as List<dynamic>? ?? const []).map((e) => e.toString()).toList();

  @override
  Widget build(BuildContext context) {
    final results = (result['results'] as List<dynamic>? ?? [])
        .whereType<Map>()
        .map((item) => Map<String, dynamic>.from(item))
        .toList();
    final focus = result['focus'] is Map
        ? Map<String, dynamic>.from(result['focus'] as Map)
        : const <String, dynamic>{};
    final prioritySkills = _names(focus['skills']);
    final weakTopics = _names(focus['weak_topics']);

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 24),
                  const Icon(Icons.auto_awesome, color: _accent, size: 48),
                  const SizedBox(height: 20),
                  const Text(
                    'Seviye testin tamamlandı',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _text,
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'Beceri bazında tahmini seviyelerin:',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: _muted, fontSize: 15),
                  ),
                  const SizedBox(height: 28),
                  Expanded(
                    child: results.isEmpty
                        ? const Center(
                            child: Text(
                              'Sonuç bilgisi bulunamadı.',
                              style: TextStyle(color: _muted),
                            ),
                          )
                        : ListView.separated(
                            itemCount: results.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(height: 12),
                            itemBuilder: (context, index) {
                              final item = results[index];
                              final skill = item['skill']?.toString() ?? '';
                              final level =
                                  item['estimated_level']?.toString() ?? '—';
                              final counts =
                                  item['correct_count'] != null &&
                                      item['total_count'] != null
                                  ? '${item['correct_count']} / ${item['total_count']} doğru'
                                  : null;
                              return Container(
                                padding: const EdgeInsets.all(18),
                                decoration: BoxDecoration(
                                  color: _surface,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.white12),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            skill.toUpperCase(),
                                            style: const TextStyle(
                                              color: _muted,
                                              fontSize: 13,
                                            ),
                                          ),
                                          if (counts != null) ...[
                                            const SizedBox(height: 4),
                                            Text(
                                              counts,
                                              style: const TextStyle(
                                                color: _muted,
                                                fontSize: 12,
                                              ),
                                            ),
                                          ],
                                        ],
                                      ),
                                    ),
                                    Text(
                                      level,
                                      style: const TextStyle(
                                        color: _accent,
                                        fontSize: 24,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            },
                          ),
                  ),
                  if (prioritySkills.isNotEmpty || weakTopics.isNotEmpty) ...[
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: _accent.withValues(alpha: 0.4),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Öncelikli gelişim alanların',
                            style: TextStyle(
                              color: _text,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          if (prioritySkills.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(
                              'Beceri: ${prioritySkills.map((name) => name.toUpperCase()).join(', ')}',
                              style: const TextStyle(
                                color: _muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                          if (weakTopics.isNotEmpty) ...[
                            const SizedBox(height: 4),
                            Text(
                              'Konu: ${weakTopics.join(', ')}',
                              style: const TextStyle(
                                color: _muted,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                  ],
                  Text(
                    result['note']?.toString() ?? 'Bu sonuç tahmini CEFR düzeyidir; resmî sınav sonucu veya sertifika değildir.',
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: _muted,
                      fontSize: 12,
                      height: 1.5,
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    height: 54,
                    child: FilledButton(
                      onPressed: () => context.go(AppRoutes.home),
                      style: FilledButton.styleFrom(
                        backgroundColor: _accent,
                        foregroundColor: _background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      child: const Text(
                        'Ana sayfaya geç',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
