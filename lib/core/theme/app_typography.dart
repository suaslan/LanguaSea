
import 'package:material_ui/material_ui.dart';

class AppTypography {
  AppTypography._();

  static const String bodyFont = 'Figtree';
  static const String headingFont = 'BricolageGrotesque';
  static const String ipaFont = 'NotoSans';

  static const TextStyle display = TextStyle(
    fontFamily: headingFont,
    fontSize: 34,
    fontWeight: FontWeight.w600,
    height: 1.15,
  );

  static const TextStyle headline = TextStyle(
    fontFamily: headingFont,
    fontSize: 28,
    fontWeight: FontWeight.w600,
    height: 1.2,
  );

  static const TextStyle title = TextStyle(
    fontFamily: headingFont,
    fontSize: 22,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );

  static const TextStyle titleSmall = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
  );

  static const TextStyle body = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.55,
  );

  static const TextStyle fieldLabel = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.3,
  );

  static const TextStyle secondary = TextStyle(
    fontFamily: bodyFont,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: bodyFont,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.4,
  );

  static const TextStyle button = TextStyle(
    fontFamily: bodyFont,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.25,
  );

  static const TextStyle ipa = TextStyle(
    fontFamily: ipaFont,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.55,
  );
}

