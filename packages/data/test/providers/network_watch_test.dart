import 'package:data/data.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  tearDown(NetworkWatch.reset);

  const offline = ProviderFailure(ProviderFailureKind.network,
      "pro.example.ru: Failed host lookup: 'pro.example.ru'");

  test('offline failures are told apart from panel problems', () {
    expect(NetworkWatch.isOfflineFailure(offline), isTrue);
    expect(NetworkWatch.isOfflineFailure(const ProviderFailure(ProviderFailureKind.network, 'x: Network is unreachable')), isTrue);
    expect(NetworkWatch.isOfflineFailure(const ProviderFailure(ProviderFailureKind.network, 'x: Connection refused')), isFalse);
    expect(NetworkWatch.isOfflineFailure(const ProviderFailure(ProviderFailureKind.timeout, 'Failed host lookup')), isFalse);
  });

  test('offline → checks DNS until it resolves → online again', () async {
    NetworkWatch.firstCheck = const Duration(milliseconds: 10);
    NetworkWatch.maxCheck = const Duration(milliseconds: 20);
    var calls = 0;
    NetworkWatch.lookup = (host) async {
      expect(host, 'pro.example.ru');
      return ++calls >= 3;
    };
    final changes = <bool>[];
    NetworkWatch.online.addListener(() => changes.add(NetworkWatch.online.value));
    NetworkWatch.report('pro.example.ru', offline);
    expect(NetworkWatch.online.value, isFalse);
    NetworkWatch.report('pro.example.ru', offline); // second report: no new watch
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(NetworkWatch.online.value, isTrue);
    expect(calls, 3);
    expect(changes, [false, true]);
  });

  test('suspect: host resolves → stays online; does not → offline', () async {
    NetworkWatch.lookup = (_) async => true;
    await NetworkWatch.suspect('cdn.example');
    expect(NetworkWatch.online.value, isTrue);
    NetworkWatch.firstCheck = const Duration(hours: 1);
    NetworkWatch.lookup = (_) async => false;
    await NetworkWatch.suspect('cdn.example');
    expect(NetworkWatch.online.value, isFalse);
  });

  test('ProviderHttp: offline is reported and not retried', () async {
    NetworkWatch.firstCheck = const Duration(hours: 1);
    var sent = 0;
    final h = ProviderHttp(
      client: MockClient((_) async {
        sent++;
        throw http.ClientException("Failed host lookup: 'pro.example.ru'");
      }),
      backoffBase: Duration.zero,
    );
    await expectLater(h.getJson(Uri.parse('http://pro.example.ru/player_api.php')), throwsA(isA<ProviderFailure>()));
    expect(sent, 1);
    expect(NetworkWatch.online.value, isFalse);
  });
}
