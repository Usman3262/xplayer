// 9.5 inbox payload from `get_my_notifications`. Bad rows are dropped.

import '../remote/json_read.dart';
import '../remote/notifications_api.dart';
import 'json_util.dart';

NotificationsPage parseInbox(Object? json) {
  final j = jsonMap(json);
  final items = <AppNotificationDto>[];
  final raw = j['items'];
  if (raw is List) {
    for (final row in raw) {
      final m = jsonMap(row);
      final id = jsonStr(m['id']);
      final title = jsonStr(m['title']);
      if (id == null || title == null) continue;
      items.add(AppNotificationDto(
        id: id,
        kind: (jsonStr(m['kind']) ?? 'MESSAGE').toUpperCase(),
        title: title,
        body: jsonStr(m['body']) ?? '',
        linkUrl: jsonStr(m['linkUrl']),
        data: {
          if (jsonStr(m['imageUrl']) != null) 'imageUrl': jsonStr(m['imageUrl']),
        },
        createdAt: jsonDate(m['createdAt']),
        readAt: jsonDate(m['readAt']),
      ));
    }
  }
  return NotificationsPage(
    unreadCount: jsonInt(j['unreadCount']) ?? items.where((e) => e.isUnread).length,
    items: items,
  );
}
