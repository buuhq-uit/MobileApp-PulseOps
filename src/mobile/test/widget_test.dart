import 'package:flutter_test/flutter_test.dart';
import 'package:pulseops/features/auth/data/datasources/auth_remote_data_source.dart';
import 'package:pulseops/features/auth/data/repositories/auth_repository_impl.dart';
import 'package:pulseops/features/auth/domain/usecases/login_usecase.dart';
import 'package:pulseops/features/auth/domain/usecases/login_with_sso_usecase.dart';
import 'package:pulseops/main.dart';

void main() {
  testWidgets('Login page displays brand name and access button', (WidgetTester tester) async {
    // Setup concrete dependencies
    final remoteDataSource = AuthRemoteDataSourceImpl();
    final authRepository = AuthRepositoryImpl(remoteDataSource: remoteDataSource);
    final loginUseCase = LoginUseCase(authRepository);
    final loginWithSSOUseCase = LoginWithSSOUseCase(authRepository);

    // Build our app and trigger a frame.
    await tester.pumpWidget(MyApp(
      loginUseCase: loginUseCase,
      loginWithSSOUseCase: loginWithSSOUseCase,
    ));

    // Verify that brand headers are shown
    expect(find.text('PULSE OPS'), findsOneWidget);
    expect(find.text('Enterprise Control Plane'), findsOneWidget);
    
    // Verify that the submit button exists
    expect(find.text('Access Workspace'), findsOneWidget);
  });
}
