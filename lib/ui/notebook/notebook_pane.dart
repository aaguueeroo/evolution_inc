// The notebook's reading pane (08 §6.15): the entry picked on the page.
// Nothing here is spent or chosen, so it has no buttons.

import 'package:flutter/material.dart';

import '../../app/achievements/achievement_defs.dart';
import '../../app/achievements/notebook.dart';
import '../../app/achievements/notebook_view.dart';
import '../../sim/sim.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../widgets/notebook_marks.dart';
import '../widgets/reading_pane.dart';
import 'notebook_pages.dart' show geneIcon, geneKind;
import 'notebook_pick.dart';
import 'notebook_texts.dart';

final _secondary = AppType.label.copyWith(color: AppColors.textSecondary);
final _primary = AppType.label.copyWith(color: AppColors.textPrimary);

final class NotebookPane extends StatelessWidget {
  const NotebookPane({super.key, required this.view, required this.pick, required this.takeFocus});

  final NotebookView view;

  /// Null: an empty notebook nobody has tapped yet.
  final NotebookPick? pick;

  /// The player tapped it: the screen reader goes to its name.
  final bool takeFocus;

  @override
  Widget build(BuildContext context) => switch (pick) {
        null => const _EmptyPane(),
        (:final kind, :final tree, :final index) => switch (kind) {
            NotebookEntryKind.achievement => _achievement(context, view.achievements[index]),
            NotebookEntryKind.gene => _gene(context, view.trees[tree].genes[index]),
            NotebookEntryKind.origin => _origin(context, view.origins[index]),
            NotebookEntryKind.rival => _rival(context, view.rivals[index]),
            NotebookEntryKind.event => _event(context, view.events[index]),
          },
      };

  Widget _pane({required String title, Widget? mark, Widget? status, required List<Widget> children}) => ReadingPane(
        title: title,
        titleStyle: AppType.headline,
        takeFocus: takeFocus,
        mark: mark,
        status: status,
        children: children,
      );

  Widget _achievement(BuildContext context, AchievementView a) {
    final l10n = context.l10n;
    final def = a.def;
    final mark = NewDot(show: a.isNew, child: AchievementMark(def, earned: a.earned != null, size: AppSize.markPane));
    if (def == null) {
      return _pane(title: l10n.notebookHidden, mark: mark, children: [_Body(l10n.notebookHiddenHelp)]);
    }
    return _pane(
      title: context.tr(def.name),
      mark: mark,
      status: _Status(noted: a.earned != null, isNew: a.isNew, hard: def.tier == AchievementTier.hard),
      children: [
        _Body(context.tr(def.description)),
        if (a.earned case final e?) _label(context, e),
        if (a.progress case final p?) ..._progress(context, def, p),
      ],
    );
  }

  Widget _label(BuildContext context, EarnedAchievement e) {
    final l10n = context.l10n;
    return SpecimenLabel(
      rows: [
        (l10n.notebookDate, dateText(l10n, e.at), null),
        if (e.origin case final origin?) _originRow(context, origin),
        if (e.difficulty case final d?) (l10n.notebookDifficulty, Names(context).formats.difficulty(d), null),
        if (e.epoch case final epoch?) (l10n.notebookEpoch, '$epoch', null),
      ],
      note: e.fromRecords ? l10n.notebookFromRecords : null,
    );
  }

  List<Widget> _progress(BuildContext context, AchievementDef def, NotebookProgress p) {
    final origins = context.services.content.origins;
    return [
      const SizedBox(height: AppSpace.l - 2),
      Text(progressText(context, def, p), style: _secondary),
      const SizedBox(height: AppSpace.s),
      if (p.page == NotebookPage.origins && p.need == origins.length)
        Row(
          children: [
            for (final o in origins) ...[
              SpecimenMark.origin(o.id, met: p.origins.contains(o.id), size: AppSize.markSummary),
              const SizedBox(width: AppSpace.xs),
            ],
          ],
        )
      else
        ExcludeSemantics(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.bar),
            child: LinearProgressIndicator(
              value: p.have / p.need,
              minHeight: 6,
              color: AppColors.accent,
              backgroundColor: AppColors.surfaceRaised,
            ),
          ),
        ),
    ];
  }

  Widget _gene(BuildContext context, GeneNoteView g) {
    final l10n = context.l10n;
    final def = g.gene;
    if (def == null) {
      return _pane(
        title: l10n.geneUnknown,
        children: [
          _parents(context, g),
          if (g.combination) ...[
            const SizedBox(height: AppSpace.s),
            _IconLine(GameIcon.genes, l10n.notebookCombination),
          ],
        ],
      );
    }
    final developed = g.state == GeneKnowledge.developed;
    return _pane(
      title: context.tr(def.name),
      status: _IconLine(geneIcon(def), geneKind(context, def)),
      children: [
        if (!developed) ...[
          const SizedBox(height: AppSpace.s),
          _TickLine(noted: false, text: l10n.notebookGeneSeen),
        ] else ...[
          _Flavor(context.tr(def.flavor)),
          PaneHeading(l10n.geneGoodWhen),
          Text(context.tr(def.goodWhen), style: _primary),
          PaneHeading(l10n.geneBadWhen),
          Text(context.tr(def.badWhen), style: _primary),
          _firstTime(context, g.entry!.developed!, g.entry!.origin),
        ],
      ],
    );
  }

  /// «Grows from **Kin Bonds** and another gene.»
  Widget _parents(BuildContext context, GeneNoteView g) {
    final l10n = context.l10n;
    final names = Names(context).formats.list([for (final p in g.seenParents) context.tr(p.name)]);
    final text = g.hasUnseenParent ? l10n.notebookGrowsFromMore(names) : l10n.notebookGrowsFrom(names);
    return Text.rich(withStrong(text, names), style: AppType.body);
  }

  Widget _origin(BuildContext context, OriginNoteView o) {
    final l10n = context.l10n;
    final formats = Names(context).formats;
    final played = o.reached.isNotEmpty;
    return _pane(
      title: context.tr(o.origin.name),
      mark: NewDot(show: o.isNew, child: SpecimenMark.origin(o.origin.id, met: played, size: AppSize.markPane)),
      status: Text(played ? l10n.notebookOrigin : l10n.notebookNotPlayed, style: _secondary),
      children: [
        _Flavor(context.tr(o.origin.flavor)),
        if (played) ...[
          PaneHeading(l10n.notebookFarthest),
          for (final d in Difficulty.values)
            _StageRow(
              level: formats.difficulty(d),
              stage: switch (o.reached[d]) {
                final stage? => formats.stage(stage),
                null => null,
              },
            ),
        ] else
          _Body(l10n.notebookOriginUnknownHelp),
      ],
    );
  }

  Widget _rival(BuildContext context, RivalNoteView r) {
    final l10n = context.l10n;
    final def = r.def;
    return _pane(
      title: def == null ? l10n.notebookRivalUnknown : context.tr(def.name),
      mark: NewDot(show: r.isNew, child: SpecimenMark.rival(def?.id, size: AppSize.markPane)),
      status: def == null ? _notYet(context) : Text(l10n.notebookRivalUnknown, style: _secondary),
      children: [
        _Body(def == null ? l10n.notebookRivalUnknownHelp : context.tr(def.description)),
        if (r.first case final first?) _firstTime(context, first.at, first.origin),
      ],
    );
  }

  Widget _event(BuildContext context, EventNoteView e) {
    final l10n = context.l10n;
    final def = e.def;
    final category = categoryText(l10n, e.category);
    return _pane(
      title: def == null ? category : context.tr(def.name),
      mark: NewDot(show: e.isNew, child: SpecimenMark.event(def?.id, size: AppSize.markPane)),
      status: def == null ? _notYet(context) : Text(category, style: _secondary),
      children: [
        _Body(def == null ? l10n.notebookEventUnknownHelp : context.tr(def.description)),
        if (e.first case final first?) _firstTime(context, first.at, first.origin),
      ],
    );
  }

  Widget _notYet(BuildContext context) => _TickLine(noted: false, text: context.l10n.notebookNotYet);

  Widget _firstTime(BuildContext context, DateTime at, OriginId? origin) => SpecimenLabel(
        rows: [
          (context.l10n.notebookFirst, dateText(context.l10n, at), null),
          if (origin != null) _originRow(context, origin),
        ],
      );

  static SpecimenRow _originRow(BuildContext context, OriginId origin) =>
      (context.l10n.notebookOrigin, Names(context).origin(origin), iconForId(origin.value));
}

final class _Body extends StatelessWidget {
  const _Body(this.text);

  final String text;

  @override
  Widget build(BuildContext context) =>
      Padding(padding: const EdgeInsets.only(top: AppSpace.s), child: Text(text, style: AppType.body));
}

final class _Flavor extends StatelessWidget {
  const _Flavor(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpace.s),
        child: Text(text, style: _secondary.copyWith(fontWeight: FontWeight.w400, fontStyle: FontStyle.italic)),
      );
}

/// «✓ Noted · new · hard» · «○ Not yet · hard».
final class _Status extends StatelessWidget {
  const _Status({required this.noted, required this.isNew, required this.hard});

  final bool noted;
  final bool isNew;
  final bool hard;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return _TickLine(
      noted: noted,
      text: [
        noted ? l10n.notebookNoted : l10n.notebookNotYet,
        if (isNew) l10n.notebookNew,
        if (hard) l10n.notebookHard,
      ].join(' · '),
    );
  }
}

final class _TickLine extends StatelessWidget {
  const _TickLine({required this.noted, required this.text});

  final bool noted;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          NotedTick(noted: noted),
          const SizedBox(width: AppSpace.xs + 1),
          Expanded(
            child: Text(
              text,
              semanticsLabel: spoken(text),
              style: AppType.label.copyWith(
                color: noted ? AppColors.accent : AppColors.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      );
}

final class _IconLine extends StatelessWidget {
  const _IconLine(this.icon, this.text);

  final GameIcon icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        children: [
          GameIconView(icon, color: AppColors.textSecondary, size: 16),
          const SizedBox(width: AppSpace.s - 2),
          Expanded(child: Text(text, style: _secondary)),
        ],
      );
}

/// One difficulty and how far the origin got there; null: not yet.
final class _StageRow extends StatelessWidget {
  const _StageRow({required this.level, required this.stage});

  final String level;
  final String? stage;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Container(
          constraints: const BoxConstraints(minHeight: AppSize.notebookStageRow),
          decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.surfaceRaised))),
          child: Row(
            children: [
              Expanded(child: Text(level, style: _secondary)),
              const SizedBox(width: AppSpace.s),
              Flexible(
                flex: 2,
                child: Text(
                  stage ?? context.l10n.notebookNotYet,
                  textAlign: TextAlign.end,
                  style: stage == null ? _secondary : _primary,
                ),
              ),
              const SizedBox(width: AppSpace.s - 2),
              NotedTick(noted: stage != null),
            ],
          ),
        ),
      );
}

/// Name, value and the icon before the value.
typedef SpecimenRow = (String, String, GameIcon?);

/// When and as what an entry was first met: small rows under a rule.
final class SpecimenLabel extends StatelessWidget {
  const SpecimenLabel({super.key, required this.rows, this.note});

  final List<SpecimenRow> rows;

  /// A last line without a name.
  final String? note;

  static const _nameWidth = {'es': 74.0};

  @override
  Widget build(BuildContext context) {
    final names = MediaQuery.textScalerOf(context)
        .scale(_nameWidth[Localizations.localeOf(context).languageCode] ?? 66)
        .clamp(0.0, 120.0);
    final name = AppType.caption.copyWith(color: AppColors.textSecondary);
    return Container(
      margin: const EdgeInsets.only(top: AppSpace.panel),
      padding: const EdgeInsets.only(top: AppSpace.s),
      decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.eraTrack))),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final (title, value, icon) in rows)
            Semantics(
              container: true,
              label: '$title, $value',
              excludeSemantics: true,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: AppSize.specimenRow),
                child: Row(
                  children: [
                    SizedBox(width: names, child: Text(title, style: name)),
                    const SizedBox(width: AppSpace.s),
                    if (icon != null) ...[
                      GameIconView(icon, color: AppColors.textPrimary, size: 16),
                      const SizedBox(width: AppSpace.xs),
                    ],
                    Expanded(child: Text(value, style: _primary)),
                  ],
                ),
              ),
            ),
          if (note case final note?) Text(note, style: name),
        ],
      ),
    );
  }
}

/// An empty notebook: what it is.
final class _EmptyPane extends StatelessWidget {
  const _EmptyPane();

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: Padding(
              padding: ReadingPane.paddingOf(context),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const GameIconView(GameIcon.notebook, color: AppColors.accent, size: 32),
                  const SizedBox(height: AppSpace.m),
                  Semantics(header: true, child: Text(context.l10n.notebookEmptyTitle, style: AppType.headline)),
                  const SizedBox(height: AppSpace.s - 2),
                  Text(context.l10n.notebookEmptyBody, style: AppType.body.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
          ),
        ),
      );
}
