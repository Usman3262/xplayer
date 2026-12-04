import 'dart:convert';

import 'package:data/data.dart' show Diag;
import 'package:flutter/services.dart' show rootBundle;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Supabase connection. URL + publishable (public) key come from
/// `--dart-define-from-file=../../env/app.json` — never hard-coded.
/// Without them the app runs on built-in defaults (no remote config).
class Backend {
  Backend._();

  /// --dart-define values win; else the bundled assets/config/app_env.json
  /// (copied from env/app.json by the Android build).
  static String url = const String.fromEnvironment('SUPABASE_URL');
  static String publishableKey = const String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static String _source = 'dart-define';

  static bool get configured => url.isNotEmpty && publishableKey.isNotEmpty;

  /// Other public client settings from the same env file (Firebase app ids …).
  /// --dart-define wins; empty when not set.
  static final Map<String, String> _env = {};
  static const _defines = <String, String>{
    'FIREBASE_PROJECT_ID': String.fromEnvironment('FIREBASE_PROJECT_ID'),
    'FIREBASE_SENDER_ID': String.fromEnvironment('FIREBASE_SENDER_ID'),
    'FIREBASE_ANDROID_APP_ID': String.fromEnvironment('FIREBASE_ANDROID_APP_ID'),
    'FIREBASE_ANDROID_API_KEY': String.fromEnvironment('FIREBASE_ANDROID_API_KEY'),
    'FIREBASE_IOS_APP_ID': String.fromEnvironment('FIREBASE_IOS_APP_ID'),
    'FIREBASE_IOS_API_KEY': String.fromEnvironment('FIREBASE_IOS_API_KEY'),
    'FIREBASE_IOS_BUNDLE_ID': String.fromEnvironment('FIREBASE_IOS_BUNDLE_ID'),
  };
  static String env(String key) {
    final d = _defines[key] ?? '';
    return d.isNotEmpty ? d : (_env[key] ?? '');
  }

  static Future<void> _loadBundled() async {
    try {
      final raw = jsonDecode(await rootBundle.loadString('assets/config/app_env.json'));
      if (raw is! Map) return;
      raw.forEach((k, v) => _env['$k'] = '${v ?? ''}'.trim());
      if (configured) return; // dart-define values win
      url = _env['SUPABASE_URL'] ?? '';
      publishableKey = _env['SUPABASE_PUBLISHABLE_KEY'] ?? '';
      _source = 'bundled env/app.json';
    } catch (_) {
      // Not bundled (e.g. env/app.json missing on this machine).
    }
  }
  static bool _ready = false;

  /// Safe to call once at startup; never throws.
  static Future<void> init() async {
    if (_ready) return;
    await _loadBundled();
    if (!configured) {
      // Accounts + admin config need these. Run with
      // --dart-define-from-file=../../env/app.json
      Diag.event('BACKEND', 'NOT CONFIGURED: SUPABASE_URL / SUPABASE_PUBLISHABLE_KEY missing '
          '(run with --dart-define-from-file=../../env/app.json). Accounts and admin config are off.');
      return;
    }
    try {
      await Supabase.initialize(url: url, publishableKey: publishableKey);
      _ready = true;
      Diag.event('BACKEND', 'ready: ${Uri.tryParse(url)?.host ?? '?'} (from $_source)');
    } catch (e) {
      Diag.event('BACKEND', 'Supabase init FAILED: ${e.runtimeType}: $e');
    }
  }

  /// Null when not configured or init failed.
  static SupabaseClient? get client => _ready ? Supabase.instance.client : null;
}
