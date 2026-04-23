// ============================================================
// main.dart — Full Updated with ThemeProvider Support 🌙
// ============================================================

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
// 🌙 Theme Provider
import 'providers/theme_provider.dart';
// 🌍 Locale Provider
import 'providers/locale_provider.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'core/utils/app_theme.dart';
import 'data/services/app_data_cache.dart';
import 'data/services/notification_service.dart';
import 'features/orders/client_orders_screen.dart';
import 'features/orders/send_request_screen.dart';
import 'features/orders/supplier_requests_screen.dart';
import 'features/screen/admin_users_screen.dart';
import 'features/screen/auth_gate.dart';
import 'features/screen/change_password_screen.dart';
import 'features/screen/delete_acconut_screen.dart';
import 'features/screen/forgot_password_screen.dart';
import 'features/screen/login_screen.dart';
import 'features/screen/onboarding_screen.dart';
import 'features/screen/splash_screen.dart';
import 'features/screen/register_screen.dart';
import 'features/supplier/supplier_main_shell.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
    statusBarBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
    systemNavigationBarIconBrightness: Brightness.dark,
  ));

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
  ]);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await NotificationService().init();

  await AppDataCache().initialize();

  runApp(const ConcreteApp());
}

class ConcreteApp extends StatelessWidget {
  const ConcreteApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => LocaleProvider()), // 🌍 NEW
      ],
      child: Consumer2<ThemeProvider, LocaleProvider>(
        builder: (context, themeProvider, localeProvider, _) {
          return MaterialApp(
            title: 'Tiez',
            debugShowCheckedModeBanner: false,
            locale: localeProvider.locale,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: AppLocalizations.supportedLocales,

            // 🎨 Themes
            theme: AppTheme.light,
            darkTheme: AppTheme.dark,
            themeMode: themeProvider.themeMode,

            initialRoute: '/',

            routes: {
              '/': (ctx) => const SplashScreen(),
              '/onboarding': (ctx) => OnboardingScreen(
                    onComplete: () =>
                        Navigator.pushReplacementNamed(ctx, '/auth'),
                  ),
              '/auth': (_) => const AuthGate(),
              '/login': (_) => const LoginScreen(),
              '/register': (_) => const RegisterScreen(),
              '/forgot-password': (_) => const ForgotPasswordScreen(),
              '/change-password': (_) => const ChangePasswordScreen(),
              '/delete-account': (_) => const DeleteAccountScreen(),
              '/admin': (_) => const AdminUsersScreen(),
              '/supplier': (_) => const SupplierMainShell(),
              '/orders': (_) => const ClientOrdersScreen(),
              '/send-request': (_) => const SendRequestScreen(),
              '/supplier-requests': (_) => const SupplierRequestsScreen(),
            },
          );
        },
      ),
    );
  }
}
