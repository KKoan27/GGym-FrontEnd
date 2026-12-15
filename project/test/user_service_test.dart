import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:project/services/user_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const apiUrl = 'https://ggym-backend.onrender.com';

  test('gera token com userEmail na query e sem body', () async {
    SharedPreferences.setMockInitialValues({});
    http.Request? sentRequest;
    final client = MockClient((request) async {
      sentRequest = request;
      return http.Response('', 200);
    });

    await http.runWithClient(
      () => UserServiceClient(
        apiUrl,
      ).gerarTokenRecoveryPass(' pessoa@exemplo.com '),
      () => client,
    );

    expect(sentRequest?.method, 'POST');
    expect(sentRequest?.url.path, '/user/recoveryPassword');
    expect(sentRequest?.url.queryParameters, {
      'userEmail': 'pessoa@exemplo.com',
    });
    expect(sentRequest?.body, isEmpty);
    expect(
      (await SharedPreferences.getInstance()).getString('recoveryUserEmail'),
      'pessoa@exemplo.com',
    );
  });

  test(
    'consome token com userEmail persistido e remove-o após sucesso',
    () async {
      SharedPreferences.setMockInitialValues({
        'recoveryUserEmail': 'pessoa@exemplo.com',
      });
      http.Request? sentRequest;
      final client = MockClient((request) async {
        sentRequest = request;
        return http.Response('', 200);
      });

      await http.runWithClient(
        () => UserServiceClient(apiUrl).consumirToken(123456, 'nova-senha'),
        () => client,
      );

      expect(sentRequest?.method, 'PUT');
      expect(sentRequest?.url.path, '/user/validateRecoveryToken');
      expect(sentRequest?.url.queryParameters, {
        'userEmail': 'pessoa@exemplo.com',
      });
      expect(jsonDecode(sentRequest!.body), {
        'token': 123456,
        'newPass': 'nova-senha',
      });
      expect(
        (await SharedPreferences.getInstance()).getString('recoveryUserEmail'),
        isNull,
      );
    },
  );

  test('mantém o e-mail persistido se consumir token falhar', () async {
    SharedPreferences.setMockInitialValues({
      'recoveryUserEmail': 'pessoa@exemplo.com',
    });
    final client = MockClient((_) async => http.Response('', 401));

    await expectLater(
      http.runWithClient(
        () => UserServiceClient(apiUrl).consumirToken(123456, 'nova-senha'),
        () => client,
      ),
      throwsException,
    );

    expect(
      (await SharedPreferences.getInstance()).getString('recoveryUserEmail'),
      'pessoa@exemplo.com',
    );
  });
}
