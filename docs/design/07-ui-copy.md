---
type: design
document: D3.4 UI copy
status: approved v1 (G3, Julia, 2026-12-05)
owner: Writer (phase 3, in the main session at Julia's request)
date: 2026-12-05
inputs:
  - docs/design/05-ux-ui-spec.md (screens, states, text keys), 06-design-system.md (sizes)
  - docs/design/03-content-catalogue.md §15 (glossary EN ↔ ES), content texts in assets/data/*.json
  - Vault: 00_AGENTS/company.md, writer/brief.md
---

# Evolution Inc. — UI copy

Every text the interface shows, in English and Spanish (Spain, informal *tú*), by screen, in the order the player meets them. Content texts (names, flavor, good when / bad when, event and drawback descriptions) live in `assets/data/*.json`; this file holds the interface around them. Keys go into the ARB files (`lib/l10n/app_en.arb`, `app_es.arb`) as written.

Placeholders in `{braces}` are filled by the app; `{n, plural, …}` follows ICU plural rules. Limits are in characters, for the same space in both languages.

## 1. Voice

- **Who reads:** phone players who like strategy and simulation, in short sittings, one hand on the phone.
- **The voice:** a calm field observer. Plain, precise, with a little wonder at what life does; never cute in warnings or errors; never hurried, never guilt. Second person (*you*, *tú*), present tense, short sentences.
- **Words:** the glossary in the content catalogue §15, everywhere. Interface words added here: *era / era*, *epoch / época*, *EP / PE* (Evolution Points / Puntos de Evolución), *develop / desarrollar*, *drop / descartar*, *free mutation / mutación gratuita*, *warning / aviso*, *your species / tu especie*.
- **Numbers:** populations ×1,000, compact: EN «9.8k», «165k», «1.2M»; ES «9,8 mil», «165 mil», «1,2 M». Percentages: «88%» / «88 %» (non-breaking space). Durations in epochs with one decimal: «0.8 epochs» / «0,8 épocas»; exactly 1: «1 epoch» / «1 época».
- **Never** in Spanish an adjective that genders the reader (*sola*, *listo*): write around it.

## 2. Title

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `title.tagline` | always | Seed a world. Guide its genes. Let nature decide. | Siembra un mundo. Guía sus genes. Deja que decida la naturaleza. | 70 |
| `title.saveCard` | a save exists | Saved era · {origin} · Epoch {epoch} of {total} · {stage} | Era guardada · {origin} · Época {epoch} de {total} · {stage} | 60 |
| `title.continue` | a save exists | Continue | Continuar | 20 |
| `title.newRun` | always | New era | Nueva era | 20 |
| `title.leaderboard` | always | Best eras | Mejores eras | 20 |
| `title.settings` | always | Settings | Ajustes | 20 |
| `title.saveError` | the save can't be read | Your saved era couldn't be loaded. You can start a new one. | No se ha podido cargar tu era guardada. Puedes empezar una nueva. | 90 |
| `title.saveIncompatible` | the save is from an older, incompatible version | Your saved era is from an older version and can't continue. Its score is in Best eras. | Tu era guardada es de una versión anterior y no puede continuar. Su puntuación está en Mejores eras. | 110 |
| `dialog.replaceSave.title` | New era with a save | Start a new era? | ¿Empezar una nueva era? | 40 |
| `dialog.replaceSave.body` | | Your saved era ends now and gets its score. | Tu era guardada termina ahora y recibe su puntuación. | 90 |
| `dialog.replaceSave.confirm` | | Start new era | Empezar nueva era | 20 |
| `dialog.replaceSave.cancel` | | Keep playing it | Seguir jugándola | 20 |

## 3. Origin pick

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `origin.title` | always | Choose your origin | Elige tu origen | 30 |
| `origin.startsWith` | always | Starts with {trait} +1 | Empieza con {trait} +1 | 40 |
| `origin.ability` | label above the ability | Ability | Habilidad | 20 |
| `origin.startRegions` | label above the region chips | Can start in | Puede empezar en | 30 |
| `origin.shines` | label | Shines when | Brilla cuando | 20 |
| `origin.struggles` | label | Struggles when | Sufre cuando | 20 |
| `origin.choose` | button | Choose {origin} | Elegir {origin} | 20 |
| `origin.air.shines` | | The map is cut: it reaches places others can't. | El mapa está cortado: llega a donde otros no llegan. | 60 |
| `origin.air.struggles` | | Food is scarce: it has no food bonus. | Escasea el alimento: no tiene ventaja de alimento. | 60 |
| `origin.fire.shines` | | It's hot: heat feeds it, and the Warm Pulse helps. | Hace calor: el calor la alimenta y el Pulso Cálido ayuda. | 60 |
| `origin.fire.struggles` | | The Long Winter comes: its heat food stops. | Llega el Largo Invierno: su alimento de calor se apaga. | 60 |
| `origin.earth.shines` | | It holds rugged ground, whatever the climate. | Domina el terreno escarpado, haga el clima que haga. | 60 |
| `origin.earth.struggles` | | It needs Mobility before its home pays off. | Necesita Movilidad para aprovechar su hogar. | 60 |
| `origin.water.shines` | | The climate turns: its thermal genes come fast. | El clima cambia: sus genes térmicos llegan rápido. | 60 |
| `origin.water.struggles` | | Rivals crowd its rich home. | Los rivales abarrotan su rico hogar. | 60 |
| `a11y.originPager` | screen reader | Origin {index} of {count}, {origin} | Origen {index} de {count}, {origin} | |

Note: the origin «shines / struggles» lines describe content. If origins ever change in tuning, move them into `origins.json` with a change request.

## 4. Start placement

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `placement.title` | always | Where does life begin? | ¿Dónde empieza la vida? | 30 |
| `placement.hint` | nothing selected | Tap a bright region to see it. | Toca una región iluminada para verla. | 50 |
| `placement.notStart` | a dim region tapped | {origin} life can't start there. | La vida de {origin} no puede empezar ahí. | 50 |
| `placement.startHere` | chip on start regions | Start here | Empieza aquí | 14 |
| `placement.fit.good` | no stress | Your life fits well here. | Tu vida encaja bien aquí. | 50 |
| `placement.fit.cold` | cold stress | Cold will slow your life here. | El frío frenará tu vida aquí. | 50 |
| `placement.fit.heat` | heat stress | Heat will slow your life here. | El calor frenará tu vida aquí. | 50 |
| `placement.fit.reach` | reach below 100% | Rough ground: you reach {pct} of the food. | Terreno abrupto: alcanzas el {pct} del alimento. | 50 |
| `placement.place` | button | Place life in {region} | Poner vida en {region} | 36 |

## 5. HUD and dock

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `hud.epoch` | always | {epoch}/{total} | {epoch}/{total} | 6 |
| `hud.ep` | always | {ep} EP | {ep} PE | 9 |
| `hud.population` | always | {population} | {population} | 7 |
| `hud.paused` | paused | Paused | En pausa | 10 |
| `dock.genes` | label under the icon | Genes | Genes | 10 |
| `dock.log` | label under the icon | Log | Registro | 10 |
| `a11y.hud.epoch` | screen reader | Epoch {epoch} of {total} | Época {epoch} de {total} | |
| `a11y.hud.ep` | screen reader | {ep} Evolution Points, plus {rate} per second | {ep} Puntos de Evolución, más {rate} por segundo | |
| `a11y.hud.population` | screen reader | Your species: {population}, {trend} | Tu especie: {population}, {trend} | |
| `a11y.trend.up` / `.down` / `.flat` | | growing / shrinking / steady | creciendo / menguando / estable | |
| `a11y.hud.society` | screen reader | Society: cohesion {cohesionState}, knowledge {pct} of the way to Civilization | Sociedad: cohesión {cohesionState}, conocimiento al {pct} del camino a la Civilización | |
| `a11y.cohesion.ok` / `.low` | | enough / too low | suficiente / demasiado baja | |
| `a11y.speed` | screen reader | Speed, {speed}{selected, select, true{, selected} other{}} | Velocidad, {speed}{selected, select, true{, seleccionada} other{}} | |
| `speed.pause` / `speed.play` | segment, screen reader | Pause / Play | Pausa / Reanudar | |
| `a11y.genesBadge` | screen reader | Genes, {n, plural, =0{} one{1 gene you can develop} other{{n} genes you can develop}} | Genes, {n, plural, =0{} one{1 gen que puedes desarrollar} other{{n} genes que puedes desarrollar}} | |
| `a11y.logBadge` | screen reader | Log, {n, plural, =0{} one{1 new entry} other{{n} new entries}} | Registro, {n, plural, =0{} one{1 entrada nueva} other{{n} entradas nuevas}} | |

## 6. Map labels (dials, stages, bands)

| Element | EN | ES | Limit |
|:--|:--|:--|:--|
| Temperature −3 … +3 (OI-34) | Glacial · Frozen · Cold · Mild · Hot · Scorching · Infernal | Glacial · Helado · Frío · Templado · Cálido · Abrasador · Infernal | 12 |
| Terrain 0 … 3 | Open · Broken · Rugged · Extreme | Abierto · Quebrado · Escarpado · Extremo | 12 |
| Food | Food {n} | Alimento {n} | 12 |
| Stages | Cells · Complex life · Society · Civilization | Células · Vida compleja · Sociedad · Civilización | 16 |
| Fed bands | Thriving · At capacity · Starving | Prospera · Al límite · Hambrienta | 14 |
| Short trait names (OI-35, tight spaces only) | Heat · Cold | Calor · Frío | 8 |
| `map.dialMoved` (screen reader) | {dial} {now}, normally {normal}, because of {cause} | {dial} {now}, normalmente {normal}, por {cause} | |
| `a11y.region` | {region}, {temperature}, {terrain}, food {food} of 5, {yourPopulation}, {rivals} | {region}, {temperature}, {terrain}, alimento {food} de 5, {yourPopulation}, {rivals} | |
| `a11y.region.yours` | your population {population}, {band} | tu población {population}, {band} | |
| `a11y.region.noneYours` | no population of yours | sin población tuya | |
| `a11y.region.rivals` | {n, plural, =0{no rivals} one{1 rival population} other{{n} rival populations}} | {n, plural, =0{sin rivales} one{1 población rival} other{{n} poblaciones rivales}} | |
| `a11y.route` | Route from {a} to {b}, {state} | Ruta de {a} a {b}, {state} | |
| `route.open` / `route.closed` / `route.opensNext` / `route.closesNext` | open / closed / opens next epoch / closes next epoch | abierta / cerrada / se abre la próxima época / se cierra la próxima época | 30 |

«Hambrienta» agrees with *la población*, never with the reader.

## 7. Region sheet

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `region.foodLevel` | always | Food {pct} | Alimento {pct} | 16 |
| `region.empty` | no population of yours | No life of yours here. | Aquí no hay vida tuya. | 40 |
| `region.lost` | you just left it | You've left {region}. | Has dejado {region}. | 40 |
| `region.whoLives` | section title | Who lives here | Quién vive aquí | 24 |
| `region.conditions` | section title | Conditions | Condiciones | 24 |
| `region.events` | section title | Events here | Eventos aquí | 24 |
| `region.routes` | section title | Routes | Rutas | 24 |
| `region.why` | row control | Why? | ¿Por qué? | 10 |
| `region.youLabel` | your row's name | Your species | Tu especie | 20 |
| `region.dialNormal` | a dial moved | {now} (normally {normal}) | {now} (normalmente {normal}) | 30 |
| `region.dialCause` | under a moved dial | Because of {cause} | Por {cause} | 40 |
| `region.warnedBanner` | an event is warned here | {event} next epoch | {event} la próxima época | 40 |
| `region.activeEvent` | an event is active here | {event} · ends in {epochs} | {event} · termina en {epochs} | 40 |
| `fedBand.atCapacityHelp` | first time a band «At capacity» shows | At capacity is normal for a full region: births and deaths balance. | Al límite es normal en una región llena: nacimientos y muertes se equilibran. | 90 |
| `why.fit` | breakdown | Fit {pct}{reason} | Encaje {pct}{reason} | 30 |
| `why.fit.reason.cold` / `.heat` | | (cold {n}) / (heat {n}) | (frío {n}) / (calor {n}) | |
| `why.reach` | breakdown | Reach {pct} | Alcance {pct} | 20 |
| `why.food` | breakdown | Food received: {pct} of need | Alimento recibido: {pct} de lo necesario | 40 |
| Cause rows (CauseKind) | breakdown | Births · Old age · Heat · Cold · Hunger · Hunted by {rival} · {event} · Arrived from {region} · Left for {region} · Lost on the way · Too few to last · Free mutation · Placed | Nacimientos · Vejez · Calor · Frío · Hambre · Cazada por {rival} · {event} · Llegada desde {region} · Marcha a {region} · Perdida por el camino · Demasiado pocas para durar · Mutación gratuita · Colocada | 30 |
| `a11y.cause` | screen reader | {cause}, {sign, select, plus{plus} other{minus}} {amount} | {cause}, {sign, select, plus{más} other{menos}} {amount} | |

## 8. Genes and the gene sheet

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `genes.title` | always | Genes | Genes | 20 |
| `genes.slots` | status row | Developing: {used} of {total} | Desarrollando: {used} de {total} | 24 |
| `genes.yourSpecies` | link | Your species | Tu especie | 20 |
| `genes.tab.survival` / `.body` / `.mind` | tabs | (tree names from data) | (nombres de árbol de los datos) | — |
| `genes.nextAffordable` | nothing affordable | Next gene affordable in about {epochs}. | Próximo gen asequible en unas {epochs}. | 50 |
| `genes.slotsBusy` | both slots busy | Both slots are busy. A gene can start when one finishes. | Los dos huecos están ocupados. Podrás empezar otro gen cuando acabe uno. | 80 |
| `genes.legend` | link at the end | What the marks mean | Qué significan las marcas | 30 |
| `gene.unknown` | node status | Not found yet | Sin descubrir | 16 |
| `gene.owned` | node status | Developed | Desarrollado | 16 |
| `gene.readyIn` | developing: node status (with the ring) / sheet | {epochs} / Ready in {epochs} | {epochs} / Listo en {epochs} | 12 / 20 |
| `gene.dropsIn` | dropping: node status (with the ring) / sheet | {epochs} / Drops in {epochs} | {epochs} / Se descarta en {epochs} | 12 / 26 |
| `gene.cost` | revealed | {cost} EP | {cost} PE | 10 |
| `gene.crossParent` | cross-tree parent chip; the tree is shown by its icon | + {gene} | + {gene} | 24 |
| `gene.needs` | screen reader, node | needs {gene} | necesita {gene} | |
| Blocked reasons (node status, 2 lines ≤ 26 / button label, ≤ 30) | revealed but not available | Needs {gene} / Needs {gene} · Opens at {stage} / Opens at {stage} · At its highest / {trait} is at its highest · Slots busy / Both slots are busy · {n} EP short / Needs {n} more EP | Necesita {gene} / Necesita {gene} · Se abre en {stage} / Se abre en {stage} · En su máximo / {trait} está en su máximo · Huecos llenos / Los dos huecos están ocupados · Faltan {n} PE / Faltan {n} PE | 16 / 30 |
| `gene.effect.trait` | effects | {trait} +1 (level {level}) | {trait} +1 (nivel {level}) | 40 |
| `gene.effect.upkeep` | effects | Food need +{pct} | Necesidad de alimento +{pct} | 40 |
| `gene.effect.modifier` | effects (OI-31), one per modifier key | Births · Hunger deaths · Deaths from heat and cold · Migration · Losses on the way · Cohesion gain · Knowledge · Upkeep, each {sign}{pct} | Nacimientos · Muertes por hambre · Muertes por calor y frío · Migración · Pérdidas por el camino · Cohesión ganada · Conocimiento · Mantenimiento, cada uno {sign}{pct} | 40 |
| `gene.preview` | revealed, not owned | Helps {helped} · No change {unchanged} · Hurts {hurt} | Ayuda a {helped} · Sin cambio {unchanged} · Perjudica a {hurt} | 50 |
| `a11y.gene.preview` | screen reader | Helps {helped, plural, one{1 of your populations} other{{helped} of your populations}}, hurts {hurt} | Ayuda a {helped, plural, one{1 de tus poblaciones} other{{helped} de tus poblaciones}}, perjudica a {hurt} | |
| `gene.eventBefore` | an event is warned | Ready before {event} starts | Listo antes de que empiece {event} | 50 |
| `gene.eventAfter` | | Ready after {event} starts | Listo después de que empiece {event} | 50 |
| `gene.goodWhen` | label (OI-36) | Good when | Conviene | 14 |
| `gene.badWhen` | label (OI-36) | Bad when | No conviene | 14 |
| `gene.permanent` | combination genes (OI-32) | Permanent. You can no longer drop {parentA} or {parentB}. | Permanente. Ya no podrás descartar {parentA} ni {parentB}. | 80 |
| `gene.permanentOwned` | owned combination | Permanent. It keeps {parentA} and {parentB}. | Permanente. Mantiene {parentA} y {parentB}. | 80 |
| `gene.developsIn` | revealed | Develops in {epochs} | Se desarrolla en {epochs} | 30 |
| `gene.develop` | main button | Develop for {cost} EP | Desarrollar por {cost} PE | 28 |
| `gene.drop` | secondary button | Drop gene | Descartar gen | 20 |
| `gene.requiredBy` | owned, required | {gene} needs it, so it can't be dropped. | Lo necesita {gene}: no se puede descartar. | 60 |
| `dialog.drop.title` | before dropping | Drop {gene}? | ¿Descartar {gene}? | 40 |
| `dialog.drop.body` | | Its upkeep stops when it's gone, in {epochs}. You get no EP back. | Su mantenimiento se acaba cuando desaparezca, en {epochs}. No recuperas PE. | 90 |
| `dialog.drop.confirm` | | Drop gene | Descartar gen | 20 |
| `dialog.drop.cancel` | | Keep it | Conservarlo | 20 |
| `banner.geneReady` | GeneDeveloped | {gene} is ready. | {gene} está listo. | 40 |
| `banner.geneDropped` | GeneDropped | {gene} is gone. | {gene} ha desaparecido. | 40 |
| `legend.*` | legend page | ? Not found yet · Lock: not available yet, the reason is shown · Ring: developing · Check: developed · Double border: combination gene, permanent | ? Aún sin descubrir · Candado: aún no disponible, se muestra el motivo · Anillo: en desarrollo · Marca: desarrollado · Doble borde: gen combinado, permanente | 80 each |

## 9. Species sheet

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `species.title` | always | Your species | Tu especie | 20 |
| `species.traits` | section | Traits | Rasgos | 20 |
| `species.upkeep` | section | Upkeep | Mantenimiento | 20 |
| `species.upkeepLine` | always | Each individual needs {pct} of base food. | Cada individuo necesita el {pct} del alimento base. | 60 |
| `species.income` | section | Income | Ingresos | 20 |
| `species.incomeLine` | always | +{rate} EP per second: {fromPopulation} from your population, {fromHarsh} from harsh places | +{rate} PE por segundo: {fromPopulation} de tu población, {fromHarsh} de lugares duros | 90 |
| `species.developing` | section, while developing | Developing now | En desarrollo | 20 |
| `a11y.traitRow` | screen reader | {trait}, level {level} of {max} | {trait}, nivel {level} de {max} | |

## 10. Offers, warnings and banners

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `offer.title` | OfferMade | A free mutation | Una mutación gratuita | 30 |
| `offer.drawback` | label | Comes with | Viene con | 16 |
| `offer.expires` | timer | Expires in {epochs} | Caduca en {epochs} | 24 |
| `offer.accept` | primary | Accept | Aceptar | 20 |
| `offer.decline` | secondary | Decline | Rechazar | 20 |
| `offer.dismiss` | not acceptable | Close | Cerrar | 20 |
| `offer.blocked` | not acceptable | You can't take it now: {reason}. | Ahora no puedes aceptarla: {reason}. | 80 |
| `offer.expired` | banner | The free mutation faded away. | La mutación gratuita se ha desvanecido. | 50 |
| `offer.withdrawn` | banner | The free mutation is no longer possible. | La mutación gratuita ya no es posible. | 50 |
| `warning.title` | card label above the event name | Next epoch | La próxima época | 20 |
| `warning.genes` | button | See genes | Ver genes | 20 |
| `warning.ok` | button | Got it | Entendido | 20 |
| `warning.rival` | rival card | A new species arrives next epoch. | Una nueva especie llega la próxima época. | 50 |
| `banner.eventWarned` | regional warning | {event} next epoch: {region} | {event} la próxima época: {region} | 50 |
| `banner.eventStarted` | | {event} has begun{inRegion} | Ha empezado {event}{inRegion} | 50 |
| `banner.eventEnded` | | {event} is over{inRegion} | Ha terminado {event}{inRegion} | 50 |
| `banner.inRegion` | regional events | in {region} | en {region} | |
| `banner.rivalArrived` | | The {rival} have arrived in {region}. | Los {rival} han llegado a {region}. | 60 |
| `banner.rivalEvolved` | | The {rival} gained {trait}. | Los {rival} han ganado {trait}. | 50 |
| `banner.rivalExtinct` | | The {rival} have died out. | Los {rival} se han extinguido. | 50 |
| `banner.settled` | first time | New region: {region} · +{ep} EP | Nueva región: {region} · +{ep} PE | 50 |
| `banner.lost` | | You've left {region}: {cause}. | Has dejado {region}: {cause}. | 60 |
| `banner.rejected` | CommandRejected | That's no longer possible: {reason}. | Eso ya no es posible: {reason}. | 70 |

Rival names are plural in both languages (the Pale Drifters / los Errantes Pálidos).

**Log (05 §5.10).** Lines reuse the banner texts above (`banner.*`, `offer.expired`, `offer.withdrawn`, `warning.rival`, `region.warnedBanner` for a world-wide warning, `region.lost`). These are the Log's own:

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `log.epoch` | group header | Epoch {epoch} | Época {epoch} | 12 |
| `log.empty` | no lines yet | Nothing has happened yet. | Todavía no ha pasado nada. | 40 |
| `log.lifePlaced` | LifePlaced | Life began in {region}. | La vida empezó en {region}. | 50 |
| `log.population` | PopulationChanged (yours, one line per region and epoch) | {region}: {from} → {to} | {region}: {from} → {to} | 40 |
| (second line) | its two main causes | Hunger −30k · Births +12k | Hambre −30 mil · Nacimientos +12 mil | 50 |
| `log.back` | RegionSettled, not the first time | Your species is back in {region}. | Tu especie ha vuelto a {region}. | 50 |
| `log.rivalSpread` | a rival settles | The {rival} spread to {region}. | Los {rival} se han extendido a {region}. | 60 |
| `log.rivalLeft` | a rival leaves | The {rival} left {region}. | Los {rival} han dejado {region}. | 60 |
| `log.offerMade` | OfferMade | A free mutation was offered: {gene}. | Se ofreció una mutación gratuita: {gene}. | 60 |
| `log.stage` | StageReached | New stage: {stage}. | Nueva etapa: {stage}. | 40 |
| `log.society` | SocietyStateChanged | Society: {status}. | Sociedad: {status}. | 40 |
| `log.warmer` / `log.colder` | climate shift, temperature | Warmer in {region}: {temperature}. · Colder in {region}: {temperature}. | Más calor en {region}: {temperature}. · Más frío en {region}: {temperature}. | 50 |
| `log.moreFood` / `log.lessFood` | climate shift, food | More food in {region}. · Less food in {region}. | Más alimento en {region}. · Menos alimento en {region}. | 50 |
| `a11y.log.population` | screen reader | {region}: from {from} to {to}. {causes} | {region}: de {from} a {to}. {causes} | |

## 11. Stages, society and Civilization

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `stage.complex.title` | StageReached | Complex life | Vida compleja | 20 |
| `stage.complex.unlocks` | stage moment | Tier 3 genes are open. The path to a society begins. | Se abren los genes de nivel 3. Empieza el camino a una sociedad. | 80 |
| `stage.society.title` | | Society | Sociedad | 20 |
| `stage.society.unlocks` | | Tier 4 genes are open. Keep it together and knowledge will grow. | Se abren los genes de nivel 4. Mantenla unida y el conocimiento crecerá. | 80 |
| `stage.sheet.next` | stage sheet | Next: {stage} | Siguiente: {stage} | 30 |
| `stage.check.population` | checklist | {population} across {regions} regions · you have {current} in {currentRegions} | {population} en {regions} regiones · tienes {current} en {currentRegions} | 60 |
| `stage.check.trait` | checklist | {trait} {level} · you have {current} | {trait} {level} · tienes {current} | 40 |
| `stage.check.knowledge` | checklist | Knowledge full while cohesion holds | Conocimiento lleno mientras la cohesión aguante | 50 |
| `stage.check.done` | screen reader | done | hecho | |
| `stage.civSince` | after Civilization | Civilization since epoch {epoch} | Civilización desde la época {epoch} | 40 |
| `society.title` | | Society | Sociedad | 20 |
| `society.status.forming` / `.holding` / `.falling` | | Forming · Holding together · Falling apart | Formándose · Se mantiene unida · Se está deshaciendo | 24 |
| `society.cohesion` | | Cohesion {value} · needs {min} | Cohesión {value} · necesita {min} | 30 |
| `society.knowledge` | | Knowledge toward Civilization | Conocimiento hacia la Civilización | 40 |
| `society.knowledgeRate` | growing | +{rate} per second | +{rate} por segundo | 24 |
| `society.knowledgeStopped` | cohesion short | Stopped: cohesion is too low | Detenido: la cohesión es demasiado baja | 40 |
| Cohesion terms | breakdown | Base · Cooperation · Communication · Hunger below normal · Spread over {n} regions | Base · Cooperación · Comunicación · Hambre por debajo de lo normal · Repartida en {n} regiones | 40 |
| `society.tip.hunger` | largest loss is hunger | Your populations are going hungry. Fewer mouths or more food will steady it. | Tus poblaciones pasan hambre. Menos bocas o más alimento la estabilizarán. | 90 |
| `society.tip.spread` | largest loss is spread | Your species is spread thin. Fewer regions, Cooperation or Communication will steady it. | Tu especie está muy repartida. Menos regiones, Cooperación o Comunicación la estabilizarán. | 100 |
| `civ.title` | CivilizationReached | Civilization | Civilización | 20 |
| `civ.body` | | Your society has become a civilization. Every epoch from now still adds to your score. | Tu sociedad se ha convertido en una civilización. Cada época a partir de ahora sigue sumando a tu puntuación. | 110 |
| `civ.keepGoing` | primary | Keep going | Seguir | 20 |
| `civ.endNow` | secondary | End the era now | Terminar la era ahora | 24 |

## 12. Pause menu

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `pause.title` | | Paused | En pausa | 20 |
| `pause.resume` | primary | Resume | Reanudar | 20 |
| `pause.howToPlay` | | How to play | Cómo se juega | 20 |
| `pause.settings` | | Settings | Ajustes | 20 |
| `pause.endRun` | destructive | End this era | Terminar esta era | 24 |
| `pause.saveQuit` | | Save and quit | Guardar y salir | 20 |
| `dialog.endRun.title` | | End this era? | ¿Terminar esta era? | 30 |
| `dialog.endRun.body` | | Your era ends now and gets its score. You can't continue it. | Tu era termina ahora y recibe su puntuación. No podrás continuarla. | 90 |
| `dialog.endRun.confirm` | | End era | Terminar era | 20 |
| `dialog.endRun.cancel` | | Keep playing | Seguir jugando | 20 |

## 13. Run summary and Best eras

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| Outcome tiers | | Extinct · Survivor · Society · Civilization | Extinta · Superviviente · Sociedad · Civilización | 16 |
| `summary.story.civ` | Civilization | Your {origin} species built a civilization in epoch {epoch} and lasted to the end of the era. | Tu especie de {origin} construyó una civilización en la época {epoch} y aguantó hasta el final de la era. | 110 |
| `summary.story.civEnded` | Civilization, ended early | Your {origin} species built a civilization in epoch {epoch}. You closed the era in epoch {end}. | Tu especie de {origin} construyó una civilización en la época {epoch}. Cerraste la era en la época {end}. | 110 |
| `summary.story.society` | Society | Your {origin} species formed a society and lived to the end of the era. | Tu especie de {origin} formó una sociedad y vivió hasta el final de la era. | 110 |
| `summary.story.survivor` | Survivor | Your {origin} species lived to the end of the era. | Tu especie de {origin} vivió hasta el final de la era. | 110 |
| `summary.story.extinct` | Extinct | Your {origin} species died out in epoch {epoch}: {cause}. | Tu especie de {origin} se extinguió en la época {epoch}: {cause}. | 110 |
| `summary.score` | | Score | Puntuación | 16 |
| `summary.part.stage` / `.epochs` / `.peak` | score parts (stage first, OI-02), each followed by its detail (the stage, the epochs, the peak population) and its points | Stage reached · Epochs survived · Peak population | Etapa alcanzada · Épocas sobrevividas · Población máxima | 24 |
| `a11y.summary.part` | screen reader | {part}, {detail}, {points} points | {part}, {detail}, {points} puntos | |
| `summary.facts` | | {origin} · seed {seed} · {genes, plural, =1{1 gene} other{{genes} genes}} | {origin} · semilla {seed} · {genes, plural, =1{1 gen} other{{genes} genes}} | 50 |
| `summary.newBest` | first place | Your best era yet. | Tu mejor era hasta ahora. | 40 |
| `summary.rank` | in the list | Number {rank} in Best eras. | Puesto {rank} en Mejores eras. | 40 |
| `summary.newRun` | primary | New era | Nueva era | 20 |
| `summary.leaderboard` | | Best eras | Mejores eras | 20 |
| `summary.title` | text button | Back to title | Volver al inicio | 20 |
| `leaderboard.title` | | Best eras | Mejores eras | 20 |
| `leaderboard.all` | filter chip | All | Todas | 10 |
| `leaderboard.row` | | Epoch {epochs} · peak {peak} | Época {epochs} · máx. {peak} | 30 |
| `leaderboard.empty` | no entries | Finish an era and your score will appear here. | Termina una era y tu puntuación aparecerá aquí. | 70 |
| `leaderboard.newRun` | empty state button | Start an era | Empezar una era | 20 |

| `summary.story.closed` | Society, Survivor or Cells, ended early | You closed the era in epoch {end}, with your {origin} species still alive. | Cerraste la era en la época {end}, con tu especie de {origin} aún viva. | 110 |
| `summary.story.saved` | a save from an older version, scored | This era was saved by an older version and scored as it stood. | Esta era la guardó una versión anterior y se puntuó tal como estaba. | 110 |
| `summary.factsShort` | no gene count (a save from an older version) | {origin} · seed {seed} | {origin} · semilla {seed} | 50 |
| `summary.marker.arrival` / `.extinct` | timeline, screen reader | The {rival} arrive · Extinction | Llegan los {rival} · Extinción | |
| `a11y.summary.marker` | timeline item | {what}, epoch {epoch} | {what}, época {epoch} | |
| `a11y.summary.timeline` | timeline | Timeline: {items} | Cronología: {items} | |
| `a11y.leaderboard.row` | row | Number {rank}: {tier}, {score} points, {origin}, {details}, {date} | Puesto {rank}: {tier}, {score} puntos, {origin}, {details}, {date} | |

Extinction causes for `{cause}` use the region's last `RegionLost` cause: «the cold took its last population» / «el frío acabó con su última población»; «hunger took its last population» / «el hambre acabó con su última población»; «the {rival} hunted its last population» / «los {rival} cazaron su última población»; «{event} took its last population» / «{event} acabó con su última población»; «the heat took its last population» / «el calor acabó con su última población»; «its last population grew too small to last» / «su última población quedó demasiado pequeña para durar»; any other cause: «it lost its last population» / «perdió su última población» (`summary.cause.*`).

## 14. Settings, how to play and tutorial

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `settings.title` | | Settings | Ajustes | 20 |
| `settings.language` | | Language | Idioma | 20 |
| `settings.language.system` | | Same as the phone | Igual que el teléfono | 24 |
| `settings.pauseForDecisions` | toggle | Pause for offers and warnings | Pausar con ofertas y avisos | 32 |
| `settings.pauseForDecisions.help` | under it | The game stops when a free mutation or a big warning needs your answer. | El juego se detiene cuando una mutación gratuita o un aviso importante necesitan tu respuesta. | 100 |
| `settings.haptics` | toggle | Vibration | Vibración | 20 |
| `settings.reduceMotion` | | Reduce motion | Reducir movimiento | 24 |
| `settings.reduceMotion.system` / `.on` / `.off` | | Same as the phone · On · Off | Igual que el teléfono · Activado · Desactivado | 24 |
| `settings.tutorialAgain` | | Show the tutorial again | Volver a mostrar el tutorial | 30 |
| `settings.about` | | Version {version} · content {content} | Versión {version} · contenido {content} | 40 |
| `howto.title` | | How to play | Cómo se juega | 20 |
| `howto.1` | section | **Place life.** Your species starts as one population. It grows, spreads and dies on its own. | **Coloca la vida.** Tu especie empieza como una población. Crece, se extiende y muere por sí sola. | 120 |
| `howto.2` | | **Develop genes.** Spend EP on genes. Each one helps in some places and costs food everywhere. | **Desarrolla genes.** Gasta PE en genes. Cada uno ayuda en algunos sitios y cuesta alimento en todos. | 120 |
| `howto.3` | | **Watch the world.** Climate shifts, routes open and close, rivals arrive. Big events are warned one epoch ahead. | **Observa el mundo.** El clima cambia, las rutas se abren y se cierran, llegan rivales. Los grandes eventos se avisan una época antes. | 130 |
| `howto.4` | | **Read the why.** Tap a region and «Why?» to see what moves your numbers. | **Lee el porqué.** Toca una región y «¿Por qué?» para ver qué mueve tus números. | 120 |
| `howto.5` | | **Grow a society.** Intelligence 3, Cooperation and Communication make a society. Keep it together and knowledge grows. | **Crea una sociedad.** Inteligencia 3, Cooperación y Comunicación forman una sociedad. Mantenla unida y el conocimiento crece. | 130 |
| `howto.6` | | **Time.** An era has 24 epochs; an epoch is one minute at normal speed. | **El tiempo.** Una era tiene 24 épocas; una época es un minuto a velocidad normal. | 120 |
| `tutorial.1` | after placement | This is your species. It grows and spreads on its own. | Esta es tu especie. Crece y se extiende por sí sola. | 80 |
| `tutorial.2` | right after | You have EP for one gene. Genes help in some places and cost food everywhere. | Tienes PE para un gen. Los genes ayudan en algunos sitios y cuestan alimento en todos. | 100 |
| `tutorial.3` | first migration | Hunger and stress push life into new regions. A new region gives EP. | El hambre y el estrés empujan la vida a nuevas regiones. Cada región nueva da PE. | 100 |
| `tutorial.4` | Complex life | Complex life: new genes are open. Tap here to see what a society needs. | Vida compleja: hay genes nuevos. Toca aquí para ver qué necesita una sociedad. | 100 |
| `tutorial.5` | first global warning | A gene you develop now is ready before this starts. Drop it when it's over. | Un gen que desarrolles ahora estará listo antes de que empiece. Descártalo cuando termine. | 100 |
| `tutorial.6` | Society | Spreading costs cohesion. Knowledge only grows while your society holds together. | Extenderse cuesta cohesión. El conocimiento solo crece mientras tu sociedad se mantenga unida. | 100 |
| `tutorial.next` | button | Next | Siguiente | 14 |
| `tutorial.skip` | text button | Skip tutorial | Saltar tutorial | 20 |

## 15. Screen reader labels not covered above

| Element | EN | ES |
|:--|:--|:--|
| Map as a list | Map, {count} regions | Mapa, {count} regiones |
| Population mark | {species}, {population}, {band} | {species}, {population}, {band} |
| Gene node | {gene}, {trait} level {level}, {status} | {gene}, {trait} nivel {level}, {status} |
| Fed band chip, at capacity | At capacity, normal for a full region | Al límite, normal en una región llena |
| Era bar | {done} of {total} epochs passed | Han pasado {done} de {total} épocas |
| Society meter | see `a11y.hud.society` | ver `a11y.hud.society` |
| Close | Close | Cerrar |
| Back | Back | Atrás |
| Why? (collapsed / expanded) | Why, show causes / Why, hide causes | Por qué, mostrar causas / Por qué, ocultar causas |
| Origin glyphs | Air · Fire · Earth · Water | Aire · Fuego · Tierra · Agua |
| Event icons | the event's name | el nombre del evento |
| Trait icons | the trait's full name | el nombre completo del rasgo |

Screen reader labels join parts with commas, never with «·», «/» or «|», which some readers speak aloud: the «·» separators in visible texts above become commas in their labels.

## 16. Decisions

- **«PE» in Spanish** for Evolution Points («Puntos de Evolución»): Spanish players read «EP» as a foreign abbreviation.
- **«Best eras» / «Mejores eras»** instead of «Leaderboard»: it's local and personal, there is no board of other players.
- **«Develop» / «Desarrollar»** for buying a gene: genes take time, and the button says what happens.
- **«Hambrienta»** for the starving band agrees with *la población* (the band labels a population), never with the reader.
- **«Glacial» and «Infernal»** for −3 and +3 (OI-34): the same word in both languages, short, and clear past Frozen and Scorching.
- Origin «shines / struggles» lines are UI copy for now (§3 note).
