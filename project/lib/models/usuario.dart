import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserModel {
  final String id;
  final String username;
  final String email;
  final String? tokenJWT;
  final double altura;
  final double peso;

  UserModel({
    required this.id,
    required this.username,
    required this.email,
    this.tokenJWT,
    required this.altura,
    required this.peso,
  });

  factory UserModel.fromJson(Map<String, dynamic> json, {String? tokenJWT}) {
    return UserModel(
      id: json['id']?.toString() ?? '',
      username: json['nome']?.toString() ?? json['username']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      tokenJWT: tokenJWT ?? json['token']?.toString(),
      altura: ((json['altura'] ?? 0) as num).toDouble(),
      peso: ((json['peso'] ?? 0) as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson({bool includeTokenJWT = false}) {
    return {
      'id': id,
      'nome': username,
      'email': email,
      'altura': altura,
      'peso': peso,
      if (includeTokenJWT) 'token': tokenJWT ?? '',
    };
  }

  Future<void> saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString('currentUser', jsonEncode(toJson()));
    await prefs.setString('auth_token', tokenJWT ?? '');
    await prefs.setBool('isLoggedIn', tokenJWT != null && tokenJWT!.isNotEmpty);
  }

  static Future<UserModel?> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final userJson = prefs.getString('currentUser');

    if (userJson == null) {
      return null;
    }

    final decoded = jsonDecode(userJson);
    final tokenJWT = prefs.getString('auth_token');

    return UserModel.fromJson(
      decoded,
      tokenJWT: tokenJWT ?? decoded['token']?.toString(),
    );
  }
}
