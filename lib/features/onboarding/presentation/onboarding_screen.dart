
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0;

  String? _goal;
  String? _dailyTime;
  String? _level;

  static const int _totalSteps = 5;

  final Color background = const Color(0xFF0A1A20);
  final Color surface = const Color(0xFF11272F);
  final Color accent = const Color(0xFF8FC8D0);
  final Color primaryText = const Color(0xFFE8F1F2);
  final Color secondaryText = const Color(0xFF9DB4BA);

  void _next() {
    if (_step < _totalSteps - 1) {
      setState(() {
        _step++;
      });
    } else {
      context.go('/home');
    }
  }

  void _back() {
    if (_step > 0) {
      setState(() {
        _step--;
      });
    }
  }

  Widget _option(
    String title,
    String? selected,
    ValueChanged<String> onTap,
  ) {
    final isSelected = selected == title;

    return GestureDetector(
      onTap: () => onTap(title),
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: 0.15)
              : surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? accent : Colors.white24,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  color: primaryText,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            Icon(
              isSelected
                  ? Icons.check_circle
                  : Icons.circle_outlined,
              color: isSelected ? accent : secondaryText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _button(String text, VoidCallback? onPressed) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: background,
          disabledBackgroundColor: accent.withValues(alpha: 0.25),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  Widget _content() {
    switch (_step) {
      case 0:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Spacer(),
            Text(
              'LanguaSea',
              style: TextStyle(
                color: accent,
                fontSize: 38,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 20),
            Text(
              'Dil öğrenme yolculuğuna hoş geldin.',
              style: TextStyle(
                color: primaryText,
                fontSize: 27,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              'Sana özel bir öğrenme deneyimi oluşturmak için '
              'birkaç kısa soruyla başlayalım.',
              style: TextStyle(
                color: secondaryText,
                fontSize: 16,
                height: 1.6,
              ),
            ),
            const Spacer(),
            _button('Keşfe başla', _next),
          ],
        );

      case 1:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 35),
            Text(
              'Hangi dili öğrenmek istiyorsun?',
              style: TextStyle(
                color: primaryText,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'İngilizce öğrenmeye başlayabilirsin.',
              style: TextStyle(
                color: secondaryText,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 30),
            _option('İngilizce', 'İngilizce', (_) {}),
            const Spacer(),
            _button('Devam et', _next),
          ],
        );

      case 2:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              'İngilizce öğrenme amacın ne?',
              style: TextStyle(
                color: primaryText,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...[
                    'Genel dil gelişimi',
                    'Akademik eğitim',
                    'Kariyer ve iş hayatı',
                    'Seyahat ve günlük iletişim',
                    'Sınavlara hazırlık',
                  ].map(
                    (item) => _option(
                      item,
                      _goal,
                      (value) {
                        setState(() {
                          _goal = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _button(
              'Devam et',
              _goal == null ? null : _next,
            ),
          ],
        );

      case 3:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              'Günde ne kadar zaman ayırabilirsin?',
              style: TextStyle(
                color: primaryText,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Sana uygun bir çalışma temposu belirleyelim.',
              style: TextStyle(
                color: secondaryText,
                fontSize: 15,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...[
                    '5-10 dakika',
                    '15-20 dakika',
                    '30 dakika',
                    '45 dakika ve üzeri',
                  ].map(
                    (item) => _option(
                      item,
                      _dailyTime,
                      (value) {
                        setState(() {
                          _dailyTime = value;
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _button(
              'Devam et',
              _dailyTime == null ? null : _next,
            ),
          ],
        );

      case 4:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 24),
            Text(
              'İngilizce seviyeni nasıl tanımlarsın?',
              style: TextStyle(
                color: primaryText,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Bu seçim başlangıç profilini oluşturmamıza yardımcı olacak. '
              'Daha sonra test sonucuna göre güncellenebilir.',
              style: TextStyle(
                color: secondaryText,
                fontSize: 15,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  ...[
                    'A1 - Başlangıç',
                    'A2 - Temel',
                    'B1 - Orta',
                    'B2 - Orta üstü',
                    'C1 - İleri',
                    'C2 - Yetkin',
                  ].map(
                    (item) => _option(
                      item,
                      _level,
                      (value) {
                        setState(() {
                          _level = value;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 8),
                  GestureDetector(
                    onTap: () {
                      context.push('/assessment');
                    },
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: accent),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Seviyemi bilmiyorum',
                              style: TextStyle(
                                color: primaryText,
                                fontSize: 16,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          Icon(
                            Icons.arrow_forward,
                            color: accent,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            _button(
              'Onboarding’i tamamla',
              () => context.go('/home'),
            ),
          ],
        );

      default:
        return const SizedBox.shrink();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
          child: Column(
            children: [
              if (_step > 0) ...[
                Row(
                  children: [
                    IconButton(
                      onPressed: _back,
                      icon: Icon(
                        Icons.arrow_back,
                        color: primaryText,
                      ),
                    ),
                    const Spacer(),
                    Text(
                      '${_step + 1} / $_totalSteps',
                      style: TextStyle(
                        color: secondaryText,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: (_step + 1) / _totalSteps,
                    minHeight: 5,
                    backgroundColor: surface,
                    color: accent,
                  ),
                ),
              ],
              Expanded(
                child: _content(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
