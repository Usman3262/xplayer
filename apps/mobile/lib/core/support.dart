import 'package:data/data.dart';
import 'package:flutter/foundation.dart';

import 'backend.dart';
import 'panels.dart';
import 'remote_logs.dart';

/// 10.2 Help & Support / title reports → Supabase `submit_support_ticket`.
class SupportService {
  SupportService._();

  static Future<void> send({
    required String contact,
    required String message,
    required String platform,
    String? appVersion,
    String? language,
    String kind = 'help',
    String? itemId,
    String? itemKind,
    String? itemTitle,
  }) async {
    final client = Backend.client;
    if (client == null) throw StateError('no backend');
    final logs = DiagTrail.lines.length <= 20
        ? DiagTrail.lines
        : DiagTrail.lines.sublist(DiagTrail.lines.length - 20);
    await client.rpc('submit_support_ticket', params: {
      'p_contact': contact,
      'p_message': message,
      'p_kind': kind,
      'p_platform': platform,
      'p_version': appVersion,
      'p_device': RemoteLogs.deviceId,
      'p_model': null,
      'p_panel': PanelsService.manager.primary?.kind.name,
      'p_language': language,
      'p_item_id': itemId,
      'p_item_kind': itemKind,
      'p_item_title': itemTitle,
      'p_logs': logs,
    }).timeout(const Duration(seconds: 12));
    if (kDebugMode) debugPrint('[SUPPORT] ticket sent');
  }
}
