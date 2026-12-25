// Cards (05 §5.9, §5.10, 08 §6.8, OI-01): beside the map, pointing at the
// lands they are about; warning, rival and offer. Civilization's is centered.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../haptics.dart';
import '../sounds.dart';
import '../widgets/buttons.dart';
import '../widgets/direction_mark.dart';
import '../widgets/pointing_card.dart';
import '../widgets/species_bits.dart';
import 'gene_bits.dart';
import 'gene_texts.dart';

/// What the reader hears first: the card's title and the lands it is about.
String _label(String title, List<String> places) => places.isEmpty ? title : '$title. ${places.join(', ')}';

/// A card that closes by itself when what it tells no longer [stands]; the
/// news tell how it went (05 §5.9, §5.10).
final class _WhileItStands extends StatelessWidget {
  const _WhileItStands({required this.stands, required this.builder});

  final bool Function(Snapshot) stands;
  final Widget Function(BuildContext, Snapshot?) builder;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<Snapshot?>(
        valueListenable: context.services.controller.snapshot,
        builder: (context, snap, _) {
          if (snap == null || !stands(snap)) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
            });
          }
          return builder(context, snap);
        },
      );
}

/// «Next epoch», then what comes, by its [mark] and [name].
final class _NextEpochHeader extends StatelessWidget {
  const _NextEpochHeader({required this.mark, required this.name});

  final Widget mark;
  final String name;

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const GameIconView(GameIcon.timer, color: AppColors.warning, size: 14),
              const SizedBox(width: AppSpace.s - 2),
              Expanded(child: Text(context.l10n.warningTitle, style: AppType.label.copyWith(color: AppColors.warning))),
            ],
          ),
          const SizedBox(height: AppSpace.xs),
          Row(
            children: [
              mark,
              const SizedBox(width: AppSpace.m),
              Expanded(child: Semantics(header: true, child: Text(name, style: AppType.title))),
            ],
          ),
        ],
      );
}

enum WarningChoice { genes, ok }

/// A warned world-wide or route event. [places]: the lands it names.
/// [tip]: the tutorial's beat on the first global warning (05 §7). [genes]:
/// whether a gene answers it, to go and see.
Future<WarningChoice?> showWarningCard(
  BuildContext context,
  EventDef event, {
  required bool Function(Snapshot) stands,
  List<String> places = const [],
  String? tip,
  required bool genes,
}) =>
    showGameCard<WarningChoice>(
      context,
      builder: (context) => _WhileItStands(stands: stands, builder: (context, _) {
        final l10n = context.l10n;
        return PointingCard(
          label: _label('${l10n.warningTitle}: ${context.tr(event.name)}', places),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NextEpochHeader(
                mark: GameIconView(iconForId(event.id.value) ?? GameIcon.timer, color: AppColors.warning, size: 28),
                name: context.tr(event.name),
              ),
              const SizedBox(height: AppSpace.s),
              Text(context.tr(event.warningText ?? event.description), style: AppType.body),
              if (tip != null) ...[
                const SizedBox(height: AppSpace.m),
                Container(
                  padding: const EdgeInsets.all(AppSpace.s),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(AppRadius.card),
                    border: Border.all(color: AppColors.accent),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Padding(
                        padding: EdgeInsets.only(top: 2),
                        child: GameIconView(GameIcon.genes, color: AppColors.accent, size: 14),
                      ),
                      const SizedBox(width: AppSpace.s - 2),
                      Expanded(child: Text(tip, style: AppType.label.copyWith(color: AppColors.textPrimary))),
                    ],
                  ),
                ),
              ],
            ],
          ),
          actions: _WarningActions(genes: genes),
        );
      }),
    );

/// «Got it», and «See genes» while a gene answers what comes.
final class _WarningActions extends StatelessWidget {
  const _WarningActions({required this.genes});

  final bool genes;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final ok = PrimaryButton(label: l10n.warningOk, onPressed: () => Navigator.of(context).pop(WarningChoice.ok));
    if (!genes) return ok;
    return ButtonPair(
      left: SecondaryButton(
        label: l10n.warningGenes,
        sound: SoundCue.open,
        onPressed: () => Navigator.of(context).pop(WarningChoice.genes),
      ),
      right: ok,
    );
  }
}

/// A rival arriving next epoch. [genes]: whether a gene keeps it off.
Future<WarningChoice?> showRivalCard(
  BuildContext context,
  RivalDef rival, {
  required bool Function(Snapshot) stands,
  required bool genes,
}) =>
    showGameCard<WarningChoice>(
      context,
      builder: (context) => _WhileItStands(stands: stands, builder: (context, _) {
        final l10n = context.l10n;
        return PointingCard(
          label: _label('${l10n.warningRival} ${context.tr(rival.name)}', const []),
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _NextEpochHeader(mark: SpeciesMark(species: SpeciesId(rival.id.value), size: 24), name: context.tr(rival.name)),
              const SizedBox(height: AppSpace.s),
              Text(l10n.warningRival, style: AppType.bodyStrong),
              const SizedBox(height: AppSpace.xs),
              Text(context.tr(rival.description), style: AppType.body),
            ],
          ),
          actions: _WarningActions(genes: genes),
        );
      }),
    );

enum CivChoice { keepGoing, endNow }

/// Civilization (OI-01): keep going or end the era now.
Future<CivChoice?> showCivilizationCard(BuildContext context, {List<String> places = const []}) => showGameCard<CivChoice>(
      context,
      builder: (context) {
        final l10n = context.l10n;
        return PointingCard.centered(
          label: _label(l10n.civTitle, places),
          width: AppSize.centeredCardWidth,
          highlighted: true,
          needsAnswer: true,
          body: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Center(child: GameIconView(GameIcon.achFirstCivilization, color: AppColors.accent, size: 48)),
              const SizedBox(height: AppSpace.s),
              Semantics(header: true, child: Text(l10n.civTitle, textAlign: TextAlign.center, style: AppType.display)),
              const SizedBox(height: AppSpace.s),
              Text(l10n.civBody, textAlign: TextAlign.center, style: AppType.body),
            ],
          ),
          actions: ButtonPair(
            left: SecondaryButton(label: l10n.civEndNow, sound: null, onPressed: () => Navigator.of(context).pop(CivChoice.endNow)),
            right: PrimaryButton(label: l10n.civKeepGoing, onPressed: () => Navigator.of(context).pop(CivChoice.keepGoing)),
          ),
        );
      },
    );

/// The free mutation on offer (05 §5.9). It follows the snapshot: the timer
/// runs while the game runs, and the card closes if the offer ends.
Future<void> showOfferCard(BuildContext context, {List<String> places = const []}) => showGameCard<void>(
      context,
      builder: (context) => _WhileItStands(
        stands: (s) => s.offer != null,
        builder: (context, snap) => switch (snap?.offer) {
          final offer? => _OfferCard(snapshot: snap!, offer: offer, places: places),
          null => const SizedBox.shrink(),
        },
      ),
    );

final class _OfferCard extends StatelessWidget {
  const _OfferCard({required this.snapshot, required this.offer, required this.places});

  final Snapshot snapshot;
  final OfferView offer;
  final List<String> places;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final s = context.services;
    final texts = GeneTexts(context);
    final gene = s.content.geneById[offer.gene]!;
    final drawback = s.content.balance.offerDrawbacks.firstWhere((d) => d.id == offer.drawback);
    final view = snapshot.genes.firstWhere((g) => g.id == offer.gene);
    final p = offer.preview;
    final total = s.content.balance.offerTtlTicks;
    void answer(bool accept) {
      s.controller.submit(AnswerOffer(accept: accept));
      if (!accept) haptic(context, Haptic.light);
      if (Navigator.of(context).canPop()) Navigator.of(context).pop();
    }

    final reason = offer.acceptable
        ? null
        : texts.blocked(gene, GeneView(
            id: view.id,
            display: view.display,
            eligible: view.eligible,
            affordable: view.affordable,
            blockedBy: offer.blockedBy,
            cost: view.cost,
            progress: view.progress,
            ticksLeft: view.ticksLeft,
            devTicks: view.devTicks,
            preview: view.preview,
          ), snapshot);
    final secondary = AppType.label.copyWith(color: AppColors.textSecondary);
    final left = texts.epochs(offer.ticksLeft, snapshot);
    return PointingCard(
      needsAnswer: true,
      label: _label('${l10n.offerTitle}: ${context.tr(gene.name)}', places),
      // The time left is always in sight, however long the text below.
      header: Row(
        children: [
          const GameIconView(GameIcon.spiral, color: AppColors.accent, size: 14),
          const SizedBox(width: AppSpace.s - 2),
          Expanded(child: Text(l10n.offerTitle, style: AppType.label.copyWith(color: AppColors.accent))),
          const SizedBox(width: AppSpace.s),
          Semantics(
            label: l10n.offerExpires(left),
            excludeSemantics: true,
            child: Row(
              children: [
                SizedBox.square(
                  dimension: 14,
                  child: CircularProgressIndicator(
                    value: (offer.ticksLeft / total).clamp(0, 1),
                    strokeWidth: 2,
                    color: AppColors.warning,
                    backgroundColor: AppColors.barTrack,
                  ),
                ),
                const SizedBox(width: AppSpace.xs),
                Text(left, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(header: true, child: Text(context.tr(gene.name), style: AppType.headline)),
          if (reason != null)
            Text(l10n.offerBlocked(reason), style: AppType.label.copyWith(color: AppColors.warning))
          else
            EffectList(gene: gene, society: offer.society, style: AppType.label, main: true),
          const SizedBox(height: AppSpace.xs),
          // Always read whole before Accept (08 §6.8).
          Text(l10n.offerDrawback, style: secondary),
          Text.rich(
            TextSpan(
              style: AppType.label.copyWith(color: AppColors.textPrimary),
              children: [
                directionMark(good: false),
                TextSpan(text: context.tr(drawback.name), style: const TextStyle(fontWeight: FontWeight.w600)),
                TextSpan(text: ' · ${context.tr(drawback.description)}'),
              ],
            ),
          ),
          if (reason == null) ...[
            if (p != null) ...[const SizedBox(height: AppSpace.xs), FitPreview(preview: p)],
            SocietyLine(effect: offer.society),
            const SizedBox(height: AppSpace.xs),
            EffectList(gene: gene, society: offer.society, style: AppType.label, main: false),
          ],
        ],
      ),
      actions: reason != null
          ? PrimaryButton(label: l10n.offerDismiss, onPressed: () => answer(false))
          : ButtonPair(
              left: SecondaryButton(label: l10n.offerDecline, onPressed: () => answer(false)),
              right: PrimaryButton(label: l10n.offerAccept, sound: null, onPressed: () => answer(true)),
            ),
    );
  }
}
