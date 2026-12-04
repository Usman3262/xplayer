import 'package:data/data.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'models/session_models.dart';

/// Profiles + Kids PIN of the signed-in app account (8.4), via Supabase RPCs.
/// Errors come out as [ApiException] with the codes the profile screens already
/// understand (PIN_INVALID / PIN_LOCKED / PASSWORD_INVALID / NETWORK …).
class CloudProfiles {
  CloudProfiles(this._client);
  final SupabaseClient _client;

  Future<Object?> _rpc(String fn, [Map<String, dynamic>? params]) async {
    try {
      return await _client.rpc(fn, params: params).timeout(const Duration(seconds: 12));
    } on PostgrestException catch (e) {
      throw _map(e);
    } on ApiException {
      rethrow;
    } catch (e) {
      Diag.event('PROFILES', '$fn failed (treated as no internet): ${e.runtimeType}');
      throw ApiException('No connection.', code: 'NETWORK');
    }
  }

  static ApiException _map(PostgrestException e) {
    final m = e.message;
    if (m.contains('profile_limit')) {
      return ApiException(m, code: 'PROFILE_LIMIT', data: {'max': int.tryParse(e.hint ?? '')});
    }
    if (m.contains('pin_required')) return ApiException(m, code: 'PIN_REQUIRED');
    if (m.contains('main_profile')) return ApiException(m, code: 'MAIN_PROFILE');
    if (m.contains('name_invalid')) return ApiException(m, code: 'NAME_INVALID');
    if (m.contains('profile_not_found')) return ApiException(m, code: 'PROFILE_NOT_FOUND');
    if (e.code == '42501') return ApiException(m, code: 'UNAUTHORIZED', statusCode: 401);
    return ApiException(m, code: e.code);
  }

  /// All profiles; the main one is created on the first call.
  Future<List<ViewingProfile>> list() async {
    final raw = await _rpc('profiles_list');
    return [
      if (raw is List)
        for (final r in raw)
          if (r is Map) fromJson(Map<String, dynamic>.from(r)),
    ];
  }

  static ViewingProfile fromJson(Map<String, dynamic> j) {
    final name = '${j['name'] ?? ''}';
    return ViewingProfile(
      id: '${j['id']}',
      name: name,
      initials: initialsFor(name),
      avatar: j['avatar'] as String?,
      isKids: j['kids'] == true,
      hasPin: j['locked'] == true,
      isMain: j['main'] == true,
    );
  }

  static Map<String, dynamic> toJson(ViewingProfile p) => {
        'id': p.id,
        'name': p.name,
        'avatar': p.avatar,
        'kids': p.isKids,
        'locked': p.hasPin,
        'main': p.isMain,
      };

  static String initialsFor(String name) {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return 'P';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first.substring(0, 1)}${parts.last.substring(0, 1)}'.toUpperCase();
  }

  Future<void> create(String name, {bool kids = false}) => _rpc('profile_create', {'p_name': name, 'p_kids': kids});

  Future<void> update(String id, {String? name, String? avatar, bool clearAvatar = false, bool? kids, bool? locked}) =>
      _rpc('profile_update', {
        'p_id': id,
        'p_name': ?name,
        'p_avatar': ?avatar,
        if (clearAvatar) 'p_clear_avatar': true,
        'p_kids': ?kids,
        'p_locked': ?locked,
      });

  Future<void> delete(String id) => _rpc('profile_delete', {'p_id': id});

  Future<bool> pinEnabled() async => await _rpc('parental_pin_status') == true;

  /// Throws PIN_INVALID / PIN_LOCKED; returns normally when the PIN is right
  /// (or when the account has no PIN).
  Future<void> verifyPin(String pin) async {
    final r = await _rpc('parental_pin_verify', {'p_pin': pin});
    switch (r) {
      case 'ok' || 'none':
        return;
      case 'locked':
        throw ApiException('PIN locked', code: 'PIN_LOCKED');
      default:
        throw ApiException('Wrong PIN', code: 'PIN_INVALID');
    }
  }

  /// Set / change ([pin]) or remove (null) the Kids PIN with the account password.
  Future<void> setPin(String? pin, String password) async {
    final r = await _rpc('parental_pin_set', {'p_pin': pin, 'p_password': password});
    switch (r) {
      case 'ok':
        return;
      case 'locked':
        throw ApiException('Locked', code: 'PIN_LOCKED');
      case 'wrong_password':
        throw ApiException('Wrong password', code: 'PASSWORD_INVALID');
      default:
        throw ApiException('PIN must be 4 digits', code: 'PIN_FORMAT');
    }
  }
}
