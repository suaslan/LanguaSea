
import 'package:flutter/material.dart';

class AssessmentScreen extends StatelessWidget {
  const AssessmentScreen({super.key});

  static const Color background = Color(0xFF0A1A20);
  static const Color surface = Color(0xFF11272F);
  static const Color accent = Color(0xFF8FC8D0);
  static const Color primaryText = Color(0xFFE8F1F2);
  static const Color secondaryText = Color(0xFF9DB4BA);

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
    {
      'name': 'Listening',
      'description': 'Dinlediğini anlama',
      'icon': Icons.headphones,
    },
    {
      'name': 'Writing',
      'description': 'Yazılı anlatım becerisi',
      'icon': Icons.edit_note,
    },
    {
      'name': 'Speaking',
      'description': 'Konuşma ve sözlü iletişim',
      'icon': Icons.mic_none,
    },
  ];

  @override
  Widget build(BuildContext context) {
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
                icon: const Icon(
                  Icons.arrow_back,
                  color: primaryText,
                ),
              ),
              const SizedBox(height: 20),
              const Text(
                'İngilizce Seviyeni Keşfet',
                style: TextStyle(
                  color: accent,
                  fontSize: 29,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 14),
              const Text(
                'Sana özel bir öğrenme planı oluşturabilmemiz için '
                'İngilizce becerilerini değerlendireceğiz.',
                style: TextStyle(
                  color: secondaryText,
                  fontSize: 16,
                  height: 1.6,
                ),
              ),
              const SizedBox(height: 28),
              const Text(
                'Değerlendirilecek 6 bileşen',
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
                  separatorBuilder: (_, _) =>
    const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final skill = skills[index];

                    return Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: surface,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white12,
                        ),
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
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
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
                                  skill['description'] as String,
                                  style: const TextStyle(
                                    color: secondaryText,
                                    fontSize: 13,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Icon(
                            Icons.check_circle_outline,
                            color: accent,
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: accent.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: accent,
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Her beceri ayrı değerlendirilecek. '
                        'Sonuçların A1–C2 seviyeleriyle '
                        'ilişkilendirilecek.',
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
                  onPressed: null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: accent,
                    foregroundColor: background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: const Text(
                    'Test hazırlık aşamasında',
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
