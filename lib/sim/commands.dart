// Player intents (architecture §7, spec CMD). Applied between ticks by
// Simulation.submit; logged with the tick about to run.

import 'ids.dart';

sealed class Command {
  const Command();

  factory Command.fromJson(Map<String, Object?> j) => switch (j['type']) {
        'place_life' => PlaceLife(RegionId(j['region']! as String)),
        'buy_gene' => BuyGene(GeneId(j['gene']! as String)),
        'drop_gene' => DropGene(TraitId(j['trait']! as String)),
        'answer_offer' => AnswerOffer(accept: j['accept']! as bool),
        'collect_pickup' => CollectPickup(j['pickup']! as int),
        'end_run' => const EndRun(),
        final t => throw FormatException('unknown command type $t'),
      };

  Map<String, Object?> toJson();
}

final class PlaceLife extends Command {
  const PlaceLife(this.region);

  final RegionId region;

  @override
  Map<String, Object?> toJson() => {'type': 'place_life', 'region': region.value};
}

final class BuyGene extends Command {
  const BuyGene(this.gene);

  final GeneId gene;

  @override
  Map<String, Object?> toJson() => {'type': 'buy_gene', 'gene': gene.value};
}

final class DropGene extends Command {
  const DropGene(this.trait);

  final TraitId trait;

  @override
  Map<String, Object?> toJson() => {'type': 'drop_gene', 'trait': trait.value};
}

final class AnswerOffer extends Command {
  const AnswerOffer({required this.accept});

  final bool accept;

  @override
  Map<String, Object?> toJson() => {'type': 'answer_offer', 'accept': accept};
}

/// Takes the EP of the pickup [id] (PICK-3).
final class CollectPickup extends Command {
  const CollectPickup(this.id);

  final int id;

  @override
  Map<String, Object?> toJson() => {'type': 'collect_pickup', 'pickup': id};
}

final class EndRun extends Command {
  const EndRun();

  @override
  Map<String, Object?> toJson() => {'type': 'end_run'};
}

/// Why a command changed nothing (spec CMD, GENE-4, GENE-7).
enum RejectionReason {
  notRunning('not_running'),
  notAwaitingPlacement('not_awaiting_placement'),
  invalidStartRegion('invalid_start_region'),
  alreadyEnded('already_ended'),
  notRevealed('not_revealed'),
  alreadyHas('already_has'),
  needsParent('needs_parent'),
  stageLocked('stage_locked'),
  traitMaxed('trait_maxed'),
  noFreeSlot('no_free_slot'),
  notEnoughEp('not_enough_ep'),
  nothingToDrop('nothing_to_drop'),
  requiredBy('required_by'),
  alreadyDropping('already_dropping'),
  noOffer('no_offer'),
  noPickup('no_pickup');

  const RejectionReason(this.id);

  final String id;

  static RejectionReason fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// A command as the log keeps it: with the tick about to run (D7).
final class LoggedCommand {
  const LoggedCommand(this.tick, this.command);

  factory LoggedCommand.fromJson(Map<String, Object?> j) =>
      LoggedCommand(j['tick']! as int, Command.fromJson((j['command']! as Map).cast<String, Object?>()));

  final int tick;
  final Command command;

  Map<String, Object?> toJson() => {'tick': tick, 'command': command.toJson()};
}
