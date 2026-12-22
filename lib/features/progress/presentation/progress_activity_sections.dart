import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../data/progress_report.dart';

const _surface = Color(0xFF102D3A);
const _surfaceLight = Color(0xFF163B48);
const _accent = Color(0xFF76D9D4);
const _primary = Color(0xFFE8F5F4);
const _secondary = Color(0xFFA4C4CA);

class ProgressActivitySections extends StatelessWidget {
  const ProgressActivitySections({super.key, required this.report});

  final ProgressReport report;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      const SizedBox(height: 28),
      const _SectionTitle('Writing çalışmaları'),
      const SizedBox(height: 12),
      _WritingProgress(report: report),
      const SizedBox(height: 24),
      const _SectionTitle('Kelime ilerlemesi'),
      const SizedBox(height: 12),
      _VocabularyProgress(stats: report.vocabulary),
      const SizedBox(height: 24),
      const _SectionTitle('Konu ustalığı'),
      const SizedBox(height: 12),
      if (report.topicMasteries.isEmpty)
        const _InfoCard(text: 'Henüz yeterli veri yok.')
      else
        _TopicMasteryList(items: report.topicMasteries),
    ],
  );
}

class ProgressActivityError extends StatelessWidget {
  const ProgressActivityError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const SizedBox(height: 24),
      const _SectionTitle('Etkinlik istatistikleri'),
      const SizedBox(height: 10),
      _InfoCard(
        text: 'İstatistikler yüklenemedi. Bağlantını kontrol edip tekrar dene.',
        action: TextButton(onPressed: onRetry, child: const Text('Yenile')),
      ),
    ],
  );
}

class _WritingProgress extends StatelessWidget {
  const _WritingProgress({required this.report});

  final ProgressReport report;

  static const _metrics = [
    ('grammar_average', 'Dil bilgisi'),
    ('vocabulary_average', 'Kelime'),
    ('spelling_punctuation_average', 'Yazım'),
    ('sentence_structure_average', 'Cümle yapısı'),
    ('coherence_average', 'Tutarlılık'),
    ('task_completion_average', 'Görev'),
  ];

  @override
  Widget build(BuildContext context) {
    final writing = report.writing;
    final hasScores = _metrics.any((metric) => writing[metric.$1] != null);
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _accent.withValues(alpha: .15)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 20,
            runSpacing: 14,
            children: [
              _Count('Toplam yazı', _number(writing['total_submissions'])),
              _Count('Son 7 gün', _number(writing['submissions_last_7_days'])),
              _Count(
                'Son 30 gün',
                _number(writing['evaluations_last_30_days']),
              ),
              _Count('Düzeltme', _number(writing['corrections_last_30_days'])),
            ],
          ),
          const SizedBox(height: 18),
          const Divider(color: _surfaceLight),
          const SizedBox(height: 12),
          const Text(
            'Son 30 gün ortalama puanları',
            style: TextStyle(color: _primary, fontWeight: FontWeight.w700),
          ),
          if (!hasScores) ...[
            const SizedBox(height: 10),
            const Text(
              'Henüz yeterli veri yok.',
              style: TextStyle(color: _secondary),
            ),
          ] else ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 16,
              runSpacing: 12,
              children: [
                for (final metric in _metrics)
                  _Metric(
                    label: metric.$2,
                    score: _nullableNumber(writing[metric.$1]),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 20),
          const Text(
            'Son 7 gün puan eğilimi',
            style: TextStyle(color: _primary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 10),
          if (!report.chart.any((row) => _dailyAverage(row) != null))
            const _InfoCard(text: 'Henüz yeterli veri yok.')
          else
            SizedBox(
              height: 150,
              width: double.infinity,
              child: Semantics(
                label: 'Son 7 gün gerçek Writing puan ortalamalarının grafiği',
                child: CustomPaint(painter: _WritingChartPainter(report.chart)),
              ),
            ),
          const SizedBox(height: 20),
          const Text(
            'Son yazılar',
            style: TextStyle(color: _primary, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          if (report.recentWritings.isEmpty)
            const Text(
              'Henüz yeterli veri yok.',
              style: TextStyle(color: _secondary),
            )
          else
            for (final entry in report.recentWritings)
              _RecentWriting(entry: entry),
        ],
      ),
    );
  }
}

class _VocabularyProgress extends StatelessWidget {
  const _VocabularyProgress({required this.stats});

  final Map<String, dynamic> stats;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(17),
    decoration: BoxDecoration(
      color: _surface,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _accent.withValues(alpha: .15)),
    ),
    child: _number(stats['total']) == 0
        ? const Text(
            'Henüz yeterli veri yok.',
            style: TextStyle(color: _secondary),
          )
        : Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 20,
                runSpacing: 14,
                children: [
                  _Count('Öğreniliyor', _number(stats['learning'])),
                  _Count('Yeni', _number(stats['new'])),
                  _Count('Öğreniliyor', _number(stats['learning'])),
                  _Count('Güçlendirildi', _number(stats['strengthened'])),
                  _Count('Tekrar gerekli', _number(stats['review_needed'])),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                stats['recall_rate_last_7_days'] == null
                    ? 'Son 7 gün hatırlama oranı: Henüz yeterli veri yok.'
                    : 'Son 7 gün hatırlama oranı: ${_score(_nullableNumber(stats['recall_rate_last_7_days']))}%',
                style: const TextStyle(color: _secondary),
              ),
            ],
          ),
  );
}

class _RecentWriting extends StatelessWidget {
  const _RecentWriting({required this.entry});

  final Map<String, dynamic> entry;

  @override
  Widget build(BuildContext context) {
    final updatedAt = DateTime.tryParse('${entry['updated_at'] ?? ''}');
    final status = switch (entry['status']) {
      'evaluated' => 'Değerlendirildi',
      'submitted' => 'Gönderildi',
      'draft' => 'Taslak',
      _ => 'Arşiv kaydı',
    };
    return Material(
      color: Colors.transparent,
      child: ListTile(
        contentPadding: EdgeInsets.zero,
        dense: true,
        title: Text(
          '${entry['title'] ?? ''}',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: _primary),
        ),
        subtitle: Text(
          '$status · ${entry['word_count'] ?? 0} kelime'
          '${updatedAt == null ? '' : ' · ${updatedAt.day}.${updatedAt.month}'}',
          style: const TextStyle(color: _secondary, fontSize: 12),
        ),
        trailing: Text(
          '${entry['level'] ?? ''}',
          style: const TextStyle(color: _accent, fontWeight: FontWeight.w700),
        ),
        onTap: () {
          final id = entry['id']?.toString();
          if (id == null) return;
          if (id.startsWith('legacy:') || entry['status'] == 'evaluated') {
            context.push(AppRoutes.writingSubmissionPath(id));
          } else if (entry['task_id'] is num) {
            context.push(
              AppRoutes.writingTaskPath(_number(entry['task_id']), draftId: id),
            );
          }
        },
      ),
    );
  }
}

class _TopicMasteryList extends StatelessWidget {
  const _TopicMasteryList({required this.items});

  final List<Map<String, dynamic>> items;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final item in items)
        Container(
          width: double.infinity,
          margin: const EdgeInsets.only(bottom: 9),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              const Icon(Icons.menu_book_rounded, color: _accent),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${item['topic'] ?? '—'}',
                      style: const TextStyle(
                        color: _primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      '${item['skill'] ?? '—'} · '
                      '${item['observations'] ?? 0} gözlem',
                      style: const TextStyle(color: _secondary, fontSize: 12),
                    ),
                  ],
                ),
              ),
              Text(
                item['enough_data'] == true && item['mastery'] is num
                    ? '%${((item['mastery'] as num) * 100).round()}'
                    : 'Henüz yeterli veri yok',
                style: const TextStyle(
                  color: _accent,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class _WritingChartPainter extends CustomPainter {
  const _WritingChartPainter(this.rows);

  final List<Map<String, dynamic>> rows;

  @override
  void paint(Canvas canvas, Size size) {
    const left = 8.0;
    const bottom = 20.0;
    final chartHeight = size.height - bottom;
    final axisPaint = Paint()
      ..color = _surfaceLight
      ..strokeWidth = 1;
    final linePaint = Paint()
      ..color = _accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final fraction in [0.0, 0.5, 1.0]) {
      final y = chartHeight * fraction;
      canvas.drawLine(Offset(left, y), Offset(size.width, y), axisPaint);
    }
    final values = rows.map(_dailyAverage).toList();
    final denominator = math.max(rows.length - 1, 1);
    final points = <Offset?>[
      for (var index = 0; index < rows.length; index++)
        if (values[index] case final score?)
          Offset(
            left + (size.width - left) * index / denominator,
            chartHeight * (1 - score / 100),
          )
        else
          null,
    ];
    Path? segment;
    Offset? previous;
    for (final point in points) {
      if (point == null) {
        if (segment != null) canvas.drawPath(segment, linePaint);
        segment = null;
        previous = null;
        continue;
      }
      segment ??= Path()..moveTo(point.dx, point.dy);
      if (previous != null) segment.lineTo(point.dx, point.dy);
      previous = point;
      canvas.drawCircle(point, 3.5, Paint()..color = _accent);
    }
    if (segment != null) canvas.drawPath(segment, linePaint);
  }

  @override
  bool shouldRepaint(covariant _WritingChartPainter oldDelegate) =>
      oldDelegate.rows != rows;
}

double? _dailyAverage(Map<String, dynamic> row) {
  const fields = [
    'grammar_average',
    'vocabulary_average',
    'spelling_punctuation_average',
    'sentence_structure_average',
    'coherence_average',
    'task_completion_average',
  ];
  final scores = fields
      .map((field) => _nullableNumber(row[field]))
      .whereType<double>()
      .toList();
  if (scores.isEmpty) return null;
  return scores.reduce((sum, score) => sum + score) / scores.length;
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      color: _primary,
      fontSize: 19,
      fontWeight: FontWeight.w800,
    ),
  );
}

class _Count extends StatelessWidget {
  const _Count(this.label, this.value);

  final String label;
  final int value;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 128,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: const TextStyle(
            color: _accent,
            fontSize: 21,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(label, style: const TextStyle(color: _secondary, fontSize: 12)),
      ],
    ),
  );
}

class _Metric extends StatelessWidget {
  const _Metric({required this.label, required this.score});

  final String label;
  final double? score;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 100,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          score == null ? '—' : '${_score(score)} / 100',
          style: const TextStyle(color: _accent, fontWeight: FontWeight.w700),
        ),
        Text(label, style: const TextStyle(color: _secondary, fontSize: 11)),
      ],
    ),
  );
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({required this.text, this.action});

  final String text;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      color: _surfaceLight.withValues(alpha: .55),
      borderRadius: BorderRadius.circular(13),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: const TextStyle(color: _secondary, height: 1.4)),
        ?action,
      ],
    ),
  );
}

int _number(dynamic value) => value is num ? value.toInt() : 0;
double? _nullableNumber(dynamic value) =>
    value is num ? value.toDouble() : null;
String _score(double? value) => value == null
    ? '—'
    : value == value.roundToDouble()
    ? value.toInt().toString()
    : value.toStringAsFixed(1);
