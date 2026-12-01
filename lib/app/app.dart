
import 'package:flutter/material.dart';

import '../core/theme/app_theme.dart';
import 'router/app_router.dart';

class LanguaSeaApp extends StatelessWidget {
  const LanguaSeaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'LanguaSea',
      debugShowCheckedModeBanner: false,

      // Uygulamanın tasarım teması
      theme: AppTheme.light,
      themeMode: ThemeMode.light,

      // Sayfa yönlendirme sistemi
      routerConfig: appRouter,
    );
  }
}

