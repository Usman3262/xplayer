import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher;

import 'package:data/data.dart';

import 'account.dart';
import 'backend.dart';

/// 9.5 In-app inbox from Supabase campaigns. The existing inbox screen keeps
/// the same [NotificationsPage] shape.
class InboxClient {
  InboxClient._();

  static String get _platform => Platform.isIOS ? 'ios' : 'android';
  static String? get _country => PlatformDispatcher.instance.locale.countryCode;

  static Future<NotificationsPage> list({int limit = 40}) async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) {
      return const NotificationsPage(unreadCount: 0, items: []);
    }
    final raw = await client.rpc('get_my_notifications', params: {
      'p_platform': _platform,
      'p_country': _country,
      'p_limit': limit,
    }).timeout(const Duration(seconds: 12));
    return parseInbox(raw);
  }

  static Future<int> unreadCount() async {
    final page = await list(limit: 1);
    return page.unreadCount;
  }

  static Future<int> markRead(String id) async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) return 0;
    final raw = await client.rpc('mark_notification_read', params: {'p_id': id}).timeout(const Duration(seconds: 12));
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }

  static Future<int> markAllRead() async {
    final client = Backend.client;
    if (client == null || !AccountService.signedIn) return 0;
    final raw = await client.rpc('mark_all_notifications_read', params: {
      'p_platform': _platform,
      'p_country': _country,
    }).timeout(const Duration(seconds: 12));
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }
}
