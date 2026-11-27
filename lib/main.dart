import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/date_symbol_data_local.dart';

import 'helpers/app_logger.dart';
import 'screens/root_tab_scaffold.dart';
import 'theme/apple_theme.dart';

Future<void> main() async {
  runZonedGuarded<void>(
    () async {
      WidgetsFlutterBinding.ensureInitialized();
      await initializeDateFormatting('es');
      AppLogger.installGlobalErrorHandlers();
      runApp(const AdminWispTecnicoApp());
    },
    (Object error, StackTrace stack) {
      unawaited(
        AppLogger.fatal(
          category: 'zona',
          action: 'Error no controlado',
          message: error.toString(),
          error: error,
          stackTrace: stack,
        ),
      );
    },
  );
}

class AdminWispTecnicoApp extends StatelessWidget {
  const AdminWispTecnicoApp({super.key});

  @override
  Widget build(BuildContext context) {
    final brightness = MediaQuery.platformBrightnessOf(context);
    return CupertinoApp(
      title: 'AdminWISP Técnico',
      debugShowCheckedModeBanner: false,
      theme: AppleTheme.themeFor(brightness),
      locale: const Locale('es', 'MX'),
      supportedLocales: const [
        Locale('es', 'MX'),
        Locale('es'),
        Locale('en'),
      ],
      localizationsDelegates: const [
        GlobalCupertinoLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ],
      home: const RootTabScaffold(),
    );
  }
}
