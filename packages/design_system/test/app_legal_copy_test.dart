import 'package:design_system/design_system.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('privacy copy is present in EN, AR and UR', () {
    for (final lang in AppLang.values) {
      final sections = AppLegalCopy.privacySections(lang);
      expect(sections, isNotEmpty);
      expect(AppLegalCopy.privacyLastUpdated(lang), contains('2026'));
      for (final section in sections) {
        expect(section.title, isNotEmpty);
        expect(section.body, isNotEmpty);
      }
    }
  });

  test('English privacy says video never goes through our servers', () {
    final text = AppLegalCopy.privacySections(AppLang.en)
        .map((s) => s.body)
        .join(' ');
    expect(text.toLowerCase(), contains('never through our servers'));
    expect(text.toLowerCase(), contains('install id'));
  });
}
