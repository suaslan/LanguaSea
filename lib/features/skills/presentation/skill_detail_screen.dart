import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../onboarding/data/profile_repository.dart';
import '../domain/skill_level.dart';

class SkillDetailRouteScreen extends ConsumerWidget {
  const SkillDetailRouteScreen({super.key, required this.skill});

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
              title: Text(skill.localizedLabel),
            ),
            body: Center(
              child: Text(
                'Beceri bilgileri yüklenemedi.',
                style: const TextStyle(color: SkillDetailScreen.primaryText),
              ),
            ),
          ),
          data: (profile) {
            final result = profile.skillLevels
                .where((item) => item.skill.toLowerCase() == skill.name)
                .firstOrNull;
            return SkillDetailScreen(
              skill: skill,
              level: result?.currentLevel,
              source: result?.source,
              updatedAt: result?.updatedAt,
            );
          },
        );
  }
}

class SkillDetailScreen extends StatelessWidget {
  const SkillDetailScreen({
    super.key,
    required this.skill,
    this.level,
    this.source,
    this.updatedAt,
  });

  final Skill skill;
  final String? level;
  final String? source;
  final String? updatedAt;

  static const Color background = Color(0xFF071B26);
  static const Color surface = Color(0xFF102D3A);
  static const Color accent = Color(0xFF76D9D4);
  static const Color primaryText = Color(0xFFE8F5F4);
  static const Color secondaryText = Color(0xFFA4C4CA);

  bool get isEvaluated => level != null && level!.isNotEmpty;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              IconButton(
                onPressed: () {
                  if (context.canPop()) {
                    context.pop();
                  } else {
                    context.go(AppRoutes.home);
                  }
                },
                icon: const Icon(Icons.arrow_back_rounded, color: primaryText),
              ),
              const SizedBox(height: 24),

              Center(
                child: Container(
                  width: 104,
                  height: 104,
                  decoration: BoxDecoration(
                    color: surface,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: accent.withValues(alpha: 0.4),
                      width: 2,
                    ),
                  ),
                  child: Icon(skill.icon, color: accent, size: 42),
                ),
              ),

              const SizedBox(height: 24),

              Center(
                child: Text(
                  skill.localizedLabel,
                  style: const TextStyle(
                    color: primaryText,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),

              const SizedBox(height: 8),

              Center(
                child: Text(
                  'İngilizce beceri detayların',
                  style: const TextStyle(color: secondaryText, fontSize: 14),
                ),
              ),

              const SizedBox(height: 32),
              if (skill == Skill.listening || skill == Skill.speaking)
                const Padding(
                  padding: EdgeInsets.only(bottom: 18),
                  child: Center(
                    child: Text(
                      'Yakında',
                      style: TextStyle(
                        color: accent,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: accent.withValues(alpha: 0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'MEVCUT SEVİYEN',
                      style: TextStyle(
                        color: secondaryText,
                        fontSize: 11,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 16),

                    if (isEvaluated) ...[
                      Text(
                        level!,
                        style: const TextStyle(
                          color: accent,
                          fontSize: 42,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Bu beceri için değerlendirme sonucu mevcut.',
                        style: TextStyle(color: secondaryText, fontSize: 13),
                      ),
                    ] else ...[
                      const Text(
                        'Henüz değerlendirilmedi',
                        style: TextStyle(
                          color: primaryText,
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'Bu beceri için henüz bir seviye sonucu bulunmuyor. '
                        'Değerlendirme tamamlandığında seviyen burada gösterilecek.',
                        style: TextStyle(
                          color: secondaryText,
                          fontSize: 13,
                          height: 1.5,
                        ),
                      ),
                    ],
                  ],
                ),
              ),

              if (isEvaluated && source != null) ...[
                const SizedBox(height: 18),
                _infoCard(title: 'Değerlendirme kaynağı', value: source!),
              ],

              if (isEvaluated && updatedAt != null) ...[
                const SizedBox(height: 12),
                _infoCard(title: 'Son güncelleme', value: updatedAt!),
              ],

              const SizedBox(height: 24),

              OutlinedButton.icon(
                onPressed: () =>
                    context.push(AppRoutes.skillExpeditionPath(skill.name)),
                icon: const Icon(Icons.explore_outlined),
                label: const Text('Keşif rotasını gör'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: accent,
                  minimumSize: const Size.fromHeight(48),
                ),
              ),

              const SizedBox(height: 24),

              Container(
                padding: const EdgeInsets.all(17),
                decoration: BoxDecoration(
                  color: surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.water_outlined, color: accent),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Öğrenme yolculuğunda bu beceriye ait '
                        'alıştırmalar ve konu ilerlemeleri '
                        'gerçek veriler oluştuğunda burada gösterilecek.',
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
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoCard({required String title, required String value}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(color: secondaryText, fontSize: 12),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: primaryText,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
