import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/datasources/auth_remote_data_source.dart';
import 'features/auth/data/repositories/auth_repository_impl.dart';
import 'features/auth/domain/usecases/login_usecase.dart';
import 'features/auth/domain/usecases/login_with_sso_usecase.dart';
import 'features/auth/presentation/bloc/login_bloc.dart';
import 'features/auth/presentation/pages/login_page.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Dependency Injection setup (simplistic for single-feature app)
  final remoteDataSource = AuthRemoteDataSourceImpl();
  final authRepository = AuthRepositoryImpl(remoteDataSource: remoteDataSource);
  final loginUseCase = LoginUseCase(authRepository);
  final loginWithSSOUseCase = LoginWithSSOUseCase(authRepository);

  runApp(MyApp(
    loginUseCase: loginUseCase,
    loginWithSSOUseCase: loginWithSSOUseCase,
  ));
}

class MyApp extends StatelessWidget {
  final LoginUseCase loginUseCase;
  final LoginWithSSOUseCase loginWithSSOUseCase;

  const MyApp({
    super.key,
    required this.loginUseCase,
    required this.loginWithSSOUseCase,
  });

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<LoginBloc>(
          create: (context) => LoginBloc(
            loginUseCase: loginUseCase,
            loginWithSSOUseCase: loginWithSSOUseCase,
          ),
        ),
      ],
      child: MaterialApp(
        title: 'PulseOps Control Plane',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: const LoginPage(),
      ),
    );
  }
}
