// Content names and cause labels in the app's language (07 §7).

import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../l10n/formats.dart';
import '../sim/sim.dart';
import 'context_ext.dart';

final class Names {
  Names(BuildContext context)
      : _content = context.services.content,
        _lang = Localizations.localeOf(context).languageCode,
        l10n = context.l10n;

  final ContentCatalog _content;
  final String _lang;
  final AppLocalizations l10n;

  Formats get formats => Formats(l10n);

  String region(RegionId id) => _content.regionById[id]?.name.inLanguage(_lang) ?? id.value;
  String event(EventId id) => _content.eventById[id]?.name.inLanguage(_lang) ?? id.value;
  String gene(GeneId id) => _content.geneById[id]?.name.inLanguage(_lang) ?? id.value;
  String trait(TraitId id) => _content.traitById[id]?.name.inLanguage(_lang) ?? id.value;
  String rival(RivalId id) => _content.rivalById[id]?.name.inLanguage(_lang) ?? id.value;
  String origin(OriginId id) => _content.originById[id]?.name.inLanguage(_lang) ?? id.value;

  /// A species: «Your species» or the rival's name.
  String species(SpeciesId id) => id == SpeciesId.player ? l10n.regionYouLabel : rival(RivalId(id.value));

  /// A cause row's label (07 §7).
  String cause(Cause c) {
    final ref = c.ref ?? '';
    return switch (c.kind) {
      CauseKind.births => l10n.causeBirths,
      CauseKind.natural => l10n.causeNatural,
      CauseKind.heat => l10n.causeHeat,
      CauseKind.cold => l10n.causeCold,
      CauseKind.hunger => l10n.causeHunger,
      CauseKind.predation => l10n.causePredation(rival(RivalId(ref))),
      CauseKind.event => l10n.causeEvent(event(EventId(ref))),
      CauseKind.migrationIn => l10n.causeMigrationIn(region(RegionId(ref))),
      CauseKind.migrationOut => l10n.causeMigrationOut(region(RegionId(ref))),
      CauseKind.transit => l10n.causeTransit,
      CauseKind.dwindled => l10n.causeDwindled,
      CauseKind.mutation => l10n.causeMutation,
      CauseKind.placement => l10n.causePlacement,
      CauseKind.climateShift || CauseKind.globalClimate => ref.isEmpty ? l10n.causeNatural : event(EventId(ref)),
    };
  }
}
