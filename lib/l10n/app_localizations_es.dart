// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get titleTagline =>
      'Siembra un mundo. Guía sus genes. Deja que decida la naturaleza.';

  @override
  String titleSaveCard(
    String origin,
    String epoch,
    String total,
    String stage,
  ) {
    return 'Era guardada · $origin · Época $epoch de $total · $stage';
  }

  @override
  String get titleContinue => 'Continuar';

  @override
  String get titleNewRun => 'Nueva era';

  @override
  String get titleNotebook => 'Cuaderno';

  @override
  String get titleLeaderboard => 'Mejores eras';

  @override
  String get titleSettings => 'Ajustes';

  @override
  String get titleSaveError =>
      'No se ha podido cargar tu era guardada. Puedes empezar una nueva.';

  @override
  String get titleSaveIncompatible =>
      'Tu era guardada es de una versión anterior y no puede continuar. Su puntuación está en Mejores eras.';

  @override
  String get dialogReplaceSaveTitle => '¿Empezar una nueva era?';

  @override
  String get dialogReplaceSaveBody =>
      'Tu era guardada termina ahora y recibe su puntuación.';

  @override
  String get dialogReplaceSaveFailed =>
      'No se ha podido terminar tu era guardada y sigue aquí. Liberar espacio en el teléfono puede ayudar.';

  @override
  String get dialogReplaceSaveConfirm => 'Empezar nueva era';

  @override
  String get dialogReplaceSaveCancel => 'Seguir jugándola';

  @override
  String get originTitle => 'Elige tu origen';

  @override
  String originChoose(String origin) {
    return 'Elegir $origin';
  }

  @override
  String a11yOriginCard(
    String origin,
    String index,
    String count,
    String selected,
  ) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', seleccionado',
      'other': '',
    });
    return '$origin, $index de $count$_temp0';
  }

  @override
  String get difficultyLabel => 'Dificultad';

  @override
  String get difficultyGentle => 'Apacible';

  @override
  String get difficultyNormal => 'Normal';

  @override
  String get difficultyHarsh => 'Hostil';

  @override
  String get difficultyGentleHelp =>
      'Menos rivales y eventos, y la caza mata menos.';

  @override
  String get difficultyNormalHelp =>
      'Rivales más numerosos, más eventos. Sobrevivir cuesta.';

  @override
  String get difficultyHarshHelp =>
      'Los rivales llegan antes, son muchos más y cazan más.';

  @override
  String a11yDifficulty(String level) {
    return 'Dificultad, $level';
  }

  @override
  String a11yDifficultyRow(String level, String selected, String help) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', seleccionada',
      'other': '',
    });
    return '$level$_temp0, $help';
  }

  @override
  String get originAirPro => 'Cruza rutas cerradas';

  @override
  String get originAirCon => 'Sin alimento extra';

  @override
  String get originFirePro => 'Se nutre de calor';

  @override
  String get originFireCon => 'Débil ante el frío';

  @override
  String get originEarthPro => 'Se nutre de roca';

  @override
  String get originEarthCon => 'Necesita Movilidad';

  @override
  String get originWaterPro => 'Se adapta al clima';

  @override
  String get originWaterCon => 'Su hogar atrae rivales';

  @override
  String a11yOriginPro(String text) {
    return 'a favor: $text';
  }

  @override
  String a11yOriginCon(String text) {
    return 'en contra: $text';
  }

  @override
  String originBar(String trait, String ability) {
    return '$trait +1 · $ability';
  }

  @override
  String get firstStart => 'Buen comienzo';

  @override
  String get placementTitle => '¿Dónde empieza la vida?';

  @override
  String get placementHint => 'Toca una región iluminada para verla.';

  @override
  String placementNotStart(String origin) {
    return 'La vida de $origin no puede empezar ahí.';
  }

  @override
  String get placementTagFits => 'Encaja bien';

  @override
  String get placementTagHot => 'Pasa calor';

  @override
  String get placementTagCold => 'Pasa frío';

  @override
  String get placementFitGood => 'Tu vida encaja bien aquí.';

  @override
  String get placementFitCold => 'El frío frenará tu vida aquí.';

  @override
  String get placementFitHeat => 'El calor frenará tu vida aquí.';

  @override
  String get placementBestClimate => 'Aquí tu vida no pasa calor ni frío.';

  @override
  String get placementBestHeat => 'El calor no frena tu vida aquí.';

  @override
  String get placementBestCold => 'El frío no frena tu vida aquí.';

  @override
  String get placementBestFood => 'Aquí es donde más alimento alcanza tu vida.';

  @override
  String placementFitReach(String pct) {
    return 'Terreno abrupto: alcanzas el $pct del alimento.';
  }

  @override
  String get placementPlace => 'Poner vida aquí';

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
      'true': ', buen comienzo',
      'other': '',
    });
    return '$region, puedes empezar aquí$_temp0, $temperature, $terrain, $fit, alimento $food de 5, alcanzas el $pct';
  }

  @override
  String get a11yFitGood => 'encaja bien';

  @override
  String get a11yFitHot => 'pasa calor';

  @override
  String get a11yFitCold => 'pasa frío';

  @override
  String a11yRegionNotStart(String region) {
    return '$region, aquí no puedes empezar';
  }

  @override
  String hudEp(String ep) {
    return '$ep PE';
  }

  @override
  String get hudPaused => 'En pausa';

  @override
  String get dockGenes => 'Genes';

  @override
  String a11yHudEpoch(String epoch, String total) {
    return 'Época $epoch de $total';
  }

  @override
  String a11yHudEp(String ep, String rate) {
    return '$ep Puntos de Evolución, más $rate por segundo';
  }

  @override
  String a11yHudPopulation(String population, String trend) {
    return 'Tu especie: $population, $trend';
  }

  @override
  String get a11yTrendUp => 'creciendo';

  @override
  String get a11yTrendDown => 'menguando';

  @override
  String get a11yTrendFlat => 'estable';

  @override
  String get a11yCohesionOk => 'suficiente';

  @override
  String get a11yCohesionLow => 'demasiado baja';

  @override
  String a11ySpeed(String speed, String selected) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', seleccionada',
      'other': '',
    });
    return 'Velocidad, $speed$_temp0';
  }

  @override
  String get speedPause => 'Pausa';

  @override
  String get speedPlay => 'Reanudar';

  @override
  String a11yGenesBadge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: ', $n buenas opciones para desarrollar',
      one: ', 1 buena opción para desarrollar',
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
    return '$region, $temperature, $terrain, alimento $food de 5, $yourPopulation, $rivals';
  }

  @override
  String a11yRegionYours(String population, String band) {
    return 'tu población $population, $band';
  }

  @override
  String get a11yRegionNoneYours => 'sin población tuya';

  @override
  String a11yRegionRivals(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n poblaciones rivales',
      one: '1 población rival',
      zero: 'sin rivales',
    );
    return '$_temp0';
  }

  @override
  String a11yRoute(String a, String b, String state) {
    return 'Ruta de $a a $b, $state';
  }

  @override
  String get routeOpen => 'abierta';

  @override
  String get routeClosed => 'cerrada';

  @override
  String get routeOpensNext => 'se abre la próxima época';

  @override
  String get routeClosesNext => 'se cierra la próxima época';

  @override
  String regionFoodLevel(String pct) {
    return 'Alimento $pct';
  }

  @override
  String get regionEmpty => 'Aquí no hay vida tuya.';

  @override
  String regionLost(String region) {
    return 'Has dejado $region.';
  }

  @override
  String get regionWhoLives => 'Quién vive aquí';

  @override
  String get regionConditions => 'Condiciones';

  @override
  String get regionRoutes => 'Rutas';

  @override
  String get regionWhy => '¿Por qué?';

  @override
  String get regionYouLabel => 'Tu especie';

  @override
  String regionDialNormal(String now, String normal) {
    return '$now (normalmente $normal)';
  }

  @override
  String regionDialCause(String cause) {
    return 'Por $cause';
  }

  @override
  String regionWarnedBanner(String event) {
    return '$event la próxima época';
  }

  @override
  String regionActiveEvent(String event, String epochs) {
    return '$event · termina en $epochs';
  }

  @override
  String get fedBandAtCapacityHelp =>
      'Al límite es normal en una región llena: nacimientos y muertes se equilibran.';

  @override
  String whyFit(String pct, String reason) {
    return 'Encaje con el clima: $pct$reason';
  }

  @override
  String whyFitReasonCold(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '(sobran $n grados de frío)',
      one: '(sobra 1 grado de frío)',
    );
    return '$_temp0';
  }

  @override
  String whyFitReasonHeat(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '(sobran $n grados de calor)',
      one: '(sobra 1 grado de calor)',
    );
    return '$_temp0';
  }

  @override
  String whyReach(String pct) {
    return 'Alcanza el $pct del alimento de aquí';
  }

  @override
  String whyFood(String pct) {
    return 'Recibe el $pct del alimento que necesita';
  }

  @override
  String a11yCause(String cause, String sign, String amount) {
    String _temp0 = intl.Intl.selectLogic(sign, {
      'plus': 'más',
      'other': 'menos',
    });
    return '$cause, $_temp0 $amount';
  }

  @override
  String get genesTitle => 'Genes';

  @override
  String genesSlots(String used, String total) {
    return 'Huecos ocupados: $used de $total';
  }

  @override
  String genesNextAffordable(String epochs) {
    return 'Próximo gen asequible en $epochs, aprox.';
  }

  @override
  String get genesSlotsBusy =>
      'Los dos huecos están ocupados. Podrás empezar otro gen cuando acabe uno.';

  @override
  String get genesLegend => 'Qué significan las marcas';

  @override
  String get geneUnknown => 'Sin descubrir';

  @override
  String get geneOwned => 'Desarrollado';

  @override
  String geneCost(String cost) {
    return '$cost PE';
  }

  @override
  String geneCrossParent(String gene) {
    return '+ $gene';
  }

  @override
  String geneNeeds(String gene) {
    return 'necesita $gene';
  }

  @override
  String geneEffectTrait(String trait, String level) {
    return '$trait +1 (nivel $level)';
  }

  @override
  String geneEffectUpkeep(String pct) {
    return 'Gasta un $pct más de alimento';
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
      other: 'tus $total poblaciones',
      one: 'tu población',
    );
    return 'Efecto ahora en $_temp0: ayuda a $helped, igual $unchanged, daña a $hurt';
  }

  @override
  String geneEventBefore(String event) {
    return 'Listo antes de que empiece $event';
  }

  @override
  String geneEventAfter(String event) {
    return 'Listo después de que empiece $event';
  }

  @override
  String get geneGoodWhen => 'Conviene';

  @override
  String get geneBadWhen => 'No conviene';

  @override
  String genePermanent(String parentA, String parentB) {
    return 'Permanente. Ya no podrás descartar $parentA ni $parentB.';
  }

  @override
  String genePermanentOwned(String parentA, String parentB) {
    return 'Permanente. Mantiene $parentA y $parentB.';
  }

  @override
  String geneDevelop(String cost) {
    return 'Desarrollar por $cost PE';
  }

  @override
  String get geneDrop => 'Descartar gen';

  @override
  String geneRequiredBy(String gene) {
    return 'Lo necesita $gene: no se puede descartar.';
  }

  @override
  String dialogDropTitle(String gene) {
    return '¿Descartar $gene?';
  }

  @override
  String dialogDropBody(String epochs) {
    return 'Su mantenimiento se acaba cuando desaparezca, en $epochs. No recuperas PE.';
  }

  @override
  String dialogDropHurts(int n, String cause) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sin él, $cause dañaría a $n de tus poblaciones.',
      one: 'Sin él, $cause dañaría a 1 de tus poblaciones.',
    );
    return '$_temp0';
  }

  @override
  String dialogDropHurtsDuring(int n, String cause, String event) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Sin él, $cause dañaría a $n de tus poblaciones durante $event.',
      one: 'Sin él, $cause dañaría a 1 de tus poblaciones durante $event.',
    );
    return '$_temp0';
  }

  @override
  String get dialogDropConfirm => 'Descartar gen';

  @override
  String get dialogDropCancel => 'Conservarlo';

  @override
  String bannerGeneReady(String gene) {
    return 'Gen listo: $gene.';
  }

  @override
  String bannerGeneDropped(String gene) {
    return '$gene ha desaparecido.';
  }

  @override
  String get speciesTitle => 'Tu especie';

  @override
  String get speciesTraits => 'Rasgos';

  @override
  String get speciesUpkeep => 'Mantenimiento';

  @override
  String speciesUpkeepLine(String pct) {
    return 'Cada individuo necesita el $pct del alimento base.';
  }

  @override
  String get speciesIncome => 'Ingresos';

  @override
  String speciesIncomeLine(
    String rate,
    String fromPopulation,
    String fromHarsh,
  ) {
    return '+$rate PE por segundo: $fromPopulation de tu población, $fromHarsh de lugares duros';
  }

  @override
  String get speciesDeveloping => 'En desarrollo';

  @override
  String a11yTraitRow(String trait, String level, String max) {
    return '$trait, nivel $level de $max';
  }

  @override
  String get offerTitle => 'Una mutación gratuita';

  @override
  String get offerDrawback => 'Viene con';

  @override
  String offerExpires(String epochs) {
    return 'Caduca en $epochs';
  }

  @override
  String get offerAccept => 'Aceptar';

  @override
  String get offerDecline => 'Rechazar';

  @override
  String get offerDismiss => 'Cerrar';

  @override
  String offerBlocked(String reason) {
    return 'Ahora no puedes aceptarla: $reason.';
  }

  @override
  String get offerExpired => 'La mutación gratuita se ha desvanecido.';

  @override
  String get offerWithdrawn => 'La mutación gratuita ya no es posible.';

  @override
  String get warningTitle => 'La próxima época';

  @override
  String get warningGenes => 'Ver genes';

  @override
  String get warningOk => 'Entendido';

  @override
  String get warningRival => 'Una nueva especie llega la próxima época.';

  @override
  String bannerEventWarned(String event, String region) {
    return '$event la próxima época: $region';
  }

  @override
  String bannerEventStarted(String event, String inRegion) {
    return 'Ha empezado $event$inRegion';
  }

  @override
  String bannerEventEnded(String event, String inRegion) {
    return 'Terminó $event$inRegion';
  }

  @override
  String bannerInRegion(String region) {
    return 'en $region';
  }

  @override
  String bannerRivalArrived(String rival, String region) {
    return 'Los $rival han llegado a $region.';
  }

  @override
  String bannerRivalEvolved(String rival, String trait) {
    return 'Los $rival han ganado $trait.';
  }

  @override
  String bannerRivalExtinct(String rival) {
    return 'Los $rival se han extinguido.';
  }

  @override
  String bannerSettled(String region) {
    return 'Nueva región: $region';
  }

  @override
  String pickupGain(String ep) {
    return '+$ep PE';
  }

  @override
  String get pickupFirstTip => 'Toca para recoger';

  @override
  String a11yPickup(String region, int ep) {
    String _temp0 = intl.Intl.pluralLogic(
      ep,
      locale: localeName,
      other: '$ep Puntos de Evolución',
      one: '1 Punto de Evolución',
    );
    return 'Bonificación en $region, $_temp0';
  }

  @override
  String a11yPickupSettled(String region, int ep) {
    String _temp0 = intl.Intl.pluralLogic(
      ep,
      locale: localeName,
      other: '$ep Puntos de Evolución',
      one: '1 Punto de Evolución',
    );
    return 'Bonificación por región nueva en $region, $_temp0';
  }

  @override
  String a11yPickupCollected(int ep) {
    String _temp0 = intl.Intl.pluralLogic(
      ep,
      locale: localeName,
      other: '$ep Puntos de Evolución recogidos',
      one: '1 Punto de Evolución recogido',
    );
    return '$_temp0';
  }

  @override
  String bannerLost(String region, String cause) {
    return 'Has dejado $region: $cause.';
  }

  @override
  String bannerRejected(String reason) {
    return 'Eso ya no es posible: $reason.';
  }

  @override
  String get stageComplexTitle => 'Vida compleja';

  @override
  String get stageComplexUnlocks =>
      'Se abren genes más potentes. Empieza el camino a una sociedad.';

  @override
  String get stageSocietyTitle => 'Sociedad';

  @override
  String get stageSocietyUnlocks =>
      'Se abren los últimos genes. Mantenla unida y el conocimiento crecerá.';

  @override
  String stageSheetNext(String stage) {
    return 'Siguiente: $stage';
  }

  @override
  String stageSheetThen(String stage) {
    return 'Después: $stage';
  }

  @override
  String stageCheckPopulation(
    String population,
    String regions,
    String current,
    String currentRegions,
  ) {
    return '$population en $regions regiones · tienes $current en $currentRegions';
  }

  @override
  String stageCheckTrait(String trait, String level, String current) {
    return '$trait $level · tienes $current';
  }

  @override
  String stageCheckKnowledge(String required, String current) {
    return 'Conocimiento $required · tienes $current';
  }

  @override
  String get stageCheckDone => 'hecho';

  @override
  String stageCivSince(String epoch) {
    return 'Civilización desde la época $epoch';
  }

  @override
  String get societyStatusForming => 'Estancada';

  @override
  String get societyStatusHolding => 'Se mantiene unida';

  @override
  String get societyStatusFalling => 'Se está deshaciendo';

  @override
  String societyCohesion(String value, String min) {
    return 'Cohesión $value · necesita $min';
  }

  @override
  String societyCohesionMoving(String target) {
    return 'Va camino de $target: cambia poco a poco.';
  }

  @override
  String get societyKnowledge => 'Conocimiento hacia la Civilización';

  @override
  String societyKnowledgeRate(String rate) {
    return '+$rate por segundo';
  }

  @override
  String get societyKnowledgeStopped =>
      'Detenido: la cohesión es demasiado baja';

  @override
  String get societyTipHunger =>
      'El hambre es lo que más cohesión resta ahora. Eficiencia o Cooperación la alivian.';

  @override
  String get societyTipSpread =>
      'Vivir en tantas regiones es lo que más cohesión resta. Cooperación y Comunicación lo compensan.';

  @override
  String get civTitle => 'Civilización';

  @override
  String get civBody =>
      'Tu sociedad se ha convertido en una civilización. Cada época a partir de ahora sigue sumando a tu puntuación.';

  @override
  String get civKeepGoing => 'Seguir';

  @override
  String get civEndNow => 'Terminar la era ahora';

  @override
  String get pauseTitle => 'En pausa';

  @override
  String pauseEra(String origin, String difficulty) {
    return '$origin · $difficulty';
  }

  @override
  String get pauseResume => 'Reanudar';

  @override
  String get pauseHowToPlay => 'Cómo se juega';

  @override
  String get pauseSettings => 'Ajustes';

  @override
  String get pauseEndRun => 'Terminar esta era';

  @override
  String get pauseSaveQuit => 'Guardar y salir';

  @override
  String get dialogEndRunTitle => '¿Terminar esta era?';

  @override
  String get dialogEndRunBody =>
      'Tu era termina ahora y recibe su puntuación. No podrás continuarla.';

  @override
  String get dialogEndRunConfirm => 'Terminar era';

  @override
  String get dialogEndRunCancel => 'Seguir jugando';

  @override
  String summaryStoryCiv(String origin, String epoch) {
    return 'Tu especie de $origin construyó una civilización en la época $epoch y aguantó hasta el final de la era.';
  }

  @override
  String summaryStoryCivEnded(String origin, String epoch, String end) {
    return 'Tu especie de $origin construyó una civilización en la época $epoch. Cerraste la era en la época $end.';
  }

  @override
  String summaryStorySociety(String origin) {
    return 'Tu especie de $origin formó una sociedad y vivió hasta el final de la era.';
  }

  @override
  String summaryStorySurvivor(String origin) {
    return 'Tu especie de $origin vivió hasta el final de la era.';
  }

  @override
  String summaryStoryExtinct(String origin, String epoch, String cause) {
    return 'Tu especie de $origin se extinguió en la época $epoch: $cause.';
  }

  @override
  String get summaryScore => 'Puntuación';

  @override
  String get summaryPartStage => 'Etapa alcanzada';

  @override
  String get summaryPartEpochs => 'Épocas sobrevividas';

  @override
  String get summaryPartPeak => 'Población máxima';

  @override
  String a11ySummaryPart(String part, String detail, String points) {
    return '$part, $detail, $points puntos';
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
      one: '1 gen',
    );
    return '$origin · $difficulty · semilla $seed · $_temp0';
  }

  @override
  String summaryNewBest(String difficulty) {
    return 'Tu mejor era en $difficulty hasta ahora.';
  }

  @override
  String summaryRank(String rank, String difficulty) {
    return 'Puesto $rank en Mejores eras, $difficulty.';
  }

  @override
  String get summaryNewRun => 'Nueva era';

  @override
  String get summaryLeaderboard => 'Mejores eras';

  @override
  String get summaryTitle => 'Volver al inicio';

  @override
  String get leaderboardTitle => 'Mejores eras';

  @override
  String get leaderboardAll => 'Todas';

  @override
  String leaderboardRow(String epochs, String peak) {
    return 'Época $epochs · máx. $peak';
  }

  @override
  String leaderboardEmpty(String difficulty) {
    return 'Termina una era en $difficulty y tu puntuación aparecerá aquí.';
  }

  @override
  String get leaderboardNewRun => 'Empezar una era';

  @override
  String get settingsTitle => 'Ajustes';

  @override
  String get settingsLanguage => 'Idioma';

  @override
  String get settingsLanguageSystem => 'Igual que el teléfono';

  @override
  String get settingsPauseForDecisions => 'Pausar con ofertas y avisos';

  @override
  String get settingsPauseForDecisionsHelp =>
      'El juego se detiene cuando una mutación gratuita o un aviso importante necesitan tu respuesta.';

  @override
  String get settingsAutoCollect => 'Bonificaciones automáticas';

  @override
  String get settingsAutoCollectHelp =>
      'Las bonificaciones del mapa se recogen solas al acabarse su tiempo. No hace falta tocarlas.';

  @override
  String get settingsHaptics => 'Vibración';

  @override
  String get settingsSound => 'Sonidos';

  @override
  String get settingsSoundHelp =>
      'Sonidos breves y un fondo suave. Tu música sigue sonando.';

  @override
  String get settingsReduceMotion => 'Reducir movimiento';

  @override
  String get settingsReduceMotionSystem => 'Igual que el teléfono';

  @override
  String get settingsReduceMotionOn => 'Activado';

  @override
  String get settingsReduceMotionOff => 'Desactivado';

  @override
  String get settingsTutorialAgain => 'Volver a mostrar el tutorial';

  @override
  String get settingsTutorialNext => 'Se mostrará en tu próxima era.';

  @override
  String settingsAbout(String version, String content) {
    return 'Versión $version · contenido $content';
  }

  @override
  String get howtoTitle => 'Cómo se juega';

  @override
  String get howto1 =>
      '**El objetivo.** Convierte tu especie en una civilización antes de que acabe la era: 24 épocas de un minuto a 1×.';

  @override
  String get howto2 =>
      '**Tu especie.** Empieza como una población y crece, se extiende y muere por sí sola. Tú guías sus genes.';

  @override
  String get howto3 =>
      '**El mapa.** Arrástralo y pellizca para acercarlo. Toca una región para ver quién vive en ella y por qué crece o mengua.';

  @override
  String get howto4 =>
      '**PE.** Los Puntos de Evolución llegan solos: una población grande y los lugares duros dan más. Toca las bonificaciones del mapa.';

  @override
  String get howto5 =>
      '**Genes.** Gasta PE en genes. Cada uno ayuda en algunos sitios, cuesta alimento en todos y encarece los siguientes.';

  @override
  String get howto6 =>
      '**El mundo.** Cambia el clima, se abren y cierran rutas, llegan rivales. Los grandes eventos se avisan una época antes.';

  @override
  String get howto7 =>
      '**Sociedad.** Inteligencia 3, Cooperación y Comunicación forman una sociedad. El botón Mundo muestra lo que te falta.';

  @override
  String get howto8 =>
      '**Civilización.** El conocimiento crece mientras tu sociedad se mantiene unida. Llena su barra y tendrás una civilización.';

  @override
  String get tutorial1 =>
      'Esta es tu especie. Crece y se extiende sola. Tu meta: una civilización antes del fin de la era.';

  @override
  String get tutorialMap =>
      'Amplía el mapa con dos dedos o este botón y arrástralo. Toca una región para ver qué pasa en ella.';

  @override
  String get tutorial2 =>
      'Tienes PE para un gen. Elígelo en Genes: ayuda en algunos sitios y cuesta alimento en todos.';

  @override
  String get tutorial3 =>
      'Hambre y estrés empujan la vida a otras regiones. Cada una da una bonificación: tócala.';

  @override
  String get tutorialMigrationDone =>
      'Hambre y estrés empujan la vida a otras regiones.';

  @override
  String get tutorial4 =>
      'Vida compleja. A la civilización se llega con una sociedad: mira aquí o en Mundo qué necesita.';

  @override
  String tutorial5(String cause) {
    return 'Un gen contra $cause que desarrolles ahora llegará a tiempo. Cuando acabe, puedes descartarlo en Genes.';
  }

  @override
  String get tutorial6 =>
      'Llena la barra de conocimiento y tendrás una civilización. Solo crece si hay cohesión.';

  @override
  String get tutorialNext => 'Siguiente';

  @override
  String get tutorialSkip => 'Saltar tutorial';

  @override
  String geneReadyInNode(String epochs) {
    return '$epochs';
  }

  @override
  String geneReadyIn(String epochs) {
    return 'Listo en $epochs';
  }

  @override
  String geneDropsInNode(String epochs) {
    return '$epochs';
  }

  @override
  String geneDropsIn(String epochs) {
    return 'Se descarta en $epochs';
  }

  @override
  String blockedNeeds(String gene) {
    return 'Necesita $gene';
  }

  @override
  String blockedStage(String stage) {
    return 'Se abre en $stage';
  }

  @override
  String blockedMaxed(String trait) {
    return '$trait está en su máximo';
  }

  @override
  String get blockedSlots => 'Los dos huecos están ocupados';

  @override
  String blockedEp(int n, String left) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Faltan $left PE',
      one: 'Falta 1 PE',
    );
    return '$_temp0';
  }

  @override
  String get modBirths => 'Nacimientos';

  @override
  String get modStarvation => 'Muertes por hambre';

  @override
  String get modStressDeaths => 'Muertes por calor y frío';

  @override
  String get modMigration => 'Migración';

  @override
  String get modTransitLoss => 'Pérdidas por el camino';

  @override
  String get modCohesion => 'Cohesión ganada';

  @override
  String get modKnowledge => 'Conocimiento';

  @override
  String get modUpkeep => 'Mantenimiento';

  @override
  String get modPredationLoss => 'Pérdidas por caza';

  @override
  String geneEffectModifier(String name, String change) {
    return '$name $change';
  }

  @override
  String get causeBirths => 'Nacimientos';

  @override
  String get causeNatural => 'Vejez';

  @override
  String get causeHeat => 'Calor';

  @override
  String get causeCold => 'Frío';

  @override
  String get causeHunger => 'Hambre';

  @override
  String causePredation(String rival) {
    return 'Cazada por $rival';
  }

  @override
  String causeEvent(String event) {
    return '$event';
  }

  @override
  String causeMigrationIn(String region) {
    return 'Llegada desde $region';
  }

  @override
  String causeMigrationOut(String region) {
    return 'Marcha a $region';
  }

  @override
  String get causeTransit => 'Perdida por el camino';

  @override
  String get causeDwindled => 'Quedaban muy pocos';

  @override
  String get causeMutation => 'Mutación gratuita';

  @override
  String get causePlacement => 'Colocada';

  @override
  String get tempM3 => 'Glacial';

  @override
  String get tempM2 => 'Helado';

  @override
  String get tempM1 => 'Frío';

  @override
  String get temp0 => 'Templado';

  @override
  String get tempP1 => 'Cálido';

  @override
  String get tempP2 => 'Abrasador';

  @override
  String get tempP3 => 'Infernal';

  @override
  String get terrain0 => 'Abierto';

  @override
  String get terrain1 => 'Quebrado';

  @override
  String get terrain2 => 'Escarpado';

  @override
  String get terrain3 => 'Extremo';

  @override
  String foodN(String n) {
    return 'Alimento $n';
  }

  @override
  String get stageCells => 'Células';

  @override
  String get stageComplexLife => 'Vida compleja';

  @override
  String get stageSociety => 'Sociedad';

  @override
  String get stageCivilization => 'Civilización';

  @override
  String get fedThriving => 'Prospera';

  @override
  String get fedAtCapacity => 'Al límite';

  @override
  String get fedStarving => 'Hambrienta';

  @override
  String get cohesionTermBase => 'Base';

  @override
  String get cohesionTermCooperation => 'Cooperación';

  @override
  String get cohesionTermCommunication => 'Comunicación';

  @override
  String get cohesionTermHunger => 'Hambre';

  @override
  String cohesionTermSpread(String n) {
    return 'Repartida en $n regiones';
  }

  @override
  String get tierExtinct => 'Extinta';

  @override
  String get tierSurvivor => 'Superviviente';

  @override
  String get tierSociety => 'Sociedad';

  @override
  String get tierCivilization => 'Civilización';

  @override
  String get legendUnknown => 'Aún sin descubrir';

  @override
  String get legendLock => 'Aún no disponible; tócalo para ver por qué';

  @override
  String get legendRing => 'En desarrollo';

  @override
  String get legendCheck => 'Desarrollado';

  @override
  String get legendDouble => 'Gen combinado, permanente';

  @override
  String a11yMap(String count) {
    return 'Mapa, $count regiones';
  }

  @override
  String a11yGeneNode(String gene, String trait, String level, String status) {
    return '$gene, $trait nivel $level, $status';
  }

  @override
  String get a11yFedAtCapacity => 'Al límite, normal en una región llena';

  @override
  String a11yEraBar(String done, String total) {
    return 'Han pasado $done de $total épocas';
  }

  @override
  String get a11yClose => 'Cerrar';

  @override
  String get a11yBack => 'Atrás';

  @override
  String get a11yWhyShow => 'Por qué, mostrar causas';

  @override
  String get a11yWhyHide => 'Por qué, ocultar causas';

  @override
  String get originAir => 'Aire';

  @override
  String get originFire => 'Fuego';

  @override
  String get originEarth => 'Tierra';

  @override
  String get originWater => 'Agua';

  @override
  String unitEpochs(String value) {
    return '$value épocas';
  }

  @override
  String get unitOneEpoch => '1 época';

  @override
  String logEpoch(String epoch) {
    return 'Época $epoch';
  }

  @override
  String get logEmpty => 'Todavía no ha pasado nada.';

  @override
  String logLifePlaced(String region) {
    return 'La vida empezó en $region.';
  }

  @override
  String logPopulation(String region, String from, String to) {
    return '$region: $from → $to';
  }

  @override
  String logBack(String region) {
    return 'Tu especie ha vuelto a $region.';
  }

  @override
  String logRivalSpread(String rival, String region) {
    return 'Los $rival se han extendido a $region.';
  }

  @override
  String logRivalLeft(String rival, String region) {
    return 'Los $rival han dejado $region.';
  }

  @override
  String logOfferMade(String gene) {
    return 'Se ofreció una mutación gratuita: $gene.';
  }

  @override
  String logStage(String stage) {
    return 'Nueva etapa: $stage.';
  }

  @override
  String logSociety(String status) {
    return 'Sociedad: $status.';
  }

  @override
  String logWarmer(String region, String temperature) {
    return 'Más calor en $region: $temperature.';
  }

  @override
  String logColder(String region, String temperature) {
    return 'Más frío en $region: $temperature.';
  }

  @override
  String logMoreFood(String region) {
    return 'Más alimento en $region.';
  }

  @override
  String logLessFood(String region) {
    return 'Menos alimento en $region.';
  }

  @override
  String a11yLogPopulation(
    String region,
    String from,
    String to,
    String causes,
  ) {
    return '$region: de $from a $to. $causes';
  }

  @override
  String summaryStoryClosed(String end, String origin) {
    return 'Cerraste la era en la época $end, con tu especie de $origin aún viva.';
  }

  @override
  String get summaryStorySaved =>
      'Esta era la guardó una versión anterior y se puntuó tal como estaba.';

  @override
  String get summaryCauseCold => 'el frío acabó con su última población';

  @override
  String get summaryCauseHeat => 'el calor acabó con su última población';

  @override
  String get summaryCauseHunger => 'el hambre acabó con su última población';

  @override
  String summaryCausePredation(String rival) {
    return 'los $rival cazaron su última población';
  }

  @override
  String summaryCauseEvent(String event) {
    return '$event acabó con su última población';
  }

  @override
  String get summaryCauseDwindled => 'quedaron muy pocos para seguir adelante';

  @override
  String get summaryCauseOther => 'perdió su última población';

  @override
  String summaryWornCold(String from) {
    return 'el frío la fue acabando desde la época $from';
  }

  @override
  String summaryWornHeat(String from) {
    return 'el calor la fue acabando desde la época $from';
  }

  @override
  String summaryWornHunger(String from) {
    return 'el hambre la fue acabando desde la época $from';
  }

  @override
  String summaryWornPredation(String rival, String from) {
    return 'los $rival la fueron cazando desde la época $from';
  }

  @override
  String summaryWornEvent(String event, String from) {
    return '$event la fue acabando desde la época $from';
  }

  @override
  String summaryFactsShort(String origin, String difficulty, String seed) {
    return '$origin · $difficulty · semilla $seed';
  }

  @override
  String summaryMarkerArrival(String rival) {
    return 'Llegan los $rival';
  }

  @override
  String get summaryMarkerExtinct => 'Extinción';

  @override
  String a11ySummaryMarker(String what, String epoch) {
    return '$what, época $epoch';
  }

  @override
  String a11ySummaryTimeline(String items) {
    return 'Cronología: $items';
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
    return 'Puesto $rank: $tier, $score puntos, $origin, $details, $date';
  }

  @override
  String get dockWorld => 'Mundo';

  @override
  String a11yGenesSlots(int used, String total, String progress) {
    String _temp0 = intl.Intl.pluralLogic(
      used,
      locale: localeName,
      other: 'desarrollando $used de $total, $progress',
      zero: 'nada en desarrollo',
    );
    return '$_temp0';
  }

  @override
  String get a11yMenu => 'Menú';

  @override
  String get a11yZoomIn => 'Acercar el mapa';

  @override
  String get a11yWholeWorld => 'Ver el mundo entero';

  @override
  String a11yWorldCondition(String event) {
    return '$event en el mundo entero';
  }

  @override
  String get worldTabStage => 'Etapa';

  @override
  String get worldTabSociety => 'Sociedad';

  @override
  String get worldTabLog => 'Registro';

  @override
  String societyNotYet(String level) {
    return 'Una sociedad necesita Inteligencia $level, Cooperación y Comunicación: genes de Mente.';
  }

  @override
  String get societySeeStage => 'Ver lo que falta';

  @override
  String get saveFailed =>
      'No se ha podido guardar tu era. Se intentará otra vez.';

  @override
  String get saveFailedTitle => 'Tu era no se ha guardado';

  @override
  String get saveFailedBody =>
      'Si sales ahora, pierdes lo ocurrido desde el último guardado. Liberar espacio en el teléfono puede ayudar.';

  @override
  String get saveFailedRetry => 'Reintentar';

  @override
  String get saveFailedQuit => 'Salir sin guardar';

  @override
  String a11yWorldBadge(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: ', $n entradas nuevas en el registro',
      one: ', 1 entrada nueva en el registro',
      zero: '',
    );
    return 'Mundo$_temp0';
  }

  @override
  String a11yStage(String stage) {
    return 'Etapa, $stage';
  }

  @override
  String a11yStageSociety(String stage, String cohesionState, String pct) {
    return 'Etapa, $stage, cohesión $cohesionState, conocimiento al $pct del camino a la Civilización';
  }

  @override
  String get a11yWorldTabLogNew => 'Registro, entradas nuevas';

  @override
  String stageCheckCohesion(String required, String current) {
    return 'Cohesión $required · tienes $current';
  }

  @override
  String get societyKnowledgeNoTraits =>
      'Detenido: falta un rasgo que tu sociedad necesita';

  @override
  String pauseEpoch(String epoch, String total, String stage) {
    return 'Época $epoch de $total · $stage';
  }

  @override
  String genePreviewHelps(String n) {
    return 'Ayuda a $n';
  }

  @override
  String genePreviewSame(String n) {
    return 'Igual $n';
  }

  @override
  String genePreviewHurts(String n) {
    return 'Daña a $n';
  }

  @override
  String listAnd(String items, String last) {
    return '$items y $last';
  }

  @override
  String get geneLockedNode => 'Bloqueado';

  @override
  String get blockedSlotsNode => 'Huecos llenos';

  @override
  String get geneUnknownHelp =>
      'Desarrolla los genes que llevan hasta él y se mostrará.';

  @override
  String geneUnknownNeeds(String genes) {
    return 'Desarrolla $genes y se mostrará.';
  }

  @override
  String genePreviewTitle(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Efecto ahora en tus $n poblaciones',
      one: 'Efecto ahora en tu población',
    );
    return '$_temp0';
  }

  @override
  String geneHelpsIn(String regions) {
    return 'Ayuda en: $regions';
  }

  @override
  String geneHurtsIn(String regions) {
    return 'Daña en: $regions';
  }

  @override
  String geneReadyInTime(String epochs, String seconds) {
    return 'Listo en $epochs ($seconds s a 1×)';
  }

  @override
  String a11yGeneReadyInTime(String epochs, int seconds) {
    String _temp0 = intl.Intl.pluralLogic(
      seconds,
      locale: localeName,
      other: '$seconds segundos',
      one: '1 segundo',
    );
    return 'Listo en $epochs, $_temp0 a velocidad normal';
  }

  @override
  String get genesTimeStopped => 'Aquí el tiempo está parado.';

  @override
  String get geneTakesNoSlot => 'Una mutación gratuita no ocupa hueco.';

  @override
  String get genesPriceNote => 'Cada gen que tienes encarece los siguientes.';

  @override
  String a11yGeneAffordable(String cost) {
    return '$cost PE, puedes desarrollarlo';
  }

  @override
  String get geneMarkStage => 'Próx. etapa';

  @override
  String get geneMarkStageShort => 'Etapa';

  @override
  String geneMarkOpens(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Abre $n regiones',
      one: 'Abre 1 región',
    );
    return '$_temp0';
  }

  @override
  String geneMarkOpensOne(String region) {
    return 'Abre $region';
  }

  @override
  String geneMarkOpensShort(int n) {
    return 'Abre $n';
  }

  @override
  String geneMarkSoon(String n) {
    return 'Ayudará a $n';
  }

  @override
  String genePickHelps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ayuda a $n poblaciones',
      one: 'Ayuda a 1 población',
    );
    return '$_temp0';
  }

  @override
  String genePickWillHelp(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Ayudará a $n poblaciones',
      one: 'Ayudará a 1 población',
    );
    return '$_temp0';
  }

  @override
  String get geneMarkSame => 'Sin cambios';

  @override
  String get a11yGeneMarkStage => 'acerca la siguiente etapa';

  @override
  String a11yGeneMarkHelps(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'ayuda a $n de tus poblaciones',
      one: 'ayuda a 1 de tus poblaciones',
    );
    return '$_temp0';
  }

  @override
  String a11yGeneMarkHurts(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'daña a $n de tus poblaciones',
      one: 'daña a 1 de tus poblaciones',
    );
    return '$_temp0';
  }

  @override
  String a11yGeneMarkOpens(String regions) {
    return 'tu especie también podría vivir en $regions';
  }

  @override
  String a11yGeneMarkSoon(String event, int n) {
    return 'durante $event, ayuda a $n de tus poblaciones';
  }

  @override
  String get a11yGeneMarkSame => 'ahora no cambia nada';

  @override
  String get genePick => 'Buena opción ahora';

  @override
  String get genePickSave => 'Vale la pena ahorrar';

  @override
  String genePickEvent(String event) {
    return 'Bueno para $event';
  }

  @override
  String get a11yGenePick => 'buena opción ahora';

  @override
  String get a11yGenePickSave => 'vale la pena ahorrar';

  @override
  String a11yGenePickEvent(String event) {
    return 'bueno para $event';
  }

  @override
  String geneOpensIn(String regions) {
    return 'Tu especie también podría vivir en: $regions';
  }

  @override
  String get genesPicks => 'Buenas opciones ahora';

  @override
  String get genesPicksNote =>
      'Es solo un consejo y cambia con el mundo. Cada gen gasta alimento en todas partes y encarece los siguientes.';

  @override
  String get genesNone => 'Sin buenas opciones ahora';

  @override
  String get genesNoneCosts =>
      'Cualquier gen costaría más de lo que da, ahora o pronto. Guarda los PE: lo que ayuda cambia con el clima.';

  @override
  String get genesNoneCells =>
      'Por ahora cualquier gen costaría más de lo que da. Guarda los PE: la Vida compleja abre genes más fuertes.';

  @override
  String get genesNoneCollapse =>
      'Tu especie mengua y ahora ningún gen nuevo la ayuda a recuperarse. Guarda los PE para cuando alguno sirva.';

  @override
  String get genesNoneEraEnds =>
      'La era terminará antes de que un gen nuevo esté listo.';

  @override
  String get genesNoneCivilization => 'Tienes lo que necesitas';

  @override
  String get genesNoneCivilizationBody =>
      'Tu especie es una civilización y por ahora no necesita más genes. Guarda los PE por si el mundo cambia.';

  @override
  String a11yGenesTree(String tree, int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: ', $n buenas opciones',
      one: ', 1 buena opción',
      zero: '',
    );
    return '$tree$_temp0';
  }

  @override
  String get legendPick => 'Una buena opción, ahora o pronto';

  @override
  String get legendTrait => 'El rasgo que da y el nivel al que llegarías';

  @override
  String get legendOpens => 'Tu especie podría vivir en más regiones';

  @override
  String get legendSoon => 'Ayudará cuando empiece el evento que se acerca';

  @override
  String get legendHelps => 'Poblaciones a las que ayudaría ahora';

  @override
  String get legendHurts => 'Poblaciones a las que dañaría';

  @override
  String summaryMissingComplex(String population, String regions, String peak) {
    return 'La vida compleja necesita $population en $regions regiones. Tu máximo fue $peak.';
  }

  @override
  String summaryMissingRegions(String population, String regions) {
    return 'La vida compleja necesita $population en $regions regiones a la vez.';
  }

  @override
  String summaryMissingSociety(String needs) {
    return 'Lo que faltó para una sociedad: $needs.';
  }

  @override
  String summaryNeed(String trait, String level) {
    return '$trait $level';
  }

  @override
  String summaryNeedPartial(String trait, String level, String current) {
    return '$trait $level (tenías $current)';
  }

  @override
  String summaryMissingCivilization(String pct) {
    return 'El conocimiento llegó al $pct de lo que necesita una civilización.';
  }

  @override
  String a11yLeaderboardLevel(String level, String selected) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', seleccionada',
      'other': '',
    });
    return 'Dificultad, $level$_temp0';
  }

  @override
  String leaderboardEmptyOrigin(String origin, String difficulty) {
    return 'Aún no hay eras de $origin en $difficulty. Termina una y aparecerá aquí.';
  }

  @override
  String a11yLeaderboardFilter(String origin, String selected) {
    String _temp0 = intl.Intl.selectLogic(selected, {
      'true': ', seleccionadas',
      'other': '',
    });
    return 'Eras de $origin$_temp0';
  }

  @override
  String a11yNotebook(String hasNew) {
    String _temp0 = intl.Intl.selectLogic(hasNew, {
      'true': ', entradas nuevas',
      'other': '',
    });
    return 'Cuaderno$_temp0';
  }

  @override
  String get notebookAchievements => 'Logros';

  @override
  String get notebookGenes => 'Genes';

  @override
  String get notebookWorld => 'Mundo';

  @override
  String a11yNotebookTab(
    String name,
    String done,
    String total,
    String hasNew,
    String selected,
  ) {
    String _temp0 = intl.Intl.selectLogic(hasNew, {
      'true': ', entradas nuevas',
      'other': '',
    });
    String _temp1 = intl.Intl.selectLogic(selected, {
      'true': ', seleccionada',
      'other': '',
    });
    return '$name, $done de $total$_temp0$_temp1';
  }

  @override
  String a11yNotebookGroup(String name, String done, String total) {
    return '$name, $done de $total';
  }

  @override
  String get notebookOrigins => 'Orígenes';

  @override
  String get notebookRivals => 'Rivales';

  @override
  String get notebookEvents => 'Eventos';

  @override
  String get notebookNoted => 'Anotado';

  @override
  String get notebookNew => 'nuevo';

  @override
  String get notebookNotYet => 'Todavía no';

  @override
  String get notebookHard => 'difícil';

  @override
  String get notebookHidden => 'Logro oculto';

  @override
  String get notebookHiddenHelp => 'Se mostrará cuando ocurra.';

  @override
  String get notebookDate => 'Fecha';

  @override
  String get notebookOrigin => 'Origen';

  @override
  String get notebookDifficulty => 'Dificultad';

  @override
  String get notebookEpoch => 'Época';

  @override
  String get notebookFromRecords => 'De tus eras anteriores';

  @override
  String notebookProgressOrigins(String n, String total) {
    return '$n de $total orígenes';
  }

  @override
  String notebookProgressGenes(String n, String total) {
    return '$n de $total genes';
  }

  @override
  String notebookProgressHarsh(String n, String total) {
    return '$n de $total orígenes en Hostil';
  }

  @override
  String a11yAchievement(
    String name,
    String earned,
    String isNew,
    String hard,
  ) {
    String _temp0 = intl.Intl.selectLogic(earned, {
      'true': ', anotado',
      'other': ', todavía no',
    });
    String _temp1 = intl.Intl.selectLogic(isNew, {
      'true': ', nuevo',
      'other': '',
    });
    String _temp2 = intl.Intl.selectLogic(hard, {
      'true': ', difícil',
      'other': '',
    });
    return '$name$_temp0$_temp1$_temp2';
  }

  @override
  String get notebookFirst => 'Primera vez';

  @override
  String get notebookGeneSeen => 'Aún sin desarrollar';

  @override
  String notebookGrowsFrom(String genes) {
    return 'Nace de $genes.';
  }

  @override
  String notebookGrowsFromMore(String genes) {
    return 'Nace de $genes y de otro gen.';
  }

  @override
  String get notebookCombination => 'Gen combinado';

  @override
  String a11yNotebookGene(
    String gene,
    String trait,
    String developed,
    String isNew,
  ) {
    String _temp0 = intl.Intl.selectLogic(developed, {
      'true': 'desarrollado',
      'other': 'aún sin desarrollar',
    });
    String _temp1 = intl.Intl.selectLogic(isNew, {
      'true': ', nuevo',
      'other': '',
    });
    return '$gene, $trait, $_temp0$_temp1';
  }

  @override
  String get a11yNotebookUnknownGene => 'Gen sin descubrir';

  @override
  String get notebookFarthest => 'Etapa más avanzada';

  @override
  String get notebookNotPlayed => 'Aún nada anotado';

  @override
  String get notebookOriginUnknownHelp =>
      'Se anota al llegar a la Vida compleja con este origen.';

  @override
  String get notebookRivalUnknown => 'Rival';

  @override
  String get notebookRivalUnknownHelp =>
      'Otras especies llegan a tu mundo según avanza la era.';

  @override
  String get notebookCategoryClimate => 'Clima';

  @override
  String get notebookCategoryFood => 'Alimento';

  @override
  String get notebookCategoryDisaster => 'Desastre';

  @override
  String get notebookCategoryRoute => 'Ruta';

  @override
  String get notebookCategoryDisease => 'Enfermedad';

  @override
  String get notebookCategoryCosmic => 'Cielo';

  @override
  String get notebookEventUnknownHelp =>
      'Se anota cuando ocurre en una de tus eras.';

  @override
  String a11yNotebookEntry(String name, String noted, String isNew) {
    String _temp0 = intl.Intl.selectLogic(noted, {
      'true': '',
      'other': ', sin anotar',
    });
    String _temp1 = intl.Intl.selectLogic(isNew, {
      'true': ', entrada nueva',
      'other': '',
    });
    return '$name$_temp0$_temp1';
  }

  @override
  String get notebookEmptyTitle => 'Aún no hay nada anotado';

  @override
  String get notebookEmptyBody =>
      'Aquí se anota lo que tu especie logra y encuentra, era tras era. Toca cualquier marca para saber más.';

  @override
  String get notebookRecovered =>
      'No se ha podido leer tu cuaderno. Esto es lo que se ha recuperado.';

  @override
  String newsNoted(String name) {
    return 'Anotado: $name';
  }

  @override
  String newsNotedMore(String name, String n) {
    return 'Anotado: $name y $n más';
  }

  @override
  String get summaryNewHere => 'Anotado en esta era';

  @override
  String summaryNewEntries(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n entradas nuevas en tu cuaderno',
      one: '1 entrada nueva en tu cuaderno',
    );
    return '$_temp0';
  }

  @override
  String get summaryOpenNotebook => 'Abrir el cuaderno';

  @override
  String get summaryPartsTitle => 'De dónde sale la puntuación';

  @override
  String summaryNudge(String name) {
    return 'Por anotar: $name.';
  }

  @override
  String summaryTooShort(String n) {
    return 'No entra en Mejores eras: la cerraste antes de la época $n.';
  }

  @override
  String summaryAgain(String origin) {
    return 'Otra vez $origin';
  }

  @override
  String a11ySummaryAgain(String origin, String difficulty) {
    return 'Otra vez $origin, $difficulty, elige dónde empieza la vida';
  }

  @override
  String get titleSaveIncompatibleShort =>
      'Tu era guardada es de una versión anterior y no puede continuar. Puedes empezar una nueva.';

  @override
  String summaryStoryCivExtinct(
    String origin,
    String epoch,
    String end,
    String cause,
  ) {
    return 'Tu especie de $origin construyó una civilización en la época $epoch. Se extinguió en la época $end: $cause.';
  }

  @override
  String get summaryShapedTitle => 'Lo que la marcó';

  @override
  String summaryBestRecovery(String n, String people, int regions) {
    String _temp0 = intl.Intl.pluralLogic(
      regions,
      locale: localeName,
      other: ' · $regions regiones nuevas',
      one: ' · 1 región nueva',
      zero: '',
    );
    return 'Mejor recuperación: época $n, +$people$_temp0';
  }

  @override
  String summaryHardestEpoch(String n, String people) {
    return 'Época más dura: la $n, −$people';
  }

  @override
  String summaryHardestEpochCause(String n, String people, String cause) {
    return 'Época más dura: la $n, −$people, sobre todo por $cause';
  }

  @override
  String summaryHardestHunters(String rival) {
    return 'los $rival';
  }

  @override
  String get societyNeedsIt => 'Una sociedad lo necesita';

  @override
  String societyKnowledgeFaster(String pct) {
    return 'Conocimiento un $pct más rápido';
  }

  @override
  String societyKnowledgeSlower(String pct) {
    return 'Conocimiento un $pct más lento';
  }

  @override
  String get societyStartsKnowledge => 'Inicia el conocimiento';

  @override
  String get societyRaisesCohesion => 'Sube la cohesión';

  @override
  String get societyLowersCohesion => 'Baja la cohesión';

  @override
  String get legendSociety => 'Acerca la siguiente etapa';

  @override
  String knowledgeFullIn(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Lleno en unas $n épocas a este ritmo.',
      one: 'Lleno en menos de una época a este ritmo.',
    );
    return '$_temp0';
  }

  @override
  String get knowledgeTooSlow =>
      'Demasiado lento para esta era. Algunos genes lo aceleran.';

  @override
  String genePreviewDuring(String event) {
    return 'Durante $event';
  }

  @override
  String a11yGenePreviewDuring(
    String event,
    String helped,
    String unchanged,
    String hurt,
  ) {
    return 'Durante $event: ayuda a $helped, igual $unchanged, daña a $hurt';
  }

  @override
  String get stageSpreadTip =>
      'La vida se extiende sola cuando tiene hambre o estrés. La movilidad ayuda.';

  @override
  String get stageNeedKnowledge => 'Una sociedad que llene su conocimiento';

  @override
  String get societyStopsKnowledge => 'Detiene el conocimiento';

  @override
  String get societyLacksCohesion => 'Cohesión baja para el conocimiento';

  @override
  String get newsDecline => 'Tu especie mengua';

  @override
  String newsDeclineCause(String cause) {
    return 'Tu especie mengua, sobre todo por $cause';
  }

  @override
  String get behindHeat => 'el calor';

  @override
  String get behindCold => 'el frío';

  @override
  String get behindHunger => 'el hambre';

  @override
  String get declineHurts => 'Lo que le hace daño';

  @override
  String declineCause(String people, String cause) {
    return '$people menos que hace una época, sobre todo por $cause.';
  }

  @override
  String declineNoCause(String people) {
    return '$people menos que hace una época, sin una causa principal clara.';
  }

  @override
  String get declineHelps => 'Lo que puede ayudar';

  @override
  String declineShort(int n, String left) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'Faltan $left PE',
      one: 'Falta 1 PE',
    );
    return '$_temp0';
  }

  @override
  String get declineDrop => 'Descartar un gen que no necesitas ahorra alimento';

  @override
  String get declineHold =>
      'Nada rápido: aguanta en las tierras donde vive mejor';
}
