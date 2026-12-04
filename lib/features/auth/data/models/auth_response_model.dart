class AuthResponseModel {
  const AuthResponseModel({
    required this.accessToken,
    this.refreshToken,
    this.email,
  });

  final String accessToken;
  final String? refreshToken;
  final String? email;

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    final token =
        json['token'] ??
        json['accessToken'] ??
        json['Token'] ??
        json['AccessToken'] ??
        '';
    final refresh = json['refreshToken'] ?? json['RefreshToken'];
    final userEmail =
        json['email'] ??
        json['userEmail'] ??
        json['Email'] ??
        json['UserEmail'];

    return AuthResponseModel(
      accessToken: token.toString(),
      refreshToken: refresh?.toString(),
      email: userEmail?.toString(),
    );
  }
}
