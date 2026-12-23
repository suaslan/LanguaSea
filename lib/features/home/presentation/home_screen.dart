import 'dart:ui';

import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/porthole_banner.dart';

import '../../../core/widgets/sea_background.dart';

import '../../../core/widgets/logo_mark.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../progress/presentation/progress_screen.dart';

import '../../../app/router/app_routes.dart';
import '../../skills/domain/skill_level.dart';
import '../../onboarding/data/profile_repository.dart';
import '../../profile/presentation/profile_screen.dart';
import '../../progress/presentation/providers/progress_provider.dart';
import '../../writing/presentation/writing_screen.dart';
import '../../vocabulary/presentation/vocabulary_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, this.initialTab = 0});

  final int initialTab;
  static const Color background = Color(0xFF071B26);
  static const Color surface = Color(0xFF102D3A);
  static const Color surfaceLight = Color(0xFF163B48);
  static const Color accent = Color(0xFF76D9D4);
  static const Color primaryText = Color(0xFFE8F5F4);
  static const Color secondaryText = Color(0xFFA4C4CA);

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  static const _tabLocations = [
    AppRoutes.home,
    AppRoutes.writing,
    AppRoutes.vocabulary,
    AppRoutes.progress,
    AppRoutes.profile,
  ];

  @override
  void initState() {
    super.initState();
    _selectedIndex = widget.initialTab;
  }

  @override
  void didUpdateWidget(covariant HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialTab != widget.initialTab) {
      _selectedIndex = widget.initialTab;
    }
  }

  void _selectTab(int index) {
    if (index == _selectedIndex) return;
    context.go(_tabLocations[index]);
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      _HomeDashboard(
        onOpenWriting: () => _selectTab(1),
        onOpenVocabulary: () => _selectTab(2),
        onOpenProfile: () => _selectTab(4),
      ),
      const WritingScreen(),
      const VocabularyScreen(),
      const ProgressScreen(),
      ProfileScreen(onBack: () => _selectTab(0)),
    ];

    return Scaffold(
      backgroundColor: HomeScreen.background,
      extendBody: true,
      body: Stack(
        children: [
          const Positioned.fill(child: SeaBackground()),
          SafeArea(
            bottom: false,
            child: IndexedStack(index: _selectedIndex, children: pages),
          ),
        ],
      ),
      bottomNavigationBar: _GlassBottomNavigation(
        selectedIndex: _selectedIndex,
        onTap: _selectTab,
      ),
    );
  }
}

class _HomeDashboard extends ConsumerWidget {
  const _HomeDashboard({
    required this.onOpenWriting,
    required this.onOpenVocabulary,
    required this.onOpenProfile,
  });

  final VoidCallback onOpenWriting;
  final VoidCallback onOpenVocabulary;
  final VoidCallback onOpenProfile;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final profileAsync = ref.watch(myProfileProvider);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(22, 14, 22, 125),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(),
          const SizedBox(height: 34),

          Text(
            _greeting(),
            style: TextStyle(
              color: HomeScreen.primaryText,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'Bugün yeni bir şeyler keşfetmeye hazır mısın?',
            style: TextStyle(
              color: HomeScreen.secondaryText,
              fontSize: 14,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 26),

          profileAsync.when(
            loading: () => const _LoadingCard(),
            error: (error, stack) => _ProfileErrorCard(
              onRetry: () => ref.invalidate(myProfileProvider),
            ),
            data: (profile) => _DailyDiveCard(
              dailyMinutes: profile.dailyMinutes,
              assessmentCompleted: profile.assessmentCompleted,
              onboardingCompleted: profile.onboardingCompleted,
            ),
          ),

          const SizedBox(height: 30),

          _sectionHeader('Bugünün keşifleri', 'Günlük çalışma'),
          const SizedBox(height: 14),

          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.bookmark_added_rounded,
                  title: 'Kelime tekrarı',
                  description: 'Kelime hazineni güçlendir.',
                  buttonText: 'Kelimelere git',
                  onTap: onOpenVocabulary,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionCard(
                  icon: Icons.edit_note_rounded,
                  title: 'Writing',
                  description: 'Yazarak İngilizceni geliştir.',
                  buttonText: 'Yazmaya git',
                  onTap: onOpenWriting,
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _ActionCard(
                  icon: Icons.checklist_rounded,
                  title: 'Günlük plan',
                  description: 'Bugün ne çalışacağını gör.',
                  buttonText: 'Plana git',
                  onTap: () => context.push(AppRoutes.dailyPlan),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _ActionCard(
                  icon: Icons.school_rounded,
                  title: 'Grammar Coach',
                  description: 'Zayıf konularını çalış.',
                  buttonText: 'Coach\'a git',
                  onTap: () => context.push(AppRoutes.grammarCoach),
                ),
              ),
            ],
          ),

          const SizedBox(height: 30),

          _sectionHeader('Çalışılması önerilen konular', 'Öneriler'),
          const SizedBox(height: 12),
          const _TopicRecommendations(),

          const SizedBox(height: 30),

          _sectionHeader('Keşfedilecek beceriler', '6 öğrenme alanı'),
          const SizedBox(height: 14),

          const _SkillGrid(),

          const SizedBox(height: 28),

          const _OceanTipCard(),
        ],
      ),
    );
  }

  String _greeting() {
    try {
      final metadata = Supabase.instance.client.auth.currentUser?.userMetadata;
      final fullName =
          metadata?['full_name']?.toString() ?? metadata?['name']?.toString();
      final firstName = fullName?.trim().split(RegExp(r'\s+')).first;
      return firstName?.isNotEmpty == true
          ? 'Merhaba, $firstName!'
          : 'Merhaba!';
    } on AssertionError {
      return 'Merhaba!';
    }
  }

  Widget _buildHeader() {
    return Row(
      children: [
        Container(
          width: 48,
          height: 48,
          decoration: BoxDecoration(
            color: HomeScreen.accent.withValues(alpha: 0.13),
            borderRadius: BorderRadius.circular(15),
            border: Border.all(
              color: HomeScreen.accent.withValues(alpha: 0.18),
            ),
          ),
          child: const LogoMark(size: 34),
        ),
        const SizedBox(width: 12),
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'LanguaSea',
              style: TextStyle(
                color: HomeScreen.primaryText,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              'DEEP SEA EXPEDITION',
              style: TextStyle(
                color: HomeScreen.secondaryText,
                fontSize: 9,
                letterSpacing: 1.3,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const Spacer(),
        IconButton(
          tooltip: 'Profil',
          onPressed: () {
            onOpenProfile();
          },
          icon: const Icon(
            Icons.account_circle_outlined,
            color: HomeScreen.primaryText,
            size: 29,
          ),
        ),
      ],
    );
  }

  Widget _sectionHeader(String title, String subtitle) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              color: HomeScreen.primaryText,
              fontSize: 19,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        Text(
          subtitle,
          style: const TextStyle(color: HomeScreen.secondaryText, fontSize: 11),
        ),
      ],
    );
  }
}

class _DailyDiveCard extends StatelessWidget {
  const _DailyDiveCard({
    required this.dailyMinutes,
    required this.assessmentCompleted,
    required this.onboardingCompleted,
  });

  final int dailyMinutes;
  final bool assessmentCompleted;
  final bool onboardingCompleted;

  @override
  Widget build(BuildContext context) {
    final needsOnboarding = !onboardingCompleted;
    final needsAssessment = onboardingCompleted && !assessmentCompleted;

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          colors: [Color(0xFF174653), Color(0xFF102D3A), Color(0xFF0D2632)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: Border.all(color: HomeScreen.accent.withValues(alpha: 0.24)),
        boxShadow: [
          BoxShadow(
            color: HomeScreen.accent.withValues(alpha: 0.06),
            blurRadius: 25,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const PortholeBanner(),
          Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.explore_rounded,
                      color: HomeScreen.accent,
                      size: 21,
                    ),
                    const SizedBox(width: 8),
                    const Text(
                      'BUGÜNÜN DALIŞ PLANI',
                      style: TextStyle(
                        color: HomeScreen.accent,
                        fontSize: 10,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                const Text(
                  'Yeni derinlikler keşfet.',
                  style: TextStyle(
                    color: HomeScreen.primaryText,
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  needsOnboarding
                      ? 'Öğrenme tercihlerini tamamlayarak yolculuğuna başla.'
                      : needsAssessment
                      ? 'Sana uygun öğrenme yolunu belirlemek için seviye testini tamamla.'
                      : 'Bugün İngilizceye ayırdığın zamanı keşif yolculuğuna dönüştür.',
                  style: const TextStyle(
                    color: HomeScreen.secondaryText,
                    fontSize: 13,
                    height: 1.55,
                  ),
                ),

                const SizedBox(height: 22),
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.13),
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.timer_outlined,
                        color: HomeScreen.accent,
                        size: 25,
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Günlük öğrenme hedefin',
                          style: TextStyle(
                            color: HomeScreen.secondaryText,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Text(
                        '$dailyMinutes dk',
                        style: const TextStyle(
                          color: HomeScreen.primaryText,
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                if (needsOnboarding || needsAssessment) ...[
                  const SizedBox(height: 16),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: () {
                        context.go(
                          needsOnboarding
                              ? AppRoutes.onboarding
                              : AppRoutes.assessment,
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: HomeScreen.accent,
                        foregroundColor: HomeScreen.background,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(13),
                        ),
                      ),
                      child: Text(
                        needsOnboarding
                            ? 'Onboarding’e devam et'
                            : 'Seviye testine başla',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 13),
                  Row(
                    children: const [
                      Icon(
                        Icons.check_circle_rounded,
                        color: HomeScreen.accent,
                        size: 17,
                      ),
                      SizedBox(width: 7),
                      Text(
                        'Seviye testi tamamlandı',
                        style: TextStyle(
                          color: HomeScreen.accent,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionCard extends StatelessWidget {
  const _ActionCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.buttonText,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String description;
  final String buttonText;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: HomeScreen.surface,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: HomeScreen.accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Icon(icon, color: HomeScreen.accent, size: 23),
          ),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(
              color: HomeScreen.primaryText,
              fontWeight: FontWeight.w800,
              fontSize: 15,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: const TextStyle(
              color: HomeScreen.secondaryText,
              fontSize: 11,
              height: 1.45,
            ),
          ),
          const SizedBox(height: 15),
          InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(9),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 7),
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        color: HomeScreen.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: HomeScreen.accent,
                    size: 15,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkillGrid extends StatelessWidget {
  const _SkillGrid();

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: Skill.values.length,
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
        childAspectRatio: 2.25,
      ),
      itemBuilder: (context, index) {
        final skill = Skill.values[index];

        return Material(
          color: HomeScreen.surface,
          borderRadius: BorderRadius.circular(15),
          child: InkWell(
            onTap: () {
              context.push(AppRoutes.skillDetailPath(skill.name));
            },
            borderRadius: BorderRadius.circular(15),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                border: Border.all(color: Colors.white.withValues(alpha: 0.07)),
              ),
              child: Row(
                children: [
                  Icon(skill.icon, color: HomeScreen.accent, size: 23),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          skill.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: HomeScreen.primaryText,
                            fontWeight: FontWeight.w800,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          skill.localizedLabel,
                          maxLines: 1,
                          style: const TextStyle(
                            color: HomeScreen.secondaryText,
                            fontSize: 10,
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
      },
    );
  }
}

class _OceanTipCard extends StatelessWidget {
  const _OceanTipCard();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: HomeScreen.surfaceLight.withValues(alpha: 0.65),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: HomeScreen.accent.withValues(alpha: 0.14)),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.wb_twilight_rounded, color: HomeScreen.accent, size: 23),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Keşif notu',
                  style: TextStyle(
                    color: HomeScreen.primaryText,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
                SizedBox(height: 5),
                Text(
                  'Her gün kısa bir çalışma yapmak, '
                  'öğrenme yolculuğunda istikrarlı ilerlemene yardımcı olur.',
                  style: TextStyle(
                    color: HomeScreen.secondaryText,
                    fontSize: 11,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LoadingCard extends StatelessWidget {
  const _LoadingCard();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(25),
        child: CircularProgressIndicator(color: HomeScreen.accent),
      ),
    );
  }
}

class _ProfileErrorCard extends StatelessWidget {
  const _ProfileErrorCard({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: HomeScreen.surface,
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          const Expanded(
            child: Text(
              'Profil bilgileri yüklenemedi.',
              style: TextStyle(color: HomeScreen.primaryText),
            ),
          ),
          TextButton(
            onPressed: onRetry,
            child: const Text(
              'Tekrar dene',
              style: TextStyle(color: HomeScreen.accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _TopicRecommendations extends ConsumerWidget {
  const _TopicRecommendations();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress = ref.watch(progressReportProvider);
    return progress.when(
      loading: () => const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: CircularProgressIndicator(color: HomeScreen.accent),
        ),
      ),
      error: (error, stack) => _topicMessage(
        'Konu ilerlemesi yüklenemedi.',
        action: TextButton(
          onPressed: () => ref.invalidate(progressReportProvider),
          child: const Text('Tekrar dene'),
        ),
      ),
      data: (report) {
        final topics = List<Map<String, dynamic>>.of(report.topicMasteries);
        topics.sort((left, right) {
          final leftMastery = left['mastery'];
          final rightMastery = right['mastery'];
          if (leftMastery is num && rightMastery is num) {
            return leftMastery.compareTo(rightMastery);
          }
          if (leftMastery is num) return -1;
          if (rightMastery is num) return 1;
          return '${left['topic'] ?? ''}'.compareTo('${right['topic'] ?? ''}');
        });
        if (topics.isEmpty) {
          return _topicMessage(
            'Konu önerisi oluşturacak gerçek ilerleme verisi henüz yok.',
          );
        }
        return Column(
          children: [
            for (final item in topics.take(3))
              GestureDetector(
                onTap: item['skill'] == 'grammar'
                    ? () => context.push(
                        Uri(
                          path: AppRoutes.grammarCoach,
                          queryParameters: {'topic': '${item['topic']}'},
                        ).toString(),
                      )
                    : null,
                child: Container(
                  width: double.infinity,
                  margin: const EdgeInsets.only(bottom: 8),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: HomeScreen.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: HomeScreen.accent.withValues(alpha: .12),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.menu_book_rounded,
                        color: HomeScreen.accent,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '${item['topic'] ?? '—'}',
                              style: const TextStyle(
                                color: HomeScreen.primaryText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${item['skill'] ?? '—'} · '
                              '${item['observations'] ?? 0} gözlem',
                              style: const TextStyle(
                                color: HomeScreen.secondaryText,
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
                          color: HomeScreen.accent,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

Widget _topicMessage(String message, {Widget? action}) => Container(
  width: double.infinity,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: HomeScreen.surface,
    borderRadius: BorderRadius.circular(16),
    border: Border.all(color: HomeScreen.accent.withValues(alpha: .12)),
  ),
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        message,
        style: const TextStyle(color: HomeScreen.secondaryText, height: 1.45),
      ),
      ?action,
    ],
  ),
);

class _GlassBottomNavigation extends StatelessWidget {
  const _GlassBottomNavigation({
    required this.selectedIndex,
    required this.onTap,
  });

  final int selectedIndex;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SizedBox(
        height: 94,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.topCenter,
          children: [
            Positioned(
              left: 20,
              right: 20,
              bottom: 7,
              height: 66,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xCC173744),
                      borderRadius: BorderRadius.circular(25),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.15),
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.22),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        _navItem(0, Icons.home_rounded, 'Ana Sayfa'),
                        _navItem(1, Icons.edit_note_rounded, 'Yazma'),
                        const SizedBox(width: 62),
                        _navItem(3, Icons.insights_rounded, 'Gelişim'),
                        _navItem(4, Icons.person_outline_rounded, 'Profil'),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            Positioned(
              top: 0,
              child: GestureDetector(
                onTap: () => onTap(2),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  curve: Curves.easeOutBack,
                  width: 61,
                  height: 61,
                  decoration: BoxDecoration(
                    color: selectedIndex == 2
                        ? HomeScreen.accent
                        : const Color(0xFF1C5260),
                    shape: BoxShape.circle,
                    border: Border.all(color: HomeScreen.background, width: 5),
                    boxShadow: [
                      BoxShadow(
                        color: HomeScreen.accent.withValues(
                          alpha: selectedIndex == 2 ? 0.35 : 0.12,
                        ),
                        blurRadius: 19,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Icon(
                    Icons.bookmark_rounded,
                    color: selectedIndex == 2
                        ? HomeScreen.background
                        : HomeScreen.primaryText,
                    size: 25,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _navItem(int index, IconData icon, String label) {
    final isSelected = selectedIndex == index;

    return Expanded(
      child: Semantics(
        button: true,
        selected: isSelected,
        label: label,
        child: InkWell(
          onTap: () => onTap(index),
          borderRadius: BorderRadius.circular(18),
          child: SizedBox(
            height: 66,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                AnimatedScale(
                  scale: isSelected ? 1.12 : 1,
                  duration: const Duration(milliseconds: 180),
                  child: Icon(
                    icon,
                    color: isSelected
                        ? HomeScreen.accent
                        : HomeScreen.secondaryText,
                    size: 23,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    color: isSelected
                        ? HomeScreen.accent
                        : HomeScreen.secondaryText,
                    fontSize: 9,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
