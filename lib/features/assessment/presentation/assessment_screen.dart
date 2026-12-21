import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../onboarding/data/profile_repository.dart';
import '../data/assessment_repository.dart';

class AssessmentScreen extends ConsumerStatefulWidget {
  const AssessmentScreen({super.key});

  @override
  ConsumerState<AssessmentScreen> createState() => _AssessmentScreenState();
}

class _AssessmentScreenState extends ConsumerState<AssessmentScreen> {
  static const Color background = Color(0xFF071B26);
  static const Color surface = Color(0xFF102D3A);
  static const Color accent = Color(0xFF76D9D4);
  static const Color primaryText = Color(0xFFE8F5F4);
  static const Color secondaryText = Color(0xFFA4C4CA);

  bool _isStarting = false;

  static const List<Map<String, dynamic>> skills = [
    {
      'name': 'Grammar',
      'description': 'Dil bilgisi ve cümle yapısı',
      'icon': Icons.spellcheck,
    },
    {
      'name': 'Vocabulary',
      'description': 'Kelime bilgisi ve kelime kullanımı',
      'icon': Icons.menu_book,
    },
    {
      'name': 'Reading',
      'description': 'Okuduğunu anlama',
      'icon': Icons.chrome_reader_mode_outlined,
    },
  ];

  Future<void> _startAssessment() async {
    if (_isStarting) return;

    setState(() {
      _isStarting = true;
    });

    try {
      final repository = ref.read(assessmentRepositoryProvider);
      final response = await repository.startAssessment();

      final sessionId = response['session_id']?.toString();

      if (sessionId == null || sessionId.isEmpty) {
        throw Exception('Test oturumu oluşturulamadı.');
      }

      if (!mounted) return;

      if (!mounted) return;

      await context.push<void>(AppRoutes.assessmentQuestionsPath(sessionId));
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Test başlatılamadı. Lütfen tekrar dene.',
            style: TextStyle(color: Colors.white),
          ),
          backgroundColor: Colors.red.shade800,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isStarting = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(myProfileProvider);
    final profile = profileAsync.value;
    final completed = profile?.assessmentCompleted ?? false;
    final levels = {
      for (final level in profile?.skillLevels ?? [])
        level.skill.toLowerCase(): level.currentLevel,
    };
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                icon: const Icon(Icons.arrow_back, color: primaryText),
              ),
              const SizedBox(height: 20),
              Text(
                completed ? 'Test tamamlandı' : 'İngilizce Seviyeni Keşfet',
                style: TextStyle(
                  color: accent,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              Text(
                completed
                    ? 'Seviyelerin pratik yaptıkça güncellenir.'
                    : 'Sana özel bir öğrenme planı oluşturabilmemiz için '
                          'İngilizce becerilerini değerlendireceğiz.',
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 28),
              Text(
                completed ? 'Güncel seviyelerin' : 'Değerlendirilecek 3 beceri',
                style: TextStyle(
                  color: primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: ListView.separated(
                  itemCount: skills.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final skill = skills[index];

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            skill['icon'] as IconData,
                            color: accent,
                            size: 28,
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  skill['name'] as String,
                                  style: const TextStyle(
                                    color: primaryText,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  completed
                                      ? 'Seviye: ${levels[(skill['name'] as String).toLowerCase()] ?? '-'}'
                                      : skill['description'] as String,
                                  style: const TextStyle(
                                    color: secondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(Icons.check_circle_outline, color: accent),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              if (!completed)
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.info_outline, color: accent),
                      SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Her beceri ayrı değerlendirilecek. '
                          'Sonuçların A1–C2 seviyeleriyle '
                          'ilişkilendirilecek. Bu testte Grammar, '
                          'Vocabulary ve Reading becerileri ölçülür.',
                          style: TextStyle(
                            color: primaryText,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 54,
                child: ElevatedButton(
                  onPressed: completed
                      ? () => context.go(AppRoutes.home)
                      : _isStarting || profileAsync.isLoading
                      ? null
                      : _startAssessment,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    disabledBackgroundColor: accent.withValues(alpha: 0.5),
                    foregroundColor: background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: _isStarting
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: background,
                          ),
                        )
                      : Text(
                          completed ? 'Ana sayfaya dön' : 'Teste Başla',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
