import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:workmanager/workmanager.dart';

import 'services/local_notification_service.dart';
import 'services/local_analytics_service.dart';
import 'services/self_hosted_api_service.dart';
import 'services/cache_service.dart';
import 'services/advanced_cache_service.dart';
import 'services/config_service.dart';
import 'providers/app_state_provider.dart';
import 'screens/splash_screen.dart';
import 'utils/performance_monitor.dart';
import 'utils/logger.dart';
import 'utils/error_handler.dart';
import 'utils/accessibility_helper.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize error handling
  ErrorHandler.initialize();
  
  // Initialize local services
  await CacheService.instance.initialize();
  await AdvancedCacheService.instance.initialize();
  await ConfigService.instance.initialize();
  await LocalNotificationService.instance.initialize();
  await LocalAnalyticsService.instance.initialize();
  await SelfHostedAPIService.instance.initialize();
  
  // Initialize WorkManager for background tasks
  await Workmanager().initialize(
    callbackDispatcher,
    isInDebugMode: false,
  );
  
  // Register background tasks
  Workmanager().registerPeriodicTask(
    "cache_cleanup",
    "cacheCleanup",
    frequency: const Duration(hours: 24),
  );
  
  // Initialize performance monitoring
  PerformanceMonitor.instance.initialize();
  
  // Log app start
  Logger.instance.info('App started', data: {
    'version': '1.0.0',
    'platform': Platform.operatingSystem,
  });
  
  // Log analytics
  LocalAnalyticsService.instance.logAppStart();
  
  runApp(const AdvancedWebViewApp());
}

// Background task callback
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    switch (task) {
      case "cache_cleanup":
        await CacheService.instance.cleanupOldCache();
        break;
    }
    return Future.value(true);
  });
}

class AdvancedWebViewApp extends StatelessWidget {
  const AdvancedWebViewApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AppStateProvider()),
        Provider(create: (_) => ConfigService.instance),
        Provider(create: (_) => CacheService.instance),
        Provider(create: (_) => AdvancedCacheService.instance),
        Provider(create: (_) => LocalNotificationService.instance),
        Provider(create: (_) => LocalAnalyticsService.instance),
        Provider(create: (_) => SelfHostedAPIService.instance),
      ],
      child: MaterialApp(
        title: 'Advanced WebView App',
        theme: ThemeData(
          primarySwatch: Colors.blue,
          visualDensity: VisualDensity.adaptivePlatformDensity,
          fontFamily: 'Roboto',
          appBarTheme: const AppBarTheme(
            elevation: 0,
            centerTitle: true,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
        ),
        home: const SplashScreen(),
        debugShowCheckedModeBanner: false,
      ),
    );
  }
}
