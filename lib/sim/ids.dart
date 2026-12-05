// Content ids (spec §1): stable snake_case strings, one zero-cost type per kind
// so a GeneId can never be passed where a RegionId is expected
// (architecture §5).

extension type const RegionId(String value) {}

extension type const RouteId(String value) {}

extension type const OriginId(String value) {}

extension type const TraitId(String value) {}

extension type const TreeId(String value) {}

extension type const GeneId(String value) {}

extension type const EventId(String value) {}

extension type const RivalId(String value) {}

extension type const DrawbackId(String value) {}

/// `player` or a rival id (architecture §5).
extension type const SpeciesId(String value) {
  static const player = SpeciesId('player');

  bool get isPlayer => value == player.value;
}

/// The fixed trait ids the rules refer to (spec §1).
abstract final class Traits {
  static const heatResistance = TraitId('heat_resistance');
  static const coldResistance = TraitId('cold_resistance');
  static const mobility = TraitId('mobility');
  static const efficiency = TraitId('efficiency');
  static const strength = TraitId('strength');
  static const intelligence = TraitId('intelligence');
  static const cooperation = TraitId('cooperation');
  static const communication = TraitId('communication');

  /// In the order the approved core lists them; also the content order V-06
  /// requires.
  static const all = [
    heatResistance,
    coldResistance,
    mobility,
    efficiency,
    strength,
    intelligence,
    cooperation,
    communication,
  ];
}

/// The four stages (spec §5.14). Index order is stage order.
enum Stage {
  cells('cells'),
  complexLife('complex_life'),
  society('society'),
  civilization('civilization');

  const Stage(this.id);

  final String id;

  static Stage fromId(String id) =>
      values.firstWhere((s) => s.id == id, orElse: () => throw ArgumentError.value(id, 'stage'));

  bool operator >=(Stage other) => index >= other.index;
  bool operator <(Stage other) => index < other.index;
}

/// The three dials (spec §1).
enum Dial {
  temperature('temperature'),
  terrain('terrain'),
  food('food');

  const Dial(this.id);

  final String id;

  static Dial fromId(String id) =>
      values.firstWhere((d) => d.id == id, orElse: () => throw ArgumentError.value(id, 'dial'));
}

/// The closed list of modifier keys (spec GENE-9).
enum ModifierKey {
  upkeep('upkeep'),
  births('births'),
  starvation('starvation'),
  stressDeaths('stress_deaths'),
  migration('migration'),
  transitLoss('transit_loss'),
  predationLoss('predation_loss'),
  knowledge('knowledge'),
  cohesion('cohesion');

  const ModifierKey(this.id);

  final String id;

  static ModifierKey? tryFromId(String id) {
    for (final k in values) {
      if (k.id == id) return k;
    }
    return null;
  }
}
