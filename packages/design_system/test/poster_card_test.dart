import 'package:design_system/design_system.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  // Onn design (2026-12-30): title on the start side under the poster, the
  // rating with a star on the end side; no overflow in any language.
  testWidgets('poster: title at the start, rating + star at the end', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Align(
          alignment: Alignment.topLeft,
          child: PosterCard(title: 'الحشاشين', subtitle: 'Drama', rating: 7.4, width: 140),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    final card = tester.getRect(find.byType(PosterCard));
    final title = tester.getRect(find.text('الحشاشين'));
    expect(title.left, card.left);
    expect(find.text('7.4'), findsOneWidget);
    expect(find.byIcon(Icons.star_rounded), findsOneWidget);
    expect(tester.getRect(find.text('7.4')).right, lessThanOrEqualTo(card.right));
    expect(tester.getRect(find.text('Drama')).width, 140);
  });

  testWidgets('poster without a rating shows no star', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Align(alignment: Alignment.topLeft, child: PosterCard(title: 'Tyson', width: 120))),
    );
    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.star_rounded), findsNothing);
  });

  testWidgets('phone Continue Watching: title under the card, full width', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Align(alignment: Alignment.topLeft, child: ContinueCard(title: 'Tyson', width: 240, progress: 0.4))),
    );
    expect(tester.takeException(), isNull);
    expect(tester.getRect(find.text('Tyson')).width, 240);
    expect(find.byType(LinearProgressIndicator), findsOneWidget);
  });
}
