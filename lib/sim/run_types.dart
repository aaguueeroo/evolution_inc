// Small enums shared by run state, events and snapshots.

import 'ids.dart';

enum RunStatus {
  awaitingPlacement('awaiting_placement'),
  running('running'),
  ended('ended');

  const RunStatus(this.id);

  final String id;

  static RunStatus fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// The level chosen before a run (spec DIFF). It picks the constants the run
/// plays with, once: no rule reads it.
enum Difficulty {
  gentle('gentle'),
  normal('normal'),
  harsh('harsh');

  const Difficulty(this.id);

  final String id;

  static Difficulty? tryFromId(String? id) => values.where((v) => v.id == id).firstOrNull;
}

/// How a run ended (END-3).
enum RunOutcome {
  extinct('extinct'),
  eraEnd('era_end'),
  endedByPlayer('ended_by_player');

  const RunOutcome(this.id);

  final String id;

  static RunOutcome fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// Outcome tier (END-4).
enum Tier {
  extinct('extinct'),
  survivor('survivor'),
  society('society'),
  civilization('civilization');

  const Tier(this.id);

  final String id;

  static Tier fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// Society states (spec §8.5).
enum SocietyStatus {
  active('active'),
  unstable('unstable'),
  dormant('dormant'),
  civilized('civilized');

  const SocietyStatus(this.id);

  final String id;

  static SocietyStatus fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// How a free-mutation offer was resolved (OFFER-2).
enum OfferResult {
  accepted('accepted'),
  rejected('rejected'),
  expired('expired'),

  /// It could no longer be taken when the player accepted it.
  withdrawn('withdrawn'),

  /// The player started developing its gene instead.
  bought('bought');

  const OfferResult(this.id);

  final String id;

  static OfferResult fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// Why a pickup appeared (spec PICK).
enum PickupKind {
  newRegion('new_region'),
  naturalSelection('natural_selection');

  const PickupKind(this.id);

  final String id;

  static PickupKind fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// The snapshot's fed band (GROW-4, OI-11): never raw hunger.
enum FedBand {
  thriving('thriving'),
  atCapacity('at_capacity'),
  starving('starving');

  const FedBand(this.id);

  final String id;
}

/// Event instance phases (spec §8.4).
enum EventPhase {
  scheduled('scheduled'),
  warned('warned'),
  active('active');

  const EventPhase(this.id);

  final String id;

  static EventPhase fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// Rival schedule states (spec §8.7).
enum RivalStatus {
  notScheduled('not_scheduled'),
  warned('warned'),
  present('present'),
  extinct('extinct');

  const RivalStatus(this.id);

  final String id;

  static RivalStatus fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// What started a gene development (CAUSE-1 gene tags).
enum ProgressSource {
  bought('bought'),
  offer('offer'),
  adaptation('adaptation'),
  freeMutation('free_mutation');

  const ProgressSource(this.id);

  final String id;

  static ProgressSource fromId(String id) => values.firstWhere((v) => v.id == id);
}

/// What a stage can ask for (STAGE).
enum StageCheckKind { population, settledRegions, trait, knowledge, cohesion }

/// What developing or dropping a gene would do for the player's society
/// (PREVIEW-1, CR-09), from Complex life until Civilization.
final class SocietyEffect {
  const SocietyEffect({
    this.requirement,
    this.trait,
    this.knowledge = 0,
    this.startsKnowledge = false,
    this.lacksCohesion = false,
    this.cohesion = 0,
  });

  static const none = SocietyEffect();

  /// The need of the next stage it brings nearer or, dropped, takes away. A
  /// society that lost one of its traits needs it again.
  final StageCheckKind? requirement;

  /// For [StageCheckKind.trait].
  final TraitId? trait;

  /// Change in how fast knowledge grows, as a share of today's: −1 stops it.
  /// 0 while it doesn't grow.
  final double knowledge;

  /// Knowledge doesn't grow, and would.
  final bool startsKnowledge;

  /// It brings the last trait a society needs, but the cohesion the species
  /// tends to is too low for knowledge to grow.
  final bool lacksCohesion;

  /// Where the cohesion the society tends to would go: 1 up, −1 down, 0
  /// neither, or no society yet.
  final int cohesion;
}
