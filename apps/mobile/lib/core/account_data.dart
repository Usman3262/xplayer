import 'dart:convert';
import 'dart:io';

import 'package:data/data.dart' show Diag;
import 'package:domain/domain.dart' show AppBrand;
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'account.dart';
import 'backend.dart';

/// Why deleting the account failed (8.5).
enum AccountDeleteError { wrongPassword, rateLimited, adminAccount, network, generic }

class AccountDeleteException implements Exception {
  const AccountDeleteException(this.error);
  final AccountDeleteError error;
  @override
  String toString() => 'AccountDeleteException(${error.name})';
}

/// Data export (RPC `account_export`) and self-deletion (Edge Function
/// `account-delete`) for the signed-in app account. Panels are never involved.
class AccountData {
  AccountData._();

  /// Exports the account as pretty JSON into a temp file and opens the share sheet.
  static Future<void> exportAndShare() async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) throw const AccountException(AccountError.notConfigured);
    final data = await client.rpc('account_export').timeout(const Duration(seconds: 20));
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now().toUtc().toIso8601String().substring(0, 10);
    final file = File('${dir.path}/${fileSlug(AppBrand.name)}-data-$stamp.json');
    await file.writeAsString(const JsonEncoder.withIndent('  ').convert(data), flush: true);
    await SharePlus.instance.share(ShareParams(files: [XFile(file.path, mimeType: 'application/json')], subject: '${AppBrand.name} data'));
  }

  /// Deletes the account after the password is checked again on the server,
  /// then signs out on this device.
  static Future<void> delete(String password) async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) throw const AccountDeleteException(AccountDeleteError.generic);
    try {
      await client.functions
          .invoke('account-delete', body: {'password': password})
          .timeout(const Duration(seconds: 30));
    } on FunctionException catch (e) {
      final code = e.details is Map ? (e.details as Map)['error']?.toString() : null;
      Diag.event('ACCOUNT', 'account-delete refused: status=${e.status} error=$code');
      throw AccountDeleteException(mapDeleteError(e.status, code));
    } catch (e) {
      Diag.event('ACCOUNT', 'account-delete failed (treated as no internet): ${e.runtimeType}');
      throw const AccountDeleteException(AccountDeleteError.network);
    }
    // The server already removed the user; drop the local session too.
    await AccountService.signOut().catchError((_) {});
  }

  @visibleForTesting
  static AccountDeleteError mapDeleteError(int status, String? code) => switch (code) {
        'wrong_password' => AccountDeleteError.wrongPassword,
        'rate_limited' => AccountDeleteError.rateLimited,
        'admin_account' => AccountDeleteError.adminAccount,
        _ => status == 429 ? AccountDeleteError.rateLimited : AccountDeleteError.generic,
      };

  @visibleForTesting
  static String fileSlug(String name) {
    final s = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-').replaceAll(RegExp(r'^-+|-+$'), '');
    return s.isEmpty ? 'account' : s;
  }
}
