
import 'package:flutter/material.dart';

import '../domain/skill_level.dart';

/// Her becerinin kendi CEFR seviyesine göre renklendirilen keşif ekranı.
class SkillExpeditionScreen extends StatelessWidget {
  const SkillExpeditionScreen({
    super.key,
    required this.skill,
    required this.level,
    this.completedUnits = 4,
    this.totalUnits = 8,
    this.currentUnitTitle = 'Present perfect and past simple',
    this.nextUnitTitle = 'Conditionals',
  });

  final Skill skill;
  final CefrLevel level;
  final int completedUnits;
  final int totalUnits;
  final String currentUnitTitle;
  final String nextUnitTitle;

  static const Color _background = Color(0xFF0A1A20);
  static const Color _surface = Color(0xFF11272F);
  static const Color _surfaceRaised = Color(0xFF0D2028);
  static const Color _text = Color(0xFFE8F1F2);
  static const Color _muted = Color(0xFF9DB4BA);
  static const Color _line = Color(0xFF1A3540);

  @override
  Widget build(BuildContext context) {
    final Color accent = level.color;

    final double progress = totalUnits <= 0
        ? 0.0
        : (completedUnits / totalUnits).clamp(0.0, 1.0).toDouble();

    return Scaffold(
      backgroundColor: _background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(accent),
              const SizedBox(height: 28),
              _buildHero(accent),
              const SizedBox(height: 28),
              _buildDepth(progress, accent),
              const SizedBox(height: 28),
              _buildRoute(accent),
              const SizedBox(height: 22),
              _buildContinueButton(accent),
              const SizedBox(height: 20),
              _buildInsight(accent),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(Color accent) {
    return Row(
      children: [
        _iconButton(
          Icons.arrow_back,
          onPressed: () {},
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 13,
            vertical: 9,
          ),
          decoration: BoxDecoration(
            color: _surface,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: _line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(skill.icon, color: accent, size: 18),
              const SizedBox(width: 8),
              Text(
                '${skill.label} · ${level.label}',
                style: const TextStyle(
                  color: _text,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
        const Spacer(),
        _iconButton(
          Icons.more_horiz,
          onPressed: () {},
        ),
      ],
    );
  }

  Widget _buildHero(Color accent) {
    return Row(
      children: [
        Container(
          width: 116,
          height: 116,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _surface,
            border: Border.all(
              color: _line,
              width: 1.5,
            ),
          ),
          child: Center(
            child: Container(
              width: 94,
              height: 94,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _background,
                border: Border.all(
                  color: accent,
                  width: 4,
                ),
              ),
              child: Icon(
                skill.icon,
                color: accent,
                size: 38,
              ),
            ),
          ),
        ),
        const SizedBox(width: 18),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _levelPill(accent),
              const SizedBox(height: 8),
              Text(
                skill.label,
                style: const TextStyle(
                  color: _text,
                  fontSize: 27,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '${skill.localizedLabel} becerinde '
                '${level.label} seviyesindesin. '
                'Keşfine kaldığın yerden devam et.',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 12,
                  height: 1.45,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDepth(double progress, Color accent) {
    return Container(
      padding: const EdgeInsets.only(top: 20),
      decoration: const BoxDecoration(
        border: Border(
          top: BorderSide(color: _line),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'KEŞİF DERİNLİĞİ',
            style: TextStyle(
              color: _muted,
              fontSize: 11,
              letterSpacing: 1.2,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              const Text(
                '318',
                style: TextStyle(
                  color: _text,
                  fontSize: 36,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(left: 5, bottom: 5),
                child: Text(
                  'm',
                  style: TextStyle(
                    color: _muted,
                    fontSize: 15,
                  ),
                ),
              ),
              const Spacer(),
              Text(
                '${(progress * 100).round()}% tamamlandı',
                style: TextStyle(
                  color: accent,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: _line,
              color: accent,
            ),
          ),
          const SizedBox(height: 7),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                '${level.label} başlangıcı',
                style: const TextStyle(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
              const Text(
                'Sonraki seviye',
                style: TextStyle(
                  color: _muted,
                  fontSize: 10,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildRoute(Color accent) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text(
              'Dalış rotası',
              style: TextStyle(
                color: _text,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
            const Spacer(),
            Text(
              'Ünite ${completedUnits + 1} / $totalUnits',
              style: TextStyle(
                color: accent,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surfaceRaised,
            border: Border.all(color: _line),
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              _routeItem(
                'Temel kavramlar',
                'Tamamlandı',
                accent,
                completed: true,
              ),
              _routeItem(
                currentUnitTitle,
                'Şu an',
                accent,
                active: true,
              ),
              _routeItem(
                nextUnitTitle,
                'Sıradaki keşif',
                accent,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _routeItem(
    String title,
    String subtitle,
    Color accent, {
    bool completed = false,
    bool active = false,
  }) {
    final Color marker = completed || active ? accent : _surface;

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: marker,
              shape: BoxShape.circle,
              border: Border.all(
                color: active ? accent : _line,
                width: 1.5,
              ),
            ),
            child: Icon(
              completed
                  ? Icons.check
                  : (active ? Icons.anchor : Icons.lock),
              size: 15,
              color: completed || active ? level.onColor : _muted,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: active || completed ? _text : _muted,
                    fontSize: 13,
                    fontWeight:
                        active ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: _muted,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          if (active) _levelPill(accent),
        ],
      ),
    );
  }

  Widget _buildContinueButton(Color accent) {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: FilledButton.icon(
        onPressed: () {},
        style: FilledButton.styleFrom(
          backgroundColor: accent,
          foregroundColor: level.onColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.anchor),
        label: const Text(
          'Keşfe devam et',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  Widget _buildInsight(Color accent) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(
          color: accent.withValues(alpha: 0.7),
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.auto_awesome,
            color: accent,
          ),
          const SizedBox(width: 10),
          const Expanded(
            child: Text(
              'Bu becerinin renkleri kendi seviyene göre belirlenir. '
              'Diğer beş becerinin renkleri kendi CEFR seviyelerine '
              'bağlı kalır.',
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _levelPill(Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: accent,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        level.label,
        style: TextStyle(
          color: level.onColor,
          fontSize: 11,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _iconButton(
    IconData icon, {
    required VoidCallback onPressed,
  }) {
    return IconButton(
      onPressed: onPressed,
      style: IconButton.styleFrom(
        backgroundColor: _surface,
        foregroundColor: _text,
        side: const BorderSide(color: _line),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(11),
        ),
      ),
      icon: Icon(
        icon,
        size: 20,
      ),
    );
  }
}
