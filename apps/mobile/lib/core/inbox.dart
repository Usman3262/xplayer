import 'dart:io' show Platform;
import 'dart:ui' show PlatformDispatcher;

import 'package:data/data.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'account.dart';
import 'backend.dart';

/// 9.5 In-app inbox from Supabase campaigns. The existing inbox screen keeps
/// the same [NotificationsPage] shape.
class InboxClient {
  InboxClient._();

  static String get _platform => Platform.isIOS ? 'ios' : 'android';
  static String? get _country => PlatformDispatcher.instance.locale.countryCode;

  // Guests (no account): broadcasts from get_public_notifications; read /
  // unread kept on this device.
  static const _readKey = 'xp.inbox.read_ids';

  static Future<Set<String>> _localRead() async {
    final prefs = await SharedPreferences.getInstance();
    return (prefs.getStringList(_readKey) ?? const []).toSet();
  }

  static Future<void> _saveLocalRead(Set<String> ids) async {
    final prefs = await SharedPreferences.getInstance();
    // Newest last; keep the list small.
    final list = ids.toList();
    await prefs.setStringList(_readKey, list.length > 300 ? list.sublist(list.length - 300) : list);
  }

  static Future<NotificationsPage> _guestList(int limit) async {
    final client = Backend.client;
    if (client == null) return const NotificationsPage(unreadCount: 0, items: []);
    final raw = await client.rpc('get_public_notifications', params: {
      'p_platform': _platform,
      'p_country': _country,
      'p_limit': limit,
    }).timeout(const Duration(seconds: 12));
    final read = await _localRead();
    final items = [
      for (final it in (raw is List ? raw : const []))
        if (it is Map)
          {
            ...Map<String, dynamic>.from(it),
            if (read.contains('${it['id']}')) 'readAt': DateTime.now().toUtc().toIso8601String(),
          },
    ];
    final unread = items.where((i) => i['readAt'] == null).length;
    return parseInbox({'unreadCount': unread, 'items': items});
  }

  static Future<NotificationsPage> list({int limit = 40}) async {
    final client = Backend.client;
    if (client == null) return const NotificationsPage(unreadCount: 0, items: []);
    if (!AccountService.signedIn) return _guestList(limit);
    final raw = await client.rpc('get_my_notifications', params: {
      'p_platform': _platform,
      'p_country': _country,
      'p_limit': limit,
    }).timeout(const Duration(seconds: 12));
    return parseInbox(raw);
  }

  static Future<int> unreadCount() async {
    // Guests count on the device, so they need the whole (small) list.
    final page = await list(limit: AccountService.signedIn ? 1 : 40);
    return page.unreadCount;
  }

  static Future<int> markRead(String id) async {
    final client = Backend.client;
    if (client == null) return 0;
    if (!AccountService.signedIn) {
      await _saveLocalRead({...await _localRead(), id});
      return (await _guestList(40)).unreadCount;
    }
    final raw = await client.rpc('mark_notification_read', params: {'p_id': id}).timeout(const Duration(seconds: 12));
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }

  static Future<int> markAllRead() async {
    final client = Backend.client;
    if (client == null) return 0;
    if (!AccountService.signedIn) {
      final page = await _guestList(100);
      await _saveLocalRead({...await _localRead(), for (final i in page.items) i.id});
      return 0;
    }
    final raw = await client.rpc('mark_all_notifications_read', params: {
      'p_platform': _platform,
      'p_country': _country,
    }).timeout(const Duration(seconds: 12));
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse('$raw') ?? 0;
  }
}
