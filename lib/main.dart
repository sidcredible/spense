import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:flutter/foundation.dart' show kIsWeb;

import 'utils/theme.dart';
import 'screens/splash_screen.dart';
import 'screens/login_screen.dart';
import 'screens/app_shell.dart';
import 'screens/phone_verification_screen.dart';
import 'models/user.dart';
import 'controllers/auth_controller.dart';
import 'controllers/transaction_controller.dart';
import 'controllers/group_controller.dart';
import 'controllers/sync_controller.dart';
import 'services/contact_service.dart';
import 'services/local_storage_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: SpenseColors.surface,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  if (kIsWeb) {
    await Hive.initFlutter();
    try {
      if (!Hive.isAdapterRegistered(0)) {
        Hive.registerAdapter(UserAdapter());
      }
    } catch (e) {
      debugPrint('Error registering adapters in web: $e');
    }
  } else {
    final appDocumentDir = await getApplicationDocumentsDirectory();
    await Hive.initFlutter(appDocumentDir.path);
    if (!Hive.isAdapterRegistered(0)) {
      Hive.registerAdapter(UserAdapter());
    }
  }

  await Supabase.initialize(
    url: 'https://jeuttrbjwxkwenwkeudm.supabase.co',
    anonKey: 'sb_publishable_A2nHulViLr1yd52p-QEb5g_TjnJs2wG',
  );

  final localStorage = LocalStorageService();
  await localStorage.init();

  Get.put(AuthController());
  Get.put(TransactionController());
  Get.put(GroupController());
  Get.put(SyncController());

  runApp(const SpenseApp());
}

/// Auto-syncs SMS and refreshes contact-name resolution. Runs on first launch
/// and whenever the app returns to the foreground, so transactions stay fresh
/// without the user manually opening the SMS sync screen.
Future<void> _refreshOnOpen() async {
  final contacts = ContactService();
  await contacts.load();
  await Get.find<SyncController>().autoSync();
  await Get.find<TransactionController>().resolvePayees();
}

class SpenseApp extends StatefulWidget {
  const SpenseApp({super.key});

  @override
  State<SpenseApp> createState() => _SpenseAppState();
}

class _SpenseAppState extends State<SpenseApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Non-blocking initial sync shortly after startup.
    Future.delayed(const Duration(seconds: 2), _refreshOnOpen);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshOnOpen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      title: 'Spense',
      debugShowCheckedModeBanner: false,
      theme: SpenseTheme.darkTheme,
      initialRoute: '/',
      getPages: [
        GetPage(name: '/', page: () => const SplashScreen()),
        GetPage(name: '/login', page: () => const LoginScreen()),
        GetPage(name: '/home', page: () => const AppShell()),
        GetPage(name: '/verify-phone', page: () => const PhoneVerificationScreen()),
      ],
    );
  }
}
