import 'package:equatable/equatable.dart';

abstract class LoginEvent extends Equatable {
  const LoginEvent();

  @override
  List<Object?> get props => [];
}

class LoginSubmitted extends LoginEvent {
  final String email;
  final String password;
  final String workspaceDomain;

  const LoginSubmitted({
    required this.email,
    required this.password,
    required this.workspaceDomain,
  });

  @override
  List<Object?> get props => [email, password, workspaceDomain];
}

class LoginWithSSOSubmitted extends LoginEvent {
  final String provider;
  final String workspaceDomain;

  const LoginWithSSOSubmitted({
    required this.provider,
    required this.workspaceDomain,
  });

  @override
  List<Object?> get props => [provider, workspaceDomain];
}

class LogoutRequested extends LoginEvent {}

