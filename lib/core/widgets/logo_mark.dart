import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// LanguaSea logosunu (kitap ve dalga) kare bir alana sığdırır.
class LogoMark extends StatelessWidget {
  const LogoMark({super.key, this.size = 40});

  final double size;

  static const _asset = 'assets/images/splash/langusea_logo.png';
  static const _imageWidth = 1536.0;
  static const _imageHeight = 1024.0;

  // Logonun PNG içindeki gerçek sınırları (şeffaf kenar boşlukları atılır).
  static const _left = 301.0;
  static const _top = 171.0;
  static const _right = 1203.0;
  static const _bottom = 864.0;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'LanguaSea logosu',
    image: true,
    child: SizedBox(
      width: size,
      height: size,
      child: FittedBox(
        child: ClipRect(
          child: SizedBox(
            width: _right - _left,
            height: _bottom - _top,
            child: OverflowBox(
              alignment: Alignment.topLeft,
              minWidth: _imageWidth,
              maxWidth: _imageWidth,
              minHeight: _imageHeight,
              maxHeight: _imageHeight,
              child: Transform.translate(
                offset: const Offset(-_left, -_top),
                child: Image.asset(
                  _asset,
                  width: _imageWidth,
                  height: _imageHeight,
                  filterQuality: FilterQuality.medium,
                  errorBuilder: (_, _, _) => const Icon(
                    Icons.waves_rounded,
                    color: AppColors.accent,
                    size: 400,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
