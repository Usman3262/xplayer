import 'package:data/data.dart';
import 'package:test/test.dart';

void main() {
  test('parses inbox items and drops junk', () {
    final page = parseInbox({
      'unreadCount': 1,
      'items': [
        {
          'id': 'c1',
          'title': 'Hello',
          'body': 'World',
          'linkUrl': '/home',
          'createdAt': '2026-12-23T10:00:00Z',
        },
        {'body': 'no title'},
      ],
    });
    expect(page.unreadCount, 1);
    expect(page.items, hasLength(1));
    expect(page.items.first.title, 'Hello');
    expect(page.items.first.isUnread, isTrue);
    expect(parseInbox(null).items, isEmpty);
  });
}
