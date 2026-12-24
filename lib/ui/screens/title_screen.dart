// Title (08 §6.1): over the world's map, a column with the wordmark, the
// tagline, the saved era with Continue, New era, Best eras and Settings.

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../app/run_store.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_card.dart';
import '../widgets/first_line_icon.dart';
import '../widgets/game_frame.dart';
import '../widgets/scroll_fade.dart';
import '../widgets/title_tile.dart';

final class TitleScreen extends StatelessWidget {
  const TitleScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final frame = GameFrame.of(context);
    final backdrop = context.services.backdropBuilder;
    return Scaffold(
      body: Stack(
        children: [
          if (backdrop != null) Positioned.fill(child: backdrop(context, frame.cover())),
          Positioned.fill(child: DecoratedBox(decoration: BoxDecoration(gradient: _shade))),
          Positioned(
            left: frame.inset > 0 ? frame.inset + AppSpace.s : _left,
            top: 0,
            bottom: 0,
            width: frame.wide ? AppSize.titleColumnWidthWide : AppSize.titleColumnWidth,
            child: ValueListenableBuilder<SavedRun?>(
              valueListenable: context.services.runs.saved,
              builder: (context, saved, _) => _Column(saved: saved),
            ),
          ),
        ],
      ),
    );
  }

  static const _left = 20.0;

  /// The canvas over the map, solid behind the column.
  static final _shade = LinearGradient(
    colors: [for (final a in [1.0, 0.96, 0.25, 0.15]) AppColors.canvas.withValues(alpha: a)],
    stops: const [0, 0.38, 0.68, 1],
  );
}

/// Centered while it fits; scrolls, wordmark first, when it doesn't.
final class _Column extends StatelessWidget {
  const _Column({required this.saved});

  /// Null until the slot is read, a moment after the app opens.
  final SavedRun? saved;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final saved = this.saved;
    final newEra = l10n.titleNewRun;
    // It has to know whether it replaces an era.
    final start = saved == null ? null : () => _newEra(context);
    return SafeArea(
      left: false,
      right: false,
      child: ScrollFade(
        child: LayoutBuilder(
          builder: (context, box) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: box.maxHeight),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpace.m),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(onLongPress: kDebugMode ? () => _debugPreview(context) : null, child: const Wordmark()),
                    Text(l10n.titleTagline, style: AppType.body.copyWith(color: AppColors.textSecondary)),
                    const SizedBox(height: AppSpace.m),
                    ...switch (saved) {
                      ReadySave() => [
                          SaveCard(save: saved),
                          const SizedBox(height: AppSpace.s),
                          PrimaryButton(label: l10n.titleContinue, onPressed: () => _continue(context)),
                          const SizedBox(height: AppSpace.s),
                          SecondaryButton(label: newEra, onPressed: start),
                        ],
                      UnreadableSave() => [_SaveProblem(l10n.titleSaveError), PrimaryButton(label: newEra, onPressed: start)],
                      IncompatibleSave(:final counts) => [
                          _SaveProblem(counts ? l10n.titleSaveIncompatible : l10n.titleSaveIncompatibleShort),
                          PrimaryButton(label: newEra, onPressed: start),
                        ],
                      NoSave() || null => [PrimaryButton(label: newEra, onPressed: start)],
                    },
                    const SizedBox(height: AppSpace.s),
                    TitleTiles(
                      tiles: [
                        ListenableBuilder(
                          listenable: context.services.notebook,
                          builder: (context, _) => TitleTile(
                            icon: GameIcon.notebook,
                            label: l10n.titleNotebook,
                            isNew: context.services.notebook.hasNew,
                            semanticsLabel: l10n.a11yNotebook('${context.services.notebook.hasNew}'),
                            onPressed: () => Routes.notebook(context),
                          ),
                        ),
                        TitleTile(icon: GameIcon.leaderboard, label: l10n.titleLeaderboard, onPressed: () => Routes.leaderboard(context)),
                        TitleTile(icon: GameIcon.settings, label: l10n.titleSettings, onPressed: () => Routes.settings(context)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Why there is no era to continue, in its card's place.
final class _SaveProblem extends StatelessWidget {
  const _SaveProblem(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.m),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const FirstLineIcon(GameIcon.warning, style: AppType.body, color: AppColors.warning, size: 20),
            const SizedBox(width: AppSpace.s),
            Expanded(child: Text(text, style: AppType.body.copyWith(color: AppColors.warning))),
          ],
        ),
      );
}

/// Continue: the saved run, paused (UX-14).
void _continue(BuildContext context) {
  context.readServices
    ..map.reset() // whatever a placement left behind lit
    ..runs.resumeSaved();
  Routes.game(context);
}

/// New era: a saved run ends and is scored first, after asking
/// (`dialog.replaceSave`), and asking again when it couldn't.
Future<void> _newEra(BuildContext context) async {
  final runs = context.readServices.runs;
  for (var failed = false; runs.saved.value is ReadySave; failed = true) {
    if (!await confirmReplaceSave(context, failed: failed)) return;
    await runs.replaceSaved();
    if (!context.mounted) return;
  }
  await Routes.newRun(context);
}

/// [failed]: the last try left the saved era as it was.
Future<bool> confirmReplaceSave(BuildContext context, {bool failed = false}) async {
  final l10n = context.l10n;
  final yes = await showConfirmCard(
    context,
    title: l10n.dialogReplaceSaveTitle,
    body: failed ? l10n.dialogReplaceSaveFailed : l10n.dialogReplaceSaveBody,
    keep: l10n.dialogReplaceSaveCancel,
    confirm: failed ? l10n.saveFailedRetry : l10n.dialogReplaceSaveConfirm,
  );
  return yes ?? false;
}

/// The saved era (08 §6.1): its origin's glyph and «Saved era · Fire ·
/// Epoch 12 of 24 · Complex life», read as one element.
final class SaveCard extends StatelessWidget {
  const SaveCard({super.key, required this.save});

  final ReadySave save;

  @override
  Widget build(BuildContext context) {
    final names = Names(context);
    final s = save.snapshot;
    final text = context.l10n
        .titleSaveCard(
          names.origin(save.origin),
          '${(s.epoch + 1).clamp(1, s.epochsPerEra)}',
          '${s.epochsPerEra}',
          names.formats.stage(s.stage),
        )
        .replaceAll(' ·', '\u00a0·'); // no line starts with the dot
    return Semantics(
      label: spoken(text),
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(AppSpace.m),
        decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
        child: Row(
          children: [
            if (iconForId(save.origin.value) case final icon?) ...[
              GameIconView(icon, color: AppColors.accent, size: 28),
              const SizedBox(width: AppSpace.m),
            ],
            Expanded(
              child: Text(text, style: AppType.label.copyWith(color: AppColors.textPrimary)),
            ),
          ],
        ),
      ),
    );
  }
}

/// Debug builds only: a sample run 15 epochs in that took the society path,
/// to look at a lived-in game without playing up to it.
void _debugPreview(BuildContext context) {
  final s = context.readServices;
  final c = s.controller..newRun(const OriginId('water'), s.settings.value.lastDifficulty, seed: 7);
  s.achievements.stop(); // A sample run earns nothing.
  c.submit(const PlaceLife(RegionId('brimming_basin')));
  // Cold resistance first, so the Long Winter doesn't end the sample.
  const path = ['frost_lattice', 'ice_mantle', 'spark_nodes', 'kin_bonds', 'signal_glow', 'echo_loops', 'thought_web'];
  final ticks = 15 * s.content.balance.ticksPerEpoch;
  for (var t = 0; t < ticks; t += 10) {
    for (final g in path) {
      if (c.snapshot.value!.genes.firstWhere((v) => v.id == GeneId(g)).affordable) {
        c.submit(BuyGene(GeneId(g)));
        break; // one at a time
      }
    }
    c.advance(10);
  }
  Routes.game(context);
}

/// «Evolution Inc.» with the dot in accent teal (06 §1).
final class Wordmark extends StatelessWidget {
  const Wordmark({super.key});

  @override
  Widget build(BuildContext context) => Semantics(
    header: true,
    label: 'Evolution Inc.',
    child: ExcludeSemantics(
      child: Text.rich(
        const TextSpan(
          children: [
            TextSpan(text: 'Evolution Inc'),
            TextSpan(
              text: '.',
              style: TextStyle(color: AppColors.accent),
            ),
          ],
        ),
        style: AppType.display.copyWith(color: AppColors.textPrimary),
      ),
    ),
  );
}
