// PHASE 2 BALANCE MODEL (throwaway, Game Content Designer).
//
// A headless model of the rules in docs/design/01-systems-spec.md, driven by
// assets/data/*.json, written to set the phase 2 constants with evidence.
// It grew out of tool/spike/ecology.dart (same food, competition, growth and
// migration rules) and adds what balance v1 needs:
//
//   in:  ENV-1..3 (climate and route schedules with jitter, local shifts),
//        FOOD, DER (traits, modifiers, private food), COMP, GROW, MIG (with
//        spores), GENE (buy, develop, reveal, drop, cost), EP, SOC, STAGE,
//        END records.
//   opt: rivals (RIV-1..3, OFFER-4, PRED) with --rivals;
//        free-mutation offers (OFFER-1..3) with --offers;
//        deck events (EVT-2, EVT-4/5) with --events.
//   out: warnings as SimEvents, cause tags, snapshots, saves, determinism
//        across platforms (it uses doubles freely), relabel fairness.
//
// It is NOT the engine. Phase 5 builds lib/sim from the spec; this file is
// evidence for docs/design/04-balance-report.md and can be deleted after G2.

import 'dart:math' as math;

import 'content.dart';

// ---------------------------------------------------------------------------
// Random streams (xorshift64*, seeded by name like architecture §10)
// ---------------------------------------------------------------------------

final class Rng {
  Rng(int seed, String name) {
    var h = seed * 0x9E3779B1 + 0x7F4A7C15;
    for (final c in name.codeUnits) {
      h = (h ^ c) * 0x100000001B3;
    }
    _s = h == 0 ? 0x2545F4914F6CDD1D : h;
    for (var i = 0; i < 4; i++) {
      next();
    }
  }
  late int _s;

  double next() {
    _s ^= _s >>> 12;
    _s ^= _s << 25;
    _s ^= _s >>> 27;
    final v = (_s * 0x2545F4914F6CDD1D) >>> 11;
    return v / 9007199254740992.0;
  }

  int intIn(int lo, int hi) => lo + (next() * (hi - lo + 1)).floor();
}

// ---------------------------------------------------------------------------
// State
// ---------------------------------------------------------------------------

final class Region {
  Region(this.def) : t = def.t, h = def.h, f = def.f;
  final RegionDef def;
  int t, h, f; // base dials (shifts and permanent events change them)
  int tOver = 0, hOver = 0, fOver = 0; // active temporary deltas
  double stock = 0;
  double level = double.infinity, spare = 0, crowding = 0;
  double perTickLoss = 0, perTickLossCrowd = 0;
}

final class Route {
  Route(this.def) : open = def.open;
  final RouteDef def;
  bool open;
  bool? overlay;
  bool get openEff => overlay ?? open;
}

final class Progress {
  Progress(this.id, this.ticksLeft, {this.dropping = false, this.bought = true});
  final String id; // gene id (player) or trait id (rival)
  int ticksLeft;
  final bool dropping;
  final bool bought; // uses a development slot
}

final class TimedMod {
  TimedMod(this.key, this.factor, this.untilEpoch);
  final String key;
  final double factor;
  final int untilEpoch;
}

final class Species {
  Species(this.index, this.id, {required this.isPlayer, this.predator = false});
  final int index;
  final String id;
  final bool isPlayer, predator;
  final Map<String, int> base = {};
  final List<String> owned = []; // ownership order
  final Set<String> dropping = {};
  final List<Progress> progress = [];
  final Map<String, double> surcharge = {};
  final List<TimedMod> timed = [];
  final Set<String> revealed = {};
  OriginDef? origin;
  RivalDef? rival;
  // derived caches, refreshed when genes change
  final Map<String, int> lv = {};
  final Map<String, double> mods = {};
  double upkeepSum = 0;
  bool present = false, extinct = false, scheduled = false;
  int arrivalEpoch = -1, arrivedAt = -1;
}

final class Pop {
  Pop(this.s, this.region, this.size);
  final Species s;
  final int region;
  double size;
  bool settled = false;
  // tick-local
  double startSize = 0, sHeat = 0, sCold = 0, fit = 1, reach = 1, u = 0;
  double need = 0, weight = 0, priv = 0, prey = 0, claim = 0, got = 0;
  double sigma = 1, rate = 0, kills = 0, harsh = 0, migIn = 0;
  double get stress => sHeat + sCold;
}

final class EventInstance {
  EventInstance(this.def, this.start, {this.route, this.regions = const []});
  final EventDef def;
  final int start;
  final int? route;
  final List<int> regions;
  bool active = false;
  int get end => start + def.duration;
}

/// One record per run, for the batch report.
final class RunRecord {
  String origin = '', policy = '', build = '';
  int seed = 0;
  int maxStage = 0;
  List<int> stageTick = [-1, 0, -1, -1, -1];
  bool extinct = false, civ = false;
  int epochsSurvived = 0;
  double peak = 0;
  double epEarned = 0;
  final List<int> buyTicks = [];
  final List<double> waitToAfford = []; // ticks
  final List<int> waitTickOfBuy = [];
  final List<double> costsPaid = [];
  final List<double> epIncome = []; // per epoch
  final List<double> popByEpoch = [];
  final List<int> regionsByEpoch = [];
  final List<double> cohesionByEpoch = [];
  final List<String> boughtIds = [];
  int drops = 0, offersMade = 0, offersAccepted = 0;
  double finalK = 0;
  int arrivalFallbacks = 0;
  Map<String, int> finalLevels = {};
  double score = 0;
}

// ---------------------------------------------------------------------------
// The model
// ---------------------------------------------------------------------------

abstract interface class Policy {
  String get name;
  void decide(Model m);
  bool answerOffer(Model m, String gene, J drawback);
}

final class Model {
  Model(
    this.c, {
    required String originId,
    required this.seed,
    required this.policy,
    int? startRegion,
    this.withRivals = false,
    this.withOffers = false,
    this.withEvents = false,
  }) {
    regions = [for (final r in c.regions) Region(r)];
    routes = [for (final r in c.routes) Route(r)];
    for (final r in regions) {
      r.stock = c.k('kCap') * r.f;
    }
    climate = Rng(seed, 'climate');
    eventsRng = Rng(seed, 'events');
    offersRng = Rng(seed, 'offers');
    policyRng = Rng(seed, 'policy:${policy.name}');
    player = Species(0, 'player', isPlayer: true)..origin = c.origin(originId);
    player.base[player.origin!.bias] = 1;
    player.present = true;
    for (final g in c.genes) {
      if (g.requires.isEmpty) player.revealed.add(g.id);
    }
    refresh(player);
    species.add(player);
    if (withRivals) {
      for (final rd in c.rivals) {
        final s = Species(species.length, rd.id, isPlayer: false,
            predator: rd.predator)
          ..rival = rd;
        s.base.addAll(rd.baseLevels);
        refresh(s);
        species.add(s);
        rivalRng[rd.id] = Rng(seed, 'rival:${rd.id}');
      }
    }
    // ENV-3 schedules
    for (final e in c.climateSchedule) {
      final def = c.eventById[e['event']]!;
      final j = e['jitterEpochs'] as int;
      final start = (e['epoch'] as int) + climate.intIn(-j, j);
      instances.add(EventInstance(def, start.clamp(1, epochs - 1)));
    }
    for (final e in c.routeSchedule) {
      final def = c.eventById[e['event']]!;
      final j = e['jitterEpochs'] as int;
      final start = (e['epoch'] as int) + climate.intIn(-j, j);
      final ri = routes.indexWhere((r) => r.def.id == e['route']);
      instances.add(
        EventInstance(def, start.clamp(1, epochs - 1), route: ri),
      );
    }
    for (final e in c.events.where((e) => e.source == 'deck')) {
      deck[e.id] = [0, 0];
    }
    ep = c.k('epStart');
    record
      ..origin = originId
      ..policy = policy.name
      ..seed = seed;
    // RUN-2: placement (policy-independent: the best matching region by
    // the player's per-unit fit x reach x food, unless one is given).
    final starts = [
      for (var i = 0; i < regions.length; i++)
        if (player.origin!.start.dials(regions[i].def.t, regions[i].def.h,
            regions[i].def.f))
          i,
    ];
    startRegion ??= starts.reduce((a, b) =>
        startValue(a) >= startValue(b) ? a : b);
    pops.add(Pop(player, startRegion, c.k('pStart')));
  }

  final Content c;
  final int seed;
  final Policy policy;
  final bool withRivals, withOffers, withEvents;
  late final List<Region> regions;
  late final List<Route> routes;
  final List<Species> species = [];
  late final Species player;
  final List<Pop> pops = [];
  final List<EventInstance> instances = [];
  final Map<String, List<int>> deck = {}; // id -> [drawn, availableFrom]
  late final Rng climate, eventsRng, offersRng, policyRng;
  final Map<String, Rng> rivalRng = {};
  final RunRecord record = RunRecord();

  int tick = 0;
  int stage = 0;
  int arrivalFallbacks = 0;
  double ep = 0;
  bool ended = false;
  int globalClimate = 0;
  // society
  bool societyExists = false;
  double cohesion = 0, cohesionTarget = 0, knowledge = 0;
  // offers
  ({String gene, J drawback, int expires})? offer;
  // E3 bookkeeping
  int lastBuyTick = 0;
  int? waitStart = 0;
  double epAtEpochStart = 0;
  final Set<String> everSettled = {};
  // warned events visible to policies (start next epoch)
  final List<EventInstance> warned = [];

  int get epochs => c.ki('epochsPerEra');
  int get tpe => c.ki('ticksPerEpoch');
  int get epoch => tick ~/ tpe;
  double get pTotal =>
      pops.where((p) => p.s.isPlayer).fold(0.0, (a, p) => a + p.size);

  double startValue(int r) {
    final reg = regions[r];
    final s = player;
    final t = reg.t;
    final st = math.max(0, t - lvl(s, 'heat_resistance')) +
        math.max(0, -t - lvl(s, 'cold_resistance'));
    final fit = (1 - c.k('kT') * st).clamp(c.k('fitMin'), 1.0);
    final reach = (1 -
            c.k('kH') * math.max(0, reg.h - lvl(s, 'mobility')) +
            c.k('kInt') * lvl(s, 'intelligence'))
        .clamp(c.k('reachMin'), 1.0);
    var priv = 0.0;
    final ab = s.origin!.ability;
    if (ab['kind'] == 'private_food') {
      final dial = ab['dial'] == 'temperature' ? reg.t : reg.h;
      if (dial >= (ab['min'] as int)) priv = (ab['shareOfNeed'] as num) * 1.0;
    }
    return fit * fit * reg.f * reach / (1 - priv) + reg.f * 0.001;
  }

  // ---- genes ---------------------------------------------------------------

  int lvl(Species s, String t) => s.lv[t] ?? 0;
  double mod(Species s, String key) => s.mods[key] ?? 1.0;

  void refresh(Species s) {
    s.lv.clear();
    for (final t in traitIds) {
      var l = s.base[t] ?? 0;
      for (final g in s.owned) {
        if (c.geneById[g]!.trait == t) l++;
      }
      s.lv[t] = l.clamp(0, c.maxLevel[t]!);
    }
    s.mods.clear();
    for (final g in s.owned) {
      for (final m in c.geneById[g]!.modifiers) {
        s.mods[m.key!] = (s.mods[m.key!] ?? 1) * m.factor!;
      }
    }
    for (final tm in s.timed) {
      s.mods[tm.key] = (s.mods[tm.key] ?? 1) * tm.factor;
    }
    var u = 0.0;
    for (final t in traitIds) {
      u += c.upkeepPerLevel[t]! * s.lv[t]!;
    }
    for (final g in s.owned) {
      final d = c.geneById[g]!;
      if (d.trait == null) u += d.upkeep;
      final sc = s.surcharge[g];
      if (sc != null) {
        u += sc * (d.trait != null ? c.upkeepPerLevel[d.trait]! : d.upkeep);
      }
    }
    s.upkeepSum = u;
  }

  int get committed =>
      player.owned.length + player.progress.where((p) => !p.dropping).length;

  double cost(GeneDef g) =>
      (c.balance['tierCost'] as List)[g.tier - 1] *
      g.costFactor *
      (1 + c.k('kComplex') * committed);

  int developingOf(Species s, String trait) => s.progress
      .where((p) => !p.dropping && (s.isPlayer
          ? c.geneById[p.id]!.trait == trait
          : p.id == trait))
      .length;

  /// GENE-4 conditions 2..5 (+1 revealed, +6 slots, +7 EP when [full]).
  String? whyNot(GeneDef g, {bool full = true}) {
    final s = player;
    if (full && !s.revealed.contains(g.id)) return 'not_revealed';
    if (s.owned.contains(g.id) || s.progress.any((p) => p.id == g.id)) {
      return 'already_has';
    }
    for (final r in g.requires) {
      if (!s.owned.contains(r) || s.dropping.contains(r)) return 'needs_parent';
    }
    if (stage < g.stage) return 'stage_locked';
    final t = g.trait;
    if (t != null && lvl(s, t) + developingOf(s, t) >= c.maxLevel[t]!) {
      return 'trait_maxed';
    }
    if (!full) return null;
    if (s.progress.where((p) => p.bought && !p.dropping).length >=
        c.ki('devSlots')) {
      return 'no_free_slot';
    }
    if (ep < cost(g)) return 'not_enough_ep';
    return null;
  }

  int devTicksFor(GeneDef g, {bool drop = false}) {
    var pct = 100;
    final ab = player.origin!.ability;
    if (ab['kind'] == 'dev_speed' &&
        g.trait != null &&
        (ab['traits'] as List).contains(g.trait)) {
      pct = ab['percent'] as int;
    }
    if (drop) {
      final dp = c.ki('dropPercent');
      return math.max(1, (g.devTicks * dp * pct + 9999) ~/ 10000);
    }
    return math.max(1, (g.devTicks * pct + 99) ~/ 100);
  }

  bool buy(String id) {
    final g = c.geneById[id]!;
    if (whyNot(g) != null) return false;
    final price = cost(g);
    ep -= price;
    player.progress.add(Progress(id, devTicksFor(g)));
    // E3 bookkeeping
    record.buyTicks.add(tick);
    record.costsPaid.add(price);
    record.boughtIds.add(id);
    lastBuyTick = tick;
    waitStart = tick;
    return true;
  }

  /// GENE-7. Returns the dropped gene id or null.
  String? drop(String trait) {
    final s = player;
    final target = s.owned.reversed
        .where((g) => c.geneById[g]!.trait == trait)
        .firstOrNull;
    if (target == null) return null;
    for (final g in [...s.owned, ...s.progress.map((p) => p.id)]) {
      if (c.geneById[g]!.requires.contains(target)) return null;
    }
    if (s.dropping.any((g) => c.geneById[g]!.trait == trait)) return null;
    s.dropping.add(target);
    s.progress.add(Progress(target,
        devTicksFor(c.geneById[target]!, drop: true),
        dropping: true, bought: false));
    record.drops++;
    return target;
  }

  void _reveal() {
    for (final g in c.genes) {
      if (g.requires.isNotEmpty && g.requires.every(player.owned.contains)) {
        player.revealed.add(g.id);
      }
    }
  }

  // ---- environment ---------------------------------------------------------

  int tEff(Region r) {
    final lim = c.ki('tEffLimit');
    return (r.t + r.tOver + globalClimate).clamp(-lim, lim);
  }

  int hEff(Region r) => (r.h + r.hOver).clamp(0, 3);
  int fEff(Region r) => (r.f + r.fOver).clamp(1, 5);
  double cap(Region r) => c.k('kCap') * fEff(r);

  // ---- derived (DER) for one unit of species s in region r ------------------

  void derive(Pop p) {
    final s = p.s;
    final r = regions[p.region];
    final t = tEff(r);
    p.sHeat = math.max(0, t - lvl(s, 'heat_resistance')).toDouble();
    p.sCold = math.max(0, -t - lvl(s, 'cold_resistance')).toDouble();
    p.fit = (1 - c.k('kT') * p.stress).clamp(c.k('fitMin'), 1.0);
    final over = math.max(0, hEff(r) - lvl(s, 'mobility'));
    p.reach = (1 - c.k('kH') * over + c.k('kInt') * lvl(s, 'intelligence'))
        .clamp(c.k('reachMin'), 1.0);
    p.u = c.k('u0') *
        (1 + s.upkeepSum) *
        mod(s, 'upkeep') /
        (1 + c.k('kEff') * lvl(s, 'efficiency'));
    p.need = p.size * p.u;
    p.weight = p.size * p.fit * (1 + c.k('kStr') * lvl(s, 'strength'));
    p.priv = p.need * privShare(s, r);
    p.harsh = p.stress + over;
    p.prey = 0;
    p.kills = 0;
    p.migIn = 0;
  }

  double privShare(Species s, Region r) {
    if (!s.isPlayer) return 0;
    final ab = s.origin!.ability;
    if (ab['kind'] != 'private_food') return 0;
    final v = ab['dial'] == 'temperature' ? tEff(r) : hEff(r);
    return v >= (ab['min'] as int) ? (ab['shareOfNeed'] as num).toDouble() : 0;
  }

  // ---- one tick ------------------------------------------------------------

  void step() {
    if (ended) return;
    if (tick % tpe == 0) _boundary();
    if (ended) return;
    policy.decide(this);
    _developGenes(); // T1
    // T2, T3
    for (final r in regions) {
      final cp = cap(r);
      if (r.stock > cp) r.stock = cp;
      final x = r.stock / cp;
      final f = c.k('regrowFloor');
      final grow = c.k('kRegrow') * fEff(r) * (f + (1 - f) * 4 * x * (1 - x));
      r.stock = math.min(cp, r.stock + grow);
    }
    // T4
    for (final p in pops) {
      p.startSize = p.size;
      derive(p);
    }
    // T5 predation
    _predation();
    for (final p in pops) {
      p.claim = math.max(0, p.need - p.priv - p.prey) / p.reach;
    }
    // T6 competition
    for (var ri = 0; ri < regions.length; ri++) {
      final r = regions[ri];
      final local = pops.where((p) => p.region == ri).toList();
      final avail = c.k('gatherShare') * r.stock;
      r.level = double.infinity;
      r.spare = avail;
      r.crowding = 0;
      if (local.isEmpty) continue;
      final claims = [for (final p in local) p.claim];
      final weights = [for (final p in local) p.weight];
      final res = _split(avail, claims, weights);
      var taken = 0.0;
      for (var i = 0; i < local.length; i++) {
        final p = local[i];
        p.got = res.got[i];
        p.sigma = p.need == 0
            ? 1
            : ((p.reach * p.got + p.priv + p.prey) / p.need).clamp(0.0, 1.0);
        taken += p.got;
      }
      r.stock = math.max(0, r.stock - taken);
      r.level = res.level;
      r.spare = res.level == double.infinity ? math.max(0, avail - taken) : 0;
      final totalClaim = claims.fold(0.0, (a, b) => a + b);
      r.crowding = avail <= 0
          ? c.k('crowdingCap')
          : math.min(c.k('crowdingCap'), totalClaim / avail);
    }
    // T7 growth
    for (final p in pops) {
      final s = p.s;
      final r = regions[p.region];
      final size = p.size;
      final births =
          size * c.k('kBirth') * p.sigma * p.fit * mod(s, 'births');
      var natural = size * c.k('kNatural');
      var stressD =
          size * c.k('kStress') * p.stress * mod(s, 'stress_deaths');
      var hunger = size *
          c.k('kStarve') *
          (1 - p.sigma) *
          (1 - c.k('kCoop') * lvl(s, 'cooperation')) *
          mod(s, 'starvation');
      var evt = size * (r.perTickLoss + r.perTickLossCrowd * r.crowding);
      final room = math.max(0.0, size - p.kills);
      final others = natural + stressD + hunger + evt;
      if (others > room && others > 0) {
        final k = room / others;
        natural *= k;
        stressD *= k;
        hunger *= k;
        evt *= k;
      }
      final deaths = natural + stressD + hunger + evt + p.kills;
      p.size = math.max(0, size + births - deaths);
      p.rate = size == 0 ? 0 : (births - deaths) / size;
    }
    // T8 migration
    _migrate();
    // T9 EP (populations frozen at T4)
    final frozen = pops.where((p) => p.s.isPlayer && p.startSize > 0);
    final pt = frozen.fold(0.0, (a, p) => a + p.startSize);
    if (pt > 0) {
      var harsh = 0.0;
      for (final p in frozen) {
        if (p.harsh > 0 && p.harsh <= c.ki('harshMax')) harsh += p.startSize;
      }
      final inc = c.k('kEp') * math.sqrt(pt) + c.k('kHarsh') * harsh / pt;
      ep += inc;
      record.epEarned += inc;
    }
    // T10 society
    if (societyExists && pt > 0) _society(frozen, pt);
    // T11 stages
    _stages();
    // T12 offer expiry
    if (offer != null && tick >= offer!.expires) offer = null;
    // E3: ticks from the last purchase (or the start) until some gene is
    // affordable again (all seven GENE-4 conditions, slots included).
    if (waitStart != null && c.genes.any((g) => whyNot(g) == null)) {
      record.waitToAfford.add((tick - waitStart!).toDouble());
      record.waitTickOfBuy.add(waitStart!);
      waitStart = null;
    }
    // T13 records, end
    final total = pTotal;
    if (total > record.peak) record.peak = total;
    if (total <= 0) {
      ended = true;
      record.extinct = true;
    } else if (tick + 1 >= c.ki('ticksPerEpoch') * epochs) {
      ended = true;
      record.epochsSurvived++;
    }
    tick++;
    if (ended) _finish();
  }

  void _finish() {
    record.maxStage = stage;
    record.civ = stage >= 3;
    record.finalLevels = Map.of(player.lv);
    record.finalK = knowledge;
    record.arrivalFallbacks = arrivalFallbacks;
    final ws = c.balance['wStage'] as J;
    record.score = (c.k('wEpoch') * record.epochsSurvived +
            (ws[stageIds[stage]] as num) +
            c.k('wPeak') * math.sqrt(record.peak))
        .floorToDouble();
  }

  // ---- boundary ------------------------------------------------------------

  void _boundary() {
    final e = epoch;
    if (e > 0) {
      record.epIncome.add(record.epEarned - epAtEpochStart);
      record.popByEpoch.add(pTotal);
      record.regionsByEpoch
          .add(pops.where((p) => p.s.isPlayer && p.settled).length);
      record.cohesionByEpoch.add(societyExists ? cohesion : -1);
    }
    epAtEpochStart = record.epEarned;
    // B1 end events
    for (final ins in instances.where((i) => i.active && i.end == e).toList()) {
      _applyEvent(ins, start: false);
      instances.remove(ins);
    }
    // B2 start events
    for (final ins in instances.where((i) => !i.active && i.start == e).toList()) {
      ins.active = true;
      _applyEvent(ins, start: true);
      if (ins.def.duration == 0) instances.remove(ins);
    }
    // B3 local climate shift
    if (e >= 1 && e % c.ki('shiftEveryEpochs') == 0) _shift();
    // B4 rivals
    if (withRivals) _rivalArrivals(e);
    // B5 deck draw
    if (withEvents && e >= c.ki('deckStartEpoch')) _deckDraw(e);
    // B6 warnings (visible to policies)
    warned
      ..clear()
      ..addAll(instances.where((i) => !i.active && i.start == e + 1 && i.def.warn));
    // B7 offers and rival free mutations
    if (withOffers && e >= 1 && offer == null) _offer();
    if (withRivals && e >= 1) {
      for (final s in species.where((s) => !s.isPlayer && s.present)) {
        final rng = rivalRng[s.id]!;
        if (rng.next() < c.k('kFree')) {
          final opts = s.rival!.aiTraits
              .where((t) => lvl(s, t) + developingOf(s, t) < c.maxLevel[t]!)
              .toList();
          if (opts.isNotEmpty) {
            final t = opts[rng.intIn(0, opts.length - 1)];
            s.progress.add(Progress(t, c.ki('rivalDevTicks'), bought: false));
          }
        }
      }
    }
    // B8 rival AI
    if (withRivals) _rivalAi(e);
    // B9 timed modifiers; epochs survived
    for (final s in species) {
      final before = s.timed.length;
      s.timed.removeWhere((m) => m.untilEpoch <= e);
      if (s.timed.length != before) refresh(s);
    }
    if (e >= 1) record.epochsSurvived++;
  }

  void _applyEvent(EventInstance ins, {required bool start}) {
    final sign = start ? 1 : -1;
    for (final fx in ins.def.effects) {
      switch (fx['kind']) {
        case 'global_climate':
          globalClimate += sign * (fx['delta'] as int);
        case 'route':
          final r = routes[ins.route!];
          if (fx['permanent'] == true) {
            if (start) r.open = fx['open'] as bool;
          } else {
            r.overlay = start ? fx['open'] as bool : null;
          }
        case 'dial_delta':
          final d = fx['delta'] as int;
          for (final ri in ins.regions) {
            final r = regions[ri];
            if (fx['permanent'] == true) {
              if (!start) continue;
              switch (fx['dial']) {
                case 'temperature':
                  r.t = (r.t + d).clamp(-2, 2);
                case 'terrain':
                  r.h = (r.h + d).clamp(0, 3);
                case 'food':
                  r.f = (r.f + d).clamp(1, 5);
              }
            } else {
              switch (fx['dial']) {
                case 'temperature':
                  r.tOver += sign * d;
                case 'terrain':
                  r.hOver += sign * d;
                case 'food':
                  r.fOver += sign * d;
              }
            }
          }
        case 'stock_fraction':
          if (start) {
            for (final ri in ins.regions) {
              regions[ri].stock *= (fx['fraction'] as num).toDouble();
            }
          }
        case 'population_loss':
          final frac = (fx['fraction'] as num).toDouble();
          if (fx['perTick'] == true) {
            for (final ri in ins.regions) {
              if (fx['crowdingScaled'] == true) {
                regions[ri].perTickLossCrowd += sign * frac;
              } else {
                regions[ri].perTickLoss += sign * frac;
              }
            }
          } else if (start) {
            for (final p in pops) {
              if (ins.regions.contains(p.region)) p.size *= (1 - frac);
            }
          }
      }
    }
  }

  void _shift() {
    final r = regions[climate.intIn(0, regions.length - 1)];
    final temp = climate.next() < c.k('shiftTempChance');
    final cur = temp ? r.t : r.f;
    final normal = temp ? r.def.t : r.def.f;
    int dir;
    if (cur == normal) {
      dir = climate.next() < 0.5 ? 1 : -1;
    } else {
      final toward = cur > normal ? -1 : 1;
      dir = climate.next() < c.k('shiftReturnChance') ? toward : -toward;
    }
    final nv = cur + dir;
    final lo = temp ? -2 : 1, hi = temp ? 2 : 5;
    if (nv < lo || nv > hi || (nv - normal).abs() > c.ki('shiftMaxDrift')) {
      return;
    }
    if (temp) {
      r.t = nv;
    } else {
      r.f = nv;
    }
  }

  void _deckDraw(int e) {
    if (eventsRng.next() >= c.k('deckChance')) return;
    final edges = (c.balance['bandEdges'] as List).cast<num>();
    final frac = e / epochs;
    final band = frac < edges[0] ? 0 : (frac < edges[1] ? 1 : 2);
    final options = <(EventDef, double, List<int>)>[];
    for (final d in c.events.where((d) => d.source == 'deck')) {
      final rec = deck[d.id]!;
      if (d.minEpoch > e || rec[0] >= d.maxCount || e < rec[1]) continue;
      if (instances.any((i) => i.def == d)) continue;
      if (d.warn && e + 1 > epochs - 1) continue;
      final targets = <int>[];
      if (d.targetKind == 'region' || d.targetKind == 'all_regions') {
        for (var ri = 0; ri < regions.length; ri++) {
          final r = regions[ri];
          if (!d.filter.dials(tEff(r), hEff(r), fEff(r))) continue;
          if (d.filter.occupied == true && !pops.any((p) => p.region == ri)) {
            continue;
          }
          if (d.filter.occupiedByPlayer == true &&
              !pops.any((p) => p.region == ri && p.s.isPlayer)) {
            continue;
          }
          targets.add(ri);
        }
        if (targets.isEmpty) continue;
      }
      final w = d.weight!;
      final weight = (w['base'] as num) *
          ((w['byStage'] as List)[stage] as num) *
          ((w['byBand'] as List)[band] as num);
      if (weight <= 0) continue;
      options.add((d, weight.toDouble(), targets));
    }
    if (options.isEmpty) return;
    final total = options.fold(0.0, (a, o) => a + o.$2);
    var x = eventsRng.next() * total;
    var pick = options.last;
    for (final o in options) {
      x -= o.$2;
      if (x < 0) {
        pick = o;
        break;
      }
    }
    final d = pick.$1;
    final start = d.warn ? e + 1 : e;
    final List<int> regs = d.targetKind == 'region'
        ? [pick.$3[eventsRng.intIn(0, pick.$3.length - 1)]]
        : pick.$3;
    deck[d.id] = [deck[d.id]![0] + 1, start + d.duration + d.cooldown];
    final ins = EventInstance(d, start, regions: regs);
    instances.add(ins);
    if (!d.warn) {
      ins.active = true;
      _applyEvent(ins, start: true);
      if (d.duration == 0) instances.remove(ins);
    }
  }

  // ---- offers --------------------------------------------------------------

  void _offer() {
    if (offersRng.next() >= c.k('kFree')) return;
    final cands = c.genes.where((g) => whyNot(g, full: false) == null).toList();
    if (cands.isEmpty) return;
    final g = cands[offersRng.intIn(0, cands.length - 1)];
    final dws = (c.balance['offerDrawbacks'] as List).cast<J>();
    final total = dws.fold(0.0, (a, d) => a + (d['weight'] as num));
    var x = offersRng.next() * total;
    var dw = dws.last;
    for (final d in dws) {
      x -= (d['weight'] as num);
      if (x < 0) {
        dw = d;
        break;
      }
    }
    player.revealed.add(g.id);
    record.offersMade++;
    offer = (gene: g.id, drawback: dw, expires: tick + c.ki('offerTtlTicks'));
    if (policy.answerOffer(this, g.id, dw)) {
      if (whyNot(g, full: false) != null) {
        offer = null;
        return;
      }
      record.offersAccepted++;
      player.progress.add(Progress(g.id, devTicksFor(g), bought: false));
      switch (dw['kind']) {
        case 'upkeep_surcharge':
          player.surcharge[g.id] = (dw['factor'] as num).toDouble();
        case 'timed_modifier':
          player.timed.add(TimedMod(dw['key'] as String,
              (dw['factor'] as num).toDouble(), epoch + (dw['epochs'] as int)));
          refresh(player);
        case 'population_loss':
          for (final p in pops.where((p) => p.s.isPlayer)) {
            p.size *= 1 - (dw['fraction'] as num);
          }
      }
    }
    offer = null;
  }

  // ---- genes developing (T1) -----------------------------------------------

  void _developGenes() {
    for (final s in species) {
      var changed = false;
      for (final p in s.progress.toList()) {
        p.ticksLeft--;
        if (p.ticksLeft > 0) continue;
        s.progress.remove(p);
        changed = true;
        if (!s.isPlayer) {
          s.base[p.id] = math.min(c.maxLevel[p.id]!, (s.base[p.id] ?? 0) + 1);
        } else if (p.dropping) {
          s.owned.remove(p.id);
          s.dropping.remove(p.id);
          s.surcharge.remove(p.id);
        } else {
          s.owned.add(p.id);
        }
      }
      if (changed) {
        refresh(s);
        if (s.isPlayer) _reveal();
      }
    }
  }

  // ---- predation (T5) ------------------------------------------------------

  void _predation() {
    for (final q in pops.where((p) => p.s.predator)) {
      final prey = pops.where((p) => p.region == q.region && p.s != q.s);
      var sumE = 0.0;
      final ex = <Pop, double>{};
      for (final i in prey) {
        final e = i.startSize *
            mod(i.s, 'predation_loss') /
            (1 + c.k('kDef') * lvl(i.s, 'strength'));
        ex[i] = e;
        sumE += e;
      }
      var total = 0.0;
      for (final i in prey) {
        final k = math.min(
          i.startSize * c.k('predMaxShare'),
          c.k('kPred') * q.startSize * ex[i]! / (sumE + c.k('predHalf')),
        );
        i.kills += k;
        total += k;
      }
      q.prey = math.min(q.need, c.k('kPreyFood') * total);
    }
  }

  static ({List<double> got, double level}) _split(
    double available,
    List<double> caps,
    List<double> weights,
  ) {
    final n = caps.length;
    final out = List<double>.filled(n, 0);
    final totalCap = caps.fold(0.0, (a, b) => a + b);
    if (totalCap <= available) {
      for (var i = 0; i < n; i++) {
        out[i] = caps[i];
      }
      return (got: out, level: double.infinity);
    }
    final order = List<int>.generate(n, (i) => i)
      ..sort((a, b) {
        final ra = weights[a] == 0 ? double.infinity : caps[a] / weights[a];
        final rb = weights[b] == 0 ? double.infinity : caps[b] / weights[b];
        var c = ra.compareTo(rb);
        if (c == 0) c = caps[a].compareTo(caps[b]);
        if (c == 0) c = weights[a].compareTo(weights[b]);
        return c != 0 ? c : a.compareTo(b);
      });
    var remaining = available;
    var weightLeft = order.fold(0.0, (a, i) => a + weights[i]);
    var level = double.infinity;
    for (var j = 0; j < n; j++) {
      final i = order[j];
      if (weightLeft <= 0) break;
      final fair = remaining * weights[i] / weightLeft;
      if (caps[i] <= fair) {
        out[i] = caps[i];
        remaining -= caps[i];
        weightLeft -= weights[i];
      } else {
        level = remaining / weightLeft;
        for (var m = j; m < n; m++) {
          out[order[m]] = remaining * weights[order[m]] / weightLeft;
        }
        break;
      }
    }
    return (got: out, level: level);
  }

  // ---- migration (T8) ------------------------------------------------------

  Pop? find(Species s, int r) =>
      pops.where((p) => p.s == s && p.region == r).firstOrNull;

  /// MIG-2 for one unit of [s] in region [n] without a resident population.
  double newcomerRate(Species s, int n) {
    final probe = Pop(s, n, 1);
    derive(probe);
    final r = regions[n];
    final w1 = probe.fit * (1 + c.k('kStr') * lvl(s, 'strength'));
    final priv1 = probe.u * privShare(s, r);
    final double fed = r.level == double.infinity
        ? math.min(1.0, (probe.reach * r.spare + priv1) / probe.u)
        : math.min(1.0, (probe.reach * r.level * w1 + priv1) / probe.u);
    var pred1 = 0.0;
    for (final q in pops.where((p) => p.region == n && p.s.predator && p.s != s)) {
      final e1 = mod(s, 'predation_loss') /
          (1 + c.k('kDef') * lvl(s, 'strength'));
      var sumE = 0.0;
      for (final i in pops.where((p) => p.region == n && p.s != q.s)) {
        sumE += i.startSize *
            mod(i.s, 'predation_loss') /
            (1 + c.k('kDef') * lvl(i.s, 'strength'));
      }
      pred1 += math.min(c.k('predMaxShare'),
          c.k('kPred') * q.startSize * e1 / (sumE + c.k('predHalf')));
    }
    final event1 = r.perTickLoss + r.perTickLossCrowd * r.crowding;
    return c.k('kBirth') * fed * probe.fit * mod(s, 'births') -
        c.k('kNatural') -
        c.k('kStress') * probe.stress * mod(s, 'stress_deaths') -
        c.k('kStarve') *
            (1 - fed) *
            (1 - c.k('kCoop') * lvl(s, 'cooperation')) *
            mod(s, 'starvation') -
        pred1 -
        event1;
  }

  double rateAt(Species s, int n) => find(s, n)?.rate ?? newcomerRate(s, n);

  void _migrate() {
    final flows = <({Pop from, int to, double sent, double arrive})>[];
    final sporeRate = player.origin!.abilityKind == 'spores'
        ? (player.origin!.ability['sporeRate'] as num).toDouble()
        : 0.0;
    for (final p in pops) {
      if (p.size <= 0) continue;
      final push = 1 - p.sigma * p.fit;
      if (push <= 0) continue;
      final s = p.s;
      final spores = s.isPlayer && sporeRate > 0;
      // destinations by best path
      final dest = <int, ({int cost, bool spore})>{};
      for (final rt in routes) {
        final o = rt.def.other(p.region);
        if (o == null) continue;
        if (rt.openEff) {
          dest[o] = (cost: rt.def.cost, spore: false);
        }
      }
      if (spores) {
        for (final rt in routes) {
          final o = rt.def.other(p.region);
          if (o == null || dest.containsKey(o)) continue;
          dest[o] = (cost: rt.def.cost, spore: true);
        }
        final two = <int, int>{};
        for (final r1 in routes) {
          final mid = r1.def.other(p.region);
          if (mid == null) continue;
          for (final r2 in routes) {
            if (r2 == r1) continue;
            final o = r2.def.other(mid);
            if (o == null || o == p.region || dest.containsKey(o)) continue;
            final cst = r1.def.cost + r2.def.cost;
            if (!two.containsKey(o) || cst < two[o]!) two[o] = cst;
          }
        }
        for (final e in two.entries) {
          dest[e.key] = (cost: e.value, spore: true);
        }
      }
      final here = p.rate;
      final options = <({int to, double gap, double survive, bool spore})>[];
      final mob = lvl(s, 'mobility');
      for (final e in dest.entries) {
        final gap = (rateAt(s, e.key) - here) / c.k('kBirth') - c.k('migMargin');
        if (gap <= 0) continue;
        final costEff =
            math.max(0, e.value.cost + hEff(regions[e.key]) - mob);
        final survive =
            1 / (1 + c.k('kTransit') * costEff * mod(s, 'transit_loss'));
        options.add((to: e.key, gap: gap, survive: survive, spore: e.value.spore));
      }
      if (options.isEmpty) continue;
      final base = c.k('kMig') *
          push *
          (1 + c.k('kMob') * mob) *
          mod(s, 'migration');
      final raw = [
        for (final o in options) p.size * base * o.gap * (o.spore ? sporeRate : 1),
      ];
      final sum = raw.fold(0.0, (a, b) => a + b);
      final scale = sum > c.k('migMaxShare') * p.size
          ? c.k('migMaxShare') * p.size / sum
          : 1.0;
      for (var i = 0; i < options.length; i++) {
        final o = options[i];
        var sent = raw[i] * scale;
        if (find(s, o.to) == null) {
          final dr = regions[o.to];
          if (dr.level == double.infinity) {
            final probe = Pop(s, o.to, 1);
            derive(probe);
            final room = dr.spare * probe.reach / probe.u;
            if (sent > room) sent = room;
          }
          if (sent < c.k('pFound') || newcomerRate(s, o.to) <= 0) continue;
        }
        flows.add((from: p, to: o.to, sent: sent, arrive: sent * o.survive));
      }
    }
    for (final f in flows) {
      f.from.size -= f.sent;
      var t = find(f.from.s, f.to);
      if (t == null) {
        t = Pop(f.from.s, f.to, 0)..startSize = 0;
        derive(t);
        pops.add(t);
      }
      t.size += f.arrive;
      t.migIn += f.arrive;
    }
    pops.removeWhere((p) => p.size < c.k('pMin') && p.migIn == 0);
    for (final p in pops) {
      if (!p.settled && p.size >= c.k('pColony')) {
        p.settled = true;
        if (p.s.isPlayer && everSettled.add(regions[p.region].def.id)) {
          ep += c.k('epColony');
          record.epEarned += c.k('epColony');
        }
      }
    }
    for (final s in species.where((s) => !s.isPlayer && s.present)) {
      if (!pops.any((p) => p.s == s)) {
        s.present = false;
        s.extinct = true;
      }
    }
  }

  // ---- society (T10) and stages (T11) ---------------------------------------

  bool get soc1 =>
      lvl(player, 'intelligence') >= c.ki('socInt') &&
      lvl(player, 'cooperation') >= c.ki('socCoop') &&
      lvl(player, 'communication') >= c.ki('socComm');

  /// GROW-4: the population's normal fed level, capped at 1 (CR-01).
  double sigmaRef(Pop p) {
    final s = p.s;
    final starve = c.k('kStarve') *
        (1 - c.k('kCoop') * lvl(s, 'cooperation')) *
        mod(s, 'starvation');
    final sigmaStar = (c.k('kNatural') +
            c.k('kStress') * p.stress * mod(s, 'stress_deaths') +
            starve) /
        (c.k('kBirth') * p.fit * mod(s, 'births') + starve);
    return math.min(1.0, sigmaStar);
  }

  double targetCohesion(Iterable<Pop> frozen, double pt) {
    // SOC-2 (spec v1.1, CR-01): shortfall below each population's normal
    // fed level, weighted by size.
    var hunger = 0.0;
    for (final p in frozen) {
      final ref = sigmaRef(p);
      hunger += p.startSize * math.max(0.0, ref - p.sigma) / ref;
    }
    hunger /= pt;
    final settled = pops.where((p) => p.s.isPlayer && p.settled).length;
    final spread = math.max(0, settled - c.ki('spreadFree'));
    final gain = (c.k('kCohCoop') * lvl(player, 'cooperation') +
            c.k('kCohComm') * lvl(player, 'communication')) *
        mod(player, 'cohesion');
    return (c.k('cBase') +
            gain -
            c.k('kCohHunger') * hunger -
            c.k('kCohSpread') * spread)
        .clamp(0.0, 1.0);
  }

  void _society(Iterable<Pop> frozen, double pt) {
    cohesionTarget = targetCohesion(frozen, pt);
    cohesion += c.k('kCohRate') * (cohesionTarget - cohesion);
    if (stage >= 3) return;
    if (soc1 && cohesion >= c.k('cMin')) {
      knowledge = math.min(
        c.k('kCiv'),
        knowledge +
            c.k('kKnow') *
                math.sqrt(pt) *
                lvl(player, 'intelligence') *
                (1 + lvl(player, 'communication')) *
                mod(player, 'knowledge'),
      );
    } else {
      knowledge *= 1 - c.k('kDecay');
    }
  }

  void _stages() {
    final es = c.balance['epStage'] as J;
    if (stage == 0) {
      final settled = pops.where((p) => p.s.isPlayer && p.settled).length;
      if (pTotal >= c.k('pComplex') && settled >= c.ki('complexRegions')) {
        stage = 1;
        ep += (es['complex_life'] as num);
        record.stageTick[1] = tick;
      }
    } else if (stage == 1) {
      if (soc1) {
        stage = 2;
        ep += (es['society'] as num);
        record.stageTick[2] = tick;
        societyExists = true;
        cohesion = c.k('cStart');
        knowledge = 0;
      }
    } else if (stage == 2) {
      if (knowledge >= c.k('kCiv') && cohesion >= c.k('cMin')) {
        stage = 3;
        ep += (es['civilization'] as num);
        record.stageTick[3] = tick;
      }
    }
  }

  // ---- rivals ----------------------------------------------------------------

  void _rivalArrivals(int e) {
    final arriving = <Species>[];
    for (final s in species.where((s) => !s.isPlayer)) {
      if (s.present || s.extinct) continue;
      if (s.scheduled && s.arrivalEpoch == e) arriving.add(s);
    }
    final occupiedBefore = [for (final p in pops) p.region];
    for (final s in arriving) {
      final rd = s.rival!;
      var best = <int>[];
      var bestV = -1.0;
      for (var ri = 0; ri < regions.length; ri++) {
        final r = regions[ri];
        // RIV-2 (spec v1.1, CR-02): habitat on normal dials; fit now.
        if (!rd.entry.dials(r.def.t, r.def.h, r.def.f)) continue;
        final probe = Pop(s, ri, 1);
        derive(probe);
        final v = probe.fit * probe.reach;
        if (v > bestV + 1e-12) {
          bestV = v;
          best = [ri];
        } else if ((v - bestV).abs() <= 1e-12) {
          best.add(ri);
        }
      }
      if (best.isEmpty) {
        // RIV-2 fallback: the filter matched nothing (effective dials moved).
        best = [for (var i = 0; i < regions.length; i++) i];
        arrivalFallbacks++;
      }
      final rng = rivalRng[s.id]!;
      final ri = best[rng.intIn(0, best.length - 1)];
      final existing = find(s, ri);
      if (existing == null) pops.add(Pop(s, ri, rd.startPopulation));
      s.present = true;
      s.arrivedAt = e;
    }
    occupiedBefore.length; // read on the state before arrivals (RIV-2)
    for (final s in species.where((s) => !s.isPlayer)) {
      if (s.scheduled || s.present || s.extinct) continue;
      final rd = s.rival!;
      if ((e + 1 >= rd.minEpoch && stage >= rd.minStage) ||
          e + 1 >= rd.maxEpoch) {
        s.scheduled = true;
        s.arrivalEpoch = e + 1;
      }
    }
  }

  double rivalV(Species s) {
    var v = 0.0;
    for (final p in pops.where((p) => p.s == s)) {
      final probe = Pop(s, p.region, 1);
      derive(probe);
      v += p.size *
          probe.fit *
          probe.reach *
          (1 + c.k('kStr') * lvl(s, 'strength')) /
          probe.u;
    }
    return v;
  }

  void _rivalAi(int e) {
    for (final s in species.where((s) => !s.isPlayer && s.present)) {
      if (s.arrivedAt < 0 || e == s.arrivedAt) continue;
      if ((e - s.arrivedAt) % s.rival!.thinkEvery != 0) continue;
      if (s.progress.isNotEmpty) continue;
      final v0 = rivalV(s);
      if (v0 <= 0) continue;
      final rng = rivalRng[s.id]!;
      String? best;
      var bestScore = -double.infinity;
      for (final t in s.rival!.aiTraits) {
        if (lvl(s, t) + developingOf(s, t) >= c.maxLevel[t]!) continue;
        s.base[t] = (s.base[t] ?? 0) + 1;
        refresh(s);
        final v1 = rivalV(s);
        s.base[t] = s.base[t]! - 1;
        refresh(s);
        final score = (v1 - v0) / v0 + s.rival!.noise * rng.next();
        if (score > bestScore) {
          bestScore = score;
          best = t;
        }
      }
      if (best != null && bestScore > 0) {
        s.progress.add(Progress(best, c.ki('rivalDevTicks'), bought: false));
      }
    }
  }

  /// Runs to the end of the era (or extinction).
  RunRecord run() {
    final eraTicks = c.ki('ticksPerEpoch') * epochs;
    while (!ended && tick < eraTicks) {
      step();
    }
    return record;
  }
}
