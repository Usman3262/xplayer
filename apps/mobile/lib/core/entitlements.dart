import 'dart:async';

import 'package:data/data.dart';
import 'package:flutter/foundation.dart';

import 'account.dart';
import 'backend.dart';
import 'remote_config.dart';

/// 9.1 Plan of the signed-in account. Guests stay [Entitlements.unrestricted].
/// Feature offs from the plan are also applied in `get_app_config`; this cache
/// is for limits (devices, profiles, panels) and the subscription screen.
class EntitlementsService {
  EntitlementsService._();

  static final ValueNotifier<Entitlements> current = ValueNotifier(Entitlements.unrestricted);

  static void init() {
    AccountService.user.addListener(() => unawaited(refresh()));
    if (AccountService.signedIn) unawaited(refresh());
  }

  static Future<void> refresh() async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) {
      current.value = Entitlements.unrestricted;
      return;
    }
    try {
      final raw = await client.rpc('get_my_entitlements').timeout(const Duration(seconds: 12));
      current.value = Entitlements.tryParse(raw) ?? Entitlements.unrestricted;
      Diag.event('PLAN', 'plan ${current.value.planKey} (${current.value.status})');
      // Plan feature offs are applied in get_app_config for this user.
      unawaited(RemoteConfigService.refresh());
    } catch (e) {
      Diag.event('PLAN', 'entitlements failed: ${e.runtimeType}');
    }
  }
}
