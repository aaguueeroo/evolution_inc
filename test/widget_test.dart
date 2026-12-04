import 'package:evolution_inc/game/evolution_inc_game.dart';
import 'package:evolution_inc/main.dart';
import 'package:flame/game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('app boots with the Flame game', (tester) async {
    await tester.pumpWidget(const EvolutionIncApp());

    expect(find.byType(GameWidget<EvolutionIncGame>), findsOneWidget);
  });

  test('sayHello increments the hello counter', () async {
    final game = EvolutionIncGame();

    game.sayHello();
    game.sayHello();

    expect(game.hellos.value, 2);
  });
}
