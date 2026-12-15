import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:project/models/usuario.dart';
import 'package:project/pages/loginPage.dart';
import 'package:shared_preferences/shared_preferences.dart'; // Certifique-se de importar o modelo

class UserServiceClient {
  String baseUrl;

  UserServiceClient(this.baseUrl);

  static const String _recoveryEmailPrefsKey = 'recoveryUserEmail';

  Uri _userEndpoint(String endpoint, {Map<String, String>? queryParameters}) {
    return Uri.parse(
      baseUrl,
    ).replace(path: '/user/$endpoint', queryParameters: queryParameters);
  }

  /// Realiza o login do usuário.
  /// * @param email O email fornecido pelo usuário.
  /// @param senha A senha fornecida pelo usuário.
  /// @param context O contexto para exibir SnackBars.
  /// @return O UserModel se o login for bem-sucedido, ou null caso contrário.

  Future<UserModel?> login(
    String email,
    String senha,
    BuildContext context,
  ) async {
    final Map<String, String> requestBody = {"email": email, "senha": senha};

    final Uri uri = _userEndpoint('auth');

    try {
      var result = await http.post(
        uri,
        body: jsonEncode(requestBody), // Envia JSON
        headers: {'Content-Type': 'application/json'},
      );

      // Seu backend retorna 200 (OK) para sucesso e 401 (Unauthorized) para falha.
      if (result.statusCode == 200) {
        final jsonResponse = jsonDecode(result.body) as Map<String, dynamic>;
        final responseBody = jsonResponse['body'];
        final responseData = responseBody is Map<String, dynamic>
            ? responseBody
            : jsonResponse;
        final userData = responseData['response'];
        final userDataMap = userData is Map<String, dynamic> ? userData : null;
        final tokenJWT = (responseData['token'] ?? jsonResponse['token'])
            ?.toString();

        if (userDataMap != null && tokenJWT != null && tokenJWT.isNotEmpty) {
          final UserModel user = UserModel.fromJson(
            userDataMap,
            tokenJWT: tokenJWT,
          );

          // 🔑 Salvar dados no SharedPreferences
          await user.saveToPrefs();

          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("👋 Bem-vindo(a), ${user.username}!")),
          );

          return user;
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("❌ Resposta do servidor incompleta.")),
          );
          return null;
        }
      } else if (result.statusCode == 401) {
        String errorMessage = "Email ou senha incorreto";

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("❌ $errorMessage"),
            duration: Duration(seconds: 2),
          ),
        );
        return null;
      } else {
        // Outros Erros de Servidor (400, 500 etc.)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              "❌ Erro ${result.statusCode}: Falha na comunicação com o servidor.",
            ),
          ),
        );
        return null;
      }
    } catch (e, s) {
      // Falha de Conexão (servidor offline, rede indisponível)

      print("\n $e \n $s");

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("⚠️ Falha na conexão. Verifique a URL do servidor."),
        ),
      );
      return null;
    }
  }

  Future<void> gerarTokenRecoveryPass(String userEmail) async {
    final email = userEmail.trim();
    if (email.isEmpty) {
      throw ArgumentError.value(userEmail, 'userEmail', 'Não pode ser vazio');
    }

    final response = await http.post(
      _userEndpoint('recoveryPassword', queryParameters: {'userEmail': email}),
    );

    if (response.statusCode != 200) {
      throw Exception(
        'Falha ao gerar código de recuperação (${response.statusCode})',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_recoveryEmailPrefsKey, email);
  }

  Future<void> consumirToken(int recoveryToken, String newPassword) async {
    if (recoveryToken < 100000 || recoveryToken > 999999) {
      throw ArgumentError.value(
        recoveryToken,
        'recoveryToken',
        'Deve conter seis dígitos',
      );
    }

    final prefs = await SharedPreferences.getInstance();
    final userEmail = prefs.getString(_recoveryEmailPrefsKey);
    if (userEmail == null || userEmail.isEmpty) {
      throw StateError('E-mail da recuperação não encontrado');
    }

    final response = await http.put(
      _userEndpoint(
        'validateRecoveryToken',
        queryParameters: {'userEmail': userEmail},
      ),
      body: jsonEncode({"token": recoveryToken, "newPass": newPassword}),
      headers: {'Content-Type': 'application/json'},
    );

    if (response.statusCode != 200) {
      throw Exception('Falha ao redefinir a senha (${response.statusCode})');
    }

    await prefs.remove(_recoveryEmailPrefsKey);
  }

  static Future<void> register(
    Map<String, String> body,
    BuildContext context,
  ) async {
    Map<String, String?> requestbody = {
      "nome": body['nome'],
      "email": body['email'],
      "senha": body['senha'],
    };

    try {
      var result = await http.post(
        Uri.parse("https://ggym-backend.onrender.com/user/register"),
        body: jsonEncode(requestbody),
        headers: {'Content-Type': 'application/json'},
      );

      if (result.statusCode == 400) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Erro ao cadastrar!")));
        throw Exception("erro na requisição : ${result.body}");
      } else if (result.statusCode == 200) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("Cadastro completo!")));

        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (context) => LoginScreen()),
          (route) => false,
        );
      }
    } on Exception {
      rethrow;
    }
  }
}
