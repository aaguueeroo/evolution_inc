// Every event inside every sentence that names one, in both languages: with
// its article, and a capital only where the line begins.

import 'package:evolution_inc/sim/sim.dart';
import 'package:evolution_inc/sim/simulation.dart' show Simulation, debugStateOf;
import 'package:evolution_inc/sim/state/run_state.dart';
import 'package:evolution_inc/ui/era_words.dart';
import 'package:evolution_inc/ui/names.dart';
import 'package:evolution_inc/ui/play/gene_pane.dart';
import 'package:evolution_inc/ui/play/log_tab.dart';
import 'package:evolution_inc/ui/play/region_panel.dart';
import 'package:evolution_inc/ui/widgets/species_bits.dart';
import 'package:flutter/material.dart' hide Simulation;
import 'package:flutter_test/flutter_test.dart';

import 'screen_harness.dart';
import 'test_app.dart';

const inSentence = {
  'long_winter': ('the Long Winter', 'el Largo Invierno'),
  'warm_pulse': ('the Warm Pulse', 'el Pulso Cálido'),
  'land_bridge': ('the Land Bridge', 'el Puente de Tierra'),
  'great_flood': ('the Great Flood', 'la Gran Crecida'),
  'drought': ('the Drought', 'la Sequía'),
  'mineral_bloom': ('the Mineral Bloom', 'la Floración Mineral'),
  'eruption': ('the Eruption', 'la Erupción'),
  'blight': ('the Blight', 'la Plaga'),
  'uplift': ('the Uplift', 'el Levantamiento'),
  'burning_hail': ('the Burning Hail', 'el Granizo Ardiente'),
};

/// Those that move a region's temperature or food while they last.
const movesADial = {'long_winter', 'warm_pulse', 'drought', 'mineral_bloom', 'eruption'};

void main() {
  const home = RegionId('brimming_basin'), flats = RegionId('glare_flats'); // the flats have room for more food

  /// A young era with [event] in [phase], in the flats or over the whole world.
  Snapshot during(EventDef event, EventPhase phase, {bool world = false}) {
    final sim = Simulation.newRun(testContent, const NewRunParams(origin: OriginId('water'), seed: 7))
      ..submit(const PlaceLife(home));
    debugStateOf(sim).events.add(EventInstance(
          id: 1,
          def: event,
          target: world ? const EventTargetRef.world() : const EventTargetRef.region(flats),
          startEpoch: phase == EventPhase.active ? 0 : 1,
          phase: phase,
        ));
    sim.submit(const DropGene(Traits.communication)); // rejected: only a new snapshot
    return sim.snapshot;
  }

  for (final (language, es) in [('en', false), ('es', true)]) {
    testWidgets('each event reads right in each sentence, in $language', (tester) async {
      Future<BuildContext> show(Widget screen) async {
        await pumpScreen(tester, Scaffold(body: screen), phone: (size: largePhone, insets: EdgeInsets.zero, language: language, textScale: 1));
        return tester.element(find.byType(Scaffold));
      }

      expect({for (final e in testContent.events) e.id.value}, inSentence.keys.toSet());
      for (final event in testContent.events) {
        final id = event.id.value;
        final the = es ? inSentence[id]!.$2 : inSentence[id]!.$1;
        final starting = the[0].toUpperCase() + the.substring(1);
        final cause = Cause(CauseKind.event, -40, id);

        final context = await show(CauseList(causes: [cause]));
        final names = Names(context), l10n = names.l10n;
        expect(find.text(starting), findsOneWidget, reason: '«Why?»');
        expect(find.bySemanticsLabel(RegExp('^$starting, ')), findsOneWidget);
        expect(logItem(context, PopulationChanged(home, SpeciesId.player, 80, 40, [cause])).detail, startsWith('$starting −'));
        const place = EventTargetRef.region(home);
        expect(
          logItem(context, EventStarted(1, event.id, place)).text,
          es ? 'Ha empezado $the en Cuenca Rebosante' : '$starting has begun in Brimming Basin',
        );
        expect(
          logItem(context, EventEnded(1, event.id, place)).text,
          es ? 'Terminó $the en Cuenca Rebosante' : '$starting is over in Brimming Basin',
        );
        expect(
          logItem(context, RegionLost(home, SpeciesId.player, [cause])).text,
          es ? 'Has dejado Cuenca Rebosante: $the.' : "You've left Brimming Basin: $the.",
        );
        expect(
          eraStory(context, era(tier: Tier.extinct, outcome: RunOutcome.extinct, end: 14, lastLoss: cause)),
          es
              ? 'Tu especie de Agua se extinguió en la época 14: $the acabó con su última población.'
              : 'Your Water species died out in epoch 14: $the took its last population.',
        );
        expect(
          eraStory(context, era(tier: Tier.civilization, outcome: RunOutcome.extinct, civ: 12, end: 14, lastLoss: cause)),
          endsWith(es ? 'Se extinguió en la época 14: $the acabó con su última población.' : 'It died out in epoch 14: $the took its last population.'),
        );
        expect(
          l10n.summaryHardestEpochCause('7', '40', names.causeInSentence(cause)),
          endsWith(es ? 'sobre todo por $the' : 'mostly $the'),
        );

        if (movesADial.contains(id)) {
          await show(RegionPanel(snapshot: during(event, EventPhase.active), region: flats, onRegion: (_) {}, onClose: () {}));
          expect(find.text(es ? 'Por $the' : 'Because of $the', skipOffstage: false), findsOneWidget, reason: id);
        }

        final warned = during(event, EventPhase.warned, world: true);
        final buyable = warned.genes.where((g) => g.devTicks != null).map((g) => g.id);
        for (final gene in {buyable.first, buyable.last}) {
          await show(GenePane(id: gene, snapshot: warned, pick: null, onClose: () {}));
          expect(
            find.text(es ? 'Listo antes de que empiece $the' : 'Ready before $the starts', skipOffstage: false),
            findsOneWidget,
            reason: '$id, $gene',
          );
        }
      }
    });
  }
}
