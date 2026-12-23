import 'package:data/data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'backend.dart';

/// 10.2 TV help form → the same Supabase ticket table as the phone.
class SupportService {
  SupportService._();

  static Future<void> send({
    required String contact,
    required String message,
    String? appVersion,
    String? language,
  }) async {
    final client = Backend.client;
    if (client == null) throw StateError('no backend');
    String? device;
    try {
      device = (await SharedPreferences.getInstance()).getString('xp.diag.device_id');
    } catch (_) {}
    final logs = DiagTrail.lines.length <= 20
        ? DiagTrail.lines
        : DiagTrail.lines.sublist(DiagTrail.lines.length - 20);
    await client.rpc('submit_support_ticket', params: {
      'p_contact': contact,
      'p_message': message,
      'p_kind': 'help',
      'p_platform': 'android_tv',
      'p_version': appVersion,
      'p_device': device,
      'p_language': language,
      'p_logs': logs,
    }).timeout(const Duration(seconds: 12));
  }
}
