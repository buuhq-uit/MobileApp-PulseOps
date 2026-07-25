import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/login_usecase.dart';
import '../../domain/usecases/login_with_sso_usecase.dart';
import 'login_event.dart';
import 'login_state.dart';

class LoginBloc extends Bloc<LoginEvent, LoginState> {
  final LoginUseCase loginUseCase;
  final LoginWithSSOUseCase loginWithSSOUseCase;

  LoginBloc({
    required this.loginUseCase,
    required this.loginWithSSOUseCase,
  }) : super(LoginInitial()) {
    on<LoginSubmitted>(_onLoginSubmitted);
    on<LoginWithSSOSubmitted>(_onLoginWithSSOSubmitted);
    on<LogoutRequested>((event, emit) => emit(LoginInitial()));
  }

  Future<void> _onLoginSubmitted(
    LoginSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(LoginLoading());
    try {
      final user = await loginUseCase(LoginParams(
        email: event.email,
        password: event.password,
        workspaceDomain: event.workspaceDomain,
      ));
      emit(LoginSuccess(user));
    } catch (e) {
      emit(LoginFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }

  Future<void> _onLoginWithSSOSubmitted(
    LoginWithSSOSubmitted event,
    Emitter<LoginState> emit,
  ) async {
    emit(LoginLoading());
    try {
      final user = await loginWithSSOUseCase(LoginWithSSOParams(
        provider: event.provider,
        workspaceDomain: event.workspaceDomain,
      ));
      emit(LoginSuccess(user));
    } catch (e) {
      emit(LoginFailure(e.toString().replaceAll('Exception: ', '')));
    }
  }
}
