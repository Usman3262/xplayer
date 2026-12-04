import 'package:data/data.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// One row of the signed-in account's devices (8.6).
class CloudDeviceRow {
  const CloudDeviceRow({
    required this.id,
    this.name,
    required this.platform,
    this.model,
    this.lastSeenAt,
    this.firstSeenAt,
  });

  final String id;
  final String? name;
  final String platform;
  final String? model;
  final String? lastSeenAt;
  final String? firstSeenAt;

  /// The name shown in the list: the user's name, else the model, else the platform.
  String get label {
    final n = (name ?? '').trim();
    if (n.isNotEmpty) return n;
    final m = (model ?? '').trim();
    return m.isNotEmpty ? m : platform;
  }

  static CloudDeviceRow fromJson(Map<String, dynamic> j) => CloudDeviceRow(
        id: '${j['device_id']}',
        name: j['name'] as String?,
        platform: '${j['platform'] ?? 'other'}',
        model: j['model'] as String?,
        lastSeenAt: j['last_seen_at'] as String?,
        firstSeenAt: j['first_seen_at'] as String?,
      );
}

/// My devices + security for the app account (8.6), via Supabase.
/// Errors come out as [ApiException] (NETWORK / PASSWORD_INVALID / NAME_INVALID …).
class CloudDevices {
  CloudDevices(this._client);
  final SupabaseClient _client;

  static const _timeout = Duration(seconds: 12);

  Future<T> _guard<T>(String what, Future<T> Function() f) async {
    try {
      return await f().timeout(_timeout);
    } on PostgrestException catch (e) {
      if (e.message.contains('name_invalid')) throw ApiException(e.message, code: 'NAME_INVALID');
      if (e.code == '42501') throw ApiException(e.message, code: 'UNAUTHORIZED', statusCode: 401);
      throw ApiException(e.message, code: e.code);
    } on AuthException catch (e) {
      Diag.event('ACCOUNT', '$what refused: code=${e.code} status=${e.statusCode}');
      if (e.code == 'invalid_credentials') throw ApiException('Wrong password.', code: 'PASSWORD_INVALID');
      if (e.code == 'same_password') throw ApiException(e.message, code: 'SAME_PASSWORD');
      if (e.code == 'weak_password') throw ApiException(e.message, code: 'WEAK_PASSWORD');
      if (e.statusCode == '429') throw ApiException(e.message, code: 'RATE_LIMIT', statusCode: 429);
      throw ApiException(e.message, code: e.code);
    } on ApiException {
      rethrow;
    } catch (e) {
      Diag.event('ACCOUNT', '$what failed (treated as no internet): ${e.runtimeType}');
      throw ApiException('No connection.', code: 'NETWORK');
    }
  }

  /// Active (not signed-out) devices, most recent first.
  Future<List<CloudDeviceRow>> list() => _guard('devices list', () async {
        final rows = await _client
            .from('user_devices')
            .select('device_id,name,platform,model,first_seen_at,last_seen_at')
            .isFilter('revoked_at', null)
            .order('last_seen_at', ascending: false)
            .limit(50);
        return [for (final r in rows) CloudDeviceRow.fromJson(r)];
      });

  Future<void> rename(String id, String name) =>
      _guard('device rename', () => _client.rpc('device_rename_mine', params: {'p_device': id, 'p_name': name}));

  Future<void> revoke(String id) => _guard('device revoke', () => _client.rpc('device_revoke_mine', params: {'p_device': id}));

  /// Signs out every other device of the account (keeps [keepId]); also ends
  /// their Supabase sessions.
  Future<void> revokeOthers(String keepId) => _guard('devices revoke others', () async {
        await _client.rpc('device_revoke_others_mine', params: {'p_keep': keepId});
        await _client.auth.signOut(scope: SignOutScope.others);
      });

  /// Checks the current password, then sets the new one.
  Future<void> changePassword(String current, String next) => _guard('password change', () async {
        final email = _client.auth.currentUser?.email;
        if (email == null) throw ApiException('Sign in first.', code: 'UNAUTHORIZED', statusCode: 401);
        await _client.auth.signInWithPassword(email: email, password: current);
        await _client.auth.updateUser(UserAttributes(password: next));
      });
}
