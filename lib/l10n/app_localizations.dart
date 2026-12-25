import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @titleTagline.
  ///
  /// In en, this message translates to:
  /// **'Seed a world. Guide its genes. Let nature decide.'**
  String get titleTagline;

  /// No description provided for @titleSaveCard.
  ///
  /// In en, this message translates to:
  /// **'Saved era · {origin} · Epoch {epoch} of {total} · {stage}'**
  String titleSaveCard(String origin, String epoch, String total, String stage);

  /// No description provided for @titleContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get titleContinue;

  /// No description provided for @titleNewRun.
  ///
  /// In en, this message translates to:
  /// **'New era'**
  String get titleNewRun;

  /// No description provided for @titleNotebook.
  ///
  /// In en, this message translates to:
  /// **'Notebook'**
  String get titleNotebook;

  /// No description provided for @titleLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Best eras'**
  String get titleLeaderboard;

  /// No description provided for @titleSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get titleSettings;

  /// No description provided for @titleSaveError.
  ///
  /// In en, this message translates to:
  /// **'Your saved era couldn\'t be loaded. You can start a new one.'**
  String get titleSaveError;

  /// No description provided for @titleSaveIncompatible.
  ///
  /// In en, this message translates to:
  /// **'Your saved era is from an older version and can\'t continue. Its score is in Best eras.'**
  String get titleSaveIncompatible;

  /// No description provided for @dialogReplaceSaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Start a new era?'**
  String get dialogReplaceSaveTitle;

  /// No description provided for @dialogReplaceSaveBody.
  ///
  /// In en, this message translates to:
  /// **'Your saved era ends now and gets its score.'**
  String get dialogReplaceSaveBody;

  /// No description provided for @dialogReplaceSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your saved era couldn\'t be ended and is still here. Freeing space on your phone may help.'**
  String get dialogReplaceSaveFailed;

  /// No description provided for @dialogReplaceSaveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Start new era'**
  String get dialogReplaceSaveConfirm;

  /// No description provided for @dialogReplaceSaveCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep playing it'**
  String get dialogReplaceSaveCancel;

  /// No description provided for @originTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose your origin'**
  String get originTitle;

  /// No description provided for @originChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose {origin}'**
  String originChoose(String origin);

  /// No description provided for @a11yOriginCard.
  ///
  /// In en, this message translates to:
  /// **'{origin}, {index} of {count}{selected, select, true{, selected} other{}}'**
  String a11yOriginCard(
    String origin,
    String index,
    String count,
    String selected,
  );

  /// No description provided for @difficultyLabel.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get difficultyLabel;

  /// No description provided for @difficultyGentle.
  ///
  /// In en, this message translates to:
  /// **'Gentle'**
  String get difficultyGentle;

  /// No description provided for @difficultyNormal.
  ///
  /// In en, this message translates to:
  /// **'Normal'**
  String get difficultyNormal;

  /// No description provided for @difficultyHarsh.
  ///
  /// In en, this message translates to:
  /// **'Harsh'**
  String get difficultyHarsh;

  /// No description provided for @difficultyGentleHelp.
  ///
  /// In en, this message translates to:
  /// **'Fewer rivals and events, and predators kill less.'**
  String get difficultyGentleHelp;

  /// No description provided for @difficultyNormalHelp.
  ///
  /// In en, this message translates to:
  /// **'More numerous rivals, more events. Surviving takes effort.'**
  String get difficultyNormalHelp;

  /// No description provided for @difficultyHarshHelp.
  ///
  /// In en, this message translates to:
  /// **'Rivals come early, in great numbers, and hunt far more.'**
  String get difficultyHarshHelp;

  /// No description provided for @a11yDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty, {level}'**
  String a11yDifficulty(String level);

  /// No description provided for @a11yDifficultyRow.
  ///
  /// In en, this message translates to:
  /// **'{level}{selected, select, true{, selected} other{}}, {help}'**
  String a11yDifficultyRow(String level, String selected, String help);

  /// No description provided for @originAirPro.
  ///
  /// In en, this message translates to:
  /// **'Crosses closed routes'**
  String get originAirPro;

  /// No description provided for @originAirCon.
  ///
  /// In en, this message translates to:
  /// **'No extra food'**
  String get originAirCon;

  /// No description provided for @originFirePro.
  ///
  /// In en, this message translates to:
  /// **'Heat feeds it'**
  String get originFirePro;

  /// No description provided for @originFireCon.
  ///
  /// In en, this message translates to:
  /// **'Weak in the cold'**
  String get originFireCon;

  /// No description provided for @originEarthPro.
  ///
  /// In en, this message translates to:
  /// **'Rock feeds it'**
  String get originEarthPro;

  /// No description provided for @originEarthCon.
  ///
  /// In en, this message translates to:
  /// **'Needs Mobility soon'**
  String get originEarthCon;

  /// No description provided for @originWaterPro.
  ///
  /// In en, this message translates to:
  /// **'Adapts faster to climate'**
  String get originWaterPro;

  /// No description provided for @originWaterCon.
  ///
  /// In en, this message translates to:
  /// **'Rivals want its home'**
  String get originWaterCon;

  /// No description provided for @a11yOriginPro.
  ///
  /// In en, this message translates to:
  /// **'strong: {text}'**
  String a11yOriginPro(String text);

  /// No description provided for @a11yOriginCon.
  ///
  /// In en, this message translates to:
  /// **'weak: {text}'**
  String a11yOriginCon(String text);

  /// No description provided for @originBar.
  ///
  /// In en, this message translates to:
  /// **'{trait} +1 · {ability}'**
  String originBar(String trait, String ability);

  /// No description provided for @firstStart.
  ///
  /// In en, this message translates to:
  /// **'Good first start'**
  String get firstStart;

  /// No description provided for @placementTitle.
  ///
  /// In en, this message translates to:
  /// **'Where does life begin?'**
  String get placementTitle;

  /// No description provided for @placementHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a bright region to see it.'**
  String get placementHint;

  /// No description provided for @placementNotStart.
  ///
  /// In en, this message translates to:
  /// **'{origin} life can\'t start there.'**
  String placementNotStart(String origin);

  /// No description provided for @placementTagFits.
  ///
  /// In en, this message translates to:
  /// **'Fits well'**
  String get placementTagFits;

  /// No description provided for @placementTagHot.
  ///
  /// In en, this message translates to:
  /// **'Too hot'**
  String get placementTagHot;

  /// No description provided for @placementTagCold.
  ///
  /// In en, this message translates to:
  /// **'Too cold'**
  String get placementTagCold;

  /// No description provided for @placementFitGood.
  ///
  /// In en, this message translates to:
  /// **'Your life fits well here.'**
  String get placementFitGood;

  /// No description provided for @placementFitCold.
  ///
  /// In en, this message translates to:
  /// **'Cold will slow your life here.'**
  String get placementFitCold;

  /// No description provided for @placementFitHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat will slow your life here.'**
  String get placementFitHeat;

  /// No description provided for @placementBestClimate.
  ///
  /// In en, this message translates to:
  /// **'No heat or cold to fight here.'**
  String get placementBestClimate;

  /// No description provided for @placementBestHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat doesn\'t slow your life here.'**
  String get placementBestHeat;

  /// No description provided for @placementBestCold.
  ///
  /// In en, this message translates to:
  /// **'Cold doesn\'t slow your life here.'**
  String get placementBestCold;

  /// No description provided for @placementBestFood.
  ///
  /// In en, this message translates to:
  /// **'Your life reaches the most food here.'**
  String get placementBestFood;

  /// No description provided for @placementFitReach.
  ///
  /// In en, this message translates to:
  /// **'Rough ground: you reach {pct} of the food.'**
  String placementFitReach(String pct);

  /// No description provided for @placementPlace.
  ///
  /// In en, this message translates to:
  /// **'Place life here'**
  String get placementPlace;

  /// No description provided for @a11yRegionStart.
  ///
  /// In en, this message translates to:
  /// **'{region}, you can start here{best, select, true{, good first start} other{}}, {temperature}, {terrain}, {fit}, food {food} of 5, {pct} within reach'**
  String a11yRegionStart(
    String region,
    String best,
    String temperature,
    String terrain,
    String fit,
    String food,
    String pct,
  );

  /// No description provided for @a11yFitGood.
  ///
  /// In en, this message translates to:
  /// **'fits well'**
  String get a11yFitGood;

  /// No description provided for @a11yFitHot.
  ///
  /// In en, this message translates to:
  /// **'too hot'**
  String get a11yFitHot;

  /// No description provided for @a11yFitCold.
  ///
  /// In en, this message translates to:
  /// **'too cold'**
  String get a11yFitCold;

  /// No description provided for @a11yRegionNotStart.
  ///
  /// In en, this message translates to:
  /// **'{region}, you can\'t start here'**
  String a11yRegionNotStart(String region);

  /// No description provided for @hudEp.
  ///
  /// In en, this message translates to:
  /// **'{ep} EP'**
  String hudEp(String ep);

  /// No description provided for @hudPaused.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get hudPaused;

  /// No description provided for @dockGenes.
  ///
  /// In en, this message translates to:
  /// **'Genes'**
  String get dockGenes;

  /// No description provided for @a11yHudEpoch.
  ///
  /// In en, this message translates to:
  /// **'Epoch {epoch} of {total}'**
  String a11yHudEpoch(String epoch, String total);

  /// No description provided for @a11yHudEp.
  ///
  /// In en, this message translates to:
  /// **'{ep} Evolution Points, plus {rate} per second'**
  String a11yHudEp(String ep, String rate);

  /// No description provided for @a11yHudPopulation.
  ///
  /// In en, this message translates to:
  /// **'Your species: {population}, {trend}'**
  String a11yHudPopulation(String population, String trend);

  /// No description provided for @a11yTrendUp.
  ///
  /// In en, this message translates to:
  /// **'growing'**
  String get a11yTrendUp;

  /// No description provided for @a11yTrendDown.
  ///
  /// In en, this message translates to:
  /// **'shrinking'**
  String get a11yTrendDown;

  /// No description provided for @a11yTrendFlat.
  ///
  /// In en, this message translates to:
  /// **'steady'**
  String get a11yTrendFlat;

  /// No description provided for @a11yCohesionOk.
  ///
  /// In en, this message translates to:
  /// **'enough'**
  String get a11yCohesionOk;

  /// No description provided for @a11yCohesionLow.
  ///
  /// In en, this message translates to:
  /// **'too low'**
  String get a11yCohesionLow;

  /// No description provided for @a11ySpeed.
  ///
  /// In en, this message translates to:
  /// **'Speed, {speed}{selected, select, true{, selected} other{}}'**
  String a11ySpeed(String speed, String selected);

  /// No description provided for @speedPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get speedPause;

  /// No description provided for @speedPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get speedPlay;

  /// No description provided for @a11yGenesBadge.
  ///
  /// In en, this message translates to:
  /// **'Genes{n, plural, =0{} one{, 1 good pick to develop} other{, {n} good picks to develop}}'**
  String a11yGenesBadge(int n);

  /// No description provided for @a11yRegion.
  ///
  /// In en, this message translates to:
  /// **'{region}, {temperature}, {terrain}, food {food} of 5, {yourPopulation}, {rivals}'**
  String a11yRegion(
    String region,
    String temperature,
    String terrain,
    String food,
    String yourPopulation,
    String rivals,
  );

  /// No description provided for @a11yRegionYours.
  ///
  /// In en, this message translates to:
  /// **'your population {population}, {band}'**
  String a11yRegionYours(String population, String band);

  /// No description provided for @a11yRegionNoneYours.
  ///
  /// In en, this message translates to:
  /// **'no population of yours'**
  String get a11yRegionNoneYours;

  /// No description provided for @a11yRegionRivals.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, =0{no rivals} one{1 rival population} other{{n} rival populations}}'**
  String a11yRegionRivals(int n);

  /// No description provided for @a11yRoute.
  ///
  /// In en, this message translates to:
  /// **'Route from {a} to {b}, {state}'**
  String a11yRoute(String a, String b, String state);

  /// No description provided for @routeOpen.
  ///
  /// In en, this message translates to:
  /// **'open'**
  String get routeOpen;

  /// No description provided for @routeClosed.
  ///
  /// In en, this message translates to:
  /// **'closed'**
  String get routeClosed;

  /// No description provided for @routeOpensNext.
  ///
  /// In en, this message translates to:
  /// **'opens next epoch'**
  String get routeOpensNext;

  /// No description provided for @routeClosesNext.
  ///
  /// In en, this message translates to:
  /// **'closes next epoch'**
  String get routeClosesNext;

  /// No description provided for @regionFoodLevel.
  ///
  /// In en, this message translates to:
  /// **'Food {pct}'**
  String regionFoodLevel(String pct);

  /// No description provided for @regionEmpty.
  ///
  /// In en, this message translates to:
  /// **'No life of yours here.'**
  String get regionEmpty;

  /// No description provided for @regionLost.
  ///
  /// In en, this message translates to:
  /// **'You\'ve left {region}.'**
  String regionLost(String region);

  /// No description provided for @regionWhoLives.
  ///
  /// In en, this message translates to:
  /// **'Who lives here'**
  String get regionWhoLives;

  /// No description provided for @regionConditions.
  ///
  /// In en, this message translates to:
  /// **'Conditions'**
  String get regionConditions;

  /// No description provided for @regionRoutes.
  ///
  /// In en, this message translates to:
  /// **'Routes'**
  String get regionRoutes;

  /// No description provided for @regionWhy.
  ///
  /// In en, this message translates to:
  /// **'Why?'**
  String get regionWhy;

  /// No description provided for @regionYouLabel.
  ///
  /// In en, this message translates to:
  /// **'Your species'**
  String get regionYouLabel;

  /// No description provided for @regionDialNormal.
  ///
  /// In en, this message translates to:
  /// **'{now} (normally {normal})'**
  String regionDialNormal(String now, String normal);

  /// No description provided for @regionDialCause.
  ///
  /// In en, this message translates to:
  /// **'Because of {cause}'**
  String regionDialCause(String cause);

  /// No description provided for @regionWarnedBanner.
  ///
  /// In en, this message translates to:
  /// **'{event} next epoch'**
  String regionWarnedBanner(String event);

  /// No description provided for @regionActiveEvent.
  ///
  /// In en, this message translates to:
  /// **'{event} · ends in {epochs}'**
  String regionActiveEvent(String event, String epochs);

  /// No description provided for @fedBandAtCapacityHelp.
  ///
  /// In en, this message translates to:
  /// **'At capacity is normal for a full region: births and deaths balance.'**
  String get fedBandAtCapacityHelp;

  /// No description provided for @whyFit.
  ///
  /// In en, this message translates to:
  /// **'Suits the climate: {pct}{reason}'**
  String whyFit(String pct, String reason);

  /// No description provided for @whyFitReasonCold.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{(1 step too cold)} other{({n} steps too cold)}}'**
  String whyFitReasonCold(int n);

  /// No description provided for @whyFitReasonHeat.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{(1 step too hot)} other{({n} steps too hot)}}'**
  String whyFitReasonHeat(int n);

  /// No description provided for @whyReach.
  ///
  /// In en, this message translates to:
  /// **'Reaches {pct} of the food here'**
  String whyReach(String pct);

  /// No description provided for @whyFood.
  ///
  /// In en, this message translates to:
  /// **'Gets {pct} of the food it needs'**
  String whyFood(String pct);

  /// No description provided for @a11yCause.
  ///
  /// In en, this message translates to:
  /// **'{cause}, {sign, select, plus{plus} other{minus}} {amount}'**
  String a11yCause(String cause, String sign, String amount);

  /// No description provided for @genesTitle.
  ///
  /// In en, this message translates to:
  /// **'Genes'**
  String get genesTitle;

  /// No description provided for @genesSlots.
  ///
  /// In en, this message translates to:
  /// **'Slots busy: {used} of {total}'**
  String genesSlots(String used, String total);

  /// No description provided for @genesNextAffordable.
  ///
  /// In en, this message translates to:
  /// **'Next gene affordable in about {epochs}.'**
  String genesNextAffordable(String epochs);

  /// No description provided for @genesSlotsBusy.
  ///
  /// In en, this message translates to:
  /// **'Both slots are busy. A gene can start when one finishes.'**
  String get genesSlotsBusy;

  /// No description provided for @genesLegend.
  ///
  /// In en, this message translates to:
  /// **'What the marks mean'**
  String get genesLegend;

  /// No description provided for @geneUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not found yet'**
  String get geneUnknown;

  /// No description provided for @geneOwned.
  ///
  /// In en, this message translates to:
  /// **'Developed'**
  String get geneOwned;

  /// No description provided for @geneCost.
  ///
  /// In en, this message translates to:
  /// **'{cost} EP'**
  String geneCost(String cost);

  /// No description provided for @geneCrossParent.
  ///
  /// In en, this message translates to:
  /// **'+ {gene}'**
  String geneCrossParent(String gene);

  /// No description provided for @geneNeeds.
  ///
  /// In en, this message translates to:
  /// **'needs {gene}'**
  String geneNeeds(String gene);

  /// No description provided for @geneEffectTrait.
  ///
  /// In en, this message translates to:
  /// **'{trait} +1 (level {level})'**
  String geneEffectTrait(String trait, String level);

  /// No description provided for @geneEffectUpkeep.
  ///
  /// In en, this message translates to:
  /// **'Costs {pct} more food'**
  String geneEffectUpkeep(String pct);

  /// No description provided for @a11yGenePreview.
  ///
  /// In en, this message translates to:
  /// **'Effect now on {total, plural, one{your population} other{your {total} populations}}: helps {helped}, no change {unchanged}, hurts {hurt}'**
  String a11yGenePreview(
    int total,
    String helped,
    String unchanged,
    String hurt,
  );

  /// No description provided for @geneEventBefore.
  ///
  /// In en, this message translates to:
  /// **'Ready before {event} starts'**
  String geneEventBefore(String event);

  /// No description provided for @geneEventAfter.
  ///
  /// In en, this message translates to:
  /// **'Ready after {event} starts'**
  String geneEventAfter(String event);

  /// No description provided for @geneGoodWhen.
  ///
  /// In en, this message translates to:
  /// **'Good when'**
  String get geneGoodWhen;

  /// No description provided for @geneBadWhen.
  ///
  /// In en, this message translates to:
  /// **'Bad when'**
  String get geneBadWhen;

  /// No description provided for @genePermanent.
  ///
  /// In en, this message translates to:
  /// **'Permanent. You can no longer drop {parentA} or {parentB}.'**
  String genePermanent(String parentA, String parentB);

  /// No description provided for @genePermanentOwned.
  ///
  /// In en, this message translates to:
  /// **'Permanent. It keeps {parentA} and {parentB}.'**
  String genePermanentOwned(String parentA, String parentB);

  /// No description provided for @geneDevelop.
  ///
  /// In en, this message translates to:
  /// **'Develop for {cost} EP'**
  String geneDevelop(String cost);

  /// No description provided for @geneDrop.
  ///
  /// In en, this message translates to:
  /// **'Drop gene'**
  String get geneDrop;

  /// No description provided for @geneRequiredBy.
  ///
  /// In en, this message translates to:
  /// **'{gene} needs it, so it can\'t be dropped.'**
  String geneRequiredBy(String gene);

  /// No description provided for @dialogDropTitle.
  ///
  /// In en, this message translates to:
  /// **'Drop {gene}?'**
  String dialogDropTitle(String gene);

  /// No description provided for @dialogDropBody.
  ///
  /// In en, this message translates to:
  /// **'Its upkeep stops when it\'s gone, in {epochs}. You get no EP back.'**
  String dialogDropBody(String epochs);

  /// No description provided for @dialogDropHurts.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Without it, {cause} would hurt 1 of your populations.} other{Without it, {cause} would hurt {n} of your populations.}}'**
  String dialogDropHurts(int n, String cause);

  /// No description provided for @dialogDropHurtsDuring.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Without it, {cause} would hurt 1 of your populations during {event}.} other{Without it, {cause} would hurt {n} of your populations during {event}.}}'**
  String dialogDropHurtsDuring(int n, String cause, String event);

  /// No description provided for @dialogDropConfirm.
  ///
  /// In en, this message translates to:
  /// **'Drop gene'**
  String get dialogDropConfirm;

  /// No description provided for @dialogDropCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep it'**
  String get dialogDropCancel;

  /// No description provided for @bannerGeneReady.
  ///
  /// In en, this message translates to:
  /// **'{gene} is ready.'**
  String bannerGeneReady(String gene);

  /// No description provided for @bannerGeneDropped.
  ///
  /// In en, this message translates to:
  /// **'{gene} is gone.'**
  String bannerGeneDropped(String gene);

  /// No description provided for @speciesTitle.
  ///
  /// In en, this message translates to:
  /// **'Your species'**
  String get speciesTitle;

  /// No description provided for @speciesTraits.
  ///
  /// In en, this message translates to:
  /// **'Traits'**
  String get speciesTraits;

  /// No description provided for @speciesUpkeep.
  ///
  /// In en, this message translates to:
  /// **'Upkeep'**
  String get speciesUpkeep;

  /// No description provided for @speciesUpkeepLine.
  ///
  /// In en, this message translates to:
  /// **'Each individual needs {pct} of base food.'**
  String speciesUpkeepLine(String pct);

  /// No description provided for @speciesIncome.
  ///
  /// In en, this message translates to:
  /// **'Income'**
  String get speciesIncome;

  /// No description provided for @speciesIncomeLine.
  ///
  /// In en, this message translates to:
  /// **'+{rate} EP per second: {fromPopulation} from your population, {fromHarsh} from harsh places'**
  String speciesIncomeLine(
    String rate,
    String fromPopulation,
    String fromHarsh,
  );

  /// No description provided for @speciesDeveloping.
  ///
  /// In en, this message translates to:
  /// **'Developing now'**
  String get speciesDeveloping;

  /// No description provided for @a11yTraitRow.
  ///
  /// In en, this message translates to:
  /// **'{trait}, level {level} of {max}'**
  String a11yTraitRow(String trait, String level, String max);

  /// No description provided for @offerTitle.
  ///
  /// In en, this message translates to:
  /// **'A free mutation'**
  String get offerTitle;

  /// No description provided for @offerDrawback.
  ///
  /// In en, this message translates to:
  /// **'Comes with'**
  String get offerDrawback;

  /// No description provided for @offerExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires in {epochs}'**
  String offerExpires(String epochs);

  /// No description provided for @offerAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get offerAccept;

  /// No description provided for @offerDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get offerDecline;

  /// No description provided for @offerDismiss.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get offerDismiss;

  /// No description provided for @offerBlocked.
  ///
  /// In en, this message translates to:
  /// **'You can\'t take it now: {reason}.'**
  String offerBlocked(String reason);

  /// No description provided for @offerExpired.
  ///
  /// In en, this message translates to:
  /// **'The free mutation faded away.'**
  String get offerExpired;

  /// No description provided for @offerWithdrawn.
  ///
  /// In en, this message translates to:
  /// **'The free mutation is no longer possible.'**
  String get offerWithdrawn;

  /// No description provided for @warningTitle.
  ///
  /// In en, this message translates to:
  /// **'Next epoch'**
  String get warningTitle;

  /// No description provided for @warningGenes.
  ///
  /// In en, this message translates to:
  /// **'See genes'**
  String get warningGenes;

  /// No description provided for @warningOk.
  ///
  /// In en, this message translates to:
  /// **'Got it'**
  String get warningOk;

  /// No description provided for @warningRival.
  ///
  /// In en, this message translates to:
  /// **'A new species arrives next epoch.'**
  String get warningRival;

  /// No description provided for @bannerEventWarned.
  ///
  /// In en, this message translates to:
  /// **'{event} next epoch: {region}'**
  String bannerEventWarned(String event, String region);

  /// No description provided for @bannerEventStarted.
  ///
  /// In en, this message translates to:
  /// **'{event} has begun{inRegion}'**
  String bannerEventStarted(String event, String inRegion);

  /// No description provided for @bannerEventEnded.
  ///
  /// In en, this message translates to:
  /// **'{event} is over{inRegion}'**
  String bannerEventEnded(String event, String inRegion);

  /// No description provided for @bannerInRegion.
  ///
  /// In en, this message translates to:
  /// **'in {region}'**
  String bannerInRegion(String region);

  /// No description provided for @bannerRivalArrived.
  ///
  /// In en, this message translates to:
  /// **'The {rival} have arrived in {region}.'**
  String bannerRivalArrived(String rival, String region);

  /// No description provided for @bannerRivalEvolved.
  ///
  /// In en, this message translates to:
  /// **'The {rival} gained {trait}.'**
  String bannerRivalEvolved(String rival, String trait);

  /// No description provided for @bannerRivalExtinct.
  ///
  /// In en, this message translates to:
  /// **'The {rival} have died out.'**
  String bannerRivalExtinct(String rival);

  /// No description provided for @bannerSettled.
  ///
  /// In en, this message translates to:
  /// **'New region: {region}'**
  String bannerSettled(String region);

  /// No description provided for @pickupGain.
  ///
  /// In en, this message translates to:
  /// **'+{ep} EP'**
  String pickupGain(String ep);

  /// No description provided for @pickupFirstTip.
  ///
  /// In en, this message translates to:
  /// **'Tap to collect'**
  String get pickupFirstTip;

  /// No description provided for @a11yPickup.
  ///
  /// In en, this message translates to:
  /// **'Bonus in {region}, {ep, plural, one{1 Evolution Point} other{{ep} Evolution Points}}'**
  String a11yPickup(String region, int ep);

  /// No description provided for @a11yPickupSettled.
  ///
  /// In en, this message translates to:
  /// **'New region bonus in {region}, {ep, plural, one{1 Evolution Point} other{{ep} Evolution Points}}'**
  String a11yPickupSettled(String region, int ep);

  /// No description provided for @a11yPickupCollected.
  ///
  /// In en, this message translates to:
  /// **'{ep, plural, one{1 Evolution Point collected} other{{ep} Evolution Points collected}}'**
  String a11yPickupCollected(int ep);

  /// No description provided for @bannerLost.
  ///
  /// In en, this message translates to:
  /// **'You\'ve left {region}: {cause}.'**
  String bannerLost(String region, String cause);

  /// No description provided for @bannerRejected.
  ///
  /// In en, this message translates to:
  /// **'That\'s no longer possible: {reason}.'**
  String bannerRejected(String reason);

  /// No description provided for @stageComplexTitle.
  ///
  /// In en, this message translates to:
  /// **'Complex life'**
  String get stageComplexTitle;

  /// No description provided for @stageComplexUnlocks.
  ///
  /// In en, this message translates to:
  /// **'Stronger genes are open. The path to a society begins.'**
  String get stageComplexUnlocks;

  /// No description provided for @stageSocietyTitle.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get stageSocietyTitle;

  /// No description provided for @stageSocietyUnlocks.
  ///
  /// In en, this message translates to:
  /// **'The last genes are open. Keep it together and knowledge will grow.'**
  String get stageSocietyUnlocks;

  /// No description provided for @stageSheetNext.
  ///
  /// In en, this message translates to:
  /// **'Next: {stage}'**
  String stageSheetNext(String stage);

  /// No description provided for @stageSheetThen.
  ///
  /// In en, this message translates to:
  /// **'Then: {stage}'**
  String stageSheetThen(String stage);

  /// No description provided for @stageCheckPopulation.
  ///
  /// In en, this message translates to:
  /// **'{population} across {regions} regions · you have {current} in {currentRegions}'**
  String stageCheckPopulation(
    String population,
    String regions,
    String current,
    String currentRegions,
  );

  /// No description provided for @stageCheckTrait.
  ///
  /// In en, this message translates to:
  /// **'{trait} {level} · you have {current}'**
  String stageCheckTrait(String trait, String level, String current);

  /// No description provided for @stageCheckKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge {required} · you have {current}'**
  String stageCheckKnowledge(String required, String current);

  /// No description provided for @stageCheckDone.
  ///
  /// In en, this message translates to:
  /// **'done'**
  String get stageCheckDone;

  /// No description provided for @stageCivSince.
  ///
  /// In en, this message translates to:
  /// **'Civilization since epoch {epoch}'**
  String stageCivSince(String epoch);

  /// No description provided for @societyStatusForming.
  ///
  /// In en, this message translates to:
  /// **'At a standstill'**
  String get societyStatusForming;

  /// No description provided for @societyStatusHolding.
  ///
  /// In en, this message translates to:
  /// **'Holding together'**
  String get societyStatusHolding;

  /// No description provided for @societyStatusFalling.
  ///
  /// In en, this message translates to:
  /// **'Falling apart'**
  String get societyStatusFalling;

  /// No description provided for @societyCohesion.
  ///
  /// In en, this message translates to:
  /// **'Cohesion {value} · needs {min}'**
  String societyCohesion(String value, String min);

  /// No description provided for @societyCohesionMoving.
  ///
  /// In en, this message translates to:
  /// **'On its way to {target}: it changes little by little.'**
  String societyCohesionMoving(String target);

  /// No description provided for @societyKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge toward Civilization'**
  String get societyKnowledge;

  /// No description provided for @societyKnowledgeRate.
  ///
  /// In en, this message translates to:
  /// **'+{rate} per second'**
  String societyKnowledgeRate(String rate);

  /// No description provided for @societyKnowledgeStopped.
  ///
  /// In en, this message translates to:
  /// **'Stopped: cohesion is too low'**
  String get societyKnowledgeStopped;

  /// No description provided for @societyTipHunger.
  ///
  /// In en, this message translates to:
  /// **'Hunger costs the most cohesion now. Efficiency or Cooperation eases it.'**
  String get societyTipHunger;

  /// No description provided for @societyTipSpread.
  ///
  /// In en, this message translates to:
  /// **'Living in so many regions costs the most cohesion. Cooperation and Communication make up for it.'**
  String get societyTipSpread;

  /// No description provided for @civTitle.
  ///
  /// In en, this message translates to:
  /// **'Civilization'**
  String get civTitle;

  /// No description provided for @civBody.
  ///
  /// In en, this message translates to:
  /// **'Your society has become a civilization. Every epoch from now still adds to your score.'**
  String get civBody;

  /// No description provided for @civKeepGoing.
  ///
  /// In en, this message translates to:
  /// **'Keep going'**
  String get civKeepGoing;

  /// No description provided for @civEndNow.
  ///
  /// In en, this message translates to:
  /// **'End the era now'**
  String get civEndNow;

  /// No description provided for @pauseTitle.
  ///
  /// In en, this message translates to:
  /// **'Paused'**
  String get pauseTitle;

  /// No description provided for @pauseEra.
  ///
  /// In en, this message translates to:
  /// **'{origin} · {difficulty}'**
  String pauseEra(String origin, String difficulty);

  /// No description provided for @pauseResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get pauseResume;

  /// No description provided for @pauseHowToPlay.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get pauseHowToPlay;

  /// No description provided for @pauseSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get pauseSettings;

  /// No description provided for @pauseEndRun.
  ///
  /// In en, this message translates to:
  /// **'End this era'**
  String get pauseEndRun;

  /// No description provided for @pauseSaveQuit.
  ///
  /// In en, this message translates to:
  /// **'Save and quit'**
  String get pauseSaveQuit;

  /// No description provided for @dialogEndRunTitle.
  ///
  /// In en, this message translates to:
  /// **'End this era?'**
  String get dialogEndRunTitle;

  /// No description provided for @dialogEndRunBody.
  ///
  /// In en, this message translates to:
  /// **'Your era ends now and gets its score. You can\'t continue it.'**
  String get dialogEndRunBody;

  /// No description provided for @dialogEndRunConfirm.
  ///
  /// In en, this message translates to:
  /// **'End era'**
  String get dialogEndRunConfirm;

  /// No description provided for @dialogEndRunCancel.
  ///
  /// In en, this message translates to:
  /// **'Keep playing'**
  String get dialogEndRunCancel;

  /// No description provided for @summaryStoryCiv.
  ///
  /// In en, this message translates to:
  /// **'Your {origin} species built a civilization in epoch {epoch} and lasted to the end of the era.'**
  String summaryStoryCiv(String origin, String epoch);

  /// No description provided for @summaryStoryCivEnded.
  ///
  /// In en, this message translates to:
  /// **'Your {origin} species built a civilization in epoch {epoch}. You closed the era in epoch {end}.'**
  String summaryStoryCivEnded(String origin, String epoch, String end);

  /// No description provided for @summaryStorySociety.
  ///
  /// In en, this message translates to:
  /// **'Your {origin} species formed a society and lived to the end of the era.'**
  String summaryStorySociety(String origin);

  /// No description provided for @summaryStorySurvivor.
  ///
  /// In en, this message translates to:
  /// **'Your {origin} species lived to the end of the era.'**
  String summaryStorySurvivor(String origin);

  /// No description provided for @summaryStoryExtinct.
  ///
  /// In en, this message translates to:
  /// **'Your {origin} species died out in epoch {epoch}: {cause}.'**
  String summaryStoryExtinct(String origin, String epoch, String cause);

  /// No description provided for @summaryScore.
  ///
  /// In en, this message translates to:
  /// **'Score'**
  String get summaryScore;

  /// No description provided for @summaryPartStage.
  ///
  /// In en, this message translates to:
  /// **'Stage reached'**
  String get summaryPartStage;

  /// No description provided for @summaryPartEpochs.
  ///
  /// In en, this message translates to:
  /// **'Epochs survived'**
  String get summaryPartEpochs;

  /// No description provided for @summaryPartPeak.
  ///
  /// In en, this message translates to:
  /// **'Peak population'**
  String get summaryPartPeak;

  /// No description provided for @a11ySummaryPart.
  ///
  /// In en, this message translates to:
  /// **'{part}, {detail}, {points} points'**
  String a11ySummaryPart(String part, String detail, String points);

  /// No description provided for @summaryFacts.
  ///
  /// In en, this message translates to:
  /// **'{origin} · {difficulty} · seed {seed} · {genes, plural, =1{1 gene} other{{genes} genes}}'**
  String summaryFacts(String origin, String difficulty, String seed, int genes);

  /// No description provided for @summaryNewBest.
  ///
  /// In en, this message translates to:
  /// **'Your best {difficulty} era yet.'**
  String summaryNewBest(String difficulty);

  /// No description provided for @summaryRank.
  ///
  /// In en, this message translates to:
  /// **'Number {rank} in Best eras, {difficulty}.'**
  String summaryRank(String rank, String difficulty);

  /// No description provided for @summaryNewRun.
  ///
  /// In en, this message translates to:
  /// **'New era'**
  String get summaryNewRun;

  /// No description provided for @summaryLeaderboard.
  ///
  /// In en, this message translates to:
  /// **'Best eras'**
  String get summaryLeaderboard;

  /// No description provided for @summaryTitle.
  ///
  /// In en, this message translates to:
  /// **'Back to title'**
  String get summaryTitle;

  /// No description provided for @leaderboardTitle.
  ///
  /// In en, this message translates to:
  /// **'Best eras'**
  String get leaderboardTitle;

  /// No description provided for @leaderboardAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get leaderboardAll;

  /// No description provided for @leaderboardRow.
  ///
  /// In en, this message translates to:
  /// **'Epoch {epochs} · peak {peak}'**
  String leaderboardRow(String epochs, String peak);

  /// No description provided for @leaderboardEmpty.
  ///
  /// In en, this message translates to:
  /// **'Finish an era on {difficulty} and your score will appear here.'**
  String leaderboardEmpty(String difficulty);

  /// No description provided for @leaderboardNewRun.
  ///
  /// In en, this message translates to:
  /// **'Start an era'**
  String get leaderboardNewRun;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsLanguage.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get settingsLanguage;

  /// No description provided for @settingsLanguageSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get settingsLanguageSystem;

  /// No description provided for @settingsPauseForDecisions.
  ///
  /// In en, this message translates to:
  /// **'Pause for offers and warnings'**
  String get settingsPauseForDecisions;

  /// No description provided for @settingsPauseForDecisionsHelp.
  ///
  /// In en, this message translates to:
  /// **'The game stops when a free mutation or a big warning needs your answer.'**
  String get settingsPauseForDecisionsHelp;

  /// No description provided for @settingsAutoCollect.
  ///
  /// In en, this message translates to:
  /// **'Collect bonuses automatically'**
  String get settingsAutoCollect;

  /// No description provided for @settingsAutoCollectHelp.
  ///
  /// In en, this message translates to:
  /// **'Bonuses on the map collect themselves when their time runs out. No need to tap.'**
  String get settingsAutoCollectHelp;

  /// No description provided for @settingsHaptics.
  ///
  /// In en, this message translates to:
  /// **'Vibration'**
  String get settingsHaptics;

  /// No description provided for @settingsSound.
  ///
  /// In en, this message translates to:
  /// **'Sounds'**
  String get settingsSound;

  /// No description provided for @settingsSoundHelp.
  ///
  /// In en, this message translates to:
  /// **'Short sounds and a quiet background. Your own music keeps playing.'**
  String get settingsSoundHelp;

  /// No description provided for @settingsReduceMotion.
  ///
  /// In en, this message translates to:
  /// **'Reduce motion'**
  String get settingsReduceMotion;

  /// No description provided for @settingsReduceMotionSystem.
  ///
  /// In en, this message translates to:
  /// **'Same as the phone'**
  String get settingsReduceMotionSystem;

  /// No description provided for @settingsReduceMotionOn.
  ///
  /// In en, this message translates to:
  /// **'On'**
  String get settingsReduceMotionOn;

  /// No description provided for @settingsReduceMotionOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get settingsReduceMotionOff;

  /// No description provided for @settingsTutorialAgain.
  ///
  /// In en, this message translates to:
  /// **'Show the tutorial again'**
  String get settingsTutorialAgain;

  /// No description provided for @settingsTutorialNext.
  ///
  /// In en, this message translates to:
  /// **'It will show in your next era.'**
  String get settingsTutorialNext;

  /// No description provided for @settingsAbout.
  ///
  /// In en, this message translates to:
  /// **'Version {version} · content {content}'**
  String settingsAbout(String version, String content);

  /// No description provided for @howtoTitle.
  ///
  /// In en, this message translates to:
  /// **'How to play'**
  String get howtoTitle;

  /// No description provided for @howto1.
  ///
  /// In en, this message translates to:
  /// **'**The goal.** Turn your species into a civilization before the era ends: 24 epochs of one minute at 1×.'**
  String get howto1;

  /// No description provided for @howto2.
  ///
  /// In en, this message translates to:
  /// **'**Your species.** It starts as one population and grows, spreads and dies on its own. You guide its genes.'**
  String get howto2;

  /// No description provided for @howto3.
  ///
  /// In en, this message translates to:
  /// **'**The map.** Drag it and pinch to zoom. Tap a region to see who lives there and why they grow or shrink.'**
  String get howto3;

  /// No description provided for @howto4.
  ///
  /// In en, this message translates to:
  /// **'**EP.** Evolution Points come on their own: a large population and harsh places give more. Tap the bonuses on the map.'**
  String get howto4;

  /// No description provided for @howto5.
  ///
  /// In en, this message translates to:
  /// **'**Genes.** Spend EP on genes. Each one helps in some places, costs food in all, and makes the next ones cost more.'**
  String get howto5;

  /// No description provided for @howto6.
  ///
  /// In en, this message translates to:
  /// **'**The world.** The climate shifts, routes open and close, rivals arrive. Big events are warned one epoch ahead.'**
  String get howto6;

  /// No description provided for @howto7.
  ///
  /// In en, this message translates to:
  /// **'**Society.** Intelligence 3, Cooperation and Communication form a society. The World button shows what you still need.'**
  String get howto7;

  /// No description provided for @howto8.
  ///
  /// In en, this message translates to:
  /// **'**Civilization.** Knowledge grows while your society holds together. Fill its bar and you have a civilization.'**
  String get howto8;

  /// No description provided for @tutorial1.
  ///
  /// In en, this message translates to:
  /// **'This is your species. It grows and spreads on its own. The goal: a civilization before the era ends.'**
  String get tutorial1;

  /// No description provided for @tutorialMap.
  ///
  /// In en, this message translates to:
  /// **'Zoom in with two fingers or this button, then drag the map. Tap a region to see what happens there.'**
  String get tutorialMap;

  /// No description provided for @tutorial2.
  ///
  /// In en, this message translates to:
  /// **'You have EP for a gene. Choose it in Genes: it helps in some places and costs food in all.'**
  String get tutorial2;

  /// No description provided for @tutorial3.
  ///
  /// In en, this message translates to:
  /// **'Hunger and stress push life into new regions. Each one leaves a bonus on the map: tap it.'**
  String get tutorial3;

  /// No description provided for @tutorialMigrationDone.
  ///
  /// In en, this message translates to:
  /// **'Hunger and stress push life into new regions.'**
  String get tutorialMigrationDone;

  /// No description provided for @tutorial4.
  ///
  /// In en, this message translates to:
  /// **'Complex life. The way to a civilization is a society: see what it needs here or in World.'**
  String get tutorial4;

  /// No description provided for @tutorial5.
  ///
  /// In en, this message translates to:
  /// **'A gene against {cause}, developed now, is ready in time. When it\'s over, you can drop it in Genes.'**
  String tutorial5(String cause);

  /// No description provided for @tutorial6.
  ///
  /// In en, this message translates to:
  /// **'Fill the knowledge bar and you have a civilization. It only grows while cohesion holds.'**
  String get tutorial6;

  /// No description provided for @tutorialNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get tutorialNext;

  /// No description provided for @tutorialSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip tutorial'**
  String get tutorialSkip;

  /// No description provided for @geneReadyInNode.
  ///
  /// In en, this message translates to:
  /// **'{epochs}'**
  String geneReadyInNode(String epochs);

  /// No description provided for @geneReadyIn.
  ///
  /// In en, this message translates to:
  /// **'Ready in {epochs}'**
  String geneReadyIn(String epochs);

  /// No description provided for @geneDropsInNode.
  ///
  /// In en, this message translates to:
  /// **'{epochs}'**
  String geneDropsInNode(String epochs);

  /// No description provided for @geneDropsIn.
  ///
  /// In en, this message translates to:
  /// **'Drops in {epochs}'**
  String geneDropsIn(String epochs);

  /// No description provided for @blockedNeeds.
  ///
  /// In en, this message translates to:
  /// **'Needs {gene}'**
  String blockedNeeds(String gene);

  /// No description provided for @blockedStage.
  ///
  /// In en, this message translates to:
  /// **'Opens at {stage}'**
  String blockedStage(String stage);

  /// No description provided for @blockedMaxed.
  ///
  /// In en, this message translates to:
  /// **'{trait} is at its highest'**
  String blockedMaxed(String trait);

  /// No description provided for @blockedSlots.
  ///
  /// In en, this message translates to:
  /// **'Both slots are busy'**
  String get blockedSlots;

  /// No description provided for @blockedEp.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Needs 1 more EP} other{Needs {left} more EP}}'**
  String blockedEp(int n, String left);

  /// No description provided for @modBirths.
  ///
  /// In en, this message translates to:
  /// **'Births'**
  String get modBirths;

  /// No description provided for @modStarvation.
  ///
  /// In en, this message translates to:
  /// **'Hunger deaths'**
  String get modStarvation;

  /// No description provided for @modStressDeaths.
  ///
  /// In en, this message translates to:
  /// **'Deaths from heat and cold'**
  String get modStressDeaths;

  /// No description provided for @modMigration.
  ///
  /// In en, this message translates to:
  /// **'Migration'**
  String get modMigration;

  /// No description provided for @modTransitLoss.
  ///
  /// In en, this message translates to:
  /// **'Losses on the way'**
  String get modTransitLoss;

  /// No description provided for @modCohesion.
  ///
  /// In en, this message translates to:
  /// **'Cohesion gain'**
  String get modCohesion;

  /// No description provided for @modKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Knowledge'**
  String get modKnowledge;

  /// No description provided for @modUpkeep.
  ///
  /// In en, this message translates to:
  /// **'Upkeep'**
  String get modUpkeep;

  /// No description provided for @modPredationLoss.
  ///
  /// In en, this message translates to:
  /// **'Losses to hunters'**
  String get modPredationLoss;

  /// No description provided for @geneEffectModifier.
  ///
  /// In en, this message translates to:
  /// **'{name} {change}'**
  String geneEffectModifier(String name, String change);

  /// No description provided for @causeBirths.
  ///
  /// In en, this message translates to:
  /// **'Births'**
  String get causeBirths;

  /// No description provided for @causeNatural.
  ///
  /// In en, this message translates to:
  /// **'Old age'**
  String get causeNatural;

  /// No description provided for @causeHeat.
  ///
  /// In en, this message translates to:
  /// **'Heat'**
  String get causeHeat;

  /// No description provided for @causeCold.
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get causeCold;

  /// No description provided for @causeHunger.
  ///
  /// In en, this message translates to:
  /// **'Hunger'**
  String get causeHunger;

  /// No description provided for @causePredation.
  ///
  /// In en, this message translates to:
  /// **'Hunted by {rival}'**
  String causePredation(String rival);

  /// No description provided for @causeEvent.
  ///
  /// In en, this message translates to:
  /// **'{event}'**
  String causeEvent(String event);

  /// No description provided for @causeMigrationIn.
  ///
  /// In en, this message translates to:
  /// **'Arrived from {region}'**
  String causeMigrationIn(String region);

  /// No description provided for @causeMigrationOut.
  ///
  /// In en, this message translates to:
  /// **'Left for {region}'**
  String causeMigrationOut(String region);

  /// No description provided for @causeTransit.
  ///
  /// In en, this message translates to:
  /// **'Lost on the way'**
  String get causeTransit;

  /// No description provided for @causeDwindled.
  ///
  /// In en, this message translates to:
  /// **'Too few to last'**
  String get causeDwindled;

  /// No description provided for @causeMutation.
  ///
  /// In en, this message translates to:
  /// **'Free mutation'**
  String get causeMutation;

  /// No description provided for @causePlacement.
  ///
  /// In en, this message translates to:
  /// **'Placed'**
  String get causePlacement;

  /// No description provided for @tempM3.
  ///
  /// In en, this message translates to:
  /// **'Glacial'**
  String get tempM3;

  /// No description provided for @tempM2.
  ///
  /// In en, this message translates to:
  /// **'Frozen'**
  String get tempM2;

  /// No description provided for @tempM1.
  ///
  /// In en, this message translates to:
  /// **'Cold'**
  String get tempM1;

  /// No description provided for @temp0.
  ///
  /// In en, this message translates to:
  /// **'Mild'**
  String get temp0;

  /// No description provided for @tempP1.
  ///
  /// In en, this message translates to:
  /// **'Hot'**
  String get tempP1;

  /// No description provided for @tempP2.
  ///
  /// In en, this message translates to:
  /// **'Scorching'**
  String get tempP2;

  /// No description provided for @tempP3.
  ///
  /// In en, this message translates to:
  /// **'Infernal'**
  String get tempP3;

  /// No description provided for @terrain0.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get terrain0;

  /// No description provided for @terrain1.
  ///
  /// In en, this message translates to:
  /// **'Broken'**
  String get terrain1;

  /// No description provided for @terrain2.
  ///
  /// In en, this message translates to:
  /// **'Rugged'**
  String get terrain2;

  /// No description provided for @terrain3.
  ///
  /// In en, this message translates to:
  /// **'Extreme'**
  String get terrain3;

  /// No description provided for @foodN.
  ///
  /// In en, this message translates to:
  /// **'Food {n}'**
  String foodN(String n);

  /// No description provided for @stageCells.
  ///
  /// In en, this message translates to:
  /// **'Cells'**
  String get stageCells;

  /// No description provided for @stageComplexLife.
  ///
  /// In en, this message translates to:
  /// **'Complex life'**
  String get stageComplexLife;

  /// No description provided for @stageSociety.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get stageSociety;

  /// No description provided for @stageCivilization.
  ///
  /// In en, this message translates to:
  /// **'Civilization'**
  String get stageCivilization;

  /// No description provided for @fedThriving.
  ///
  /// In en, this message translates to:
  /// **'Thriving'**
  String get fedThriving;

  /// No description provided for @fedAtCapacity.
  ///
  /// In en, this message translates to:
  /// **'At capacity'**
  String get fedAtCapacity;

  /// No description provided for @fedStarving.
  ///
  /// In en, this message translates to:
  /// **'Starving'**
  String get fedStarving;

  /// No description provided for @cohesionTermBase.
  ///
  /// In en, this message translates to:
  /// **'Base'**
  String get cohesionTermBase;

  /// No description provided for @cohesionTermCooperation.
  ///
  /// In en, this message translates to:
  /// **'Cooperation'**
  String get cohesionTermCooperation;

  /// No description provided for @cohesionTermCommunication.
  ///
  /// In en, this message translates to:
  /// **'Communication'**
  String get cohesionTermCommunication;

  /// No description provided for @cohesionTermHunger.
  ///
  /// In en, this message translates to:
  /// **'Hunger'**
  String get cohesionTermHunger;

  /// No description provided for @cohesionTermSpread.
  ///
  /// In en, this message translates to:
  /// **'Spread over {n} regions'**
  String cohesionTermSpread(String n);

  /// No description provided for @tierExtinct.
  ///
  /// In en, this message translates to:
  /// **'Extinct'**
  String get tierExtinct;

  /// No description provided for @tierSurvivor.
  ///
  /// In en, this message translates to:
  /// **'Survivor'**
  String get tierSurvivor;

  /// No description provided for @tierSociety.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get tierSociety;

  /// No description provided for @tierCivilization.
  ///
  /// In en, this message translates to:
  /// **'Civilization'**
  String get tierCivilization;

  /// No description provided for @legendUnknown.
  ///
  /// In en, this message translates to:
  /// **'Not found yet'**
  String get legendUnknown;

  /// No description provided for @legendLock.
  ///
  /// In en, this message translates to:
  /// **'Not available yet; tap it to see why'**
  String get legendLock;

  /// No description provided for @legendRing.
  ///
  /// In en, this message translates to:
  /// **'Developing'**
  String get legendRing;

  /// No description provided for @legendCheck.
  ///
  /// In en, this message translates to:
  /// **'Developed'**
  String get legendCheck;

  /// No description provided for @legendDouble.
  ///
  /// In en, this message translates to:
  /// **'Combination gene, permanent'**
  String get legendDouble;

  /// No description provided for @a11yMap.
  ///
  /// In en, this message translates to:
  /// **'Map, {count} regions'**
  String a11yMap(String count);

  /// No description provided for @a11yGeneNode.
  ///
  /// In en, this message translates to:
  /// **'{gene}, {trait} level {level}, {status}'**
  String a11yGeneNode(String gene, String trait, String level, String status);

  /// No description provided for @a11yFedAtCapacity.
  ///
  /// In en, this message translates to:
  /// **'At capacity, normal for a full region'**
  String get a11yFedAtCapacity;

  /// No description provided for @a11yEraBar.
  ///
  /// In en, this message translates to:
  /// **'{done} of {total} epochs passed'**
  String a11yEraBar(String done, String total);

  /// No description provided for @a11yClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get a11yClose;

  /// No description provided for @a11yBack.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get a11yBack;

  /// No description provided for @a11yWhyShow.
  ///
  /// In en, this message translates to:
  /// **'Why, show causes'**
  String get a11yWhyShow;

  /// No description provided for @a11yWhyHide.
  ///
  /// In en, this message translates to:
  /// **'Why, hide causes'**
  String get a11yWhyHide;

  /// No description provided for @originAir.
  ///
  /// In en, this message translates to:
  /// **'Air'**
  String get originAir;

  /// No description provided for @originFire.
  ///
  /// In en, this message translates to:
  /// **'Fire'**
  String get originFire;

  /// No description provided for @originEarth.
  ///
  /// In en, this message translates to:
  /// **'Earth'**
  String get originEarth;

  /// No description provided for @originWater.
  ///
  /// In en, this message translates to:
  /// **'Water'**
  String get originWater;

  /// No description provided for @unitEpochs.
  ///
  /// In en, this message translates to:
  /// **'{value} epochs'**
  String unitEpochs(String value);

  /// No description provided for @unitOneEpoch.
  ///
  /// In en, this message translates to:
  /// **'1 epoch'**
  String get unitOneEpoch;

  /// No description provided for @logEpoch.
  ///
  /// In en, this message translates to:
  /// **'Epoch {epoch}'**
  String logEpoch(String epoch);

  /// No description provided for @logEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing has happened yet.'**
  String get logEmpty;

  /// No description provided for @logLifePlaced.
  ///
  /// In en, this message translates to:
  /// **'Life began in {region}.'**
  String logLifePlaced(String region);

  /// No description provided for @logPopulation.
  ///
  /// In en, this message translates to:
  /// **'{region}: {from} → {to}'**
  String logPopulation(String region, String from, String to);

  /// No description provided for @logBack.
  ///
  /// In en, this message translates to:
  /// **'Your species is back in {region}.'**
  String logBack(String region);

  /// No description provided for @logRivalSpread.
  ///
  /// In en, this message translates to:
  /// **'The {rival} spread to {region}.'**
  String logRivalSpread(String rival, String region);

  /// No description provided for @logRivalLeft.
  ///
  /// In en, this message translates to:
  /// **'The {rival} left {region}.'**
  String logRivalLeft(String rival, String region);

  /// No description provided for @logOfferMade.
  ///
  /// In en, this message translates to:
  /// **'A free mutation was offered: {gene}.'**
  String logOfferMade(String gene);

  /// No description provided for @logStage.
  ///
  /// In en, this message translates to:
  /// **'New stage: {stage}.'**
  String logStage(String stage);

  /// No description provided for @logSociety.
  ///
  /// In en, this message translates to:
  /// **'Society: {status}.'**
  String logSociety(String status);

  /// No description provided for @logWarmer.
  ///
  /// In en, this message translates to:
  /// **'Warmer in {region}: {temperature}.'**
  String logWarmer(String region, String temperature);

  /// No description provided for @logColder.
  ///
  /// In en, this message translates to:
  /// **'Colder in {region}: {temperature}.'**
  String logColder(String region, String temperature);

  /// No description provided for @logMoreFood.
  ///
  /// In en, this message translates to:
  /// **'More food in {region}.'**
  String logMoreFood(String region);

  /// No description provided for @logLessFood.
  ///
  /// In en, this message translates to:
  /// **'Less food in {region}.'**
  String logLessFood(String region);

  /// No description provided for @a11yLogPopulation.
  ///
  /// In en, this message translates to:
  /// **'{region}: from {from} to {to}. {causes}'**
  String a11yLogPopulation(
    String region,
    String from,
    String to,
    String causes,
  );

  /// No description provided for @summaryStoryClosed.
  ///
  /// In en, this message translates to:
  /// **'You closed the era in epoch {end}, with your {origin} species still alive.'**
  String summaryStoryClosed(String end, String origin);

  /// No description provided for @summaryStorySaved.
  ///
  /// In en, this message translates to:
  /// **'This era was saved by an older version and scored as it stood.'**
  String get summaryStorySaved;

  /// No description provided for @summaryCauseCold.
  ///
  /// In en, this message translates to:
  /// **'the cold took its last population'**
  String get summaryCauseCold;

  /// No description provided for @summaryCauseHeat.
  ///
  /// In en, this message translates to:
  /// **'the heat took its last population'**
  String get summaryCauseHeat;

  /// No description provided for @summaryCauseHunger.
  ///
  /// In en, this message translates to:
  /// **'hunger took its last population'**
  String get summaryCauseHunger;

  /// No description provided for @summaryCausePredation.
  ///
  /// In en, this message translates to:
  /// **'the {rival} hunted its last population'**
  String summaryCausePredation(String rival);

  /// No description provided for @summaryCauseEvent.
  ///
  /// In en, this message translates to:
  /// **'{event} took its last population'**
  String summaryCauseEvent(String event);

  /// No description provided for @summaryCauseDwindled.
  ///
  /// In en, this message translates to:
  /// **'too few were left to carry on'**
  String get summaryCauseDwindled;

  /// No description provided for @summaryCauseOther.
  ///
  /// In en, this message translates to:
  /// **'it lost its last population'**
  String get summaryCauseOther;

  /// No description provided for @summaryWornCold.
  ///
  /// In en, this message translates to:
  /// **'the cold wore it down from epoch {from}'**
  String summaryWornCold(String from);

  /// No description provided for @summaryWornHeat.
  ///
  /// In en, this message translates to:
  /// **'the heat wore it down from epoch {from}'**
  String summaryWornHeat(String from);

  /// No description provided for @summaryWornHunger.
  ///
  /// In en, this message translates to:
  /// **'hunger wore it down from epoch {from}'**
  String summaryWornHunger(String from);

  /// No description provided for @summaryWornPredation.
  ///
  /// In en, this message translates to:
  /// **'the {rival} hunted it down from epoch {from}'**
  String summaryWornPredation(String rival, String from);

  /// No description provided for @summaryWornEvent.
  ///
  /// In en, this message translates to:
  /// **'{event} wore it down from epoch {from}'**
  String summaryWornEvent(String event, String from);

  /// No description provided for @summaryFactsShort.
  ///
  /// In en, this message translates to:
  /// **'{origin} · {difficulty} · seed {seed}'**
  String summaryFactsShort(String origin, String difficulty, String seed);

  /// No description provided for @summaryMarkerArrival.
  ///
  /// In en, this message translates to:
  /// **'The {rival} arrive'**
  String summaryMarkerArrival(String rival);

  /// No description provided for @summaryMarkerExtinct.
  ///
  /// In en, this message translates to:
  /// **'Extinction'**
  String get summaryMarkerExtinct;

  /// No description provided for @a11ySummaryMarker.
  ///
  /// In en, this message translates to:
  /// **'{what}, epoch {epoch}'**
  String a11ySummaryMarker(String what, String epoch);

  /// No description provided for @a11ySummaryTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline: {items}'**
  String a11ySummaryTimeline(String items);

  /// No description provided for @a11yLeaderboardRow.
  ///
  /// In en, this message translates to:
  /// **'Number {rank}: {tier}, {score} points, {origin}, {details}, {date}'**
  String a11yLeaderboardRow(
    String rank,
    String tier,
    String score,
    String origin,
    String details,
    String date,
  );

  /// No description provided for @dockWorld.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get dockWorld;

  /// No description provided for @a11yGenesSlots.
  ///
  /// In en, this message translates to:
  /// **'{used, plural, =0{nothing developing} other{developing {used} of {total}, {progress}}}'**
  String a11yGenesSlots(int used, String total, String progress);

  /// No description provided for @a11yMenu.
  ///
  /// In en, this message translates to:
  /// **'Menu'**
  String get a11yMenu;

  /// No description provided for @a11yZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get a11yZoomIn;

  /// No description provided for @a11yWholeWorld.
  ///
  /// In en, this message translates to:
  /// **'See the whole world'**
  String get a11yWholeWorld;

  /// No description provided for @a11yWorldCondition.
  ///
  /// In en, this message translates to:
  /// **'{event} over the whole world'**
  String a11yWorldCondition(String event);

  /// No description provided for @worldTabStage.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get worldTabStage;

  /// No description provided for @worldTabSociety.
  ///
  /// In en, this message translates to:
  /// **'Society'**
  String get worldTabSociety;

  /// No description provided for @worldTabLog.
  ///
  /// In en, this message translates to:
  /// **'Log'**
  String get worldTabLog;

  /// No description provided for @societyNotYet.
  ///
  /// In en, this message translates to:
  /// **'A society needs Intelligence {level}, Cooperation and Communication: genes of the Mind tree.'**
  String societyNotYet(String level);

  /// No description provided for @societySeeStage.
  ///
  /// In en, this message translates to:
  /// **'See what\'s missing'**
  String get societySeeStage;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Your era couldn\'t be saved. The game will try again.'**
  String get saveFailed;

  /// No description provided for @saveFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your era isn\'t saved'**
  String get saveFailedTitle;

  /// No description provided for @saveFailedBody.
  ///
  /// In en, this message translates to:
  /// **'If you quit now, you lose what\'s happened since the last save. Freeing space on your phone may help.'**
  String get saveFailedBody;

  /// No description provided for @saveFailedRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get saveFailedRetry;

  /// No description provided for @saveFailedQuit.
  ///
  /// In en, this message translates to:
  /// **'Quit without saving'**
  String get saveFailedQuit;

  /// No description provided for @a11yWorldBadge.
  ///
  /// In en, this message translates to:
  /// **'World{n, plural, =0{} one{, 1 new log entry} other{, {n} new log entries}}'**
  String a11yWorldBadge(int n);

  /// No description provided for @a11yStage.
  ///
  /// In en, this message translates to:
  /// **'Stage, {stage}'**
  String a11yStage(String stage);

  /// No description provided for @a11yStageSociety.
  ///
  /// In en, this message translates to:
  /// **'Stage, {stage}, cohesion {cohesionState}, knowledge {pct} of the way to Civilization'**
  String a11yStageSociety(String stage, String cohesionState, String pct);

  /// No description provided for @a11yWorldTabLogNew.
  ///
  /// In en, this message translates to:
  /// **'Log, new entries'**
  String get a11yWorldTabLogNew;

  /// No description provided for @stageCheckCohesion.
  ///
  /// In en, this message translates to:
  /// **'Cohesion {required} · you have {current}'**
  String stageCheckCohesion(String required, String current);

  /// No description provided for @societyKnowledgeNoTraits.
  ///
  /// In en, this message translates to:
  /// **'Stopped: a trait your society needs is missing'**
  String get societyKnowledgeNoTraits;

  /// No description provided for @pauseEpoch.
  ///
  /// In en, this message translates to:
  /// **'Epoch {epoch} of {total} · {stage}'**
  String pauseEpoch(String epoch, String total, String stage);

  /// No description provided for @genePreviewHelps.
  ///
  /// In en, this message translates to:
  /// **'Helps {n}'**
  String genePreviewHelps(String n);

  /// No description provided for @genePreviewSame.
  ///
  /// In en, this message translates to:
  /// **'No change {n}'**
  String genePreviewSame(String n);

  /// No description provided for @genePreviewHurts.
  ///
  /// In en, this message translates to:
  /// **'Hurts {n}'**
  String genePreviewHurts(String n);

  /// No description provided for @listAnd.
  ///
  /// In en, this message translates to:
  /// **'{items} and {last}'**
  String listAnd(String items, String last);

  /// No description provided for @geneLockedNode.
  ///
  /// In en, this message translates to:
  /// **'Locked'**
  String get geneLockedNode;

  /// No description provided for @blockedSlotsNode.
  ///
  /// In en, this message translates to:
  /// **'Slots busy'**
  String get blockedSlotsNode;

  /// No description provided for @geneUnknownHelp.
  ///
  /// In en, this message translates to:
  /// **'Develop the genes that lead to it and it will show itself.'**
  String get geneUnknownHelp;

  /// No description provided for @geneUnknownNeeds.
  ///
  /// In en, this message translates to:
  /// **'Develop {genes} and it will show itself.'**
  String geneUnknownNeeds(String genes);

  /// No description provided for @genePreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Effect now on your population} other{Effect now on your {n} populations}}'**
  String genePreviewTitle(int n);

  /// No description provided for @geneHelpsIn.
  ///
  /// In en, this message translates to:
  /// **'Helps in: {regions}'**
  String geneHelpsIn(String regions);

  /// No description provided for @geneHurtsIn.
  ///
  /// In en, this message translates to:
  /// **'Hurts in: {regions}'**
  String geneHurtsIn(String regions);

  /// No description provided for @geneReadyInTime.
  ///
  /// In en, this message translates to:
  /// **'Ready in {epochs} ({seconds} s at 1×)'**
  String geneReadyInTime(String epochs, String seconds);

  /// No description provided for @a11yGeneReadyInTime.
  ///
  /// In en, this message translates to:
  /// **'Ready in {epochs}, {seconds, plural, one{1 second} other{{seconds} seconds}} at normal speed'**
  String a11yGeneReadyInTime(String epochs, int seconds);

  /// No description provided for @genesTimeStopped.
  ///
  /// In en, this message translates to:
  /// **'Time stands still while you\'re here.'**
  String get genesTimeStopped;

  /// No description provided for @geneTakesNoSlot.
  ///
  /// In en, this message translates to:
  /// **'A free mutation takes no slot.'**
  String get geneTakesNoSlot;

  /// No description provided for @genesPriceNote.
  ///
  /// In en, this message translates to:
  /// **'Each gene you have makes the next ones cost more.'**
  String get genesPriceNote;

  /// No description provided for @a11yGeneAffordable.
  ///
  /// In en, this message translates to:
  /// **'{cost} EP, you can develop it'**
  String a11yGeneAffordable(String cost);

  /// No description provided for @geneMarkStage.
  ///
  /// In en, this message translates to:
  /// **'Next stage'**
  String get geneMarkStage;

  /// No description provided for @geneMarkStageShort.
  ///
  /// In en, this message translates to:
  /// **'Stage'**
  String get geneMarkStageShort;

  /// No description provided for @geneMarkOpens.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Opens 1 region} other{Opens {n} regions}}'**
  String geneMarkOpens(int n);

  /// No description provided for @geneMarkOpensOne.
  ///
  /// In en, this message translates to:
  /// **'Opens {region}'**
  String geneMarkOpensOne(String region);

  /// No description provided for @geneMarkOpensShort.
  ///
  /// In en, this message translates to:
  /// **'Opens {n}'**
  String geneMarkOpensShort(int n);

  /// No description provided for @geneMarkSoon.
  ///
  /// In en, this message translates to:
  /// **'Will help {n}'**
  String geneMarkSoon(String n);

  /// No description provided for @genePickHelps.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Helps 1 population} other{Helps {n} populations}}'**
  String genePickHelps(int n);

  /// No description provided for @genePickWillHelp.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Will help 1 population} other{Will help {n} populations}}'**
  String genePickWillHelp(int n);

  /// No description provided for @geneMarkSame.
  ///
  /// In en, this message translates to:
  /// **'No change'**
  String get geneMarkSame;

  /// No description provided for @a11yGeneMarkStage.
  ///
  /// In en, this message translates to:
  /// **'brings the next stage closer'**
  String get a11yGeneMarkStage;

  /// No description provided for @a11yGeneMarkHelps.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{helps 1 of your populations} other{helps {n} of your populations}}'**
  String a11yGeneMarkHelps(int n);

  /// No description provided for @a11yGeneMarkHurts.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{hurts 1 of your populations} other{hurts {n} of your populations}}'**
  String a11yGeneMarkHurts(int n);

  /// No description provided for @a11yGeneMarkOpens.
  ///
  /// In en, this message translates to:
  /// **'your species could also live in {regions}'**
  String a11yGeneMarkOpens(String regions);

  /// No description provided for @a11yGeneMarkSoon.
  ///
  /// In en, this message translates to:
  /// **'during {event}, helps {n} of your populations'**
  String a11yGeneMarkSoon(String event, int n);

  /// No description provided for @a11yGeneMarkSame.
  ///
  /// In en, this message translates to:
  /// **'changes nothing now'**
  String get a11yGeneMarkSame;

  /// No description provided for @genePick.
  ///
  /// In en, this message translates to:
  /// **'Good pick now'**
  String get genePick;

  /// No description provided for @genePickSave.
  ///
  /// In en, this message translates to:
  /// **'Worth saving for'**
  String get genePickSave;

  /// No description provided for @genePickEvent.
  ///
  /// In en, this message translates to:
  /// **'Good for {event}'**
  String genePickEvent(String event);

  /// No description provided for @a11yGenePick.
  ///
  /// In en, this message translates to:
  /// **'good pick now'**
  String get a11yGenePick;

  /// No description provided for @a11yGenePickSave.
  ///
  /// In en, this message translates to:
  /// **'worth saving for'**
  String get a11yGenePickSave;

  /// No description provided for @a11yGenePickEvent.
  ///
  /// In en, this message translates to:
  /// **'good for {event}'**
  String a11yGenePickEvent(String event);

  /// No description provided for @geneOpensIn.
  ///
  /// In en, this message translates to:
  /// **'Your species could also live in: {regions}'**
  String geneOpensIn(String regions);

  /// No description provided for @genesPicks.
  ///
  /// In en, this message translates to:
  /// **'Good picks now'**
  String get genesPicks;

  /// No description provided for @genesPicksNote.
  ///
  /// In en, this message translates to:
  /// **'Only advice: it changes with the world. Every gene costs food everywhere and makes the next ones cost more.'**
  String get genesPicksNote;

  /// No description provided for @genesNone.
  ///
  /// In en, this message translates to:
  /// **'No good pick right now'**
  String get genesNone;

  /// No description provided for @genesNoneCosts.
  ///
  /// In en, this message translates to:
  /// **'Every gene would cost more than it gives, now or soon. Keep your EP: what helps changes with the climate.'**
  String get genesNoneCosts;

  /// No description provided for @genesNoneCells.
  ///
  /// In en, this message translates to:
  /// **'For now every gene would cost more than it gives. Keep your EP: Complex life opens stronger genes.'**
  String get genesNoneCells;

  /// No description provided for @genesNoneCollapse.
  ///
  /// In en, this message translates to:
  /// **'Your species is shrinking, and no new gene can help it recover now. Keep your EP for when one does.'**
  String get genesNoneCollapse;

  /// No description provided for @genesNoneEraEnds.
  ///
  /// In en, this message translates to:
  /// **'The era will end before a new gene is ready.'**
  String get genesNoneEraEnds;

  /// No description provided for @genesNoneCivilization.
  ///
  /// In en, this message translates to:
  /// **'You have what you need'**
  String get genesNoneCivilization;

  /// No description provided for @genesNoneCivilizationBody.
  ///
  /// In en, this message translates to:
  /// **'Your species is a civilization and needs no new gene for now. Keep your EP in case the world changes.'**
  String get genesNoneCivilizationBody;

  /// No description provided for @a11yGenesTree.
  ///
  /// In en, this message translates to:
  /// **'{tree}{n, plural, =0{} one{, 1 good pick} other{, {n} good picks}}'**
  String a11yGenesTree(String tree, int n);

  /// No description provided for @legendPick.
  ///
  /// In en, this message translates to:
  /// **'A good pick, now or soon'**
  String get legendPick;

  /// No description provided for @legendTrait.
  ///
  /// In en, this message translates to:
  /// **'The trait it gives, and the level you would reach'**
  String get legendTrait;

  /// No description provided for @legendOpens.
  ///
  /// In en, this message translates to:
  /// **'Your species could live in more regions'**
  String get legendOpens;

  /// No description provided for @legendSoon.
  ///
  /// In en, this message translates to:
  /// **'Will help when the coming event starts'**
  String get legendSoon;

  /// No description provided for @legendHelps.
  ///
  /// In en, this message translates to:
  /// **'Populations it would help now'**
  String get legendHelps;

  /// No description provided for @legendHurts.
  ///
  /// In en, this message translates to:
  /// **'Populations it would hurt'**
  String get legendHurts;

  /// No description provided for @summaryMissingComplex.
  ///
  /// In en, this message translates to:
  /// **'Complex life needs {population} across {regions} regions. Your peak was {peak}.'**
  String summaryMissingComplex(String population, String regions, String peak);

  /// No description provided for @summaryMissingRegions.
  ///
  /// In en, this message translates to:
  /// **'Complex life needs {population} across {regions} regions at the same time.'**
  String summaryMissingRegions(String population, String regions);

  /// No description provided for @summaryMissingSociety.
  ///
  /// In en, this message translates to:
  /// **'Missing for a society: {needs}.'**
  String summaryMissingSociety(String needs);

  /// No description provided for @summaryNeed.
  ///
  /// In en, this message translates to:
  /// **'{trait} {level}'**
  String summaryNeed(String trait, String level);

  /// No description provided for @summaryNeedPartial.
  ///
  /// In en, this message translates to:
  /// **'{trait} {level} (you had {current})'**
  String summaryNeedPartial(String trait, String level, String current);

  /// No description provided for @summaryMissingCivilization.
  ///
  /// In en, this message translates to:
  /// **'Knowledge reached {pct} of what a civilization needs.'**
  String summaryMissingCivilization(String pct);

  /// No description provided for @a11yLeaderboardLevel.
  ///
  /// In en, this message translates to:
  /// **'Difficulty, {level}{selected, select, true{, selected} other{}}'**
  String a11yLeaderboardLevel(String level, String selected);

  /// No description provided for @leaderboardEmptyOrigin.
  ///
  /// In en, this message translates to:
  /// **'No {origin} eras on {difficulty} yet. Finish one and it will appear here.'**
  String leaderboardEmptyOrigin(String origin, String difficulty);

  /// No description provided for @a11yLeaderboardFilter.
  ///
  /// In en, this message translates to:
  /// **'{origin} eras{selected, select, true{, selected} other{}}'**
  String a11yLeaderboardFilter(String origin, String selected);

  /// No description provided for @a11yNotebook.
  ///
  /// In en, this message translates to:
  /// **'Notebook{hasNew, select, true{, new entries} other{}}'**
  String a11yNotebook(String hasNew);

  /// No description provided for @notebookAchievements.
  ///
  /// In en, this message translates to:
  /// **'Achievements'**
  String get notebookAchievements;

  /// No description provided for @notebookGenes.
  ///
  /// In en, this message translates to:
  /// **'Genes'**
  String get notebookGenes;

  /// No description provided for @notebookWorld.
  ///
  /// In en, this message translates to:
  /// **'World'**
  String get notebookWorld;

  /// No description provided for @a11yNotebookTab.
  ///
  /// In en, this message translates to:
  /// **'{name}, {done} of {total}{hasNew, select, true{, new entries} other{}}{selected, select, true{, selected} other{}}'**
  String a11yNotebookTab(
    String name,
    String done,
    String total,
    String hasNew,
    String selected,
  );

  /// No description provided for @a11yNotebookGroup.
  ///
  /// In en, this message translates to:
  /// **'{name}, {done} of {total}'**
  String a11yNotebookGroup(String name, String done, String total);

  /// No description provided for @notebookOrigins.
  ///
  /// In en, this message translates to:
  /// **'Origins'**
  String get notebookOrigins;

  /// No description provided for @notebookRivals.
  ///
  /// In en, this message translates to:
  /// **'Rivals'**
  String get notebookRivals;

  /// No description provided for @notebookEvents.
  ///
  /// In en, this message translates to:
  /// **'Events'**
  String get notebookEvents;

  /// No description provided for @notebookNoted.
  ///
  /// In en, this message translates to:
  /// **'Noted'**
  String get notebookNoted;

  /// No description provided for @notebookNew.
  ///
  /// In en, this message translates to:
  /// **'new'**
  String get notebookNew;

  /// No description provided for @notebookNotYet.
  ///
  /// In en, this message translates to:
  /// **'Not yet'**
  String get notebookNotYet;

  /// No description provided for @notebookHard.
  ///
  /// In en, this message translates to:
  /// **'hard'**
  String get notebookHard;

  /// No description provided for @notebookHidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden achievement'**
  String get notebookHidden;

  /// No description provided for @notebookHiddenHelp.
  ///
  /// In en, this message translates to:
  /// **'It will show itself when it happens.'**
  String get notebookHiddenHelp;

  /// No description provided for @notebookDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get notebookDate;

  /// No description provided for @notebookOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get notebookOrigin;

  /// No description provided for @notebookDifficulty.
  ///
  /// In en, this message translates to:
  /// **'Difficulty'**
  String get notebookDifficulty;

  /// No description provided for @notebookEpoch.
  ///
  /// In en, this message translates to:
  /// **'Epoch'**
  String get notebookEpoch;

  /// No description provided for @notebookFromRecords.
  ///
  /// In en, this message translates to:
  /// **'From your earlier eras'**
  String get notebookFromRecords;

  /// No description provided for @notebookProgressOrigins.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} origins'**
  String notebookProgressOrigins(String n, String total);

  /// No description provided for @notebookProgressGenes.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} genes'**
  String notebookProgressGenes(String n, String total);

  /// No description provided for @notebookProgressHarsh.
  ///
  /// In en, this message translates to:
  /// **'{n} of {total} origins on Harsh'**
  String notebookProgressHarsh(String n, String total);

  /// No description provided for @a11yAchievement.
  ///
  /// In en, this message translates to:
  /// **'{name}{earned, select, true{, noted} other{, not yet}}{isNew, select, true{, new} other{}}{hard, select, true{, hard} other{}}'**
  String a11yAchievement(String name, String earned, String isNew, String hard);

  /// No description provided for @notebookFirst.
  ///
  /// In en, this message translates to:
  /// **'First time'**
  String get notebookFirst;

  /// No description provided for @notebookGeneSeen.
  ///
  /// In en, this message translates to:
  /// **'Not developed yet'**
  String get notebookGeneSeen;

  /// No description provided for @notebookGrowsFrom.
  ///
  /// In en, this message translates to:
  /// **'Grows from {genes}.'**
  String notebookGrowsFrom(String genes);

  /// No description provided for @notebookGrowsFromMore.
  ///
  /// In en, this message translates to:
  /// **'Grows from {genes} and another gene.'**
  String notebookGrowsFromMore(String genes);

  /// No description provided for @notebookCombination.
  ///
  /// In en, this message translates to:
  /// **'Combination gene'**
  String get notebookCombination;

  /// No description provided for @a11yNotebookGene.
  ///
  /// In en, this message translates to:
  /// **'{gene}, {trait}, {developed, select, true{developed} other{not developed yet}}{isNew, select, true{, new} other{}}'**
  String a11yNotebookGene(
    String gene,
    String trait,
    String developed,
    String isNew,
  );

  /// No description provided for @a11yNotebookUnknownGene.
  ///
  /// In en, this message translates to:
  /// **'Gene not found yet'**
  String get a11yNotebookUnknownGene;

  /// No description provided for @notebookFarthest.
  ///
  /// In en, this message translates to:
  /// **'Farthest stage reached'**
  String get notebookFarthest;

  /// No description provided for @notebookNotPlayed.
  ///
  /// In en, this message translates to:
  /// **'Nothing noted yet'**
  String get notebookNotPlayed;

  /// No description provided for @notebookOriginUnknownHelp.
  ///
  /// In en, this message translates to:
  /// **'It\'s noted when you reach Complex life with this origin.'**
  String get notebookOriginUnknownHelp;

  /// No description provided for @notebookRivalUnknown.
  ///
  /// In en, this message translates to:
  /// **'Rival'**
  String get notebookRivalUnknown;

  /// No description provided for @notebookRivalUnknownHelp.
  ///
  /// In en, this message translates to:
  /// **'Other species reach your world as the era goes on.'**
  String get notebookRivalUnknownHelp;

  /// No description provided for @notebookCategoryClimate.
  ///
  /// In en, this message translates to:
  /// **'Climate'**
  String get notebookCategoryClimate;

  /// No description provided for @notebookCategoryFood.
  ///
  /// In en, this message translates to:
  /// **'Food'**
  String get notebookCategoryFood;

  /// No description provided for @notebookCategoryDisaster.
  ///
  /// In en, this message translates to:
  /// **'Disaster'**
  String get notebookCategoryDisaster;

  /// No description provided for @notebookCategoryRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get notebookCategoryRoute;

  /// No description provided for @notebookCategoryDisease.
  ///
  /// In en, this message translates to:
  /// **'Disease'**
  String get notebookCategoryDisease;

  /// No description provided for @notebookCategoryCosmic.
  ///
  /// In en, this message translates to:
  /// **'Sky'**
  String get notebookCategoryCosmic;

  /// No description provided for @notebookEventUnknownHelp.
  ///
  /// In en, this message translates to:
  /// **'It\'s noted when it happens in an era of yours.'**
  String get notebookEventUnknownHelp;

  /// No description provided for @a11yNotebookEntry.
  ///
  /// In en, this message translates to:
  /// **'{name}{noted, select, true{} other{, not noted yet}}{isNew, select, true{, new entry} other{}}'**
  String a11yNotebookEntry(String name, String noted, String isNew);

  /// No description provided for @notebookEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Nothing noted yet'**
  String get notebookEmptyTitle;

  /// No description provided for @notebookEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'What your species does and meets is written here, era after era. Tap any mark to read about it.'**
  String get notebookEmptyBody;

  /// No description provided for @notebookRecovered.
  ///
  /// In en, this message translates to:
  /// **'Your notebook couldn\'t be read. This is what was recovered.'**
  String get notebookRecovered;

  /// No description provided for @newsNoted.
  ///
  /// In en, this message translates to:
  /// **'Noted: {name}'**
  String newsNoted(String name);

  /// No description provided for @newsNotedMore.
  ///
  /// In en, this message translates to:
  /// **'Noted: {name} and {n} more'**
  String newsNotedMore(String name, String n);

  /// No description provided for @summaryNewHere.
  ///
  /// In en, this message translates to:
  /// **'Noted in this era'**
  String get summaryNewHere;

  /// No description provided for @summaryNewEntries.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 new entry in your notebook} other{{n} new entries in your notebook}}'**
  String summaryNewEntries(int n);

  /// No description provided for @summaryOpenNotebook.
  ///
  /// In en, this message translates to:
  /// **'Open the notebook'**
  String get summaryOpenNotebook;

  /// No description provided for @summaryPartsTitle.
  ///
  /// In en, this message translates to:
  /// **'How the score adds up'**
  String get summaryPartsTitle;

  /// No description provided for @summaryNudge.
  ///
  /// In en, this message translates to:
  /// **'To try: {name}.'**
  String summaryNudge(String name);

  /// No description provided for @summaryTooShort.
  ///
  /// In en, this message translates to:
  /// **'Not in Best eras: you closed it before epoch {n}.'**
  String summaryTooShort(String n);

  /// No description provided for @summaryAgain.
  ///
  /// In en, this message translates to:
  /// **'{origin} again'**
  String summaryAgain(String origin);

  /// No description provided for @a11ySummaryAgain.
  ///
  /// In en, this message translates to:
  /// **'{origin} again, {difficulty}, choose where life begins'**
  String a11ySummaryAgain(String origin, String difficulty);

  /// No description provided for @titleSaveIncompatibleShort.
  ///
  /// In en, this message translates to:
  /// **'Your saved era is from an older version and can\'t continue. You can start a new one.'**
  String get titleSaveIncompatibleShort;

  /// No description provided for @summaryStoryCivExtinct.
  ///
  /// In en, this message translates to:
  /// **'Your {origin} species built a civilization in epoch {epoch}. It died out in epoch {end}: {cause}.'**
  String summaryStoryCivExtinct(
    String origin,
    String epoch,
    String end,
    String cause,
  );

  /// No description provided for @summaryShapedTitle.
  ///
  /// In en, this message translates to:
  /// **'What shaped it'**
  String get summaryShapedTitle;

  /// No description provided for @summaryBestRecovery.
  ///
  /// In en, this message translates to:
  /// **'Best recovery: epoch {n}, +{people}{regions, plural, =0{} one{ · 1 new region} other{ · {regions} new regions}}'**
  String summaryBestRecovery(String n, String people, int regions);

  /// No description provided for @summaryHardestEpoch.
  ///
  /// In en, this message translates to:
  /// **'Hardest: epoch {n}, −{people}'**
  String summaryHardestEpoch(String n, String people);

  /// No description provided for @summaryHardestEpochCause.
  ///
  /// In en, this message translates to:
  /// **'Hardest: epoch {n}, −{people}, mostly {cause}'**
  String summaryHardestEpochCause(String n, String people, String cause);

  /// No description provided for @summaryHardestHunters.
  ///
  /// In en, this message translates to:
  /// **'the {rival}'**
  String summaryHardestHunters(String rival);

  /// No description provided for @societyNeedsIt.
  ///
  /// In en, this message translates to:
  /// **'A society needs it'**
  String get societyNeedsIt;

  /// No description provided for @societyKnowledgeFaster.
  ///
  /// In en, this message translates to:
  /// **'Knowledge {pct} faster'**
  String societyKnowledgeFaster(String pct);

  /// No description provided for @societyKnowledgeSlower.
  ///
  /// In en, this message translates to:
  /// **'Knowledge {pct} slower'**
  String societyKnowledgeSlower(String pct);

  /// No description provided for @societyStartsKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Starts knowledge'**
  String get societyStartsKnowledge;

  /// No description provided for @societyRaisesCohesion.
  ///
  /// In en, this message translates to:
  /// **'Raises cohesion'**
  String get societyRaisesCohesion;

  /// No description provided for @societyLowersCohesion.
  ///
  /// In en, this message translates to:
  /// **'Lowers cohesion'**
  String get societyLowersCohesion;

  /// No description provided for @legendSociety.
  ///
  /// In en, this message translates to:
  /// **'Brings the next stage closer'**
  String get legendSociety;

  /// No description provided for @knowledgeFullIn.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{Full in under an epoch at this pace.} other{Full in about {n} epochs at this pace.}}'**
  String knowledgeFullIn(int n);

  /// No description provided for @knowledgeTooSlow.
  ///
  /// In en, this message translates to:
  /// **'Too slow for this era. Genes can speed it up.'**
  String get knowledgeTooSlow;

  /// No description provided for @genePreviewDuring.
  ///
  /// In en, this message translates to:
  /// **'During {event}'**
  String genePreviewDuring(String event);

  /// No description provided for @a11yGenePreviewDuring.
  ///
  /// In en, this message translates to:
  /// **'During {event}: helps {helped}, no change {unchanged}, hurts {hurt}'**
  String a11yGenePreviewDuring(
    String event,
    String helped,
    String unchanged,
    String hurt,
  );

  /// No description provided for @stageSpreadTip.
  ///
  /// In en, this message translates to:
  /// **'Life spreads on its own when it\'s hungry or under stress. Mobility helps.'**
  String get stageSpreadTip;

  /// No description provided for @stageNeedKnowledge.
  ///
  /// In en, this message translates to:
  /// **'A society that fills its knowledge'**
  String get stageNeedKnowledge;

  /// No description provided for @societyStopsKnowledge.
  ///
  /// In en, this message translates to:
  /// **'Stops knowledge'**
  String get societyStopsKnowledge;

  /// No description provided for @societyLacksCohesion.
  ///
  /// In en, this message translates to:
  /// **'Cohesion too low for knowledge'**
  String get societyLacksCohesion;

  /// No description provided for @newsDecline.
  ///
  /// In en, this message translates to:
  /// **'Your species is shrinking'**
  String get newsDecline;

  /// No description provided for @newsDeclineCause.
  ///
  /// In en, this message translates to:
  /// **'Your species is shrinking, mostly from {cause}'**
  String newsDeclineCause(String cause);

  /// No description provided for @behindHeat.
  ///
  /// In en, this message translates to:
  /// **'the heat'**
  String get behindHeat;

  /// No description provided for @behindCold.
  ///
  /// In en, this message translates to:
  /// **'the cold'**
  String get behindCold;

  /// No description provided for @behindHunger.
  ///
  /// In en, this message translates to:
  /// **'hunger'**
  String get behindHunger;

  /// No description provided for @declineHurts.
  ///
  /// In en, this message translates to:
  /// **'What hurts it'**
  String get declineHurts;

  /// No description provided for @declineCause.
  ///
  /// In en, this message translates to:
  /// **'{people} fewer than an epoch ago, mostly from {cause}.'**
  String declineCause(String people, String cause);

  /// No description provided for @declineNoCause.
  ///
  /// In en, this message translates to:
  /// **'{people} fewer than an epoch ago, with no single main cause.'**
  String declineNoCause(String people);

  /// No description provided for @declineHelps.
  ///
  /// In en, this message translates to:
  /// **'What can help'**
  String get declineHelps;

  /// No description provided for @declineShort.
  ///
  /// In en, this message translates to:
  /// **'{n, plural, one{1 EP short} other{{left} EP short}}'**
  String declineShort(int n, String left);

  /// No description provided for @declineDrop.
  ///
  /// In en, this message translates to:
  /// **'Dropping a gene you don\'t need saves food'**
  String get declineDrop;

  /// No description provided for @declineHold.
  ///
  /// In en, this message translates to:
  /// **'Nothing quick: hold on in the lands where it lives best'**
  String get declineHold;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
