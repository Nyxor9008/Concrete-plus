// ============================================================
// main.dart
// References:
//   - Firebase Flutter setup: https://firebase.flutter.dev/docs/overview
//   - Provider: https://pub.dev/packages/provider
// ============================================================

import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:tiez/features/supplier/supplier_dashboard_screen.dart';
import 'package:tiez/data/services/notification_service.dart';

import 'core/utils/app_theme.dart';
import 'data/services/app_data_cache.dart';
import 'features/orders/client_orders_screen.dart';
import 'features/orders/send_request_screen.dart';
import 'features/orders/supplier_requests_screen.dart';
import 'features/screen/admin_users_screen.dart';
import 'features/screen/auth_gate.dart';
import 'features/screen/change_password_screen.dart';
import 'features/screen/delete_acconut_screen.dart';
import 'features/screen/forgot_password_screen.dart';
import 'features/screen/login_screen.dart';
import 'features/screen/register_screen.dart';
import 'firebase_options.dart';
import 'providers/auth_provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.dark,
  ));

  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // تهيئة الإشعارات
  await NotificationService().init();

  // ✅ تهيئة الكاش — يجلب الموردين مرة واحدة هنا
  // من هذه اللحظة الموردون محفوظون في الذاكرة
  // والأسعار تتحدث تلقائياً عبر Stream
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
      ],
      child: MaterialApp(
        title: 'حساب تكاليف الخرسانة',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        // AuthGate هو نقطة البداية — يقرر وين يروح تلقائياً
        initialRoute: '/auth',
        routes: {
          '/auth': (_) => const AuthGate(),
          '/login': (_) => const LoginScreen(),
          '/register': (_) => const RegisterScreen(),
          '/forgot-password': (_) => const ForgotPasswordScreen(),
          '/change-password': (_) => const ChangePasswordScreen(),
          '/delete-account': (_) => const DeleteAccountScreen(),
          '/admin': (_) => const AdminUsersScreen(),
          '/supplier': (_) => const SupplierDashboardScreen(),
          '/orders': (_) => const ClientOrdersScreen(),
          '/send-request': (_) => const SendRequestScreen(),
          '/supplier-requests': (_) => const SupplierRequestsScreen(),
        },
      ),
    );
  }
}
