import 'package:equatable/equatable.dart';

/// The tokens that prove who is signed in. Kept in secure storage between launches.
class Session extends Equatable {
  const Session({required this.accessToken, required this.refreshToken});

  final String accessToken;
  final String refreshToken;

  @override
  List<Object?> get props => [accessToken, refreshToken];
}
