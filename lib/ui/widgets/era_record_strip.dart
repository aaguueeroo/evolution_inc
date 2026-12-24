// EraRecordStrip (08 §6.10): the game's era line grown into the record of an
// era: one cell per epoch, and over them its stages, world-wide events, rival
// arrivals and extinction. Read aloud as one list.

import 'package:flutter/material.dart';

import '../../app/best_eras.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import 'species_bits.dart';

final class EraRecordStrip extends StatelessWidget {
  const EraRecordStrip({super.key, required this.record, this.replayed = 1});

  final EraRecord record;

  /// How much of the era has been told, 0 to 1.
  final double replayed;

  static const _mark = 16.0;
  static const _cell = 8.0;
  static const height = 32.0;

  /// When an epoch has more than one.
  static const _priority = [EraMarkerKind.extinct, EraMarkerKind.stage, EraMarkerKind.climate, EraMarkerKind.rival];

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final names = Names(context);
    final content = context.services.content;
    final colors = Theme.of(context).extension<GameColors>()!;
    final epochs = content.balance.epochsPerEra;
    final end = record.endEpoch ?? record.epochsSurvived;
    final extinct = record.outcome == RunOutcome.extinct;
    final told = replayed * end;

    final shown = <int, EraMarker>{};
    for (final kind in _priority.reversed) {
      for (final m in record.markers.where((m) => m.kind == kind)) {
        shown[m.epoch] = m;
      }
    }
    final climate = <int, Color>{};
    for (final m in record.markers.where((m) => m.kind == EraMarkerKind.climate)) {
      final event = content.eventById[EventId(m.ref!)];
      final change = event?.effects.whereType<GlobalClimateEffect>().firstOrNull?.delta;
      if (change == null) continue;
      for (var e = m.epoch; e < m.epoch + event!.durationEpochs; e++) {
        climate[e] = colors.temperature(change.sign);
      }
    }
    Color color(int e) => switch (e) {
          _ when extinct && e == end => AppColors.danger,
          _ => climate[e] ?? AppColors.accent.withValues(alpha: 0.75),
        };
    String what(EraMarker m) => switch (m.kind) {
          EraMarkerKind.stage => names.formats.stage(Stage.fromId(m.ref!)),
          EraMarkerKind.climate => names.event(EventId(m.ref!)),
          EraMarkerKind.rival => l10n.summaryMarkerArrival(names.rival(RivalId(m.ref!))),
          EraMarkerKind.extinct => l10n.summaryMarkerExtinct,
        };

    return Semantics(
      container: true,
      label: l10n.a11ySummaryTimeline([for (final m in record.markers) l10n.a11ySummaryMarker(what(m), '${m.epoch}')].join('; ')),
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            for (var e = 1; e <= epochs; e++)
              Expanded(
                child: Column(
                  children: [
                    SizedBox(
                      height: _mark,
                      child: OverflowBox(
                        maxWidth: _mark,
                        child: AnimatedScale(
                          scale: told >= e || replayed == 1 ? 1 : 0,
                          duration: replayed == 1 ? Duration.zero : AppMotion.fast,
                          child: Center(child: _markOf(shown[e])),
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpace.xs),
                    Container(
                      height: _cell,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      clipBehavior: Clip.antiAlias,
                      decoration: BoxDecoration(
                        color: AppColors.surfaceRaised,
                        borderRadius: BorderRadius.circular(AppRadius.bar),
                      ),
                      alignment: Alignment.centerLeft,
                      child: FractionallySizedBox(
                        widthFactor: (told - (e - 1)).clamp(0.0, 1.0),
                        heightFactor: 1,
                        child: ColoredBox(color: color(e)),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  static Widget? _markOf(EraMarker? m) => switch (m) {
        null => null,
        EraMarker(kind: EraMarkerKind.extinct) => const GameIconView(GameIcon.close, color: AppColors.danger, size: _mark),
        EraMarker(kind: EraMarkerKind.stage, :final ref) => switch (Stage.fromId(ref!)) {
            Stage.society => const GameIconView(GameIcon.society, color: AppColors.textPrimary, size: _mark),
            Stage.civilization => const GameIconView(GameIcon.stage, color: AppColors.accent, size: _mark),
            _ => const GameIconView(GameIcon.stage, color: AppColors.textPrimary, size: _mark),
          },
        EraMarker(kind: EraMarkerKind.climate, :final ref) => switch (iconForId(ref!)) {
            final icon? => GameIconView(icon, color: AppColors.textPrimary, size: _mark),
            null => null,
          },
        EraMarker(kind: EraMarkerKind.rival, :final ref) => SpeciesMark(species: SpeciesId(ref!), size: _mark * 0.75),
      };
}
