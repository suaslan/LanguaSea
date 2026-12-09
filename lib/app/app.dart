import 'package:material_ui/material_ui.dart';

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
      theme: AppTheme.deepSea,
      themeMode: ThemeMode.dark,

      // Sayfa yönlendirme sistemi
      routerConfig: appRouter,
    );
  }
}
