class AuthResponse {
  const AuthResponse({
    required this.accessToken,
    this.refreshToken,
    required this.user,
  });

  final String accessToken;
  final String? refreshToken;
  final User user;

  factory AuthResponse.fromJson(Map<String, dynamic> json) {
    return AuthResponse(
      accessToken:
          json['access_token'] as String? ?? json['token'] as String? ?? '',
      refreshToken: json['refresh_token'] as String?,
      user: User.fromJson(
        Map<String, dynamic>.from(json['user'] as Map? ?? {}),
      ),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'access_token': accessToken,
      if (refreshToken != null) 'refresh_token': refreshToken,
      'user': user.toJson(),
    };
  }
}

class User {
  const User({
    required this.id,
    required this.username,
    required this.email,
    this.fullName,
    this.avatarUrl,
    this.level,
    this.xp,
    this.totalXP,
    this.gamesPlayed,
    this.gamesWon,
    this.totalScore,
    this.createdAt,
    this.updatedAt,
  });

  final int id;
  final String username;
  final String email;
  final String? fullName;
  final String? avatarUrl;
  final int? level;
  final int? xp;
  final int? totalXP;
  final int? gamesPlayed;
  final int? gamesWon;
  final int? totalScore;
  final String? createdAt;
  final String? updatedAt;

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: json['id'] as int? ?? 0,
      username: json['username'] as String? ?? '',
      email: json['email'] as String? ?? '',
      fullName: json['full_name'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      level: json['level'] as int?,
      xp: json['xp'] as int?,
      totalXP: json['total_xp'] as int?,
      gamesPlayed: json['games_played'] as int?,
      gamesWon: json['games_won'] as int?,
      totalScore: json['total_score'] as int?,
      createdAt: json['created_at'] as String?,
      updatedAt: json['updated_at'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'username': username,
      'email': email,
      if (fullName != null) 'full_name': fullName,
      if (avatarUrl != null) 'avatar_url': avatarUrl,
      if (level != null) 'level': level,
      if (xp != null) 'xp': xp,
      if (totalXP != null) 'total_xp': totalXP,
      if (gamesPlayed != null) 'games_played': gamesPlayed,
      if (gamesWon != null) 'games_won': gamesWon,
      if (totalScore != null) 'total_score': totalScore,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
    };
  }
}

class LoginRequest {
  const LoginRequest({required this.username, required this.password});

  final String username;
  final String password;

  Map<String, dynamic> toJson() {
    return {'username': username, 'password': password};
  }
}

class RegisterRequest {
  const RegisterRequest({
    required this.username,
    required this.email,
    required this.password,
    this.fullName,
  });

  final String username;
  final String email;
  final String password;
  final String? fullName;

  Map<String, dynamic> toJson() {
    return {
      'username': username,
      'email': email,
      'password': password,
      if (fullName != null) 'full_name': fullName,
    };
  }
}
