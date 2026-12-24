// Content names and cause labels in the app's language (07 §7).

import 'package:flutter/widgets.dart';

import '../l10n/app_localizations.dart';
import '../l10n/formats.dart';
import '../sim/sim.dart';
import 'context_ext.dart';

/// How a screen reader reads a line whose parts are set apart with «·».
String spoken(String line) => line.replaceAll(RegExp(r'\s· '), ', ');

/// [text] with [strong], which it contains, in semibold.
TextSpan withStrong(String text, String strong) {
  final at = text.indexOf(strong);
  return TextSpan(
    children: [
      TextSpan(text: text.substring(0, at)),
      TextSpan(text: strong, style: const TextStyle(fontWeight: FontWeight.w600)),
      TextSpan(text: text.substring(at + strong.length)),
    ],
  );
}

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

  /// An event in the middle of a sentence, with its article: «the Blight».
  String eventInSentence(EventId id) => _content.eventById[id]?.nameInSentence.inLanguage(_lang) ?? id.value;
  String gene(GeneId id) => _content.geneById[id]?.name.inLanguage(_lang) ?? id.value;
  String trait(TraitId id) => _content.traitById[id]?.name.inLanguage(_lang) ?? id.value;
  String rival(RivalId id) => _content.rivalById[id]?.name.inLanguage(_lang) ?? id.value;
  String origin(OriginId id) => _content.originById[id]?.name.inLanguage(_lang) ?? id.value;

  /// A species: «Your species» or the rival's name.
  String species(SpeciesId id) => id == SpeciesId.player ? l10n.regionYouLabel : rival(RivalId(id.value));

  /// A route: «Brimming Basin–Glare Flats».
  String route(RouteId id) {
    final r = _content.routeById[id];
    return r == null ? id.value : '${region(r.a)}–${region(r.b)}';
  }

  /// Where an event happens when it is one place: a region or a route.
  String? place(EventTargetRef t) => t.region != null ? region(t.region!) : (t.route != null ? route(t.route!) : null);

  /// [cause] inside a sentence («You've left Pale Crown: too few to last»):
  /// lower case first.
  String causeInSentence(Cause c) {
    final s = cause(c);
    return s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);
  }

  /// What a loss is blamed on, with its article: «the cold», «the Cinder
  /// Stalkers».
  String causeBehind(Cause c) => switch (c.kind) {
        CauseKind.heat => l10n.behindHeat,
        CauseKind.cold => l10n.behindCold,
        CauseKind.hunger => l10n.behindHunger,
        CauseKind.predation => l10n.summaryHardestHunters(rival(RivalId(c.ref ?? ''))),
        CauseKind.event => eventInSentence(EventId(c.ref ?? '')),
        _ => causeInSentence(c),
      };

  String _eventCause(String ref) => _capital(l10n.causeEvent(eventInSentence(EventId(ref))));

  static String _capital(String s) => s[0].toUpperCase() + s.substring(1);

  /// The news that an event began, or ended: whole sentences.
  String eventStarted(EventId id, String where) => _capital(l10n.bannerEventStarted(eventInSentence(id), where));
  String eventEnded(EventId id, String where) => _capital(l10n.bannerEventEnded(eventInSentence(id), where));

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
      CauseKind.event => _eventCause(ref),
      CauseKind.migrationIn => l10n.causeMigrationIn(region(RegionId(ref))),
      CauseKind.migrationOut => l10n.causeMigrationOut(region(RegionId(ref))),
      CauseKind.transit => l10n.causeTransit,
      CauseKind.dwindled => l10n.causeDwindled,
      CauseKind.mutation => l10n.causeMutation,
      CauseKind.placement => l10n.causePlacement,
      CauseKind.climateShift || CauseKind.globalClimate => ref.isEmpty ? l10n.causeNatural : _eventCause(ref),
    };
  }
}
