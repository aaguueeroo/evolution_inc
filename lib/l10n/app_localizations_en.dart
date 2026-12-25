// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get titleTagline =>
      'Seed a world. Guide its genes. Let nature decide.';

  @override
  String titleSaveCard(
    String origin,
    String epoch,
    String total,
    String stage,
  ) {
    return 'Saved era · $origin · Epoch $epoch of $total · $stage';
  }

  @override
  String get titleContinue => 'Continue';

  @override
  String get titleNewRun => 'New era';

  @override
  String get titleNotebook => 'Notebook';

  @override
  String get titleLeaderboard => 'Best eras';

  @override
  String get titleSettings => 'Settings';

  @override
  String get titleSaveError =>
      'Your saved era couldn\'t be loaded. You can start a new one.';

  @override
  String get titleSaveIncompatible =>
      'Your saved era is from an older version and can\'t continue. Its score is in Best eras.';

  @override
  String get dialogReplaceSaveTitle => 'Start a new era?';

  @override
  String get dialogReplaceSaveBody =>
      'Your saved era ends now and gets its score.';

  @override
  String get dialogReplaceSaveFailed =>
      'Your saved era couldn\'t be ended and is still here. Freeing space on your phone may help.';

  @override
  String get dialogReplaceSaveConfirm => 'Start new era';

  @override
  String get dialogReplaceSaveCancel => 'Keep playing it';

  @override
  String get originTitle => 'Choose your origin';

  @override
  String originChoose(String origin) {
    return 'Choose $origin';
  }

  @override
  String a11yOriginCard(
    String origin,
    String index,
    String count,
    String selected,
  ) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', selected',
      'other': '',
    });
    return '$origin, $index of $count$_temp0';
  }

  @override
  String get difficultyLabel => 'Difficulty';

  @override
  String get difficultyGentle => 'Gentle';

  @override
  String get difficultyNormal => 'Normal';

  @override
  String get difficultyHarsh => 'Harsh';

  @override
  String get difficultyGentleHelp =>
      'Fewer rivals and events, and predators kill less.';

  @override
  String get difficultyNormalHelp =>
      'More numerous rivals, more events. Surviving takes effort.';

  @override
  String get difficultyHarshHelp =>
      'Rivals come early, in great numbers, and hunt far more.';

  @override
  String a11yDifficulty(String level) {
    return 'Difficulty, $level';
  }

  @override
  String a11yDifficultyRow(String level, String selected, String help) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', selected',
      'other': '',
    });
    return '$level$_temp0, $help';
  }

  @override
  String get originAirPro => 'Crosses closed routes';

  @override
  String get originAirCon => 'No extra food';

  @override
  String get originFirePro => 'Heat feeds it';

  @override
  String get originFireCon => 'Weak in the cold';

  @override
  String get originEarthPro => 'Rock feeds it';

  @override
  String get originEarthCon => 'Needs Mobility soon';

  @override
  String get originWaterPro => 'Adapts faster to climate';

  @override
  String get originWaterCon => 'Rivals want its home';

  @override
  String a11yOriginPro(String text) {
    return 'strong: $text';
  }

  @override
  String a11yOriginCon(String text) {
    return 'weak: $text';
  }

  @override
  String originBar(String trait, String ability) {
    return '$trait +1 · $ability';
  }

  @override
  String get firstStart => 'Good first start';

  @override
  String get placementTitle => 'Where does life begin?';

  @override
  String get placementHint => 'Tap a bright region to see it.';

  @override
  String placementNotStart(String origin) {
    return '$origin life can\'t start there.';
  }

  @override
  String get placementTagFits => 'Fits well';

  @override
  String get placementTagHot => 'Too hot';

  @override
  String get placementTagCold => 'Too cold';

  @override
  String get placementFitGood => 'Your life fits well here.';

  @override
  String get placementFitCold => 'Cold will slow your life here.';

  @override
  String get placementFitHeat => 'Heat will slow your life here.';

  @override
  String get placementBestClimate => 'No heat or cold to fight here.';

  @override
  String get placementBestHeat => 'Heat doesn\'t slow your life here.';

  @override
  String get placementBestCold => 'Cold doesn\'t slow your life here.';

  @override
  String get placementBestFood => 'Your life reaches the most food here.';

  @override
  String placementFitReach(String pct) {
    return 'Rough ground: you reach $pct of the food.';
  }

  @override
  String get placementPlace => 'Place life here';

  @override
  String a11yRegionStart(
    String region,
    String best,
    String temperature,
    String terrain,
    String fit,
    String food,
    String pct,
  ) {
    String _temp0 = intl.Intl.selectLogic(best, {
      'true': ', good first start',
      'other': '',
    });
    return '$region, you can start here$_temp0, $temperature, $terrain, $fit, food $food of 5, $pct within reach';
  }

  @override
  String get a11yFitGood => 'fits well';

  @override
  String get a11yFitHot => 'too hot';

  @override
  String get a11yFitCold => 'too cold';

  @override
  String a11yRegionNotStart(String region) {
    return '$region, you can\'t start here';
  }

  @override
  String hudEp(String ep) {
    return '$ep EP';
  }

  @override
  String get hudPaused => 'Paused';

  @override
  String get dockGenes => 'Genes';

  @override
  String a11yHudEpoch(String epoch, String total) {
    return 'Epoch $epoch of $total';
  }

  @override
  String a11yHudEp(String ep, String rate) {
    return '$ep Evolution Points, plus $rate per second';
  }

  @override
  String a11yHudPopulation(String population, String trend) {
    return 'Your species: $population, $trend';
  }

  @override
  String get a11yTrendUp => 'growing';

  @override
  String get a11yTrendDown => 'shrinking';

  @override
  String get a11yTrendFlat => 'steady';

  @override
  String get a11yCohesionOk => 'enough';

  @override
  String get a11yCohesionLow => 'too low';

  @override
  String a11ySpeed(String speed, String selected) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', selected',
      'other': '',
    });
    return 'Speed, $speed$_temp0';
  }

  @override
  String get speedPause => 'Pause';

  @override
  String get speedPlay => 'Play';

  @override
  String a11yGenesBadge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: ', $n good picks to develop',
      one: ', 1 good pick to develop',
      zero: '',
    );
    return 'Genes$_temp0';
  }

  @override
  String a11yRegion(
    String region,
    String temperature,
    String terrain,
    String food,
    String yourPopulation,
    String rivals,
  ) {
    return '$region, $temperature, $terrain, food $food of 5, $yourPopulation, $rivals';
  }

  @override
  String a11yRegionYours(String population, String band) {
    return 'your population $population, $band';
  }

  @override
  String get a11yRegionNoneYours => 'no population of yours';

  @override
  String a11yRegionRivals(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n rival populations',
      one: '1 rival population',
      zero: 'no rivals',
    );
    return '$_temp0';
  }

  @override
  String a11yRoute(String a, String b, String state) {
    return 'Route from $a to $b, $state';
  }

  @override
  String get routeOpen => 'open';

  @override
  String get routeClosed => 'closed';

  @override
  String get routeOpensNext => 'opens next epoch';

  @override
  String get routeClosesNext => 'closes next epoch';

  @override
  String regionFoodLevel(String pct) {
    return 'Food $pct';
  }

  @override
  String get regionEmpty => 'No life of yours here.';

  @override
  String regionLost(String region) {
    return 'You\'ve left $region.';
  }

  @override
  String get regionWhoLives => 'Who lives here';

  @override
  String get regionConditions => 'Conditions';

  @override
  String get regionRoutes => 'Routes';

  @override
  String get regionWhy => 'Why?';

  @override
  String get regionYouLabel => 'Your species';

  @override
  String regionDialNormal(String now, String normal) {
    return '$now (normally $normal)';
  }

  @override
  String regionDialCause(String cause) {
    return 'Because of $cause';
  }

  @override
  String regionWarnedBanner(String event) {
    return '$event next epoch';
  }

  @override
  String regionActiveEvent(String event, String epochs) {
    return '$event · ends in $epochs';
  }

  @override
  String get fedBandAtCapacityHelp =>
      'At capacity is normal for a full region: births and deaths balance.';

  @override
  String whyFit(String pct, String reason) {
    return 'Suits the climate: $pct$reason';
  }

  @override
  String whyFitReasonCold(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '($n steps too cold)',
      one: '(1 step too cold)',
    );
    return '$_temp0';
  }

  @override
  String whyFitReasonHeat(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '($n steps too hot)',
      one: '(1 step too hot)',
    );
    return '$_temp0';
  }

  @override
  String whyReach(String pct) {
    return 'Reaches $pct of the food here';
  }

  @override
  String whyFood(String pct) {
    return 'Gets $pct of the food it needs';
  }

  @override
  String a11yCause(String cause, String sign, String amount) {
    String _temp0 = intl.Intl.selectLogic(sign, {
      'plus': 'plus',
      'other': 'minus',
    });
    return '$cause, $_temp0 $amount';
  }

  @override
  String get genesTitle => 'Genes';

  @override
  String genesSlots(String used, String total) {
    return 'Slots busy: $used of $total';
  }

  @override
  String genesNextAffordable(String epochs) {
    return 'Next gene affordable in about $epochs.';
  }

  @override
  String get genesSlotsBusy =>
      'Both slots are busy. A gene can start when one finishes.';

  @override
  String get genesLegend => 'What the marks mean';

  @override
  String get geneUnknown => 'Not found yet';

  @override
  String get geneOwned => 'Developed';

  @override
  String geneCost(String cost) {
    return '$cost EP';
  }

  @override
  String geneCrossParent(String gene) {
    return '+ $gene';
  }

  @override
  String geneNeeds(String gene) {
    return 'needs $gene';
  }

  @override
  String geneEffectTrait(String trait, String level) {
    return '$trait +1 (level $level)';
  }

  @override
  String geneEffectUpkeep(String pct) {
    return 'Costs $pct more food';
  }

  @override
  String a11yGenePreview(
    int total,
    String helped,
    String unchanged,
    String hurt,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'your $total populations',
      one: 'your population',
    );
    return 'Effect now on $_temp0: helps $helped, no change $unchanged, hurts $hurt';
  }

  @override
  String geneEventBefore(String event) {
    return 'Ready before $event starts';
  }

  @override
  String geneEventAfter(String event) {
    return 'Ready after $event starts';
  }

  @override
  String get geneGoodWhen => 'Good when';

  @override
  String get geneBadWhen => 'Bad when';

  @override
  String genePermanent(String parentA, String parentB) {
    return 'Permanent. You can no longer drop $parentA or $parentB.';
  }

  @override
  String genePermanentOwned(String parentA, String parentB) {
    return 'Permanent. It keeps $parentA and $parentB.';
  }

  @override
  String geneDevelop(String cost) {
    return 'Develop for $cost EP';
  }

  @override
  String get geneDrop => 'Drop gene';

  @override
  String geneRequiredBy(String gene) {
    return '$gene needs it, so it can\'t be dropped.';
  }

  @override
  String dialogDropTitle(String gene) {
    return 'Drop $gene?';
  }

  @override
  String dialogDropBody(String epochs) {
    return 'Its upkeep stops when it\'s gone, in $epochs. You get no EP back.';
  }

  @override
  String dialogDropHurts(int n, String cause) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Without it, $cause would hurt $n of your populations.',
      one: 'Without it, $cause would hurt 1 of your populations.',
    );
    return '$_temp0';
  }

  @override
  String dialogDropHurtsDuring(int n, String cause, String event) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other:
          'Without it, $cause would hurt $n of your populations during $event.',
      one: 'Without it, $cause would hurt 1 of your populations during $event.',
    );
    return '$_temp0';
  }

  @override
  String get dialogDropConfirm => 'Drop gene';

  @override
  String get dialogDropCancel => 'Keep it';

  @override
  String bannerGeneReady(String gene) {
    return '$gene is ready.';
  }

  @override
  String bannerGeneDropped(String gene) {
    return '$gene is gone.';
  }

  @override
  String get speciesTitle => 'Your species';

  @override
  String get speciesTraits => 'Traits';

  @override
  String get speciesUpkeep => 'Upkeep';

  @override
  String speciesUpkeepLine(String pct) {
    return 'Each individual needs $pct of base food.';
  }

  @override
  String get speciesIncome => 'Income';

  @override
  String speciesIncomeLine(
    String rate,
    String fromPopulation,
    String fromHarsh,
  ) {
    return '+$rate EP per second: $fromPopulation from your population, $fromHarsh from harsh places';
  }

  @override
  String get speciesDeveloping => 'Developing now';

  @override
  String a11yTraitRow(String trait, String level, String max) {
    return '$trait, level $level of $max';
  }

  @override
  String get offerTitle => 'A free mutation';

  @override
  String get offerDrawback => 'Comes with';

  @override
  String offerExpires(String epochs) {
    return 'Expires in $epochs';
  }

  @override
  String get offerAccept => 'Accept';

  @override
  String get offerDecline => 'Decline';

  @override
  String get offerDismiss => 'Close';

  @override
  String offerBlocked(String reason) {
    return 'You can\'t take it now: $reason.';
  }

  @override
  String get offerExpired => 'The free mutation faded away.';

  @override
  String get offerWithdrawn => 'The free mutation is no longer possible.';

  @override
  String get warningTitle => 'Next epoch';

  @override
  String get warningGenes => 'See genes';

  @override
  String get warningOk => 'Got it';

  @override
  String get warningRival => 'A new species arrives next epoch.';

  @override
  String bannerEventWarned(String event, String region) {
    return '$event next epoch: $region';
  }

  @override
  String bannerEventStarted(String event, String inRegion) {
    return '$event has begun$inRegion';
  }

  @override
  String bannerEventEnded(String event, String inRegion) {
    return '$event is over$inRegion';
  }

  @override
  String bannerInRegion(String region) {
    return 'in $region';
  }

  @override
  String bannerRivalArrived(String rival, String region) {
    return 'The $rival have arrived in $region.';
  }

  @override
  String bannerRivalEvolved(String rival, String trait) {
    return 'The $rival gained $trait.';
  }

  @override
  String bannerRivalExtinct(String rival) {
    return 'The $rival have died out.';
  }

  @override
  String bannerSettled(String region) {
    return 'New region: $region';
  }

  @override
  String pickupGain(String ep) {
    return '+$ep EP';
  }

  @override
  String get pickupFirstTip => 'Tap to collect';

  @override
  String a11yPickup(String region, int ep) {
    String _temp0 = intl.Intl.pluralLogic(
      ep,
      locale: localeName,
      other: '$ep Evolution Points',
      one: '1 Evolution Point',
    );
    return 'Bonus in $region, $_temp0';
  }

  @override
  String a11yPickupSettled(String region, int ep) {
    String _temp0 = intl.Intl.pluralLogic(
      ep,
      locale: localeName,
      other: '$ep Evolution Points',
      one: '1 Evolution Point',
    );
    return 'New region bonus in $region, $_temp0';
  }

  @override
  String a11yPickupCollected(int ep) {
    String _temp0 = intl.Intl.pluralLogic(
      ep,
      locale: localeName,
      other: '$ep Evolution Points collected',
      one: '1 Evolution Point collected',
    );
    return '$_temp0';
  }

  @override
  String bannerLost(String region, String cause) {
    return 'You\'ve left $region: $cause.';
  }

  @override
  String bannerRejected(String reason) {
    return 'That\'s no longer possible: $reason.';
  }

  @override
  String get stageComplexTitle => 'Complex life';

  @override
  String get stageComplexUnlocks =>
      'Stronger genes are open. The path to a society begins.';

  @override
  String get stageSocietyTitle => 'Society';

  @override
  String get stageSocietyUnlocks =>
      'The last genes are open. Keep it together and knowledge will grow.';

  @override
  String stageSheetNext(String stage) {
    return 'Next: $stage';
  }

  @override
  String stageSheetThen(String stage) {
    return 'Then: $stage';
  }

  @override
  String stageCheckPopulation(
    String population,
    String regions,
    String current,
    String currentRegions,
  ) {
    return '$population across $regions regions · you have $current in $currentRegions';
  }

  @override
  String stageCheckTrait(String trait, String level, String current) {
    return '$trait $level · you have $current';
  }

  @override
  String stageCheckKnowledge(String required, String current) {
    return 'Knowledge $required · you have $current';
  }

  @override
  String get stageCheckDone => 'done';

  @override
  String stageCivSince(String epoch) {
    return 'Civilization since epoch $epoch';
  }

  @override
  String get societyStatusForming => 'At a standstill';

  @override
  String get societyStatusHolding => 'Holding together';

  @override
  String get societyStatusFalling => 'Falling apart';

  @override
  String societyCohesion(String value, String min) {
    return 'Cohesion $value · needs $min';
  }

  @override
  String societyCohesionMoving(String target) {
    return 'On its way to $target: it changes little by little.';
  }

  @override
  String get societyKnowledge => 'Knowledge toward Civilization';

  @override
  String societyKnowledgeRate(String rate) {
    return '+$rate per second';
  }

  @override
  String get societyKnowledgeStopped => 'Stopped: cohesion is too low';

  @override
  String get societyTipHunger =>
      'Hunger costs the most cohesion now. Efficiency or Cooperation eases it.';

  @override
  String get societyTipSpread =>
      'Living in so many regions costs the most cohesion. Cooperation and Communication make up for it.';

  @override
  String get civTitle => 'Civilization';

  @override
  String get civBody =>
      'Your society has become a civilization. Every epoch from now still adds to your score.';

  @override
  String get civKeepGoing => 'Keep going';

  @override
  String get civEndNow => 'End the era now';

  @override
  String get pauseTitle => 'Paused';

  @override
  String pauseEra(String origin, String difficulty) {
    return '$origin · $difficulty';
  }

  @override
  String get pauseResume => 'Resume';

  @override
  String get pauseHowToPlay => 'How to play';

  @override
  String get pauseSettings => 'Settings';

  @override
  String get pauseEndRun => 'End this era';

  @override
  String get pauseSaveQuit => 'Save and quit';

  @override
  String get dialogEndRunTitle => 'End this era?';

  @override
  String get dialogEndRunBody =>
      'Your era ends now and gets its score. You can\'t continue it.';

  @override
  String get dialogEndRunConfirm => 'End era';

  @override
  String get dialogEndRunCancel => 'Keep playing';

  @override
  String summaryStoryCiv(String origin, String epoch) {
    return 'Your $origin species built a civilization in epoch $epoch and lasted to the end of the era.';
  }

  @override
  String summaryStoryCivEnded(String origin, String epoch, String end) {
    return 'Your $origin species built a civilization in epoch $epoch. You closed the era in epoch $end.';
  }

  @override
  String summaryStorySociety(String origin) {
    return 'Your $origin species formed a society and lived to the end of the era.';
  }

  @override
  String summaryStorySurvivor(String origin) {
    return 'Your $origin species lived to the end of the era.';
  }

  @override
  String summaryStoryExtinct(String origin, String epoch, String cause) {
    return 'Your $origin species died out in epoch $epoch: $cause.';
  }

  @override
  String get summaryScore => 'Score';

  @override
  String get summaryPartStage => 'Stage reached';

  @override
  String get summaryPartEpochs => 'Epochs survived';

  @override
  String get summaryPartPeak => 'Peak population';

  @override
  String a11ySummaryPart(String part, String detail, String points) {
    return '$part, $detail, $points points';
  }

  @override
  String summaryFacts(
    String origin,
    String difficulty,
    String seed,
    int genes,
  ) {
    String _temp0 = intl.Intl.pluralLogic(
      genes,
      locale: localeName,
      other: '$genes genes',
      one: '1 gene',
    );
    return '$origin · $difficulty · seed $seed · $_temp0';
  }

  @override
  String summaryNewBest(String difficulty) {
    return 'Your best $difficulty era yet.';
  }

  @override
  String summaryRank(String rank, String difficulty) {
    return 'Number $rank in Best eras, $difficulty.';
  }

  @override
  String get summaryNewRun => 'New era';

  @override
  String get summaryLeaderboard => 'Best eras';

  @override
  String get summaryTitle => 'Back to title';

  @override
  String get leaderboardTitle => 'Best eras';

  @override
  String get leaderboardAll => 'All';

  @override
  String leaderboardRow(String epochs, String peak) {
    return 'Epoch $epochs · peak $peak';
  }

  @override
  String leaderboardEmpty(String difficulty) {
    return 'Finish an era on $difficulty and your score will appear here.';
  }

  @override
  String get leaderboardNewRun => 'Start an era';

  @override
  String get settingsTitle => 'Settings';

  @override
  String get settingsLanguage => 'Language';

  @override
  String get settingsLanguageSystem => 'Same as the phone';

  @override
  String get settingsPauseForDecisions => 'Pause for offers and warnings';

  @override
  String get settingsPauseForDecisionsHelp =>
      'The game stops when a free mutation or a big warning needs your answer.';

  @override
  String get settingsAutoCollect => 'Collect bonuses automatically';

  @override
  String get settingsAutoCollectHelp =>
      'Bonuses on the map collect themselves when their time runs out. No need to tap.';

  @override
  String get settingsHaptics => 'Vibration';

  @override
  String get settingsSound => 'Sounds';

  @override
  String get settingsSoundHelp =>
      'Short sounds and a quiet background. Your own music keeps playing.';

  @override
  String get settingsReduceMotion => 'Reduce motion';

  @override
  String get settingsReduceMotionSystem => 'Same as the phone';

  @override
  String get settingsReduceMotionOn => 'On';

  @override
  String get settingsReduceMotionOff => 'Off';

  @override
  String get settingsTutorialAgain => 'Show the tutorial again';

  @override
  String get settingsTutorialNext => 'It will show in your next era.';

  @override
  String settingsAbout(String version, String content) {
    return 'Version $version · content $content';
  }

  @override
  String get howtoTitle => 'How to play';

  @override
  String get howto1 =>
      '**The goal.** Turn your species into a civilization before the era ends: 24 epochs of one minute at 1×.';

  @override
  String get howto2 =>
      '**Your species.** It starts as one population and grows, spreads and dies on its own. You guide its genes.';

  @override
  String get howto3 =>
      '**The map.** Drag it and pinch to zoom. Tap a region to see who lives there and why they grow or shrink.';

  @override
  String get howto4 =>
      '**EP.** Evolution Points come on their own: a large population and harsh places give more. Tap the bonuses on the map.';

  @override
  String get howto5 =>
      '**Genes.** Spend EP on genes. Each one helps in some places, costs food in all, and makes the next ones cost more.';

  @override
  String get howto6 =>
      '**The world.** The climate shifts, routes open and close, rivals arrive. Big events are warned one epoch ahead.';

  @override
  String get howto7 =>
      '**Society.** Intelligence 3, Cooperation and Communication form a society. The World button shows what you still need.';

  @override
  String get howto8 =>
      '**Civilization.** Knowledge grows while your society holds together. Fill its bar and you have a civilization.';

  @override
  String get tutorial1 =>
      'This is your species. It grows and spreads on its own. The goal: a civilization before the era ends.';

  @override
  String get tutorialMap =>
      'Zoom in with two fingers or this button, then drag the map. Tap a region to see what happens there.';

  @override
  String get tutorial2 =>
      'You have EP for a gene. Choose it in Genes: it helps in some places and costs food in all.';

  @override
  String get tutorial3 =>
      'Hunger and stress push life into new regions. Each one leaves a bonus on the map: tap it.';

  @override
  String get tutorialMigrationDone =>
      'Hunger and stress push life into new regions.';

  @override
  String get tutorial4 =>
      'Complex life. The way to a civilization is a society: see what it needs here or in World.';

  @override
  String tutorial5(String cause) {
    return 'A gene against $cause, developed now, is ready in time. When it\'s over, you can drop it in Genes.';
  }

  @override
  String get tutorial6 =>
      'Fill the knowledge bar and you have a civilization. It only grows while cohesion holds.';

  @override
  String get tutorialNext => 'Next';

  @override
  String get tutorialSkip => 'Skip tutorial';

  @override
  String geneReadyInNode(String epochs) {
    return '$epochs';
  }

  @override
  String geneReadyIn(String epochs) {
    return 'Ready in $epochs';
  }

  @override
  String geneDropsInNode(String epochs) {
    return '$epochs';
  }

  @override
  String geneDropsIn(String epochs) {
    return 'Drops in $epochs';
  }

  @override
  String blockedNeeds(String gene) {
    return 'Needs $gene';
  }

  @override
  String blockedStage(String stage) {
    return 'Opens at $stage';
  }

  @override
  String blockedMaxed(String trait) {
    return '$trait is at its highest';
  }

  @override
  String get blockedSlots => 'Both slots are busy';

  @override
  String blockedEp(int n, String left) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Needs $left more EP',
      one: 'Needs 1 more EP',
    );
    return '$_temp0';
  }

  @override
  String get modBirths => 'Births';

  @override
  String get modStarvation => 'Hunger deaths';

  @override
  String get modStressDeaths => 'Deaths from heat and cold';

  @override
  String get modMigration => 'Migration';

  @override
  String get modTransitLoss => 'Losses on the way';

  @override
  String get modCohesion => 'Cohesion gain';

  @override
  String get modKnowledge => 'Knowledge';

  @override
  String get modUpkeep => 'Upkeep';

  @override
  String get modPredationLoss => 'Losses to hunters';

  @override
  String geneEffectModifier(String name, String change) {
    return '$name $change';
  }

  @override
  String get causeBirths => 'Births';

  @override
  String get causeNatural => 'Old age';

  @override
  String get causeHeat => 'Heat';

  @override
  String get causeCold => 'Cold';

  @override
  String get causeHunger => 'Hunger';

  @override
  String causePredation(String rival) {
    return 'Hunted by $rival';
  }

  @override
  String causeEvent(String event) {
    return '$event';
  }

  @override
  String causeMigrationIn(String region) {
    return 'Arrived from $region';
  }

  @override
  String causeMigrationOut(String region) {
    return 'Left for $region';
  }

  @override
  String get causeTransit => 'Lost on the way';

  @override
  String get causeDwindled => 'Too few to last';

  @override
  String get causeMutation => 'Free mutation';

  @override
  String get causePlacement => 'Placed';

  @override
  String get tempM3 => 'Glacial';

  @override
  String get tempM2 => 'Frozen';

  @override
  String get tempM1 => 'Cold';

  @override
  String get temp0 => 'Mild';

  @override
  String get tempP1 => 'Hot';

  @override
  String get tempP2 => 'Scorching';

  @override
  String get tempP3 => 'Infernal';

  @override
  String get terrain0 => 'Open';

  @override
  String get terrain1 => 'Broken';

  @override
  String get terrain2 => 'Rugged';

  @override
  String get terrain3 => 'Extreme';

  @override
  String foodN(String n) {
    return 'Food $n';
  }

  @override
  String get stageCells => 'Cells';

  @override
  String get stageComplexLife => 'Complex life';

  @override
  String get stageSociety => 'Society';

  @override
  String get stageCivilization => 'Civilization';

  @override
  String get fedThriving => 'Thriving';

  @override
  String get fedAtCapacity => 'At capacity';

  @override
  String get fedStarving => 'Starving';

  @override
  String get cohesionTermBase => 'Base';

  @override
  String get cohesionTermCooperation => 'Cooperation';

  @override
  String get cohesionTermCommunication => 'Communication';

  @override
  String get cohesionTermHunger => 'Hunger';

  @override
  String cohesionTermSpread(String n) {
    return 'Spread over $n regions';
  }

  @override
  String get tierExtinct => 'Extinct';

  @override
  String get tierSurvivor => 'Survivor';

  @override
  String get tierSociety => 'Society';

  @override
  String get tierCivilization => 'Civilization';

  @override
  String get legendUnknown => 'Not found yet';

  @override
  String get legendLock => 'Not available yet; tap it to see why';

  @override
  String get legendRing => 'Developing';

  @override
  String get legendCheck => 'Developed';

  @override
  String get legendDouble => 'Combination gene, permanent';

  @override
  String a11yMap(String count) {
    return 'Map, $count regions';
  }

  @override
  String a11yGeneNode(String gene, String trait, String level, String status) {
    return '$gene, $trait level $level, $status';
  }

  @override
  String get a11yFedAtCapacity => 'At capacity, normal for a full region';

  @override
  String a11yEraBar(String done, String total) {
    return '$done of $total epochs passed';
  }

  @override
  String get a11yClose => 'Close';

  @override
  String get a11yBack => 'Back';

  @override
  String get a11yWhyShow => 'Why, show causes';

  @override
  String get a11yWhyHide => 'Why, hide causes';

  @override
  String get originAir => 'Air';

  @override
  String get originFire => 'Fire';

  @override
  String get originEarth => 'Earth';

  @override
  String get originWater => 'Water';

  @override
  String unitEpochs(String value) {
    return '$value epochs';
  }

  @override
  String get unitOneEpoch => '1 epoch';

  @override
  String logEpoch(String epoch) {
    return 'Epoch $epoch';
  }

  @override
  String get logEmpty => 'Nothing has happened yet.';

  @override
  String logLifePlaced(String region) {
    return 'Life began in $region.';
  }

  @override
  String logPopulation(String region, String from, String to) {
    return '$region: $from → $to';
  }

  @override
  String logBack(String region) {
    return 'Your species is back in $region.';
  }

  @override
  String logRivalSpread(String rival, String region) {
    return 'The $rival spread to $region.';
  }

  @override
  String logRivalLeft(String rival, String region) {
    return 'The $rival left $region.';
  }

  @override
  String logOfferMade(String gene) {
    return 'A free mutation was offered: $gene.';
  }

  @override
  String logStage(String stage) {
    return 'New stage: $stage.';
  }

  @override
  String logSociety(String status) {
    return 'Society: $status.';
  }

  @override
  String logWarmer(String region, String temperature) {
    return 'Warmer in $region: $temperature.';
  }

  @override
  String logColder(String region, String temperature) {
    return 'Colder in $region: $temperature.';
  }

  @override
  String logMoreFood(String region) {
    return 'More food in $region.';
  }

  @override
  String logLessFood(String region) {
    return 'Less food in $region.';
  }

  @override
  String a11yLogPopulation(
    String region,
    String from,
    String to,
    String causes,
  ) {
    return '$region: from $from to $to. $causes';
  }

  @override
  String summaryStoryClosed(String end, String origin) {
    return 'You closed the era in epoch $end, with your $origin species still alive.';
  }

  @override
  String get summaryStorySaved =>
      'This era was saved by an older version and scored as it stood.';

  @override
  String get summaryCauseCold => 'the cold took its last population';

  @override
  String get summaryCauseHeat => 'the heat took its last population';

  @override
  String get summaryCauseHunger => 'hunger took its last population';

  @override
  String summaryCausePredation(String rival) {
    return 'the $rival hunted its last population';
  }

  @override
  String summaryCauseEvent(String event) {
    return '$event took its last population';
  }

  @override
  String get summaryCauseDwindled => 'too few were left to carry on';

  @override
  String get summaryCauseOther => 'it lost its last population';

  @override
  String summaryWornCold(String from) {
    return 'the cold wore it down from epoch $from';
  }

  @override
  String summaryWornHeat(String from) {
    return 'the heat wore it down from epoch $from';
  }

  @override
  String summaryWornHunger(String from) {
    return 'hunger wore it down from epoch $from';
  }

  @override
  String summaryWornPredation(String rival, String from) {
    return 'the $rival hunted it down from epoch $from';
  }

  @override
  String summaryWornEvent(String event, String from) {
    return '$event wore it down from epoch $from';
  }

  @override
  String summaryFactsShort(String origin, String difficulty, String seed) {
    return '$origin · $difficulty · seed $seed';
  }

  @override
  String summaryMarkerArrival(String rival) {
    return 'The $rival arrive';
  }

  @override
  String get summaryMarkerExtinct => 'Extinction';

  @override
  String a11ySummaryMarker(String what, String epoch) {
    return '$what, epoch $epoch';
  }

  @override
  String a11ySummaryTimeline(String items) {
    return 'Timeline: $items';
  }

  @override
  String a11yLeaderboardRow(
    String rank,
    String tier,
    String score,
    String origin,
    String details,
    String date,
  ) {
    return 'Number $rank: $tier, $score points, $origin, $details, $date';
  }

  @override
  String get dockWorld => 'World';

  @override
  String a11yGenesSlots(int used, String total, String progress) {
    String _temp0 = intl.Intl.pluralLogic(
      used,
      locale: localeName,
      other: 'developing $used of $total, $progress',
      zero: 'nothing developing',
    );
    return '$_temp0';
  }

  @override
  String get a11yMenu => 'Menu';

  @override
  String get a11yZoomIn => 'Zoom in';

  @override
  String get a11yWholeWorld => 'See the whole world';

  @override
  String a11yWorldCondition(String event) {
    return '$event over the whole world';
  }

  @override
  String get worldTabStage => 'Stage';

  @override
  String get worldTabSociety => 'Society';

  @override
  String get worldTabLog => 'Log';

  @override
  String societyNotYet(String level) {
    return 'A society needs Intelligence $level, Cooperation and Communication: genes of the Mind tree.';
  }

  @override
  String get societySeeStage => 'See what\'s missing';

  @override
  String get saveFailed =>
      'Your era couldn\'t be saved. The game will try again.';

  @override
  String get saveFailedTitle => 'Your era isn\'t saved';

  @override
  String get saveFailedBody =>
      'If you quit now, you lose what\'s happened since the last save. Freeing space on your phone may help.';

  @override
  String get saveFailedRetry => 'Try again';

  @override
  String get saveFailedQuit => 'Quit without saving';

  @override
  String a11yWorldBadge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: ', $n new log entries',
      one: ', 1 new log entry',
      zero: '',
    );
    return 'World$_temp0';
  }

  @override
  String a11yStage(String stage) {
    return 'Stage, $stage';
  }

  @override
  String a11yStageSociety(String stage, String cohesionState, String pct) {
    return 'Stage, $stage, cohesion $cohesionState, knowledge $pct of the way to Civilization';
  }

  @override
  String get a11yWorldTabLogNew => 'Log, new entries';

  @override
  String stageCheckCohesion(String required, String current) {
    return 'Cohesion $required · you have $current';
  }

  @override
  String get societyKnowledgeNoTraits =>
      'Stopped: a trait your society needs is missing';

  @override
  String pauseEpoch(String epoch, String total, String stage) {
    return 'Epoch $epoch of $total · $stage';
  }

  @override
  String genePreviewHelps(String n) {
    return 'Helps $n';
  }

  @override
  String genePreviewSame(String n) {
    return 'No change $n';
  }

  @override
  String genePreviewHurts(String n) {
    return 'Hurts $n';
  }

  @override
  String listAnd(String items, String last) {
    return '$items and $last';
  }

  @override
  String get geneLockedNode => 'Locked';

  @override
  String get blockedSlotsNode => 'Slots busy';

  @override
  String get geneUnknownHelp =>
      'Develop the genes that lead to it and it will show itself.';

  @override
  String geneUnknownNeeds(String genes) {
    return 'Develop $genes and it will show itself.';
  }

  @override
  String genePreviewTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Effect now on your $n populations',
      one: 'Effect now on your population',
    );
    return '$_temp0';
  }

  @override
  String geneHelpsIn(String regions) {
    return 'Helps in: $regions';
  }

  @override
  String geneHurtsIn(String regions) {
    return 'Hurts in: $regions';
  }

  @override
  String geneReadyInTime(String epochs, String seconds) {
    return 'Ready in $epochs ($seconds s at 1×)';
  }

  @override
  String a11yGeneReadyInTime(String epochs, int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds seconds',
      one: '1 second',
    );
    return 'Ready in $epochs, $_temp0 at normal speed';
  }

  @override
  String get genesTimeStopped => 'Time stands still while you\'re here.';

  @override
  String get geneTakesNoSlot => 'A free mutation takes no slot.';

  @override
  String get genesPriceNote =>
      'Each gene you have makes the next ones cost more.';

  @override
  String a11yGeneAffordable(String cost) {
    return '$cost EP, you can develop it';
  }

  @override
  String get geneMarkStage => 'Next stage';

  @override
  String get geneMarkStageShort => 'Stage';

  @override
  String geneMarkOpens(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Opens $n regions',
      one: 'Opens 1 region',
    );
    return '$_temp0';
  }

  @override
  String geneMarkOpensOne(String region) {
    return 'Opens $region';
  }

  @override
  String geneMarkOpensShort(int n) {
    return 'Opens $n';
  }

  @override
  String geneMarkSoon(String n) {
    return 'Will help $n';
  }

  @override
  String genePickHelps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Helps $n populations',
      one: 'Helps 1 population',
    );
    return '$_temp0';
  }

  @override
  String genePickWillHelp(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Will help $n populations',
      one: 'Will help 1 population',
    );
    return '$_temp0';
  }

  @override
  String get geneMarkSame => 'No change';

  @override
  String get a11yGeneMarkStage => 'brings the next stage closer';

  @override
  String a11yGeneMarkHelps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'helps $n of your populations',
      one: 'helps 1 of your populations',
    );
    return '$_temp0';
  }

  @override
  String a11yGeneMarkHurts(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'hurts $n of your populations',
      one: 'hurts 1 of your populations',
    );
    return '$_temp0';
  }

  @override
  String a11yGeneMarkOpens(String regions) {
    return 'your species could also live in $regions';
  }

  @override
  String a11yGeneMarkSoon(String event, int n) {
    return 'during $event, helps $n of your populations';
  }

  @override
  String get a11yGeneMarkSame => 'changes nothing now';

  @override
  String get genePick => 'Good pick now';

  @override
  String get genePickSave => 'Worth saving for';

  @override
  String genePickEvent(String event) {
    return 'Good for $event';
  }

  @override
  String get a11yGenePick => 'good pick now';

  @override
  String get a11yGenePickSave => 'worth saving for';

  @override
  String a11yGenePickEvent(String event) {
    return 'good for $event';
  }

  @override
  String geneOpensIn(String regions) {
    return 'Your species could also live in: $regions';
  }

  @override
  String get genesPicks => 'Good picks now';

  @override
  String get genesPicksNote =>
      'Only advice: it changes with the world. Every gene costs food everywhere and makes the next ones cost more.';

  @override
  String get genesNone => 'No good pick right now';

  @override
  String get genesNoneCosts =>
      'Every gene would cost more than it gives, now or soon. Keep your EP: what helps changes with the climate.';

  @override
  String get genesNoneCells =>
      'For now every gene would cost more than it gives. Keep your EP: Complex life opens stronger genes.';

  @override
  String get genesNoneCollapse =>
      'Your species is shrinking, and no new gene can help it recover now. Keep your EP for when one does.';

  @override
  String get genesNoneEraEnds => 'The era will end before a new gene is ready.';

  @override
  String get genesNoneCivilization => 'You have what you need';

  @override
  String get genesNoneCivilizationBody =>
      'Your species is a civilization and needs no new gene for now. Keep your EP in case the world changes.';

  @override
  String a11yGenesTree(String tree, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: ', $n good picks',
      one: ', 1 good pick',
      zero: '',
    );
    return '$tree$_temp0';
  }

  @override
  String get legendPick => 'A good pick, now or soon';

  @override
  String get legendTrait => 'The trait it gives, and the level you would reach';

  @override
  String get legendOpens => 'Your species could live in more regions';

  @override
  String get legendSoon => 'Will help when the coming event starts';

  @override
  String get legendHelps => 'Populations it would help now';

  @override
  String get legendHurts => 'Populations it would hurt';

  @override
  String summaryMissingComplex(String population, String regions, String peak) {
    return 'Complex life needs $population across $regions regions. Your peak was $peak.';
  }

  @override
  String summaryMissingRegions(String population, String regions) {
    return 'Complex life needs $population across $regions regions at the same time.';
  }

  @override
  String summaryMissingSociety(String needs) {
    return 'Missing for a society: $needs.';
  }

  @override
  String summaryNeed(String trait, String level) {
    return '$trait $level';
  }

  @override
  String summaryNeedPartial(String trait, String level, String current) {
    return '$trait $level (you had $current)';
  }

  @override
  String summaryMissingCivilization(String pct) {
    return 'Knowledge reached $pct of what a civilization needs.';
  }

  @override
  String a11yLeaderboardLevel(String level, String selected) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', selected',
      'other': '',
    });
    return 'Difficulty, $level$_temp0';
  }

  @override
  String leaderboardEmptyOrigin(String origin, String difficulty) {
    return 'No $origin eras on $difficulty yet. Finish one and it will appear here.';
  }

  @override
  String a11yLeaderboardFilter(String origin, String selected) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', selected',
      'other': '',
    });
    return '$origin eras$_temp0';
  }

  @override
  String a11yNotebook(String hasNew) {
    String _temp0 = intl.Intl.selectLogic(hasNew, {
      'true': ', new entries',
      'other': '',
    });
    return 'Notebook$_temp0';
  }

  @override
  String get notebookAchievements => 'Achievements';

  @override
  String get notebookGenes => 'Genes';

  @override
  String get notebookWorld => 'World';

  @override
  String a11yNotebookTab(
    String name,
    String done,
    String total,
    String hasNew,
    String selected,
  ) {
    String _temp0 = intl.Intl.selectLogic(hasNew, {
      'true': ', new entries',
      'other': '',
    });
    String _temp1 = intl.Intl.selectLogic(selected, {
      'true': ', selected',
      'other': '',
    });
    return '$name, $done of $total$_temp0$_temp1';
  }

  @override
  String a11yNotebookGroup(String name, String done, String total) {
    return '$name, $done of $total';
  }

  @override
  String get notebookOrigins => 'Origins';

  @override
  String get notebookRivals => 'Rivals';

  @override
  String get notebookEvents => 'Events';

  @override
  String get notebookNoted => 'Noted';

  @override
  String get notebookNew => 'new';

  @override
  String get notebookNotYet => 'Not yet';

  @override
  String get notebookHard => 'hard';

  @override
  String get notebookHidden => 'Hidden achievement';

  @override
  String get notebookHiddenHelp => 'It will show itself when it happens.';

  @override
  String get notebookDate => 'Date';

  @override
  String get notebookOrigin => 'Origin';

  @override
  String get notebookDifficulty => 'Difficulty';

  @override
  String get notebookEpoch => 'Epoch';

  @override
  String get notebookFromRecords => 'From your earlier eras';

  @override
  String notebookProgressOrigins(String n, String total) {
    return '$n of $total origins';
  }

  @override
  String notebookProgressGenes(String n, String total) {
    return '$n of $total genes';
  }

  @override
  String notebookProgressHarsh(String n, String total) {
    return '$n of $total origins on Harsh';
  }

  @override
  String a11yAchievement(
    String name,
    String earned,
    String isNew,
    String hard,
  ) {
    String _temp0 = intl.Intl.selectLogic(earned, {
      'true': ', noted',
      'other': ', not yet',
    });
    String _temp1 = intl.Intl.selectLogic(isNew, {
      'true': ', new',
      'other': '',
    });
    String _temp2 = intl.Intl.selectLogic(hard, {
      'true': ', hard',
      'other': '',
    });
    return '$name$_temp0$_temp1$_temp2';
  }

  @override
  String get notebookFirst => 'First time';

  @override
  String get notebookGeneSeen => 'Not developed yet';

  @override
  String notebookGrowsFrom(String genes) {
    return 'Grows from $genes.';
  }

  @override
  String notebookGrowsFromMore(String genes) {
    return 'Grows from $genes and another gene.';
  }

  @override
  String get notebookCombination => 'Combination gene';

  @override
  String a11yNotebookGene(
    String gene,
    String trait,
    String developed,
    String isNew,
  ) {
    String _temp0 = intl.Intl.selectLogic(developed, {
      'true': 'developed',
      'other': 'not developed yet',
    });
    String _temp1 = intl.Intl.selectLogic(isNew, {
      'true': ', new',
      'other': '',
    });
    return '$gene, $trait, $_temp0$_temp1';
  }

  @override
  String get a11yNotebookUnknownGene => 'Gene not found yet';

  @override
  String get notebookFarthest => 'Farthest stage reached';

  @override
  String get notebookNotPlayed => 'Nothing noted yet';

  @override
  String get notebookOriginUnknownHelp =>
      'It\'s noted when you reach Complex life with this origin.';

  @override
  String get notebookRivalUnknown => 'Rival';

  @override
  String get notebookRivalUnknownHelp =>
      'Other species reach your world as the era goes on.';

  @override
  String get notebookCategoryClimate => 'Climate';

  @override
  String get notebookCategoryFood => 'Food';

  @override
  String get notebookCategoryDisaster => 'Disaster';

  @override
  String get notebookCategoryRoute => 'Route';

  @override
  String get notebookCategoryDisease => 'Disease';

  @override
  String get notebookCategoryCosmic => 'Sky';

  @override
  String get notebookEventUnknownHelp =>
      'It\'s noted when it happens in an era of yours.';

  @override
  String a11yNotebookEntry(String name, String noted, String isNew) {
    String _temp0 = intl.Intl.selectLogic(noted, {
      'true': '',
      'other': ', not noted yet',
    });
    String _temp1 = intl.Intl.selectLogic(isNew, {
      'true': ', new entry',
      'other': '',
    });
    return '$name$_temp0$_temp1';
  }

  @override
  String get notebookEmptyTitle => 'Nothing noted yet';

  @override
  String get notebookEmptyBody =>
      'What your species does and meets is written here, era after era. Tap any mark to read about it.';

  @override
  String get notebookRecovered =>
      'Your notebook couldn\'t be read. This is what was recovered.';

  @override
  String newsNoted(String name) {
    return 'Noted: $name';
  }

  @override
  String newsNotedMore(String name, String n) {
    return 'Noted: $name and $n more';
  }

  @override
  String get summaryNewHere => 'Noted in this era';

  @override
  String summaryNewEntries(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n new entries in your notebook',
      one: '1 new entry in your notebook',
    );
    return '$_temp0';
  }

  @override
  String get summaryOpenNotebook => 'Open the notebook';

  @override
  String get summaryPartsTitle => 'How the score adds up';

  @override
  String summaryNudge(String name) {
    return 'To try: $name.';
  }

  @override
  String summaryTooShort(String n) {
    return 'Not in Best eras: you closed it before epoch $n.';
  }

  @override
  String summaryAgain(String origin) {
    return '$origin again';
  }

  @override
  String a11ySummaryAgain(String origin, String difficulty) {
    return '$origin again, $difficulty, choose where life begins';
  }

  @override
  String get titleSaveIncompatibleShort =>
      'Your saved era is from an older version and can\'t continue. You can start a new one.';

  @override
  String summaryStoryCivExtinct(
    String origin,
    String epoch,
    String end,
    String cause,
  ) {
    return 'Your $origin species built a civilization in epoch $epoch. It died out in epoch $end: $cause.';
  }

  @override
  String get summaryShapedTitle => 'What shaped it';

  @override
  String summaryBestRecovery(String n, String people, int regions) {
    String _temp0 = intl.Intl.pluralLogic(
      regions,
      locale: localeName,
      other: ' · $regions new regions',
      one: ' · 1 new region',
      zero: '',
    );
    return 'Best recovery: epoch $n, +$people$_temp0';
  }

  @override
  String summaryHardestEpoch(String n, String people) {
    return 'Hardest: epoch $n, −$people';
  }

  @override
  String summaryHardestEpochCause(String n, String people, String cause) {
    return 'Hardest: epoch $n, −$people, mostly $cause';
  }

  @override
  String summaryHardestHunters(String rival) {
    return 'the $rival';
  }

  @override
  String get societyNeedsIt => 'A society needs it';

  @override
  String societyKnowledgeFaster(String pct) {
    return 'Knowledge $pct faster';
  }

  @override
  String societyKnowledgeSlower(String pct) {
    return 'Knowledge $pct slower';
  }

  @override
  String get societyStartsKnowledge => 'Starts knowledge';

  @override
  String get societyRaisesCohesion => 'Raises cohesion';

  @override
  String get societyLowersCohesion => 'Lowers cohesion';

  @override
  String get legendSociety => 'Brings the next stage closer';

  @override
  String knowledgeFullIn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Full in about $n epochs at this pace.',
      one: 'Full in under an epoch at this pace.',
    );
    return '$_temp0';
  }

  @override
  String get knowledgeTooSlow =>
      'Too slow for this era. Genes can speed it up.';

  @override
  String genePreviewDuring(String event) {
    return 'During $event';
  }

  @override
  String a11yGenePreviewDuring(
    String event,
    String helped,
    String unchanged,
    String hurt,
  ) {
    return 'During $event: helps $helped, no change $unchanged, hurts $hurt';
  }

  @override
  String get stageSpreadTip =>
      'Life spreads on its own when it\'s hungry or under stress. Mobility helps.';

  @override
  String get stageNeedKnowledge => 'A society that fills its knowledge';

  @override
  String get societyStopsKnowledge => 'Stops knowledge';

  @override
  String get societyLacksCohesion => 'Cohesion too low for knowledge';

  @override
  String get newsDecline => 'Your species is shrinking';

  @override
  String newsDeclineCause(String cause) {
    return 'Your species is shrinking, mostly from $cause';
  }

  @override
  String get behindHeat => 'the heat';

  @override
  String get behindCold => 'the cold';

  @override
  String get behindHunger => 'hunger';

  @override
  String get declineHurts => 'What hurts it';

  @override
  String declineCause(String people, String cause) {
    return '$people fewer than an epoch ago, mostly from $cause.';
  }

  @override
  String declineNoCause(String people) {
    return '$people fewer than an epoch ago, with no single main cause.';
  }

  @override
  String get declineHelps => 'What can help';

  @override
  String declineShort(int n, String left) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$left EP short',
      one: '1 EP short',
    );
    return '$_temp0';
  }

  @override
  String get declineDrop => 'Dropping a gene you don\'t need saves food';

  @override
  String get declineHold =>
      'Nothing quick: hold on in the lands where it lives best';
}
