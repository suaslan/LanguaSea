import 'package:material_ui/material_ui.dart';

import '../../../core/widgets/logo_mark.dart';

import '../../../core/network/friendly_error.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../onboarding/data/profile.dart';
import '../../onboarding/data/profile_repository.dart';
import '../../../app/router/app_routes.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key, this.onBack});

  final VoidCallback? onBack;

  static const Color _background = Color(0xFF071B26);
  static const Color _surface = Color(0xFF102D3A);
  static const Color _accent = Color(0xFF76D9D4);
  static const Color _primaryText = Color(0xFFE8F5F4);
  static const Color _secondaryText = Color(0xFFA4C4CA);

  static const List<MapEntry<String, String>> _skills = [
    MapEntry('grammar', 'Grammar'),
    MapEntry('vocabulary', 'Vocabulary'),
    MapEntry('reading', 'Reading'),
    MapEntry('listening', 'Listening'),
    MapEntry('writing', 'Writing'),
    MapEntry('speaking', 'Speaking'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final email = _currentUserEmail();
    final displayName = _currentUserName();
    final profileAsync = ref.watch(myProfileProvider);

    return Scaffold(
      backgroundColor: _background,
      appBar: AppBar(
        backgroundColor: _background,
        foregroundColor: _primaryText,
        elevation: 0,
        title: const Text(
          'Profilim',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: () {
            if (onBack != null) {
              onBack!();
            } else if (context.canPop()) {
              context.pop();
            } else {
              context.go(AppRoutes.home);
            }
          },
        ),
      ),
      body: profileAsync.when(
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _accent)),
        error: (error, stack) => _buildError(context, ref, error),
        data: (profile) {
          return RefreshIndicator(
            color: _accent,
            backgroundColor: _surface,
            onRefresh: () => ref.refresh(myProfileProvider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 32),
              children: [
                _buildUserCard(displayName, email),
                const SizedBox(height: 24),

                _sectionTitle('ÖĞRENME BİLGİLERİ'),
                const SizedBox(height: 12),

                _buildInfoCard(
                  icon: Icons.flag_outlined,
                  title: 'Öğrenme hedeflerim',
                  child: profile.learningGoals.isEmpty
                      ? 'Henüz hedef belirlenmedi.'
                      : profile.learningGoals
                            .map(
                              (g) =>
                                  const {
                                    'daily': 'Günlük yaşam',
                                    'business': 'İş hayatı',
                                    'academic': 'Akademik gelişim',
                                    'general': 'Genel gelişim',
                                  }[g] ??
                                  g,
                            )
                            .join(' • '),
                ),
                const SizedBox(height: 12),

                _buildInfoCard(
                  icon: Icons.schedule_rounded,
                  title: 'Günlük çalışma hedefim',
                  child: '${profile.dailyMinutes} dakika',
                ),
                const SizedBox(height: 12),

                _buildInfoCard(
                  icon: Icons.language_rounded,
                  title: 'Uygulama dili',
                  child: profile.preferredLanguage.toUpperCase(),
                ),

                const SizedBox(height: 24),
                _sectionTitle('SEVİYE DURUMU'),
                const SizedBox(height: 12),

                _buildStatusCard(
                  icon: Icons.school_outlined,
                  title: 'Başlangıç seviye testi',
                  value: profile.assessmentCompleted
                      ? 'Tamamlandı'
                      : 'Henüz tamamlanmadı',
                  completed: profile.assessmentCompleted,
                ),

                if (profile.selfAssessedLevel != null) ...[
                  const SizedBox(height: 12),
                  _buildInfoCard(
                    icon: Icons.auto_awesome_outlined,
                    title: 'Kendi belirlediğin seviyen',
                    child: profile.selfAssessedLevel!.toUpperCase(),
                  ),
                ],

                const SizedBox(height: 24),
                _sectionTitle('BECERİ SEVİYELERİ'),
                const SizedBox(height: 8),
                const Text(
                  'Başlangıç değerlendirmesinden elde edilen seviyelerin.',
                  style: TextStyle(color: _secondaryText, fontSize: 13),
                ),
                const SizedBox(height: 12),

                _buildSkillLevels(profile.skillLevels),

                const SizedBox(height: 24),
                _sectionTitle('GİZLİLİK VE AI'),
                const SizedBox(height: 12),
                _AiWritingConsentSettings(profile: profile),

                const SizedBox(height: 24),
                _sectionTitle('HESAP'),
                const SizedBox(height: 12),
                _buildAccountAction(
                  icon: Icons.edit_rounded,
                  title: 'Profili düzenle',
                  subtitle: 'Adını ve öğrenme tercihlerini güncelle.',
                  onTap: () => context.push(AppRoutes.profileEdit),
                ),
                const SizedBox(height: 10),
                _buildAccountAction(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Gizlilik bilgileri',
                  subtitle:
                      'AI değerlendirmesi öncesi verilecek onay hakkında.',
                  onTap: () => _showPrivacyInformation(context),
                ),
                const SizedBox(height: 10),
                _buildAccountAction(
                  icon: Icons.delete_forever_outlined,
                  title: 'Verilerimi sil',
                  subtitle: 'Profilini, yazılarını, kelime listeni ve sonuçlarını kalıcı olarak sil.',
                  onTap: () => _confirmDeleteData(context, ref),
                ),
                const SizedBox(height: 14),
                _buildLogoutButton(context),
              ],
            ),
          );
        },
      ),
    );
  }

  String? _currentUserEmail() {
    try {
      return Supabase.instance.client.auth.currentUser?.email;
    } on AssertionError {
      return null;
    }
  }

  String? _currentUserName() {
    try {
      final metadata = Supabase.instance.client.auth.currentUser?.userMetadata;
      return metadata?['full_name']?.toString() ??
          metadata?['name']?.toString();
    } on AssertionError {
      return null;
    }
  }

  Widget _buildSkillLevels(List<ProfileSkillLevel> skillLevels) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _accent.withValues(alpha: 0.15)),
      ),
      child: Column(
        children: [
          for (int i = 0; i < _skills.length; i++) ...[
            _buildSkillRow(
              _skills[i].value,
              _findSkillLevel(skillLevels, _skills[i].key),
            ),
            if (i != _skills.length - 1)
              Divider(
                height: 22,
                color: _secondaryText.withValues(alpha: 0.15),
              ),
          ],
        ],
      ),
    );
  }

  ProfileSkillLevel? _findSkillLevel(
    List<ProfileSkillLevel> skillLevels,
    String skill,
  ) {
    for (final item in skillLevels) {
      if (item.skill.toLowerCase() == skill) {
        return item;
      }
    }
    return null;
  }

  Widget _buildSkillRow(String skillName, ProfileSkillLevel? skillLevel) {
    final hasLevel = skillLevel != null && skillLevel.currentLevel.isNotEmpty;

    return Row(
      children: [
        Expanded(
          child: Row(
            children: [
              Icon(_skillIcon(skillName), color: _accent, size: 20),
              const SizedBox(width: 12),
              Text(
                skillName,
                style: const TextStyle(
                  color: _primaryText,
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          decoration: BoxDecoration(
            color: hasLevel
                ? _accent.withValues(alpha: 0.13)
                : _secondaryText.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(
            hasLevel
                ? skillLevel.currentLevel.toUpperCase()
                : 'Henüz değerlendirilmedi',
            style: TextStyle(
              color: hasLevel ? _accent : _secondaryText,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  IconData _skillIcon(String skill) {
    switch (skill) {
      case 'Grammar':
        return Icons.menu_book_outlined;
      case 'Vocabulary':
        return Icons.library_books_outlined;
      case 'Reading':
        return Icons.chrome_reader_mode_outlined;
      case 'Listening':
        return Icons.headphones_outlined;
      case 'Writing':
        return Icons.edit_note_rounded;
      case 'Speaking':
        return Icons.record_voice_over_outlined;
      default:
        return Icons.school_outlined;
    }
  }

  Widget _buildUserCard(String? displayName, String? email) {
    final identity = displayName?.trim().isNotEmpty == true
        ? displayName!.trim()
        : email;
    final initial = identity != null && identity.isNotEmpty
        ? identity[0].toUpperCase()
        : '?';

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _accent.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _accent.withValues(alpha: 0.15),
              border: Border.all(color: _accent.withValues(alpha: 0.5)),
            ),
            alignment: Alignment.center,
            child: Text(
              initial,
              style: const TextStyle(
                color: _accent,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  identity ?? 'Kaşif hesabın',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  email ?? 'E-posta bilgisi bulunamadı',
                  style: const TextStyle(color: _secondaryText, fontSize: 13),
                ),
              ],
            ),
          ),
          const LogoMark(size: 32),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Text(
      title,
      style: const TextStyle(
        color: _accent,
        fontSize: 12,
        letterSpacing: 1.4,
        fontWeight: FontWeight.bold,
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 23),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: _secondaryText, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  child,
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatusCard({
    required IconData icon,
    required String title,
    required String value,
    required bool completed,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Icon(icon, color: _accent, size: 23),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(color: _secondaryText, fontSize: 12),
                ),
                const SizedBox(height: 5),
                Text(
                  value,
                  style: const TextStyle(
                    color: _primaryText,
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Icon(
            completed ? Icons.check_circle : Icons.pending_outlined,
            color: completed ? _accent : _secondaryText,
          ),
        ],
      ),
    );
  }

  Widget _buildAccountAction({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Material(
    color: _surface,
    borderRadius: BorderRadius.circular(15),
    child: ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      leading: Icon(icon, color: _accent),
      title: Text(title, style: const TextStyle(color: _primaryText)),
      subtitle: Text(subtitle, style: const TextStyle(color: _secondaryText)),
      trailing: const Icon(Icons.chevron_right_rounded, color: _accent),
      onTap: onTap,
    ),
  );

  Future<void> _showPrivacyInformation(BuildContext context) =>
      showDialog<void>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: _surface,
          title: const Text(
            'Gizlilik bilgileri',
            style: TextStyle(color: _primaryText),
          ),
          content: const SingleChildScrollView(
            child: Text(
              'Saklanan veriler: e-posta (giriş için), profil tercihlerin, seviye testi cevapların, '
              'yazıların ve geri bildirimleri, kelime listen ve alıştırma cevapların.\n\n'
              'Yapay zekâ: Writing metnin yalnızca kalıcı AI iznini açıp gönderim öncesi '
              'bilgilendirmeyi kabul ettiğinde, görev yönergesi, seviyen ve zayıf konularınla '
              'birlikte değerlendirme için yapay zekâ servisine (Anthropic) gönderilir. '
              'E-postan ve kullanıcı kimliğin gönderilmez. İzni istediğin zaman bu profilden geri '
              'alabilirsin.\n\n'
              'Silme: "Verilerimi sil" ile bütün öğrenme verilerini kalıcı olarak silebilirsin.\n\n'
              'Ayrıntılar için docs/GIZLILIK_POLITIKASI.md dosyasına bak. Yapay zekâ geri '
              'bildirimleri öğrenme desteğidir; resmî sınav sonucu değildir.',
              style: TextStyle(color: _secondaryText, height: 1.5),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Kapat'),
            ),
          ],
        ),
      );

  Future<void> _confirmDeleteData(BuildContext context, WidgetRef ref) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: const Text(
          'Verilerini sil',
          style: TextStyle(color: _primaryText),
        ),
        content: const Text(
          'Profilin, seviye testi sonuçların, yazıların ve geri bildirimleri, kelime listen ve '
          'alıştırma cevapların kalıcı olarak silinir. Bu işlem geri alınamaz.\n\n'
          'Giriş hesabın silinmez; tekrar giriş yaparak baştan başlayabilirsin.',
          style: TextStyle(color: _secondaryText, height: 1.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Her şeyi sil',
              style: TextStyle(color: Color(0xFFFF9999)),
            ),
          ),
        ],
      ),
    );

    if (shouldDelete != true || !context.mounted) return;

    try {
      await ref.read(profileRepositoryProvider).deleteMyData();
      await Supabase.instance.client.auth.signOut();

      if (context.mounted) {
        context.go(AppRoutes.login);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veriler silinemedi. ${friendlyError(error)}'),
          ),
        );
      }
    }
  }

  Widget _buildLogoutButton(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: () => _confirmLogout(context),
      icon: const Icon(Icons.logout_rounded),
      label: const Text('Oturumu kapat'),
      style: OutlinedButton.styleFrom(
        foregroundColor: const Color(0xFFFF9999),
        side: const BorderSide(color: Color(0xFF754B55)),
        minimumSize: const Size.fromHeight(52),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final shouldLogout = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: _surface,
        title: const Text(
          'Oturumu kapat',
          style: TextStyle(color: _primaryText),
        ),
        content: const Text(
          'Hesabından çıkış yapmak istediğine emin misin?',
          style: TextStyle(color: _secondaryText),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text(
              'Çıkış yap',
              style: TextStyle(color: Color(0xFFFF9999)),
            ),
          ),
        ],
      ),
    );

    if (shouldLogout != true || !context.mounted) return;

    try {
      await Supabase.instance.client.auth.signOut();

      if (context.mounted) {
        context.go(AppRoutes.login);
      }
    } catch (error) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Çıkış yapılamadı. ${friendlyError(error)}')),
        );
      }
    }
  }

  Widget _buildError(BuildContext context, WidgetRef ref, Object error) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_rounded,
              color: _secondaryText,
              size: 42,
            ),
            const SizedBox(height: 12),
            const Text(
              'Profil bilgileri yüklenemedi.',
              style: TextStyle(color: _primaryText, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              friendlyError(error),
              textAlign: TextAlign.center,
              style: const TextStyle(color: _secondaryText, fontSize: 12),
            ),
            const SizedBox(height: 16),
            TextButton.icon(
              onPressed: () => ref.invalidate(myProfileProvider),
              icon: const Icon(Icons.refresh),
              label: const Text('Tekrar dene'),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiWritingConsentSettings extends ConsumerStatefulWidget {
  const _AiWritingConsentSettings({required this.profile});

  final Profile profile;

  @override
  ConsumerState<_AiWritingConsentSettings> createState() =>
      _AiWritingConsentSettingsState();
}

class _AiWritingConsentSettingsState
    extends ConsumerState<_AiWritingConsentSettings> {
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    if (!widget.profile.aiWritingConsentAvailable) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: ProfileScreen._surface,
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Text(
          'Kalıcı AI izni henüz sunucuda etkin değil. Bu özellik kullanıma açılana kadar AI değerlendirmesi yapılamaz.',
          style: TextStyle(color: ProfileScreen._secondaryText, height: 1.5),
        ),
      );
    }

    return Material(
      color: ProfileScreen._surface,
      borderRadius: BorderRadius.circular(16),
      child: SwitchListTile(
        value: widget.profile.allowAiWritingEvaluation == true,
        onChanged: _saving ? null : _updateConsent,
        activeTrackColor: ProfileScreen._accent,
        title: const Text(
          'AI ile yazma değerlendirmesi',
          style: TextStyle(color: ProfileScreen._primaryText),
        ),
        subtitle: const Text(
          'Açık olduğunda yazın AI değerlendirmesi için gönderilebilir. İzni istediğin zaman kapatabilirsin.',
          style: TextStyle(color: ProfileScreen._secondaryText),
        ),
      ),
    );
  }

  Future<void> _updateConsent(bool allowed) async {
    if (allowed) {
      final approved = await showDialog<bool>(
        context: context,
        builder: (dialogContext) => AlertDialog(
          backgroundColor: ProfileScreen._surface,
          title: const Text(
            'AI değerlendirmesi için açık izin',
            style: TextStyle(color: ProfileScreen._primaryText),
          ),
          content: const Text(
            'Onay verdiğinde yazıların değerlendirme için yapılandırılmış AI hizmetine gönderilebilir. İzni profilinden istediğin zaman geri alabilirsin.',
            style: TextStyle(color: ProfileScreen._secondaryText, height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('İptal'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('Onay ver'),
            ),
          ],
        ),
      );
      if (approved != true) return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(profileRepositoryProvider).setAiWritingConsent(allowed);
      ref.invalidate(myProfileProvider);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Gizlilik tercihi kaydedilemedi. ${friendlyError(error)}',
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }
}
