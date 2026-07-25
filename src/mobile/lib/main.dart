import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/login_usecase.dart';
import 'features/auth/domain/usecases/login_with_sso_usecase.dart';
import 'features/auth/presentation/bloc/login_bloc.dart';
import 'features/auth/presentation/bloc/login_state.dart';
import 'features/auth/presentation/pages/login_page.dart';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

// Monitoring Feature Imports
import 'features/monitoring/data/datasources/monitoring_remote_data_source.dart';
import 'features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'features/monitoring/domain/usecases/get_systems_usecase.dart';
import 'features/monitoring/domain/usecases/get_services_usecase.dart';
import 'features/monitoring/domain/usecases/evaluate_all_anomalies_usecase.dart';
import 'features/monitoring/domain/usecases/get_notification_history_usecase.dart';
import 'features/monitoring/presentation/bloc/monitoring_bloc.dart';
import 'features/monitoring/presentation/bloc/monitoring_event.dart';
import 'core/widgets/in_app_notification_dropdown.dart';

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();
MonitoringBloc? globalMonitoringBloc;
LoginBloc? globalLoginBloc;

void _handleNotificationClick(RemoteMessage message) {
  if (globalLoginBloc == null || globalLoginBloc!.state is! LoginSuccess) {
    debugPrint("User is not logged in. Ignoring notification click action.");
    return;
  }
  debugPrint("User clicked notification: ${message.notification?.title}");
  // Pop back to dashboard
  navigatorKey.currentState?.popUntil((route) => route.isFirst);

  final data = message.data;
  final serviceIdStr = data['serviceId'];
  if (serviceIdStr != null && globalMonitoringBloc != null) {
    final serviceId = int.tryParse(serviceIdStr);
    if (serviceId != null) {
      globalMonitoringBloc!.add(HandleNotificationIncident(serviceId));
    }
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();

  try {
    await FirebaseMessaging.instance.requestPermission(
      alert: true,
      badge: true,
      sound: true,
    );
    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      if (globalLoginBloc == null || globalLoginBloc!.state is! LoginSuccess) {
        debugPrint("Skipping foreground dropdown display: User is not logged in.");
        return;
      }
      debugPrint('Foreground Notification: ${message.notification?.title}');
      debugPrint('Body: ${message.notification?.body}');

      final overlay = navigatorKey.currentState?.overlay;
      if (overlay != null) {
        late OverlayEntry overlayEntry;
        overlayEntry = OverlayEntry(
          builder: (context) => InAppNotificationDropdown(
            title: message.notification?.title ?? 'Notification',
            body: message.notification?.body ?? '',
            onTap: () {
              overlayEntry.remove();
              _handleNotificationClick(message);
            },
            onDismiss: () {
              overlayEntry.remove();
            },
          ),
        );
        overlay.insert(overlayEntry);
      }
    });
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      _handleNotificationClick(message);
    });
    FirebaseMessaging.instance.getInitialMessage().then((RemoteMessage? message) {
      if (message != null) {
        _handleNotificationClick(message);
      }
    });
  } catch (e) {
    debugPrint("FCM Init Error: $e");
  }
  
  // Auth Dependency Injection setup
  final authRemoteDataSource = AuthRemoteDataSourceImpl();
  final authRepository = AuthRepositoryImpl(remoteDataSource: authRemoteDataSource);
  final loginUseCase = LoginUseCase(authRepository);
  final loginWithSSOUseCase = LoginWithSSOUseCase(authRepository);

  // Monitoring Dependency Injection setup
  final monitoringRemoteDataSource = MonitoringRemoteDataSourceImpl();
  final monitoringRepository = MonitoringRepositoryImpl(remoteDataSource: monitoringRemoteDataSource);
  final getSystemsUseCase = GetSystemsUseCase(monitoringRepository);
  final getServicesUseCase = GetServicesUseCase(monitoringRepository);
  final evaluateAllAnomaliesUseCase = EvaluateAllAnomaliesUseCase(monitoringRepository);
  final getNotificationHistoryUseCase = GetNotificationHistoryUseCase(monitoringRepository);

  final monitoringBloc = MonitoringBloc(
    getSystemsUseCase: getSystemsUseCase,
    getServicesUseCase: getServicesUseCase,
    evaluateAllAnomaliesUseCase: evaluateAllAnomaliesUseCase,
    getNotificationHistoryUseCase: getNotificationHistoryUseCase,
  );
  globalMonitoringBloc = monitoringBloc;

  final loginBloc = LoginBloc(
    loginUseCase: loginUseCase,
    loginWithSSOUseCase: loginWithSSOUseCase,
  );
  globalLoginBloc = loginBloc;

  runApp(MyApp(
    loginBloc: loginBloc,
    monitoringBloc: monitoringBloc,
  ));
}

class MyApp extends StatelessWidget {
  final LoginBloc loginBloc;
  final MonitoringBloc monitoringBloc;

  const MyApp({
    super.key,
    required this.loginBloc,
    required this.monitoringBloc,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LoginBloc>.value(
          value: loginBloc,
        ),
        BlocProvider<MonitoringBloc>.value(
          value: monitoringBloc,
        ),
      ],
      child: MaterialApp(
        navigatorKey: navigatorKey,
        title: 'PulseOps Control Plane',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const LoginPage(),
      ),
    );
  }
}
