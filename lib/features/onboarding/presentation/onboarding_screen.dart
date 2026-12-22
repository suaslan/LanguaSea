import 'package:material_ui/material_ui.dart';

import '../../../core/network/friendly_error.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../data/profile_repository.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  static const _background = Color(0xFF071B26);
  static const _surface = Color(0xFF102D3A);
  static const _accent = Color(0xFF76D9D4);
  static const _text = Color(0xFFE8F5F4);
  static const _muted = Color(0xFFA4C4CA);
  static const _goals = <String, String>{
    'daily': 'Günlük yaşam',
    'business': 'İş hayatı',
    'academic': 'Akademik gelişim',
    'general': 'Genel gelişim',
  };
  static const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];

  final _customMinutesController = TextEditingController();
  final Set<String> _selectedGoals = {};
  int _step = 0;
  int? _selectedMinutes = 15;
  bool _customMinutes = false;
  String _language = 'tr';
  String? _level;
  bool _isSaving = false;
  String? _error;

  int? get _minutes => _customMinutes
      ? int.tryParse(_customMinutesController.text.trim())
      : _selectedMinutes;

  bool get _canContinue {
    if (_step == 0) return _selectedGoals.isNotEmpty;
    if (_step == 1) {
      final value = _minutes;
      return value != null && value >= 5 && value <= 240;
    }
    return true;
  }

  @override
  void dispose() {
    _customMinutesController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (_isSaving || _minutes == null) return;
    setState(() {
      _isSaving = true;
      _error = null;
    });
    try {
      final profile = await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            learningGoals: _selectedGoals.toList(),
            dailyMinutes: _minutes!,
            preferredLanguage: _language,
            selfAssessedLevel: _level,
          );
      if (!mounted) return;
      ref.invalidate(myProfileProvider);
      context.go(
        profile.needsAssessment ? AppRoutes.assessment : AppRoutes.home,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _error = 'Kaydedilemedi. ${friendlyError(error)}';
        _isSaving = false;
      });
    }
  }

  Widget _choice(
    String title,
    bool selected,
    VoidCallback onTap, {
    String? subtitle,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: selected ? _accent.withValues(alpha: 0.14) : _surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            constraints: const BoxConstraints(minHeight: 58),
            padding: const EdgeInsets.symmetric(horizontal: 17, vertical: 13),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? _accent : Colors.white24,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(color: _text, fontSize: 16),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: const TextStyle(color: _muted, fontSize: 13),
                        ),
                      ],
                    ],
                  ),
                ),
                Icon(
                  selected ? Icons.check_circle : Icons.circle_outlined,
                  color: selected ? _accent : _muted,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _levelDescription(String level) => switch (level) {
    'A1' => 'Başlangıç',
    'A2' => 'Temel',
    'B1' => 'Orta',
    'B2' => 'Orta üstü',
    'C1' => 'İleri',
    _ => 'Yetkin',
  };

  Widget _content() {
    late final String title;
    late final String subtitle;
    late final List<Widget> choices;
    switch (_step) {
      case 0:
        title = 'İngilizce öğrenme amacın ne?';
        subtitle = 'Birden fazla seçenek belirleyebilirsin.';
        choices = _goals.entries
            .map(
              (entry) => _choice(
                entry.value,
                _selectedGoals.contains(entry.key),
                () => setState(
                  () => _selectedGoals.contains(entry.key)
                      ? _selectedGoals.remove(entry.key)
                      : _selectedGoals.add(entry.key),
                ),
              ),
            )
            .toList();
      case 1:
        title = 'Günde ne kadar çalışmak istersin?';
        subtitle = 'Özel süre 5–240 dakika arasında olabilir.';
        choices = [
          for (final minutes in [10, 15, 30, 60])
            _choice(
              '$minutes dakika',
              !_customMinutes && _selectedMinutes == minutes,
              () => setState(() {
                _customMinutes = false;
                _selectedMinutes = minutes;
              }),
            ),
          _choice(
            'Özel süre',
            _customMinutes,
            () => setState(() {
              _customMinutes = true;
              _selectedMinutes = null;
            }),
          ),
          if (_customMinutes)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextField(
                controller: _customMinutesController,
                keyboardType: TextInputType.number,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(color: _text),
                decoration: InputDecoration(
                  labelText: 'Dakika',
                  helperText: '5 ile 240 arasında bir sayı gir.',
                  labelStyle: const TextStyle(color: _muted),
                  helperStyle: const TextStyle(color: _muted),
                  filled: true,
                  fillColor: _surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
        ];
      case 2:
        title = 'Açıklamaları hangi dilde görmek istersin?';
        subtitle = 'Bu tercih öğrenme açıklamalarında kullanılır.';
        choices = [
          _choice(
            'Türkçe',
            _language == 'tr',
            () => setState(() => _language = 'tr'),
          ),
          _choice(
            'English',
            _language == 'en',
            () => setState(() => _language = 'en'),
          ),
        ];
      default:
        title = 'İngilizce seviyen hangisi?';
        subtitle = 'Bilmiyorsan testle seviyeni belirleyebilirsin.';
        choices = [
          for (final level in _levels)
            _choice(
              level,
              _level == level,
              () => setState(() => _level = level),
              subtitle: _levelDescription(level),
            ),
          _choice(
            'Seviyemi bilmiyorum',
            _level == null,
            () => setState(() => _level = null),
            subtitle: 'Seviye testine geç',
          ),
        ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: _text,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        Text(subtitle, style: const TextStyle(color: _muted, fontSize: 15)),
        const SizedBox(height: 24),
        Expanded(
          child: ListView(padding: EdgeInsets.zero, children: choices),
        ),
      ],
    );
  }

  void _continue() {
    if (!_canContinue) return;
    if (_step < 3) {
      setState(() => _step++);
    } else {
      _save();
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: _background,
    body: SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 14, 24, 24),
        child: Column(
          children: [
            Row(
              children: [
                IconButton(
                  onPressed: _step == 0 || _isSaving
                      ? null
                      : () => setState(() => _step--),
                  icon: const Icon(Icons.arrow_back, color: _text),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: (_step + 1) / 4,
                    minHeight: 5,
                    backgroundColor: _surface,
                    color: _accent,
                    borderRadius: BorderRadius.circular(5),
                  ),
                ),
                const SizedBox(width: 12),
                Text('${_step + 1} / 4', style: const TextStyle(color: _muted)),
              ],
            ),
            const SizedBox(height: 28),
            Expanded(child: _content()),
            if (_error != null) ...[
              Text(_error!, style: const TextStyle(color: Color(0xFFFFB4AB))),
              const SizedBox(height: 10),
            ],
            SizedBox(
              width: double.infinity,
              height: 54,
              child: ElevatedButton(
                onPressed: _isSaving || !_canContinue ? null : _continue,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _accent,
                  foregroundColor: _background,
                  disabledBackgroundColor: _accent.withValues(alpha: 0.4),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                child: _isSaving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : Text(
                        _step == 3 ? 'Kaydet ve devam et' : 'Devam et',
                        style: const TextStyle(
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
  );
}
