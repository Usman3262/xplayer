import 'package:data/src/providers/provider_http.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('reply previews never carry tokens, PINs or logins', () {
    const handshake = '{"js":{"token":"3D45756961C4D3073D1193EBE6C8ADC6","random":"001279c667ad0bc90f7b"}}';
    final a = ProviderHttp.peek(handshake);
    expect(a, isNot(contains('3D4575')));
    expect(a, isNot(contains('001279')));
    const profile = '{"js":{"id":"379958","name":"","pass":"x1","parent_password":"7700","bright":"200"}}';
    final b = ProviderHttp.peek(profile);
    expect(b, isNot(contains('7700')));
    expect(b, contains('"parent_password":"***"'));
    expect(ProviderHttp.peek('{"user_info":{"username":"u1","password":"p1"}}'), isNot(contains('p1')));
  });
}
