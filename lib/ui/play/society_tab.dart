// The World panel's Society tab (05 §5.12, 08 §6.7): keep the society together and see how far
// Civilization is. Every number comes from the snapshot's SocietyView.

import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../widgets/buttons.dart';
import '../widgets/side_panel.dart';

/// The cohesion terms worth a line: those that don't round to 0.00.
List<CohesionTerm> visibleTerms(SocietyView v) => [for (final t in v.cohesionTerms) if (t.value.abs() >= 0.005) t];

/// The largest negative cohesion term, when it is hunger or spread (the two
/// with a tip).
CohesionTermKind? largestLoss(SocietyView v) {
  CohesionTerm? worst;
  for (final t in visibleTerms(v)) {
    if (t.value < 0 && (worst == null || t.value < worst.value)) worst = t;
  }
  return worst?.kind;
}

/// Why knowledge doesn't grow: a dormant society, for its missing traits, not
/// for cohesion.
String knowledgeStopped(AppLocalizations l10n, SocietyView v) =>
    v.status == SocietyStatus.dormant ? l10n.societyKnowledgeNoTraits : l10n.societyKnowledgeStopped;

final class SocietyTab extends StatelessWidget {
  const SocietyTab({super.key, required this.snapshot, required this.onSeeStage});

  final Snapshot snapshot;

  /// Before there is a society: to what it needs.
  final VoidCallback onSeeStage;

  @override
  Widget build(BuildContext context) => ListView(
        padding: SidePanel.contentPadding(context),
        children: switch (snapshot.society) {
          final view? => [_Society(snapshot: snapshot, view: view)],
          null => [
              Text(context.l10n.societyNotYet('${context.services.content.balance.socInt}'), style: AppType.body.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: AppSpace.l),
              SecondaryButton(label: context.l10n.societySeeStage, onPressed: onSeeStage),
            ],
        },
      );
}

final class _Society extends StatelessWidget {
  const _Society({required this.snapshot, required this.view});

  final Snapshot snapshot;
  final SocietyView view;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final f = Names(context).formats;
    final v = view;
    final low = v.cohesion < v.cohesionNeeded;
    final status = switch (v.status) {
      SocietyStatus.unstable => l10n.societyStatusFalling,
      SocietyStatus.dormant => l10n.societyStatusForming,
      SocietyStatus.active || SocietyStatus.civilized => l10n.societyStatusHolding,
    };
    String term(CohesionTerm t) => switch (t.kind) {
          CohesionTermKind.base => l10n.cohesionTermBase,
          CohesionTermKind.cooperation => l10n.cohesionTermCooperation,
          CohesionTermKind.communication => l10n.cohesionTermCommunication,
          CohesionTermKind.hunger => l10n.cohesionTermHunger,
          CohesionTermKind.spread => l10n.cohesionTermSpread('${t.regions ?? 0}'),
        };
    final rate = v.knowledgePerTick / context.services.content.balance.tickSeconds;
    final loss = largestLoss(v);
    final civEpoch = civilizationEpoch(snapshot);
    return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  GameIconView(GameIcon.society, color: low ? AppColors.warning : AppColors.accent),
                  const SizedBox(width: AppSpace.m),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(status, style: AppType.headline.copyWith(color: low ? AppColors.warning : AppColors.textPrimary)),
                    ),
                  ),
                ],
              ),
              if (v.status == SocietyStatus.civilized && civEpoch != null)
                Text(l10n.stageCivSince('$civEpoch'), style: AppType.body.copyWith(color: AppColors.accent)),
              const SizedBox(height: AppSpace.m),
              Text(l10n.societyCohesion(f.twoDecimals(v.cohesion), f.twoDecimals(v.cohesionNeeded)), style: AppType.bodyStrong),
              const SizedBox(height: AppSpace.xs),
              _Bar(value: v.cohesion, mark: v.cohesionNeeded, color: low ? AppColors.warning : AppColors.accent),
              const SizedBox(height: AppSpace.m),
              for (final t in visibleTerms(v))
                Padding(
                  padding: const EdgeInsets.only(bottom: 2),
                  child: Row(
                    children: [
                      Expanded(child: Text(term(t), style: AppType.body)),
                      Text(
                        '${t.value >= 0 ? '+' : '−'}${f.twoDecimals(t.value.abs())}',
                        style: AppType.numberSmall.copyWith(
                          color: t.value > 0 ? AppColors.accent : (t.value < 0 ? AppColors.danger : AppColors.textSecondary),
                        ),
                      ),
                    ],
                  ),
                ),
              if (f.twoDecimals(v.cohesionTarget) case final target when target != f.twoDecimals(v.cohesion))
                Text(l10n.societyCohesionMoving(target), style: AppType.caption.copyWith(color: AppColors.textSecondary)),
              const SizedBox(height: AppSpace.sectionGap),
              Text(l10n.societyKnowledge, style: AppType.bodyStrong),
              const SizedBox(height: AppSpace.xs),
              _Bar(value: v.knowledge / v.knowledgeMax, color: AppColors.textPrimary),
              const SizedBox(height: AppSpace.xs),
              if (v.status != SocietyStatus.civilized)
                Text(
                  rate > 0
                      ? l10n.societyKnowledgeRate(f.oneDecimal(rate))
                      : knowledgeStopped(l10n, v),
                  style: AppType.caption.copyWith(color: rate > 0 ? AppColors.textSecondary : AppColors.warning),
                ),
              if (loss == CohesionTermKind.hunger || loss == CohesionTermKind.spread) ...[
                const SizedBox(height: AppSpace.l),
                Text(
                  loss == CohesionTermKind.hunger ? l10n.societyTipHunger : l10n.societyTipSpread,
                  style: AppType.body.copyWith(color: AppColors.textSecondary),
                ),
              ],
            ],
          );
  }
}

/// The epoch in which the species became a civilization.
int? civilizationEpoch(Snapshot s) => s.log
    .map((l) => l.event)
    .whereType<CivilizationReached>()
    .map((e) => e.tick ~/ s.ticksPerEpoch + 1)
    .firstOrNull;

final class _Bar extends StatelessWidget {
  const _Bar({required this.value, required this.color, this.mark});

  final double value;
  final Color color;
  final double? mark;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 10,
        child: LayoutBuilder(
          builder: (context, c) => Stack(
            clipBehavior: Clip.none,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.bar),
                child: LinearProgressIndicator(value: value.clamp(0, 1), minHeight: 6, backgroundColor: AppColors.barTrack, color: color),
              ),
              if (mark != null)
                Positioned(
                  left: c.maxWidth * mark! - 1,
                  top: -2,
                  child: Container(width: 2, height: 10, color: AppColors.textPrimary),
                ),
            ],
          ),
        ),
      );
}
