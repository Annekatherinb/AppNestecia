import 'dart:async';

import 'package:appnestesia/services/api_service.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const apiUrl = String.fromEnvironment('API_BASE_URL');
  final skipWithoutUrl = apiUrl.isEmpty ? 'Ejecuta con --dart-define=API_BASE_URL.' : null;

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  tearDown(() async {
    final api = ApiService();
    api.onSessionExpired = null;
    await api.clearToken();
  });

  test('Un 401 de la sesión actual borra el JWT y el perfil', () async {
    final api = ApiService();
    await api.saveToken('jwt-sintetico');
    api.currentUser = {'nombre': 'Residente de prueba'};
    var expired = false;
    api.onSessionExpired = () => expired = true;

    await http.runWithClient(() async {
      await expectLater(api.getProfile(), throwsA(isA<ApiException>()));
    }, () => MockClient((request) async {
      return http.Response('{"detail":"Sesión revocada"}', 401, request: request);
    }));

    expect(api.isLoggedIn, isFalse);
    expect(api.currentUser, isNull);
    expect(expired, isTrue);
    expect(await const FlutterSecureStorage().read(key: 'auth_token'), isNull);
  }, skip: skipWithoutUrl);

  test('Descarta un perfil anterior que llega tras cambiar de sesión', () async {
    final api = ApiService();
    await api.saveToken('jwt-anterior-sintetico');
    final started = Completer<http.Request>();
    final response = Completer<http.Response>();

    await http.runWithClient(() async {
      final profile = api.getProfile();
      final rejected = expectLater(profile, throwsA(isA<ApiException>()));
      final request = await started.future;
      await api.saveToken('jwt-nuevo-sintetico');
      api.currentUser = {'nombre': 'Cuenta nueva'};
      response.complete(http.Response('{"nombre":"Cuenta anterior"}', 200, request: request));
      await rejected;
      expect(api.currentUser?['nombre'], 'Cuenta nueva');
      expect(api.isLoggedIn, isTrue);
    }, () => MockClient((request) {
      started.complete(request);
      return response.future;
    }));
  }, skip: skipWithoutUrl);
}
