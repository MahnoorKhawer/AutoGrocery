import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:get/get.dart';

import 'package:grocer_ai/connectivity_manager/connectivity_manager.dart';
import 'package:grocer_ai/localization/locale_constant.dart';
import 'package:grocer_ai/localization/localizations_delegate.dart';

import 'package:grocer_ai/routes/app_pages.dart';
import 'package:grocer_ai/routes/app_routes.dart';
import 'package:grocer_ai/services/ai_expanse_service.dart';
import 'package:grocer_ai/services/ai_price_prediction_service.dart';
import 'package:grocer_ai/services/background_task_service.dart';
import 'package:grocer_ai/services/notification_service.dart';
import 'package:grocer_ai/themes/app_theme.dart';
import 'package:grocer_ai/utils/color.dart';
import 'package:grocer_ai/utils/constant.dart';
import 'package:grocer_ai/utils/debug.dart';
import 'package:grocer_ai/utils/preference.dart';
import 'package:grocer_ai/utils/utils.dart';
import 'package:sizer/sizer.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

// Platform  Firebase App Id
// android   1:510192723776:android:348c5224f95685a7db3ca5
// ios       1:510192723776:ios:8e08afc8daa677dadb3ca5

//
// pkill -f adb
// adb kill-server
// adb start-server
// adb devices

// 🧹 Step 1. Kill all ADB + Studio processes
//
// Run:
//
// pkill -f adb
// pkill -f studio
//
//
// Then confirm they’re gone:
//
// lsof -i :5037
//
//
// If you get no output, perfect ✅
// If you still see lines with adb or studio, repeat:
//
// kill -9 <PID>
//
//
// (using the PIDs you saw earlier like 1379, 1355, etc.)
//
// ⚙️ Step 2. Restart ADB cleanly
//
// Now run:
//
// adb start-server
//
//
// You should finally see:
//
// * daemon not running; starting now at tcp:5037
// * daemon started successfully
//
// 📲 Step 3. Check devices
// adb devices

int id = 0;
DateTime? currentBackPressTime;

void main() async {
  // WidgetsBinding widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  // FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  try {
    // Initialize notification service
    final notificationService = NotificationService();
    await notificationService.initialize();

    // Request permissions
    final permissionGranted = await notificationService.requestPermissions();
    Debug.printLog("📱 Notification permissions granted: $permissionGranted");

    // Schedule monthly notifications
    await notificationService.scheduleMonthlyNotification();
    await notificationService.scheduleExpensePredictionNotification();

    // Initialize and schedule background tasks
    final backgroundService = BackgroundTaskService();
    await backgroundService.initialize();
    await backgroundService.scheduleMonthlyTask();

    Debug.printLog("✅ All services initialized successfully");
  } catch (e) {
    Debug.printLog("❌ Error initializing services: $e");
  }

  await _configureLocalTimeZone();

  /// Initialize Internet connectivity manger
  await InternetConnectivity().instance();

  /// Initialize Shared Preference
  await Preference().instance();

  /// Initialize AI Price Prediction Service
  await _initializeAiService();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(statusBarColor: AppColor.transparent),
  );

  runApp(const MyApp());
}

Future<void> _configureLocalTimeZone() async {
  if (kIsWeb || Platform.isLinux) {
    return;
  }
  tz.initializeTimeZones();
  final String timeZoneName = await FlutterTimezone.getLocalTimezone();
  tz.setLocalLocation(tz.getLocation(timeZoneName));
}

/// Initialize AI Service
Future<void> _initializeAiService() async {
  try {
    // Initialize Price Prediction Service
    await AiPricePredictionService().initialize();
    debugPrint("🤖 AI Price Prediction Service initialized successfully");

    // Initialize Expense Prediction Service
    await AiExpenseService().initialize();
    debugPrint("🤖 AI Expense Prediction Service initialized successfully");
  } catch (e) {
    debugPrint("❌ Failed to initialize AI services: $e");
    // Don't block app startup if AI fails
  }
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  static final FirebaseFirestore firebaseFirestore = FirebaseFirestore.instance;
  static const eventChannel = EventChannel('step_count_channel');
  static GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return Sizer(
      builder: (context, orientation, deviceType) {
        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: Utils.isLightTheme()
                ? Brightness.dark
                : Brightness.light,
            statusBarBrightness: Brightness.dark,
            systemNavigationBarIconBrightness: Brightness.light,
          ),
        );
        SystemChrome.setPreferredOrientations([
          DeviceOrientation.portraitUp,
          DeviceOrientation.portraitDown,
        ]);
        return GetMaterialApp(
          navigatorKey: navigatorKey,
          debugShowCheckedModeBanner: false,
          color: AppColor.white,
          themeMode: Utils.isLightTheme() ? ThemeMode.light : ThemeMode.dark,
          locale: getLocale(),
          translations: AppLanguages(),
          fallbackLocale: const Locale(
            Constant.languageEn,
            Constant.countryCodeEn,
          ),
          getPages: AppPages.list,
          theme: AppTheme.light,
          darkTheme: AppTheme.dark,
          defaultTransition: Transition.fade,
          transitionDuration: const Duration(milliseconds: 200),
          initialRoute: AppRoutes.splash,
        );
      },
    );
  }
}
