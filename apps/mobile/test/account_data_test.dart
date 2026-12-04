import 'package:flutter_test/flutter_test.dart';
import 'package:player_mobile/core/account_data.dart';

void main() {
  test('account-delete error → message kind', () {
    expect(AccountData.mapDeleteError(403, 'wrong_password'), AccountDeleteError.wrongPassword);
    expect(AccountData.mapDeleteError(429, 'rate_limited'), AccountDeleteError.rateLimited);
    expect(AccountData.mapDeleteError(429, null), AccountDeleteError.rateLimited);
    expect(AccountData.mapDeleteError(409, 'admin_account'), AccountDeleteError.adminAccount);
    expect(AccountData.mapDeleteError(500, 'failed'), AccountDeleteError.generic);
  });

  test('export file name from the brand', () {
    expect(AccountData.fileSlug('XPlayer'), 'xplayer');
    expect(AccountData.fileSlug('My TV+ App'), 'my-tv-app');
    expect(AccountData.fileSlug('★'), 'account');
  });
}
