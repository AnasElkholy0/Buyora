import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'core/services/supabase_client.dart';
import 'core/routing/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/providers/auth_provider.dart';
import 'features/customer/products/catalog_provider.dart';
import 'features/customer/products/product_repository.dart';
import 'shared/providers/theme_provider.dart';
import 'shared/providers/language_provider.dart';
import 'shared/widgets/responsive_frame.dart';
import 'shared/widgets/ambient_background.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      publishableKey: SupabaseConfig.publishableKey,
    );
  }
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LanguageProvider()),
        ChangeNotifierProvider(
          create: (_) => CatalogProvider(ProductRepository()),
        ),
        ChangeNotifierProvider.value(value: authSession),
        ChangeNotifierProvider(
          create: (_) => AuthProvider(
            repository: AuthRepository(),
            session: authSession,
          )..initialize(),
        ),
      ],
      child: const BuyoraApp(),
    ),
  );
}

class BuyoraApp extends StatelessWidget {
  const BuyoraApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;
    final locale = context.watch<LanguageProvider>().locale;
    return MaterialApp.router(
      title: 'Buyora',
      debugShowCheckedModeBanner: false,
      builder: (context, child) => AmbientBackground(
        child: ResponsiveFrame(
          child: child ?? const SizedBox.shrink(),
        ),
      ),
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: themeMode,
      locale: locale,
      supportedLocales: const [Locale('en'), Locale('ar')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      routerConfig: appRouter,
    );
  }
}
