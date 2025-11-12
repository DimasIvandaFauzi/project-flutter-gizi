import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:apk_gizi/routes/app_routes.dart';
import 'package:apk_gizi/services/auth_service.dart';
import 'package:apk_gizi/providers/user_provider.dart'; // Impor UserProvider
import 'package:intl/date_symbol_data_local.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('id_ID', null);
  await AuthService.instance.getToken(); // Pastikan ini menginisialisasi token
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => UserProvider()),
      ],
      child: const ApkGiziApp(),
    ),
  );
}

class ApkGiziApp extends StatelessWidget {
  const ApkGiziApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'APK Gizi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.purple,
        scaffoldBackgroundColor: Colors.purple.shade50, // Ubah ke tema yang konsisten
        useMaterial3: true,
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        ),
      ),
      routerConfig: AppRoutes.router,
    );
  }
}