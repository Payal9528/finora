import 'package:flutter_localizations/flutter_localizations.dart'
   ;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart' hide GlobalMaterialLocalizations;

import 'router/app_router.dart';
import 'theme/app_colors.dart';

class FinoraApp extends ConsumerWidget {
  const FinoraApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'FINORA',
      debugShowCheckedModeBanner: false,
      supportedLocales: const [Locale('en'), Locale('hi')],
      localizationsDelegates: [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: FinoraColors.purple,
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: FinoraColors.lightBackground,
        appBarTheme: const AppBarTheme(
          backgroundColor: FinoraColors.lightBackground,
          foregroundColor: FinoraColors.navy,
          centerTitle: false,
        ),
      ),
      darkTheme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: FinoraColors.purple,
          brightness: Brightness.dark,
        ),
        scaffoldBackgroundColor: FinoraColors.darkBackground,
      ),
      routerConfig: router,
    );
  }
}


