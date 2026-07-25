import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pulseops/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:pulseops/features/auth/domain/usecases/login_usecase.dart';
import 'package:pulseops/features/auth/domain/usecases/login_with_sso_usecase.dart';
import 'package:pulseops/main.dart';
import 'package:pulseops/features/auth/presentation/bloc/login_bloc.dart';

import 'package:pulseops/features/monitoring/data/datasources/monitoring_remote_data_source.dart';
import 'package:pulseops/features/monitoring/data/repositories/monitoring_repository_impl.dart';
import 'package:pulseops/features/monitoring/domain/usecases/get_systems_usecase.dart';
import 'package:pulseops/features/monitoring/domain/usecases/get_services_usecase.dart';
import 'package:pulseops/features/monitoring/domain/usecases/evaluate_all_anomalies_usecase.dart';
import 'package:pulseops/features/monitoring/domain/usecases/get_notification_history_usecase.dart';
import 'package:pulseops/features/monitoring/presentation/bloc/monitoring_bloc.dart';

void main() {
  testWidgets('Login page displays brand name and access button', (WidgetTester tester) async {
    // Setup concrete dependencies
    final remoteDataSource = AuthRemoteDataSourceImpl();
    final authRepository = AuthRepositoryImpl(remoteDataSource: remoteDataSource);
    final loginUseCase = LoginUseCase(authRepository);
    final loginWithSSOUseCase = LoginWithSSOUseCase(authRepository);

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

    final loginBloc = LoginBloc(
      loginUseCase: loginUseCase,
      loginWithSSOUseCase: loginWithSSOUseCase,
    );

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(
      loginBloc: loginBloc,
      monitoringBloc: monitoringBloc,
    ));

    // Verify that brand headers are shown
    expect(find.text('PULSE OPS'), findsOneWidget);
    expect(find.text('Enterprise Control Plane'), findsOneWidget);
    
    // Verify that the submit button exists
    expect(find.text('Access Workspace'), findsOneWidget);
  });
}
