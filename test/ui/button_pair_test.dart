// Two buttons side by side: no word of theirs breaks in two, whatever the text
// size; and a line of news is never cut.

import 'package:evolution_inc/l10n/app_localizations_en.dart';
import 'package:evolution_inc/l10n/app_localizations_es.dart';
import 'package:evolution_inc/theme/app_theme.dart';
import 'package:evolution_inc/theme/tokens.dart';
import 'package:evolution_inc/ui/play/news.dart';
import 'package:evolution_inc/ui/widgets/buttons.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Future<void> pumpAt(WidgetTester tester, double scale, double width, Widget child) => tester.pumpWidget(MaterialApp(
        theme: buildAppTheme(),
        home: MediaQuery(
          data: MediaQueryData(textScaler: TextScaler.linear(scale)),
          child: Center(child: Material(child: SizedBox(width: width, child: child))),
        ),
      ));

  RenderParagraph paragraph(WidgetTester tester, String text) => tester.renderObject(find.text(text, findRichText: true));

  /// Words whose letters aren't all on one line.
  List<String> broken(WidgetTester tester, String label) {
    final p = paragraph(tester, label);
    return [
      for (final m in RegExp(r'\S+').allMatches(label))
        if (p.getBoxesForSelection(TextSelection(baseOffset: m.start, extentOffset: m.end)).map((b) => b.top).toSet().length > 1)
          m[0]!,
    ];
  }

  // The width inside a card (08 §6.8).
  const inCard = AppSize.cardWidth - 2 * AppSpace.l;

  for (final l in [AppLocalizationsEs(), AppLocalizationsEn()]) {
    for (final scale in [1.0, 1.3, 2.0]) {
      testWidgets('no word breaks in a card\'s buttons, ${l.localeName}, text ×$scale', (tester) async {
        for (final (left, right) in [
          (l.warningGenes, l.warningOk),
          (l.offerDecline, l.offerAccept),
          (l.civEndNow, l.civKeepGoing),
        ]) {
          await pumpAt(
            tester,
            scale,
            inCard,
            ButtonPair(
              left: SecondaryButton(label: left, onPressed: () {}),
              right: PrimaryButton(label: right, onPressed: () {}),
            ),
          );
          expect([...broken(tester, left), ...broken(tester, right)], isEmpty);
          expect(tester.takeException(), isNull);
          final a = tester.getRect(find.byType(SecondaryButton)), b = tester.getRect(find.byType(PrimaryButton));
          if (scale == 1) expect(a.width, closeTo(b.width, 0.1), reason: 'equal while they can be');
          expect(b.left > a.right || b.top > a.bottom, isTrue);
        }
      });
    }
  }

  for (final scale in [1.0, 1.3]) {
    testWidgets('news beside a panel is whole, text ×$scale', (tester) async {
      const text = 'Ha empezado la Gran Crecida en Cuenca Rebosante–Llanos Cegadores';
      await pumpAt(tester, scale, 170, const NewsLine(item: NewsItem(kind: 'x', text: text), onTap: null));
      expect(paragraph(tester, text).didExceedMaxLines, isFalse);
      expect(broken(tester, text), isEmpty);
      expect(tester.takeException(), isNull);
    });
  }
}
