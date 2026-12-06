// Cards (05 §5.9, §5.10, OI-01): modal cards in the lower half over a 60%
// scrim, buttons at the bottom; warning, offer and Civilization.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/buttons.dart';
import '../widgets/species_bits.dart';
import 'gene_texts.dart';

/// AppCard (06 §8): surface, card radius, 24 padding, buttons stacked at the
/// bottom.
Future<T?> showAppCard<T>(BuildContext context, {required WidgetBuilder builder, bool dismissible = false}) =>
    showGeneralDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierLabel: context.l10n.a11yClose,
      barrierColor: AppColors.scrim,
      transitionDuration: context.reduceMotion ? AppMotion.fast : AppMotion.medium,
      transitionBuilder: (context, a, _, child) => context.reduceMotion
          ? FadeTransition(opacity: a, child: child)
          : SlideTransition(
              position: Tween(begin: const Offset(0, 0.1), end: Offset.zero).animate(CurvedAnimation(parent: a, curve: AppMotion.mediumCurve)),
              child: FadeTransition(opacity: a, child: child),
            ),
      pageBuilder: (context, _, _) => SafeArea(
        child: Align(
          alignment: const Alignment(0, 0.6),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: AppSize.maxContentWidth, maxHeight: MediaQuery.sizeOf(context).height * 0.8),
              child: Material(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.card),
                elevation: 0,
                child: Container(
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: AppElevation.shadow),
                  padding: const EdgeInsets.all(AppSpace.xl),
                  child: SingleChildScrollView(child: builder(context)),
                ),
              ),
            ),
          ),
        ),
      ),
    );

enum WarningChoice { genes, ok }

/// A warned world-wide or route event (05 §5.10).
/// [tip]: the tutorial's beat on the first global warning (05 §7).
Future<WarningChoice?> showWarningCard(BuildContext context, EventDef event, {String? tip}) => showAppCard<WarningChoice>(
      context,
      builder: (context) {
        final l10n = context.l10n;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                GameIconView(iconForId(event.id.value) ?? GameIcon.timer, color: AppColors.warning, size: 32),
                const SizedBox(width: AppSpace.m),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(l10n.warningTitle, style: AppType.label.copyWith(color: AppColors.warning)),
                      Semantics(header: true, child: Text(context.tr(event.name), style: AppType.title)),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpace.m),
            Text(context.tr(event.warningText ?? event.description), style: AppType.body),
            if (tip != null) ...[
              const SizedBox(height: AppSpace.m),
              Container(
                padding: const EdgeInsets.all(AppSpace.m),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.card),
                  border: Border.all(color: AppColors.accent),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const GameIconView(GameIcon.genes, color: AppColors.accent, size: 20),
                    const SizedBox(width: AppSpace.s),
                    Expanded(child: Text(tip, style: AppType.body.copyWith(color: AppColors.textPrimary))),
                  ],
                ),
              ),
            ],
            const SizedBox(height: AppSpace.xl),
            PrimaryButton(label: l10n.warningOk, onPressed: () => Navigator.of(context).pop(WarningChoice.ok)),
            const SizedBox(height: AppSpace.s),
            SecondaryButton(label: l10n.warningGenes, onPressed: () => Navigator.of(context).pop(WarningChoice.genes)),
          ],
        );
      },
    );

/// A rival arriving next epoch (05 §5.10).
Future<void> showRivalCard(BuildContext context, RivalDef rival) => showAppCard<void>(
      context,
      builder: (context) {
        final l10n = context.l10n;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                SpeciesMark(species: SpeciesId(rival.id.value), size: 32),
                const SizedBox(width: AppSpace.m),
                Expanded(child: Semantics(header: true, child: Text(context.tr(rival.name), style: AppType.title))),
              ],
            ),
            const SizedBox(height: AppSpace.s),
            Text(l10n.warningRival, style: AppType.bodyStrong.copyWith(color: AppColors.warning)),
            const SizedBox(height: AppSpace.s),
            Text(context.tr(rival.description), style: AppType.body),
            const SizedBox(height: AppSpace.xl),
            PrimaryButton(label: l10n.warningOk, onPressed: () => Navigator.of(context).pop()),
          ],
        );
      },
    );

enum CivChoice { keepGoing, endNow }

/// Civilization (OI-01): keep going or end the era now.
Future<CivChoice?> showCivilizationCard(BuildContext context) => showAppCard<CivChoice>(
      context,
      builder: (context) {
        final l10n = context.l10n;
        return Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Center(child: GameIconView(GameIcon.society, color: AppColors.accent, size: 48)),
            const SizedBox(height: AppSpace.m),
            Semantics(header: true, child: Text(l10n.civTitle, textAlign: TextAlign.center, style: AppType.display)),
            const SizedBox(height: AppSpace.m),
            Text(l10n.civBody, textAlign: TextAlign.center, style: AppType.body),
            const SizedBox(height: AppSpace.xl),
            PrimaryButton(label: l10n.civKeepGoing, onPressed: () => Navigator.of(context).pop(CivChoice.keepGoing)),
            const SizedBox(height: AppSpace.s),
            SecondaryButton(label: l10n.civEndNow, onPressed: () => Navigator.of(context).pop(CivChoice.endNow)),
          ],
        );
      },
    );

/// The free mutation on offer (05 §5.9). It follows the snapshot: the timer
/// runs while the game runs, and the card closes if the offer ends.
Future<void> showOfferCard(BuildContext context) => showAppCard<void>(
      context,
      builder: (context) => ValueListenableBuilder<Snapshot?>(
        valueListenable: context.services.controller.snapshot,
        builder: (context, snap, _) {
          final offer = snap?.offer;
          if (snap == null || offer == null) {
            // Expired or withdrawn: the banner tells why (05 §5.9).
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (context.mounted && ModalRoute.of(context)?.isCurrent == true) Navigator.of(context).pop();
            });
            return const SizedBox.shrink();
          }
          return _OfferBody(snapshot: snap, offer: offer);
        },
      ),
    );

final class _OfferBody extends StatelessWidget {
  const _OfferBody({required this.snapshot, required this.offer});

  final Snapshot snapshot;
  final OfferView offer;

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
          ), snapshot, short: false) ?? (offer.blockedBy == RejectionReason.alreadyHas ? l10n.geneOwned : null);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const GameIconView(GameIcon.spiral, color: AppColors.accent, size: 28),
            const SizedBox(width: AppSpace.m),
            Expanded(child: Semantics(header: true, child: Text(l10n.offerTitle, style: AppType.title))),
          ],
        ),
        const SizedBox(height: AppSpace.m),
        Text(context.tr(gene.name), style: AppType.headline),
        const SizedBox(height: AppSpace.xs),
        if (reason != null)
          Text(l10n.offerBlocked(reason), style: AppType.body.copyWith(color: AppColors.warning))
        else ...[
          for (final line in texts.effects(gene)) Text(line, style: AppType.bodyStrong),
          if (p != null) ...[
            const SizedBox(height: AppSpace.xs),
            Text(
              l10n.genePreview('${p.helped}', '${p.unchanged}', '${p.hurt}'),
              style: AppType.body.copyWith(color: p.hurt > 0 ? AppColors.warning : AppColors.accent),
            ),
          ],
        ],
        const SizedBox(height: AppSpace.m),
        Text(l10n.offerDrawback, style: AppType.label.copyWith(color: AppColors.textSecondary)),
        Text(context.tr(drawback.name), style: AppType.bodyStrong.copyWith(color: AppColors.danger)),
        Text(context.tr(drawback.description), style: AppType.body),
        const SizedBox(height: AppSpace.m),
        Row(
          children: [
            SizedBox.square(
              dimension: 18,
              child: CircularProgressIndicator(
                value: (offer.ticksLeft / total).clamp(0, 1),
                strokeWidth: 2,
                color: AppColors.warning,
                backgroundColor: AppColors.surfaceRaised,
              ),
            ),
            const SizedBox(width: AppSpace.s),
            Text(l10n.offerExpires(texts.epochs(offer.ticksLeft, snapshot)), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
          ],
        ),
        const SizedBox(height: AppSpace.xl),
        if (reason != null)
          PrimaryButton(label: l10n.offerDismiss, onPressed: () => answer(false))
        else ...[
          PrimaryButton(label: l10n.offerAccept, onPressed: () => answer(true)),
          const SizedBox(height: AppSpace.s),
          SecondaryButton(label: l10n.offerDecline, onPressed: () => answer(false)),
        ],
      ],
    );
  }
}
