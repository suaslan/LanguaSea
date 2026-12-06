
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../app/router/app_routes.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitForm() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      await Supabase.instance.client.auth.signInWithPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      );

      if (!mounted) return;

      context.go(AppRoutes.splash);
    } on AuthException catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(error.message),
          backgroundColor: AppColors.error,
        ),
      );
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Giriş sırasında beklenmeyen bir hata oluştu.'),
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A1A20),
      body: Stack(
        children: [
          const Positioned.fill(
            child: _OceanBackground(),
          ),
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
                    child: IntrinsicHeight(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 28),
                          _buildBrand(),
                          const SizedBox(height: 42),
                          _buildWelcomeText(),
                          const SizedBox(height: 30),
                          _buildForm(),
                          const SizedBox(height: 18),
                          _buildForgotPassword(),
                          const SizedBox(height: 26),
                          _buildLoginButton(),
                          const Spacer(),
                          const SizedBox(height: 32),
                          _buildRegisterLink(),
                          const SizedBox(height: 20),
                        ],
                      ),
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
          width: 76,
          height: 76,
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
            size: 42,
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

  Widget _buildWelcomeText() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Yeniden keşfetmeye hazır mısın?',
          style: TextStyle(
            fontFamily: AppTypography.headingFont,
            fontSize: 27,
            fontWeight: FontWeight.w600,
            color: Colors.white,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'Dil öğrenme yolculuğuna kaldığın yerden devam et.',
          style: AppTypography.body.copyWith(
            color: const Color(0xFFB8D5DC),
            fontSize: 14,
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
          _fieldLabel('E-posta adresi'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _emailController,
            keyboardType: TextInputType.emailAddress,
            textInputAction: TextInputAction.next,
            style: const TextStyle(color: AppColors.ink),
            decoration: _inputDecoration(
              hint: 'ornek@email.com',
              icon: Icons.mail_outline_rounded,
            ),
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
          const SizedBox(height: 22),
          _fieldLabel('Şifre'),
          const SizedBox(height: 9),
          TextFormField(
            controller: _passwordController,
            obscureText: _obscurePassword,
            textInputAction: TextInputAction.done,
            style: const TextStyle(color: AppColors.ink),
            decoration: _inputDecoration(
              hint: 'Şifrenizi girin',
              icon: Icons.lock_outline_rounded,
            ).copyWith(
              suffixIcon: IconButton(
                icon: Icon(
                  _obscurePassword
                      ? Icons.visibility_off_rounded
                      : Icons.visibility_rounded,
                  color: AppColors.inkMuted,
                ),
                onPressed: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
            ),
            validator: (value) {
              if (value == null || value.isEmpty) {
                return 'Şifrenizi girin.';
              }

              if (value.length < 6) {
                return 'Şifreniz en az 6 karakter olmalıdır.';
              }

              return null;
            },
          ),
        ],
      ),
    );
  }

  Widget _fieldLabel(String label) {
    return Text(
      label,
      style: AppTypography.fieldLabel.copyWith(
        color: Colors.white,
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData icon,
  }) {
    return InputDecoration(
      hintText: hint,
      prefixIcon: Icon(icon, color: AppColors.inkMuted),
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
        borderSide: const BorderSide(
          color: Color(0xFFB8D5DC),
        ),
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
        borderSide: const BorderSide(
          color: AppColors.error,
        ),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: AppColors.error,
          width: 2,
        ),
      ),
    );
  }

  Widget _buildForgotPassword() {
    return Align(
      alignment: Alignment.centerRight,
      child: TextButton(
        onPressed: () => context.push(AppRoutes.forgotPassword),
        child: const Text(
          'Şifremi unuttum?',
          style: TextStyle(
            color: Color(0xFF8BEAFF),
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
      ),
    );
  }

  Widget _buildLoginButton() {
    return SizedBox(
      height: 54,
      child: FilledButton(
        onPressed: _isLoading ? null : _submitForm,
        style: FilledButton.styleFrom(
          backgroundColor: const Color(0xFF4FC1CF),
          foregroundColor: const Color(0xFF0A1A20),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isLoading
            ? const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: 19,
                    height: 19,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Color(0xFF0A1A20),
                    ),
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Giriş yapılıyor...',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              )
            : const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Giriş Yap',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(width: 9),
                  Icon(Icons.arrow_forward_rounded, size: 20),
                ],
              ),
      ),
    );
  }

  Widget _buildRegisterLink() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          'Henüz hesabın yok mu?',
          style: AppTypography.secondary.copyWith(
            color: const Color(0xFFB8D5DC),
          ),
        ),
        TextButton(
          onPressed: () => context.push(AppRoutes.register),
          child: const Text(
            'Kayıt Ol',
            style: TextStyle(
              color: Color(0xFF8BEAFF),
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}

class _OceanBackground extends StatelessWidget {
  const _OceanBackground();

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
          Positioned(
            bottom: 190,
            right: 48,
            child: Icon(
              Icons.circle_outlined,
              size: 22,
              color: const Color(0xFF8BEAFF).withValues(alpha: 0.24),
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
