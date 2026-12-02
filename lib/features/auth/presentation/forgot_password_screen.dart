import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submitForm() {
    if (!_formKey.currentState!.validate()) return;

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Şifre yenileme servisi henüz bağlanmadı. Bu ekran şu an demo aşamasında.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1A20),
      body: Stack(
        children: [
          const Positioned.fill(child: _ForgotOceanBackground()),
          SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 20,
                  ),
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      minHeight: constraints.maxHeight - 40,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Align(
                          alignment: Alignment.centerLeft,
                          child: IconButton(
                            tooltip: 'Geri',
                            onPressed: () => context.go(AppRoutes.login),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              color: Colors.white,
                              size: 26,
                            ),
                          ),
                        ),
                        const SizedBox(height: 50),
                        _buildBrand(),
                        const SizedBox(height: 52),
                        const Icon(
                          Icons.mark_email_read_outlined,
                          size: 54,
                          color: Color(0xFF8BEAFF),
                        ),
                        const SizedBox(height: 22),
                        const Text(
                          'Şifreni mi unuttun?',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontFamily: AppTypography.headingFont,
                            fontSize: 27,
                            fontWeight: FontWeight.w600,
                            color: Colors.white,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          'E-posta adresini gir. Şifreni yenilemen için sana yardımcı olalım.',
                          textAlign: TextAlign.center,
                          style: AppTypography.body.copyWith(
                            color: const Color(0xFFB8D5DC),
                            fontSize: 14,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 34),
                        _buildForm(),
                        const SizedBox(height: 22),
                        _buildSendButton(),
                        const SizedBox(height: 24),
                        Center(
                          child: TextButton.icon(
                            onPressed: () => context.go(AppRoutes.login),
                            icon: const Icon(
                              Icons.arrow_back_rounded,
                              size: 18,
                            ),
                            label: const Text('Giriş Yap'),
                            style: TextButton.styleFrom(
                              foregroundColor: const Color(0xFF8BEAFF),
                              textStyle: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 14,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBrand() {
    return Column(
      children: [
        Container(
          width: 72,
          height: 72,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.09),
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF8BEAFF).withValues(alpha: 0.45),
            ),
          ),
          child: const Icon(
            Icons.waves_rounded,
            color: Color(0xFF8BEAFF),
            size: 40,
          ),
        ),
        const SizedBox(height: 12),
        const Text(
          'LanguaSea',
          style: TextStyle(
            fontFamily: AppTypography.headingFont,
            fontSize: 32,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            letterSpacing: 0.4,
          ),
        ),
        Text(
          'Explore a new world of language',
          style: AppTypography.secondary.copyWith(
            color: const Color(0xFFB8D5DC),
            fontSize: 13,
          ),
        ),
      ],
    );
  }

  Widget _buildForm() {
    return Form(
      key: _formKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'E-posta adresi',
            style: AppTypography.fieldLabel.copyWith(color: Colors.white),
          ),
          const SizedBox(height: 9),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.done,
            onFieldSubmitted: (_) => _submitForm(),
            style: const TextStyle(color: AppColors.ink),
            decoration: _inputDecoration(),
            validator: (value) {
              if (value == null || value.trim().isEmpty) {
                return 'E-posta adresinizi girin.';
              }

              if (!RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$')
                  .hasMatch(value.trim())) {
                return 'Geçerli bir e-posta adresi girin.';
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration() {
    return InputDecoration(
      hintText: 'ornek@email.com',
      prefixIcon: const Icon(
        Icons.mail_outline_rounded,
        color: AppColors.inkMuted,
      ),
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 16,
        vertical: 17,
      ),
      hintStyle: AppTypography.secondary.copyWith(
        color: AppColors.inkMuted.withValues(alpha: 0.75),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Color(0xFFB8D5DC)),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: Color(0xFF4FC1CF),
          width: 2,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: AppColors.error, width: 2),
      ),
    );
  }

  Widget _buildSendButton() {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: _submitForm,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF4FC1CF),
          foregroundColor: const Color(0xFF0A1A20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'Sıfırlama Bağlantısı Gönder',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            SizedBox(width: 8),
            Icon(Icons.send_rounded, size: 19),
          ],
        ),
      ),
    );
  }
}

class _ForgotOceanBackground extends StatelessWidget {
  const _ForgotOceanBackground();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF0A1A20),
            Color(0xFF0E3540),
            Color(0xFF0B5260),
            Color(0xFF0A1A20),
          ],
          stops: [0, 0.38, 0.72, 1],
        ),
      ),
      child: Stack(
        children: [
          Positioned(
            top: -100,
            right: -80,
            child: _glowCircle(260),
          ),
          Positioned(
            bottom: 80,
            left: -110,
            child: _glowCircle(230),
          ),
          Positioned(
            top: 230,
            right: 28,
            child: Icon(
              Icons.bubble_chart_rounded,
              size: 34,
              color: Colors.white.withValues(alpha: 0.10),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glowCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF4FC1CF).withValues(alpha: 0.08),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF4FC1CF).withValues(alpha: 0.08),
            blurRadius: 90,
            spreadRadius: 35,
          ),
        ],
      ),
    );
  }
}