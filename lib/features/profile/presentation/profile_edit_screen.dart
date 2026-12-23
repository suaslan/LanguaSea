import 'package:material_ui/material_ui.dart';

import '../../../core/network/friendly_error.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../onboarding/data/profile.dart';
import '../../onboarding/data/profile_repository.dart';

class ProfilePalette {
  static const background = Color(0xFF071B26);
  static const surface = Color(0xFF102D3A);
  static const accent = Color(0xFF76D9D4);
  static const primaryText = Color(0xFFE8F5F4);
  static const secondaryText = Color(0xFFA4C4CA);
}

class ProfileEditScreen extends ConsumerStatefulWidget {
  const ProfileEditScreen({super.key});

  @override
  ConsumerState<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends ConsumerState<ProfileEditScreen> {
  final _nameController = TextEditingController();
  Set<String> _goals = {};
  int _dailyMinutes = 15;
  String _language = 'tr';
  String? _selfAssessedLevel;
  bool _initialized = false;
  bool _saving = false;
  String? _error;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(myProfileProvider);
    return Scaffold(
      backgroundColor: ProfilePalette.background,
      appBar: AppBar(
        backgroundColor: ProfilePalette.background,
        foregroundColor: ProfilePalette.primaryText,
        title: const Text('Profili düzenle'),
      ),
      body: profileAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: ProfilePalette.accent),
        ),
        error: (error, stack) => Center(
          child: Text(
            'Profil bilgileri yüklenemedi.',
            style: const TextStyle(color: ProfilePalette.primaryText),
          ),
        ),
        data: (profile) {
          _initialize(profile);
          return ListView(
            padding: const EdgeInsets.fromLTRB(22, 16, 22, 36),
            children: [
              const Text(
                'Hesap bilgileri',
                style: TextStyle(
                  color: ProfilePalette.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameController,
                textCapitalization: TextCapitalization.words,
                decoration: _decoration('Adın'),
              ),
              const SizedBox(height: 24),
              const Text(
                'Öğrenme hedefleri',
                style: TextStyle(
                  color: ProfilePalette.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  for (final entry in _goalLabels.entries)
                    FilterChip(
                      label: Text(entry.value),
                      selected: _goals.contains(entry.key),
                      onSelected: (selected) {
                        setState(() {
                          selected
                              ? _goals.add(entry.key)
                              : _goals.remove(entry.key);
                        });
                      },
                      selectedColor: ProfilePalette.accent.withValues(
                        alpha: .2,
                      ),
                      checkmarkColor: ProfilePalette.accent,
                      labelStyle: TextStyle(
                        color: _goals.contains(entry.key)
                            ? ProfilePalette.accent
                            : ProfilePalette.secondaryText,
                      ),
                      side: BorderSide(
                        color: _goals.contains(entry.key)
                            ? ProfilePalette.accent
                            : ProfilePalette.secondaryText.withValues(
                                alpha: .3,
                              ),
                      ),
                      backgroundColor: ProfilePalette.surface,
                    ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Günlük çalışma süresi: $_dailyMinutes dakika',
                style: const TextStyle(
                  color: ProfilePalette.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Slider(
                value: _dailyMinutes.toDouble(),
                min: 5,
                max: 240,
                divisions: 47,
                activeColor: ProfilePalette.accent,
                label: '$_dailyMinutes dakika',
                onChanged: (value) =>
                    setState(() => _dailyMinutes = value.round()),
              ),
              const SizedBox(height: 20),
              const Text(
                'Açıklama dili',
                style: TextStyle(
                  color: ProfilePalette.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'tr', label: Text('Türkçe')),
                  ButtonSegment(value: 'en', label: Text('English')),
                ],
                selected: {_language},
                onSelectionChanged: (selection) =>
                    setState(() => _language = selection.first),
              ),
              const SizedBox(height: 24),
              const Text(
                'Kendi belirlediğin seviye',
                style: TextStyle(
                  color: ProfilePalette.primaryText,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
              DropdownButtonFormField<String?>(
                initialValue: _selfAssessedLevel,
                dropdownColor: ProfilePalette.surface,
                decoration: _decoration('Seviye seç'),
                items: [
                  const DropdownMenuItem<String?>(
                    value: null,
                    child: Text('Bilmiyorum'),
                  ),
                  for (final level in _levels)
                    DropdownMenuItem(value: level, child: Text(level)),
                ],
                onChanged: (value) =>
                    setState(() => _selfAssessedLevel = value),
              ),
              const SizedBox(height: 18),
              if (_error != null) ...[
                Text(_error!, style: const TextStyle(color: Color(0xFFFFA39B))),
                const SizedBox(height: 10),
              ],
              FilledButton(
                onPressed: _saving ? null : () => _save(profile),
                style: FilledButton.styleFrom(
                  backgroundColor: ProfilePalette.accent,
                  foregroundColor: ProfilePalette.background,
                  minimumSize: const Size.fromHeight(52),
                ),
                child: _saving
                    ? const SizedBox.square(
                        dimension: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Text('Değişiklikleri kaydet'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _initialize(Profile profile) {
    if (_initialized) return;
    _initialized = true;
    _goals = profile.learningGoals.toSet();
    _dailyMinutes = profile.dailyMinutes.clamp(5, 240);
    _language = profile.preferredLanguage;
    _selfAssessedLevel = profile.selfAssessedLevel;
    try {
      final metadata = Supabase.instance.client.auth.currentUser?.userMetadata;
      _nameController.text =
          metadata?['full_name']?.toString() ??
          metadata?['name']?.toString() ??
          '';
    } on AssertionError {
      _nameController.clear();
    }
  }

  InputDecoration _decoration(String label) => InputDecoration(
    labelText: label,
    labelStyle: const TextStyle(color: ProfilePalette.secondaryText),
    filled: true,
    fillColor: ProfilePalette.surface,
    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(
        color: ProfilePalette.secondaryText.withValues(alpha: .22),
      ),
    ),
  );

  Future<void> _save(Profile profile) async {
    if (_goals.isEmpty) {
      setState(() => _error = 'En az bir öğrenme hedefi seç.');
      return;
    }
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await Supabase.instance.client.auth.updateUser(
        UserAttributes(data: {'full_name': _nameController.text.trim()}),
      );
      await ref
          .read(profileRepositoryProvider)
          .saveOnboarding(
            learningGoals: _goals.toList(),
            dailyMinutes: _dailyMinutes,
            preferredLanguage: _language,
            selfAssessedLevel: _selfAssessedLevel,
          );
      ref.invalidate(myProfileProvider);
      if (mounted) context.pop();
    } on AuthException catch (error) {
      if (mounted) setState(() => _error = error.message);
    } catch (error) {
      if (mounted) setState(() => _error = friendlyError(error));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  static const _goalLabels = {
    'daily': 'Günlük yaşam',
    'business': 'İş hayatı',
    'academic': 'Akademik',
    'general': 'Genel gelişim',
  };
  static const _levels = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2'];
}
