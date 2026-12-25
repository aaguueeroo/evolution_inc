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

**Landscape (CR-06 to CR-08, 2026-12-22): §17 holds the new and changed texts and wins over §2–§15.** Each older section says at its top which of its keys §17 replaces or removes. **§18 (CR-20, 2026-12-24) adds the notebook, the achievements and the finished summary, and wins over §17.**

Placeholders in `{braces}` are filled by the app; `{n, plural, …}` follows ICU plural rules. Limits are in characters, for the same space in both languages.

## 1. Voice

- **Who reads:** phone players who like strategy and simulation, in short sittings, the phone in both hands (landscape).
- **The voice:** a calm field observer. Plain, precise, with a little wonder at what life does; never cute in warnings or errors; never hurried, never guilt. Second person (*you*, *tú*), present tense, short sentences.
- **Words:** the glossary in the content catalogue §15, everywhere. Interface words added here: *era / era*, *epoch / época*, *EP / PE* (Evolution Points / Puntos de Evolución), *develop / desarrollar*, *drop / descartar*, *free mutation / mutación gratuita*, *warning / aviso*, *your species / tu especie*. More in §17.1: *bonus / bonificación*, *World / Mundo*, the difficulty levels.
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
| `dialog.replaceSave.failed` | in place of the body, when it couldn't be ended | Your saved era couldn't be ended and is still here. Freeing space on your phone may help. | No se ha podido terminar tu era guardada y sigue aquí. Liberar espacio en el teléfono puede ayudar. | 110 |
| `dialog.replaceSave.confirm` | | Start new era | Empezar nueva era | 20 |
| `dialog.replaceSave.cancel` | | Keep playing it | Seguir jugándola | 20 |

## 3. Origin pick

> **§17.4 removes** `a11y.originPager`, `origin.startsWith`, `origin.startRegions`, `origin.shines`, `origin.struggles` and the four origins' «shines / struggles» lines, and adds each origin's strength and weakness and the difficulty texts.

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

Note: each origin's strength and weakness (§17.4) describe content. If origins ever change in tuning, check them.

## 4. Start placement

> **§17.5 replaces** `placement.place` and **removes** `placement.startHere`.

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

> **§17.2 replaces** `a11y.genesBadge`, and **removes** `dock.log`, `a11y.logBadge` and `a11y.hud.society`.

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

> Now a panel at the right. **§17.6 replaces** `why.fit`, `why.fit.reason.*`, `why.reach` and `why.food`.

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
| `region.dialCause` | under a moved dial; `{cause}`: the event with its article | Because of {cause} | Por {cause} | 40 |
| `region.warnedBanner` | an event is warned here | {event} next epoch | {event} la próxima época | 40 |
| `region.activeEvent` | an event is active here | {event} · ends in {epochs} | {event} · termina en {epochs} | 40 |
| `fedBand.atCapacityHelp` | first time a band «At capacity» shows | At capacity is normal for a full region: births and deaths balance. | Al límite es normal en una región llena: nacimientos y muertes se equilibran. | 90 |
| `why.fit` | breakdown | Fit {pct}{reason} | Encaje {pct}{reason} | 30 |
| `why.fit.reason.cold` / `.heat` | | (cold {n}) / (heat {n}) | (frío {n}) / (calor {n}) | |
| `why.reach` | breakdown | Reach {pct} | Alcance {pct} | 20 |
| `why.food` | breakdown | Food received: {pct} of need | Alimento recibido: {pct} de lo necesario | 40 |
| Cause rows (CauseKind) | breakdown | Births · Old age · Heat · Cold · Hunger · Hunted by {rival} · {event in a sentence} · Arrived from {region} · Left for {region} · Lost on the way · Too few to last · Free mutation · Placed | Nacimientos · Vejez · Calor · Frío · Hambre · Cazada por {rival} · {event in a sentence} · Llegada desde {region} · Marcha a {region} · Perdida por el camino · Quedaban muy pocos · Mutación gratuita · Colocada | 30 |
| `a11y.cause` | screen reader | {cause}, {sign, select, plus{plus} other{minus}} {amount} | {cause}, {sign, select, plus{más} other{menos}} {amount} | |

## 8. Genes and the gene sheet

> Now one full screen with a pane. **§17.7 replaces** `gene.effect.upkeep`, `a11y.gene.preview`, `genes.nextAffordable` (Spanish) and the lock line of `legend.*`, and **removes** `genes.yourSpecies` (as a link), `gene.preview`, `gene.developsIn` and the node texts of the blocked reasons.

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `genes.title` | always | Genes | Genes | 20 |
| `genes.slots` | status row | Slots busy: {used} of {total} | Huecos ocupados: {used} de {total} | 24 |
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
| `gene.eventBefore` | an event is warned; `{event}` with its article | Ready before {event} starts | Listo antes de que empiece {event} | 50 |
| `gene.eventAfter` | the same | Ready after {event} starts | Listo después de que empiece {event} | 50 |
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
| `banner.geneReady` | GeneDeveloped | {gene} is ready. | Gen listo: {gene}. | 40 |
| `banner.geneDropped` | GeneDropped | {gene} is gone. | {gene} ha desaparecido. | 40 |
| `legend.*` | legend page | Each text stands beside its mark and doesn't name it: Not found yet · (lock: §17.7) · Developing · Developed · Combination gene, permanent | Aún sin descubrir · (candado: §17.7) · En desarrollo · Desarrollado · Gen combinado, permanente | 80 each |

## 9. Species sheet

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `species.title` | always | Your species | Tu especie | 20 |
| `declineHurts` | while the species collapses, first | What hurts it | Lo que le hace daño | 24 |
| (its line) | the main cause and its people, as in «Why?» | Hunger −30k | Hambre −30 mil | |
| `declineCause` | with a sure main cause; the net change, not all who died | {people} fewer than an epoch ago, mostly from {cause}. | {people} menos que hace una época, sobre todo por {cause}. | 80 |
| `declineNoCause` | no sure main cause | {people} fewer than an epoch ago, with no single main cause. | {people} menos que hace una época, sin una causa principal clara. | 80 |
| `declineHelps` | under it | What can help | Lo que puede ayudar | 24 |
| `declineShort` | under a gene's name, instead of its cost (`gene.cost`) | {n, plural, one{1 EP short} other{{left} EP short}} | {n, plural, one{Falta 1 PE} other{Faltan {left} PE}} | 20 |
| `declineDrop` | hunger, no gene to develop and one to spare | Dropping a gene you don't need saves food | Descartar un gen que no necesitas ahorra alimento | 60 |
| `declineHold` | nothing else to offer | Nothing quick: hold on in the lands where it lives best | Nada rápido: aguanta en las tierras donde vive mejor | 60 |
| `species.traits` | section | Traits | Rasgos | 20 |
| `species.upkeep` | section | Upkeep | Mantenimiento | 20 |
| `species.upkeepLine` | always | Each individual needs {pct} of base food. | Cada individuo necesita el {pct} del alimento base. | 60 |
| `species.income` | section | Income | Ingresos | 20 |
| `species.incomeLine` | always | +{rate} EP per second: {fromPopulation} from your population, {fromHarsh} from harsh places | +{rate} PE por segundo: {fromPopulation} de tu población, {fromHarsh} de lugares duros | 90 |
| `species.developing` | section, while developing | Developing now | En desarrollo | 20 |
| `a11y.traitRow` | screen reader | {trait}, level {level} of {max} | {trait}, nivel {level} de {max} | |

## 10. Offers, warnings and banners

> **§17.2 replaces** `banner.settled` (news and log).

| Element | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `offer.title` | OfferMade | A free mutation | Una mutación gratuita | 30 |
| `offer.drawback` | label | Comes with | Viene con | 16 |
| `offer.expires` | timer, to a screen reader; the card shows a ring and {epochs} | Expires in {epochs} | Caduca en {epochs} | 24 |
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
| `banner.eventStarted` | the event with its article | {event} has begun{inRegion} | Ha empezado {event}{inRegion} | 50 |
| `banner.eventEnded` | the event with its article; never for one that happens at once and stays (duration 0) | {event} is over{inRegion} | Terminó {event}{inRegion} | 50 |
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

> Now tabs of World. **§17.8 replaces** `stage.complex.unlocks`, `stage.society.unlocks`, `stage.check.knowledge`, `society.status.forming`, the hunger term, `society.tip.hunger` and `society.tip.spread`.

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
| `societyCohesionMoving` | under the causes, while cohesion isn't yet what they add up to | On its way to {target}: it changes little by little. | Va camino de {target}: cambia poco a poco. | 60 |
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

> Nothing replaced. §17.9 adds the era's two lines and the saving dialog.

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

> **§17.10 and §17.11 replace** `summary.facts`, `summary.factsShort`, `summary.newBest`, `summary.rank` and `leaderboard.empty`, and add the line that says what was missing.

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

Extinction causes for `{cause}` use the region's last `RegionLost` cause: «the cold took its last population» / «el frío acabó con su última población»; «hunger took its last population» / «el hambre acabó con su última población»; «the {rival} hunted its last population» / «los {rival} cazaron su última población»; «{event} took its last population» / «{event} acabó con su última población»; «the heat took its last population» / «el calor acabó con su última población»; «too few were left to carry on» / «quedaron muy pocos para seguir adelante»; any other cause: «it lost its last population» / «perdió su última población» (`summary.cause.*`). `{event}` here is the event with its article: «the Long Winter», «el Largo Invierno». When that last cause explains nothing (too few were left, or unknown), what wore the species down takes its place, if it is sure: §17.10.

## 14. Settings, how to play and tutorial

> **§17.13 and §17.14 replace** `howto.1` to `howto.6` and `tutorial.1` to `tutorial.6`. §17.12 adds two settings.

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
| `settingsTutorialNext` | under it, once asked for | It will show in your next era. | Se mostrará en tu próxima era. | 50 |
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
- An origin's strength and weakness are UI copy for now (§3 note).

## 17. Landscape, pickups and difficulty (CR-06 to CR-08)

The texts for landscape on the world map (`08-landscape-ux.md`), map pickups (`01` §5.19), difficulty levels (`01` §5.20), and the texts a first-time player didn't understand. **Where a key is here, this section wins over §2–§15.** Keys are the ARB names. A key of §2–§15 that isn't here stays as it is.

Notes: **new** · **changed** (same key, new text; new placeholders are named) · **unchanged** (checked for the new layout) · **removed**. `int` marks a placeholder that must be an integer because it drives a plural.

### 17.1 Words

| EN | ES | Use |
|:--|:--|:--|
| bonus | bonificación | What the player sees on the map and taps. «Pickup» is the team's word: never on screen |
| region | región | Always, on screen. «Land» is a word of 08 for the drawn shape: never on screen |
| World | Mundo | The button and its panel (stage, society, log). Capitalized only as that name; the game's world is «the world / el mundo» |
| difficulty | dificultad | |
| Gentle · Normal · Harsh | Apacible · Normal · Hostil | Names of the levels, capitalized. They describe the world, so in Spanish they work with any gender. «Harsh places / lugares duros» keeps its own word |
| Genes | Genes | The button and the screen; «genes» in lower case for the things |
| at 1× | a 1× | Normal speed, as the speed control writes it |
| notebook | cuaderno | The field notebook. On screen always the one word, «Notebook / Cuaderno» as the screen's name. Never «album», «collection» or «codex» |
| achievement | logro | Only as the name of the section. An achievement itself is called by its name |
| noted · not yet | anotado · todavía no | What the screen says of an achievement. Never «unlocked / desbloqueado», «earned / conseguido», «completed / completado» or «trophy / trofeo» |
| entry | entrada | Anything written in the notebook. The game's log has entries too: say «log entry / entrada en el registro» there, «entry in your notebook / entrada en tu cuaderno» here |
| mark | marca | The drawn sign of an entry, the thing to tap |
| hidden | oculto | The achievement that shows itself only when it happens |
| hard | difícil | One of the last six achievements. The difficulty level is «Harsh / Hostil», never this |
| combination gene | gen combinado | As the legend says |
| with Air, on Harsh | con Aire, en Hostil | How a text names the origin and the level of an era. Never «as Air / como Aire» |
| reach Complex life · form a society · reach Civilization | llegar a la Vida compleja · formar una sociedad · llegar a la Civilización | The three stages as something to do |
| close an era | cerrar una era | The player ends it before its last epoch |
| World, in the notebook | Mundo, en el cuaderno | Its section with origins, rivals and events. Same word as the button of the game and a different content; they never share a screen |

### 17.2 Game: strip, corner buttons and map

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `dockWorld` | World | Mundo | 9 | new |
| `dockGenes` | Genes | Genes | 9 | unchanged |
| `dockLog` | | | | removed: Log is a tab of World |
| `a11yWorldBadge` | World{n, plural, =0{} one{, 1 new log entry} other{, {n} new log entries}} | Mundo{n, plural, =0{} one{, 1 entrada nueva en el registro} other{, {n} entradas nuevas en el registro}} | | new; `n` int, the real count: the button shows only a dot |
| `a11yLogBadge` | | | | removed |
| `a11yGenesBadge` | Genes{n, plural, =0{} one{, 1 good pick to develop} other{, {n} good picks to develop}} | Genes{n, plural, =0{} one{, 1 buena opción para desarrollar} other{, {n} buenas opciones para desarrollar}} | | the good picks that can be developed now and weren't seen yet; at 0 it says only «Genes»; `n` int |
| `a11yGenesSlots` | {used, plural, =0{nothing developing} other{developing {used} of {total}, {progress}}} | {used, plural, =0{nada en desarrollo} other{desarrollando {used} de {total}, {progress}}} | | new; read after `a11yGenesBadge`, joined by a comma. `used` int; `progress` is «60%», or both genes joined with `listAnd`: «60% and 20%» |
| `a11yStage` | Stage, {stage} | Etapa, {stage} | | new: stage chip before Society, and after Civilization |
| `a11yStageSociety` | Stage, {stage}, cohesion {cohesionState}, knowledge {pct} of the way to Civilization | Etapa, {stage}, cohesión {cohesionState}, conocimiento al {pct} del camino a la Civilización | | new: stage chip while the society meter shows |
| `a11yHudSociety` | | | | removed: replaced by `a11yStageSociety` |
| `a11yMenu` | Menu | Menú | | new |
| `a11yZoomIn` | Zoom in | Acercar el mapa | | new |
| `a11yWholeWorld` | See the whole world | Ver el mundo entero | | new |
| `a11yWorldCondition` | {event} over the whole world | {event} en el mundo entero | | new |
| `hudPaused` | Paused | En pausa | 10 | unchanged |
| `bannerSettled` | New region: {region} | Nueva región: {region} | 60 | changed: `{ep}` goes away, because the bonus on the map gives the EP. The news line and the log line share it |
| `bannerEventWarned`, `bannerEventStarted`, `bannerEventEnded`, `bannerRival*`, `bannerLost`, `bannerGene*` | | | | unchanged |
| `newsDeclineCause` | Your species is shrinking, mostly from {cause} | Tu especie mengua, sobre todo por {cause} | 70 | new; news line, warning style. `cause` is `behindHunger`, `behindHeat` or `behindCold`, «the {rival}», or the event with its article |
| `newsDecline` | Your species is shrinking | Tu especie mengua | 40 | new; without a sure main cause |
| `behindHunger`, `behindHeat`, `behindCold` | hunger · the heat · the cold | el hambre · el calor · el frío | 12 | new; inside a sentence |
| `saveFailed` | Your era couldn't be saved. The game will try again. | No se ha podido guardar tu era. Se intentará otra vez. | 60 | new; news line, warning style |

### 17.3 Bonuses on the map (pickups)

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `pickupGain` | +{ep} EP | +{ep} PE | 8 | new; the tag on the map. The tag in the strip is only «+{ep}», beside the unit already there |
| `pickupFirstTip` | Tap to collect | Toca para recoger | 20 | new; once, under the first one ever |
| `a11yPickup` | Bonus in {region}, {ep, plural, one{1 Evolution Point} other{{ep} Evolution Points}} | Bonificación en {region}, {ep, plural, one{1 Punto de Evolución} other{{ep} Puntos de Evolución}} | | new; button label and polite announcement; `ep` int |
| `a11yPickupSettled` | New region bonus in {region}, {ep, plural, one{1 Evolution Point} other{{ep} Evolution Points}} | Bonificación por región nueva en {region}, {ep, plural, one{1 Punto de Evolución} other{{ep} Puntos de Evolución}} | | new; same use; `ep` int |
| `a11yPickupCollected` | {ep, plural, one{1 Evolution Point collected} other{{ep} Evolution Points collected}} | {ep, plural, one{1 Punto de Evolución recogido} other{{ep} Puntos de Evolución recogidos}} | | new; announced when collected by a tap or by itself; `ep` int |

A bonus that fades says nothing.

### 17.4 Origin and difficulty

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `difficultyLabel` | Difficulty | Dificultad | 11 | new |
| `difficultyGentle` | Gentle | Apacible | 10 | new |
| `difficultyNormal` | Normal | Normal | 10 | new |
| `difficultyHarsh` | Harsh | Hostil | 10 | new |
| `difficultyGentleHelp` | Fewer rivals and events, and predators kill less. | Menos rivales y eventos, y la caza mata menos. | 60 | new |
| `difficultyNormalHelp` | More numerous rivals, more events. Surviving takes effort. | Rivales más numerosos, más eventos. Sobrevivir cuesta. | 60 | new |
| `difficultyHarshHelp` | Rivals come early, in great numbers, and hunt far more. | Los rivales llegan antes, son muchos más y cazan más. | 60 | new |
| `a11yDifficulty` | Difficulty, {level} | Dificultad, {level} | | new; the chip |
| `a11yDifficultyRow` | {level}{selected, select, true{, selected} other{}}, {help} | {level}{selected, select, true{, seleccionada} other{}}, {help} | | new; a row of the picker («seleccionada» agrees with «dificultad») |
| `a11yOriginCard` | {origin}, {index} of {count}{selected, select, true{, selected} other{}} | {origin}, {index} de {count}{selected, select, true{, seleccionado} other{}} | | new; the card's texts follow («seleccionado» agrees with «origen») |
| `a11yOriginPager` | | | | removed |
| `originStartsWith`, `originStartRegions` | | | | removed if nothing else uses them: the card shows «{trait} +1» with its icon, and the map shows the start regions |
| `originTitle`, `originChoose` | | | | unchanged |
| `originShines`, `originStruggles`, `originAirShines` … `originWaterStruggles` | | | | removed: the ten of them, for the lines below |
| `originAirPro` | Crosses closed routes | Cruza rutas cerradas | 24 | new; the card's strength, up to two lines after ▲, with no word over 10 letters |
| `originAirCon` | No extra food | Sin alimento extra | 24 | new; the weakness, after ▼ |
| `originFirePro` | Heat feeds it | Se nutre de calor | 24 | new |
| `originFireCon` | Weak in the cold | Débil ante el frío | 24 | new |
| `originEarthPro` | Rock feeds it | Se nutre de roca | 24 | new |
| `originEarthCon` | Needs Mobility soon | Necesita Movilidad | 24 | new |
| `originWaterPro` | Adapts faster to climate | Se adapta al clima | 24 | new |
| `originWaterCon` | Rivals want its home | Su hogar atrae rivales | 24 | new |
| `a11yOriginPro`, `a11yOriginCon` | strong: {text} · weak: {text} | a favor: {text} · en contra: {text} | | new; the two lines as read after the card's name |
| `originBar` | {trait} +1 · {ability} | {trait} +1 · {ability} | 44 | new; in semibold, before the ability's description. The reader hears a comma for «·» |
| `firstStart` | Good first start | Buen comienzo | 18 | new; beside the bookmark, on a first era only: the origin's card, the best region's tag (instead of `placementTagFits`) and its panel. Read as it is, after «selected» or «you can start here» |

The help lines describe the levers of `01` §5.20. If tuning drops one of them (rival strength, arrival, population, event frequency, hunger, heat and cold), the line changes with it.

### 17.5 Placement

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `placementPlace` | Place life here | Poner vida aquí | 24 | changed: without `{region}` |
| `placementHint` | Tap a bright region to see it. | Toca una región iluminada para verla. | 40 | unchanged |
| `placementNotStart` | {origin} life can't start there. | La vida de {origin} no puede empezar ahí. | 44 | unchanged |
| `placementStartHere` | | | | removed: it looked like a button and only opened the panel |
| `placementTagFits` | Fits well | Encaja bien | 14 | new; the tag on a start region |
| `placementTagHot` | Too hot | Pasa calor | 14 | new |
| `placementTagCold` | Too cold | Pasa frío | 14 | new |
| `placementBestClimate` | No heat or cold to fight here. | Aquí tu vida no pasa calor ni frío. | 50 | new; the panel of the best region of a first era, instead of the fit line |
| `placementBestHeat` | Heat doesn't slow your life here. | El calor no frena tu vida aquí. | 50 | new; instead of `placementBestClimate` when that region is Hot or more: its chip says so, and this life doesn't mind it |
| `placementBestCold` | Cold doesn't slow your life here. | El frío no frena tu vida aquí. | 50 | new; the same in a region that is Cold or less |
| `placementBestFood` | Your life reaches the most food here. | Aquí es donde más alimento alcanza tu vida. | 50 | new; the same, when food is what sets it apart and no other start region reaches more |
| `placementFit*` | | | | unchanged |
| `a11yRegionStart` | {region}, you can start here{best, select, true{, good first start} other{}}, {temperature}, {terrain}, {fit}, food {food} of 5, {pct} within reach | {region}, puedes empezar aquí{best, select, true{, buen comienzo} other{}}, {temperature}, {terrain}, {fit}, alimento {food} de 5, alcanzas el {pct} | | changed: adds `best`, `fit` and `pct` |
| `a11yFitGood`, `a11yFitHot`, `a11yFitCold` | fits well · too hot · too cold | encaja bien · pasa calor · pasa frío | | new; the `{fit}` above |
| `a11yRegionNotStart` | {region}, you can't start here | {region}, aquí no puedes empezar | | new |

### 17.6 Region panel

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `whyFit` | Suits the climate: {pct}{reason} | Encaje con el clima: {pct}{reason} | 50 | changed: «Fit» never said to what |
| `whyFitReasonCold` | {n, plural, one{(1 step too cold)} other{({n} steps too cold)}} | {n, plural, one{(sobra 1 grado de frío)} other{(sobran {n} grados de frío)}} | 26 | changed; `n` int |
| `whyFitReasonHeat` | {n, plural, one{(1 step too hot)} other{({n} steps too hot)}} | {n, plural, one{(sobra 1 grado de calor)} other{(sobran {n} grados de calor)}} | 26 | changed; `n` int |
| `whyReach` | Reaches {pct} of the food here | Alcanza el {pct} del alimento de aquí | 40 | changed: «Reach 100%» read as jargon |
| `whyFood` | Gets {pct} of the food it needs | Recibe el {pct} del alimento que necesita | 44 | changed, to match the line above |

All other `region*`, `route*`, `cause*` and `fedBand*` keys: unchanged. None names a sheet or a direction.

### 17.7 Genes

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| (tree · tier line, «Survival · 1») | | | | removed: 08's pane doesn't have it. The tab already names the tree, and the number meant nothing to the player |
| `geneLockedNode` | Locked | Bloqueado | 10 | new |
| `blockedSlotsNode` | Slots busy | Huecos llenos | 14 | the node of a gene that only waits for a free development slot, instead of «Locked»; the pane says `blockedSlots` |
| `geneTakesNoSlot` | A free mutation takes no slot. | Una mutación gratuita no ocupa hueco. | 40 | in the pane of a free mutation's gene while it develops |
| `geneUnknownHelp` | Develop the genes that lead to it and it will show itself. | Desarrolla los genes que llevan hasta él y se mostrará. | 90 | new; under `geneUnknown` |
| `geneUnknownNeeds` | Develop {genes} and it will show itself. | Desarrolla {genes} y se mostrará. | 90 | instead of `geneUnknownHelp`, when some of the genes that lead to it are known; `genes` joined with `listAnd` |
| `geneEffectUpkeep` | Costs {pct} more food | Gasta un {pct} más de alimento | 40 | after ▼: it is the price of having the gene, never a gain |
| `geneEffectTrait` | | | | changed: a no-break space in «(level 2)», so its number never starts a line alone |
| `genePreviewTitle` | {n, plural, one{Effect now on your population} other{Effect now on your {n} populations}} | {n, plural, one{Efecto ahora en tu población} other{Efecto ahora en tus {n} poblaciones}} | 40 | new line (`caption`, secondary) above the three counts; `n` int = helped + unchanged + hurt |
| `genePreviewHelps` | Helps {n} | Ayuda a {n} | 12 | new; one key per count, since each has its icon and color |
| `genePreviewSame` | No change {n} | Igual {n} | 14 | new |
| `genePreviewHurts` | Hurts {n} | Daña a {n} | 12 | new |
| `genePreview` | | | | removed: replaced by the four above, also on the free mutation card |
| `a11yGenePreview` | Effect now on {total, plural, one{your population} other{your {total} populations}}: helps {helped}, no change {unchanged}, hurts {hurt} | Efecto ahora en {total, plural, one{tu población} other{tus {total} poblaciones}}: ayuda a {helped}, igual {unchanged}, daña a {hurt} | | changed; `total` int and `unchanged` are new; `helped` no longer needs a plural |
| `genePreviewDuring` | During {event} | Durante {event} | 40 | new (CR-13); title of the second row of counts, under the first |
| `a11yGenePreviewDuring` | During {event}: helps {helped}, no change {unchanged}, hurts {hurt} | Durante {event}: ayuda a {helped}, igual {unchanged}, daña a {hurt} | | new (CR-13) |
| `geneHelpsIn` | Helps in: {regions} | Ayuda en: {regions} | 90 | new; `regions` joined with `listAnd`; hidden when there are none |
| `geneHurtsIn` | Hurts in: {regions} | Daña en: {regions} | 90 | new; same |
| `geneReadyInTime` | Ready in {epochs} ({seconds} s at 1×) | Listo en {epochs} ({seconds} s a 1×) | 42 | new: under «Develop for 92 EP» and beside the progress bar. «Ready in 0.3 epochs (18 s at 1×)» teaches what an epoch is where it matters |
| `a11yGeneReadyInTime` | Ready in {epochs}, {seconds, plural, one{1 second} other{{seconds} seconds}} at normal speed | Listo en {epochs}, {seconds, plural, one{1 segundo} other{{seconds} segundos}} a velocidad normal | | new; `seconds` int |
| `geneReadyIn`, `geneDropsIn`, `geneReadyInNode`, `geneDropsInNode` | | | | unchanged: nodes and the Species panel, where there's less room |
| `geneDevelopsIn` | | | | removed: replaced by `geneReadyInTime` |
| `genesTimeStopped` | Time stands still while you're here. | Aquí el tiempo está parado. | 40 | new line (`caption`) under the progress bar: the game pauses in Genes (LX-01), so a bar that doesn't move needs a reason |
| `genesPriceNote` | Each gene you have makes the next ones cost more. | Cada gen que tienes encarece los siguientes. | 60 | changed place: only in a gene's pane, when the EP are short, under its action. On top of the species, `genesPicksNote` says it |
| `geneMarkStage` | Next stage | Próx. etapa | 12 | new; the mark on a gene's card and in the list of picks. For «Helps 3» and «Hurts 1», `genePreviewHelps` and `genePreviewHurts` |
| `geneMarkStageShort`, `geneMarkOpensShort` | Stage · Opens {n} | Etapa · Abre {n} | 9 | new; the same two marks on a card where they don't fit (08 §6.6). Never in the list of picks, nor read aloud; `n` int |
| `geneMarkOpens` | {n, plural, one{Opens 1 region} other{Opens {n} regions}} | {n, plural, one{Abre 1 región} other{Abre {n} regiones}} | 16 | new; `n` int |
| `geneMarkOpensOne` | Opens {region} | Abre {region} | 26 | new; only in the list of picks, for a gene that opens a single region |
| `geneMarkSoon` | Will help {n} | Ayudará a {n} | 16 | new; in the event that is coming, whose icon it has |
| `geneMarkSame` | No change | Sin cambios | 14 | new |
| `genePickHelps` | {n, plural, one{Helps 1 population} other{Helps {n} populations}} | {n, plural, one{Ayuda a 1 población} other{Ayuda a {n} poblaciones}} | 28 | the same marks in a pick's pane and on the list, where there is room to say of what; `n` int |
| `genePickWillHelp` | {n, plural, one{Will help 1 population} other{Will help {n} populations}} | {n, plural, one{Ayudará a 1 población} other{Ayudará a {n} poblaciones}} | 28 | the same |
| `a11yGeneMarkStage` | brings the next stage closer | acerca la siguiente etapa | | new; the marks as read in a card's label, after its trait |
| `a11yGeneMarkHelps` | {n, plural, one{helps 1 of your populations} other{helps {n} of your populations}} | {n, plural, one{ayuda a 1 de tus poblaciones} other{ayuda a {n} de tus poblaciones}} | | new; `n` int |
| `a11yGeneMarkHurts` | {n, plural, one{hurts 1 of your populations} other{hurts {n} of your populations}} | {n, plural, one{daña a 1 de tus poblaciones} other{daña a {n} de tus poblaciones}} | | new; also for the «▼ 2» after another mark; `n` int |
| `a11yGeneMarkOpens` | your species could also live in {regions} | tu especie también podría vivir en {regions} | | new; `regions` joined with `listAnd`: names, since a card only has room for how many |
| `a11yGeneMarkSoon` | during {event}, helps {n} of your populations | durante {event}, ayuda a {n} de tus poblaciones | | new; `n` int; `event` with its article |
| `a11yGeneMarkSame` | changes nothing now | ahora no cambia nada | | new |
| `genePick` | Good pick now | Buena opción ahora | 22 | new; under a pick's name in its pane, beside the bookmark |
| `genePickEvent` | Good for {event} | Bueno para {event} | 32 | new; the same for a pick that only pays in the event that is coming, and its heading on the list; `event` with its article |
| `genePickSave` | Worth saving for | Vale la pena ahorrar | 20 | new; the same for a pick that can't be paid for yet, and its heading on the list |
| `a11yGenePick`, `a11yGenePickEvent`, `a11yGenePickSave` | good pick now · good for {event} · worth saving for | buena opción ahora · bueno para {event} · vale la pena ahorrar | | new; in a card's label, before its mark |
| `geneOpensIn` | Your species could also live in: {regions} | Tu especie también podría vivir en: {regions} | 90 | new; `regions` joined with `listAnd`; hidden when there are none |
| `genesPicks` | Good picks now | Buenas opciones ahora | 21 | new; heading of those that pay now, on opening Genes |
| `genesPicksNote` | Only advice: it changes with the world. Every gene costs food everywhere and makes the next ones cost more. | Es solo un consejo y cambia con el mundo. Cada gen gasta alimento en todas partes y encarece los siguientes. | 110 | new; under the list |
| `genesNone` | No good pick right now | Sin buenas opciones ahora | 26 | new; heading, when no gene is a good pick. Not «Nothing helps»: a card beside it may well say «Helps 1» or «Next stage» |
| `genesNoneCosts` | Every gene would cost more than it gives, now or soon. Keep your EP: what helps changes with the climate. | Cualquier gen costaría más de lo que da, ahora o pronto. Guarda los PE: lo que ayuda cambia con el clima. | 110 | new; under it, why |
| `genesNoneCells` | For now every gene would cost more than it gives. Keep your EP: Complex life opens stronger genes. | Por ahora cualquier gen costaría más de lo que da. Guarda los PE: la Vida compleja abre genes más fuertes. | 110 | the same, while the species is cells |
| `genesNoneCollapse` | Your species is shrinking, and no new gene can help it recover now. Keep your EP for when one does. | Tu especie mengua y ahora ningún gen nuevo la ayuda a recuperarse. Guarda los PE para cuando alguno sirva. | 110 | new; the same |
| `genesNoneEraEnds` | The era will end before a new gene is ready. | La era terminará antes de que un gen nuevo esté listo. | 110 | new; the same |
| `genesNoneCivilization` | You have what you need | Tienes lo que necesitas | 26 | new; heading, when a civilization has no good pick |
| `genesNoneCivilizationBody` | Your species is a civilization and needs no new gene for now. Keep your EP in case the world changes. | Tu especie es una civilización y por ahora no necesita más genes. Guarda los PE por si el mundo cambia. | 110 | new; under it |
| `a11yGenesTree` | {tree}{n, plural, =0{} one{, 1 good pick} other{, {n} good picks}} | {tree}{n, plural, =0{} one{, 1 buena opción} other{, {n} buenas opciones}} | | new; a tree's tab; `n` int |
| `legendPick` | A good pick, now or soon | Una buena opción, ahora o pronto | 80 | new; beside the bookmark |
| `legendOpens` | Your species could live in more regions | Tu especie podría vivir en más regiones | 80 | new; beside the world |
| `legendSoon` | Will help when the coming event starts | Ayudará cuando empiece el evento que se acerca | 80 | new; beside the event's icon |
| `legendHelps` | Populations it would help now | Poblaciones a las que ayudaría ahora | 80 | beside ▲ |
| `legendHurts` | Populations it would hurt | Poblaciones a las que dañaría | 80 | new; beside ▼ |
| `legendTrait` | The trait it gives, and the level you would reach | El rasgo que da y el nivel al que llegarías | 80 | beside a trait's icon and a level |
| `genesNextAffordable` | Next gene affordable in about {epochs}. | Próximo gen asequible en {epochs}, aprox. | 50 | changed in Spanish only: «en unas 1 época» was wrong |
| `legendLock` | Not available yet; tap it to see why | Aún no disponible; tócalo para ver por qué | 80 | changed: the node only says «Locked» or «Slots busy» now |
| `a11yGeneAffordable` | {cost} EP, you can develop it | {cost} PE, puedes desarrollarlo | | new; the `{status}` of `a11yGeneNode` when affordable |
| `genesYourSpecies` | | | | removed as a link; `speciesTitle` heads the pane |
| `blockedNeedsNode`, `blockedStageNode`, `blockedMaxedNode`, `blockedEpNode` | | | | removed |
| `blockedNeeds`, `blockedStage`, `blockedMaxed`, `blockedSlots` | | | 30 | unchanged: the disabled button. They are also the `{status}` a screen reader hears on a locked node, instead of «Locked» |
| `blockedEp` | {n, plural, one{Needs 1 more EP} other{Needs {left} more EP}} | {n, plural, one{Falta 1 PE} other{Faltan {left} PE}} | 30 | the disabled button; `n` int counts and `left` is the number as shown |
| `dialogDropHurts` | {n, plural, one{Without it, {cause} would hurt 1 of your populations.} other{Without it, {cause} would hurt {n} of your populations.}} | {n, plural, one{Sin él, {cause} dañaría a 1 de tus poblaciones.} other{Sin él, {cause} dañaría a {n} de tus poblaciones.}} | 90 | in the question of `dialogDrop*`, when the gene keeps some population from the heat or the cold; `cause`: `behindHeat` or `behindCold`; `n` int |
| `dialogDropHurtsDuring` | {n, plural, one{Without it, {cause} would hurt 1 of your populations during {event}.} other{Without it, {cause} would hurt {n} of your populations during {event}.}} | {n, plural, one{Sin él, {cause} dañaría a 1 de tus poblaciones durante {event}.} other{Sin él, {cause} dañaría a {n} de tus poblaciones durante {event}.}} | 110 | the same, for the event that is coming; `event` with its article |
| `societyNeedsIt` | A society needs it | Una sociedad lo necesita | 34 | new (CR-09); what a gene does for the society, one line under the fit with the society's icon: at most two of these seven, in this order. ▲ `accent`, ▼ `danger`. Dropping a gene: ▼ |
| `societyKnowledgeFaster` | Knowledge {pct} faster | Conocimiento un {pct} más rápido | 34 | new (CR-09); not shown when it rounds to 0% |
| `societyKnowledgeSlower` | Knowledge {pct} slower | Conocimiento un {pct} más lento | 34 | new (CR-09) |
| `societyStopsKnowledge` | Stops knowledge | Detiene el conocimiento | 34 | new (CR-09); when nothing of today's rate would be left |
| `societyStartsKnowledge` | Starts knowledge | Inicia el conocimiento | 34 | new (CR-09); instead of the two above |
| `societyLacksCohesion` | Cohesion too low for knowledge | Cohesión baja para el conocimiento | 34 | new (CR-09); on the last trait a society needs, when the species is too spread out or hungry for knowledge to grow |
| `societyRaisesCohesion` | Raises cohesion | Sube la cohesión | 34 | new (CR-09) |
| `societyLowersCohesion` | Lowers cohesion | Baja la cohesión | 34 | new (CR-09) |
| `legendSociety` | Brings the next stage closer | Acerca la siguiente etapa | 80 | new (CR-09); beside the society's icon, without a disc |
| `listAnd` | {items} and {last} | {items} y {last} | | new helper; `items` are joined with commas. No region name, nor any trait that can come last, starts with an «i» sound, so Spanish «y» is always right |

### 17.8 World panel

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `worldTabStage` | Stage | Etapa | 9 | new |
| `worldTabSociety` | Society | Sociedad | 9 | new |
| `worldTabLog` | Log | Registro | 9 | new |
| `a11yWorldTabLogNew` | Log, new entries | Registro, entradas nuevas | | new; the tab while it has its dot |
| `societyNotYet` | A society needs Intelligence {level}, Cooperation and Communication: genes of the Mind tree. | Una sociedad necesita Inteligencia {level}, Cooperación y Comunicación: genes de Mente. | 90 | new; `level` from the content |
| `societySeeStage` | See what's missing | Ver lo que falta | 24 | new; link to the Stage tab |
| `stageCheckKnowledge` | Knowledge {required} · you have {current} | Conocimiento {required} · tienes {current} | 50 | changed; both are percentages: «Knowledge 100% · you have 82%». Round `current` **down**, so it never says 100% too early |
| `knowledgeFullIn` | {n, plural, one{Full in under an epoch at this pace.} other{Full in about {n} epochs at this pace.}} | {n, plural, one{Lleno en menos de una época a este ritmo.} other{Lleno en unas {n} épocas a este ritmo.}} | 60 | new (CR-09); `caption` under the knowledge row of the Stage tab; `n` int, rounded up |
| `knowledgeTooSlow` | Too slow for this era. Genes can speed it up. | Demasiado lento para esta era. Algunos genes lo aceleran. | 60 | new (CR-09); same place. While it is stopped: `societyKnowledgeStopped` or `societyKnowledgeNoTraits` |
| `stageCheckCohesion` | Cohesion {required} · you have {current} | Cohesión {required} · tienes {current} | 50 | new row: the snapshot already has this check. Same number format as the Society tab |
| `stageSpreadTip` | Life spreads on its own when it's hungry or under stress. Mobility helps. | La vida se extiende sola cuando tiene hambre o estrés. La movilidad ayuda. | 90 | new; `caption` under the regions row in Cells until there are enough regions (MIG-1, MIG-3) |
| `stageSheetThen` | Then: {stage} | Después: {stage} | 28 | new; heading of each stage after the next |
| `stageNeedKnowledge` | A society that fills its knowledge | Una sociedad que llene su conocimiento | 40 | new; what Civilization asks, in the list of later stages. Their heading is `stageSheetThen` and their traits use `summaryNeed` |
| `stageComplexUnlocks` | Stronger genes are open. The path to a society begins. | Se abren genes más potentes. Empieza el camino a una sociedad. | 80 | changed: tiers have no number on screen, and in Spanish «nivel 3» meant a trait's level |
| `stageSocietyUnlocks` | The last genes are open. Keep it together and knowledge will grow. | Se abren los últimos genes. Mantenla unida y el conocimiento crecerá. | 80 | changed, same reason |

**Society: the lines can't contradict each other.** The rows, the tip and the status now say the same thing, if the app follows three rules:

1. A cause whose rounded value is 0.00 isn't shown.
2. The tip belongs to the largest loss **among the rows shown**. No loss shown, no tip.
3. With the society's traits missing (`dormant`), knowledge stops for that reason, not for cohesion.

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `cohesionTermHunger` | Hunger | Hambre | 40 | changed: «Hunger below normal» read as good news |
| `cohesionTermSpread` | Spread over {n} regions | Repartida en {n} regiones | 40 | unchanged |
| `societyTipHunger` | Hunger costs the most cohesion now. Efficiency or Cooperation eases it. | El hambre es lo que más cohesión resta ahora. Eficiencia o Cooperación la alivian. | 90 | changed: it names the row above, and what the player can do (nobody can order «fewer mouths») |
| `societyTipSpread` | Living in so many regions costs the most cohesion. Cooperation and Communication make up for it. | Vivir en tantas regiones es lo que más cohesión resta. Cooperación y Comunicación lo compensan. | 100 | changed, same reason |
| `societyKnowledgeStopped` | Stopped: cohesion is too low | Detenido: la cohesión es demasiado baja | 40 | unchanged; only when the status is `unstable` |
| `societyKnowledgeNoTraits` | Stopped: a trait your society needs is missing | Detenido: falta un rasgo que tu sociedad necesita | 50 | new; when the status is `dormant` |
| `societyStatusForming` | At a standstill | Estancada | 24 | changed: `dormant` only happens when a society that existed loses one of its traits, so «Forming» was never true |

### 17.9 Menu and saving

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `pauseEra` | {origin} · {difficulty} | {origin} · {difficulty} | 24 | new; first line under «Paused». Read with a comma |
| `pauseEpoch` | Epoch {epoch} of {total} · {stage} | Época {epoch} de {total} · {stage} | 40 | new; second line. Read with a comma |
| `saveFailedTitle` | Your era isn't saved | Tu era no se ha guardado | 28 | new; after «Save and quit» fails |
| `saveFailedBody` | If you quit now, you lose what's happened since the last save. Freeing space on your phone may help. | Si sales ahora, pierdes lo ocurrido desde el último guardado. Liberar espacio en el teléfono puede ayudar. | 110 | new |
| `saveFailedRetry` | Try again | Reintentar | 22 | new; primary |
| `saveFailedQuit` | Quit without saving | Salir sin guardar | 22 | new; destructive |

The other `pause*` and `dialog*` keys: unchanged.

### 17.10 Summary

> **§18.7 completes the summary.** No text here is replaced. In an era too short to rank, `summaryTooShort` takes the place of `summaryNewBest` and `summaryRank`. The score's parts get a heading, `summaryPartsTitle`. The `summaryMissing*` line has a limit of 120 (08 §10): all fit.

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `summaryFacts` | {origin} · {difficulty} · seed {seed} · {genes, plural, =1{1 gene} other{{genes} genes}} | {origin} · {difficulty} · semilla {seed} · {genes, plural, =1{1 gen} other{{genes} genes}} | 60 | changed: `{difficulty}` |
| `summaryFactsShort` | {origin} · {difficulty} · seed {seed} | {origin} · {difficulty} · semilla {seed} | 50 | changed: `{difficulty}` |
| `summaryNewBest` | Your best {difficulty} era yet. | Tu mejor era en {difficulty} hasta ahora. | 44 | changed: each level has its own list |
| `summaryRank` | Number {rank} in Best eras, {difficulty}. | Puesto {rank} en Mejores eras, {difficulty}. | 48 | changed, same reason |

**What was missing.** One new line under the story (under 740 wide, under the card at the right), on every summary except Civilization's:

| Key | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `summaryMissingComplex` | ended in Cells, peak population under what's needed | Complex life needs {population} across {regions} regions. Your peak was {peak}. | La vida compleja necesita {population} en {regions} regiones. Tu máximo fue {peak}. | 100 |
| `summaryMissingRegions` | ended in Cells, peak population enough | Complex life needs {population} across {regions} regions at the same time. | La vida compleja necesita {population} en {regions} regiones a la vez. | 100 |
| `summaryMissingSociety` | ended in Complex life | Missing for a society: {needs}. | Lo que faltó para una sociedad: {needs}. | 120 |
| `summaryNeed` | an item of `{needs}`, at level 0 | {trait} {level} | {trait} {level} | |
| `summaryNeedPartial` | an item of `{needs}`, above 0 | {trait} {level} (you had {current}) | {trait} {level} (tenías {current}) | |
| `summaryMissingCivilization` | ended in Society | Knowledge reached {pct} of what a civilization needs. | El conocimiento llegó al {pct} de lo que necesita una civilización. | 100 |

- Examples: «Missing for a society: Intelligence 3 (you had 2) and Communication 1.» · «Knowledge reached 82% of what a civilization needs.»
- `{needs}`: only the traits still missing at the end, in the order Intelligence, Cooperation, Communication, joined with `listAnd`.
- `{pct}` is the **highest** knowledge of the era (it shrinks when cohesion fails), rounded **down**: 99.7% reads 99%, never 100%.
- The line depends on the stage reached, so an Extinct era has it too, after the story that says what ended it.
- An era recorded without these values (older versions) has no line.

**A civilization that died out.** `summaryStoryCivEnded` is only for an era the player closes. New:

| Key | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `summaryStoryCivExtinct` | Civilization, extinct | Your {origin} species built a civilization in epoch {epoch}. It died out in epoch {end}: {cause}. | Tu especie de {origin} construyó una civilización en la época {epoch}. Se extinguió en la época {end}: {cause}. | 150 |

- `{cause}`: the extinction causes of §13.

**What wore it down.** Most extinctions end with «too few were left to carry on», which is only the last moment. Then `{cause}`, here and in `summaryStoryExtinct`, is the main cause of the whole **fall**: from the last epoch that ended with at least 60% of the most people the species had had, or with a recovery if that was later, to the end.

| Key | EN | ES |
|:--|:--|:--|
| `summaryWornHunger` | hunger wore it down from epoch {from} | el hambre la fue acabando desde la época {from} |
| `summaryWornHeat` | the heat wore it down from epoch {from} | el calor la fue acabando desde la época {from} |
| `summaryWornCold` | the cold wore it down from epoch {from} | el frío la fue acabando desde la época {from} |
| `summaryWornPredation` | the {rival} hunted it down from epoch {from} | los {rival} la fueron cazando desde la época {from} |
| `summaryWornEvent` | {event} wore it down from epoch {from} | {event} la fue acabando desde la época {from} |

- A fall within the last epoch uses the texts of §13 with that cause («hunger took its last population»).
- Without one sure cause, the text of §13 stays.

**What shaped it.** Under the score, a heading and at most two lines:

| Key | When it shows | EN | ES | Limit |
|:--|:--|:--|:--|:--|
| `summaryShapedTitle` | heading, with at least one line; under 740 wide only read by the screen reader | What shaped it | Lo que la marcó | 24 |
| `summaryBestRecovery` | the epoch it recovered the most people in; the regions, only if it settled any | Best recovery: epoch {n}, +{people} · {regions} new regions | Mejor recuperación: época {n}, +{people} · {regions} regiones nuevas | 64 |
| `summaryHardestEpoch` | the epoch it lost the most people in, with no sure cause | Hardest: epoch {n}, −{people} | Época más dura: la {n}, −{people} | 36 |
| `summaryHardestEpochCause` | the same, with its cause | Hardest: epoch {n}, −{people}, mostly {cause} | Época más dura: la {n}, −{people}, sobre todo por {cause} | 72 |
| `summaryHardestHunters` | `{cause}`, hunted | the {rival} | los {rival} | |

- One region: «1 new region» / «1 región nueva».
- `{cause}`: hunger, heat and cold as in the cause rows, in lower case; an event with its article («the Blight», «la Plaga»); predators with `summaryHardestHunters`. Any other main cause (old age, too few to last, lost on the way), or one the game can't be sure of, is left out.
- `{people}` is written as everywhere else: 182k · 182 mil.
- In an era that died out, the hardest is chosen among the epochs of the fall that ended it, when one of them counts; an old blow it got over isn't what the player needs to know.
- Chosen by people, not by percent, and never a change under 10% of what the epoch began with. Never the first epoch.
- **A recovery** is an epoch, from the fifth on, that began with fewer people than the species had had before. Any gain would name epoch 3 or 4 in nearly every era: that is when a species fills its first regions. Measured over 48 eras, starting at 5 or at 7 names the same epochs.
- «Época más dura», not «La más dura»: after «Mejor recuperación» it would read as the hardest recovery. An era recorded without them (older versions) has no section.

### 17.11 Best eras

> **CR-20 replaces no text here.** One note changes: an origin filter shows its name only when it is chosen, from 740 wide (08 LX-29), so `a11yLeaderboardFilter` is the label of all of them at every width. §18.8 adds the Title's message for a save too short to rank.

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| (level switch) | Gentle · Normal · Harsh | Apacible · Normal · Hostil | 10 each | the three `difficulty*` names |
| `a11yLeaderboardLevel` | Difficulty, {level}{selected, select, true{, selected} other{}} | Dificultad, {level}{selected, select, true{, seleccionada} other{}} | | new; a segment of the switch |
| `leaderboardEmpty` | Finish an era on {difficulty} and your score will appear here. | Termina una era en {difficulty} y tu puntuación aparecerá aquí. | 75 | changed: `{difficulty}` |
| `leaderboardEmptyOrigin` | No {origin} eras on {difficulty} yet. Finish one and it will appear here. | Aún no hay eras de {origin} en {difficulty}. Termina una y aparecerá aquí. | 85 | new; when an origin filter is on |
| `a11yLeaderboardFilter` | {origin} eras{selected, select, true{, selected} other{}} | Eras de {origin}{selected, select, true{, seleccionadas} other{}} | | new; the origin filters are icons only under 740 wide. For «All», `leaderboardAll` |
| `leaderboardTitle`, `leaderboardAll`, `leaderboardRow`, `leaderboardNewRun`, `a11yLeaderboardRow` | | | | unchanged; the level is said by the switch, not by each row |

### 17.12 Settings

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `settingsAutoCollect` | Collect bonuses automatically | Bonificaciones automáticas | 32 | new; off by default |
| `settingsAutoCollectHelp` | Bonuses on the map collect themselves when their time runs out. No need to tap. | Las bonificaciones del mapa se recogen solas al acabarse su tiempo. No hace falta tocarlas. | 100 | new |
| `settingsSound` | Sounds | Sonidos | 20 | new; on by default |
| `settingsSoundHelp` | Short sounds and a quiet background. Your own music keeps playing. | Sonidos breves y un fondo suave. Tu música sigue sonando. | 100 | new; effects and ambience share the switch (09 §7) |

Order: Language · Pause for offers and warnings · Collect bonuses automatically · Vibration · Sounds · Reduce motion · Show the tutorial again · version. **Screen reader:** each switch is one element whose label is the name and then the help, joined by a comma; the system adds «on» or «off». No extra key needed.

### 17.13 How to play

Eight cards instead of six (`howto7` and `howto8` are new): the goal comes first, and earning EP and Civilization get their own. Limit 130 each, with the bold lead-in.

| Key | EN | ES | Note |
|:--|:--|:--|:--|
| `howto1` | **The goal.** Turn your species into a civilization before the era ends: 24 epochs of one minute at 1×. | **El objetivo.** Convierte tu especie en una civilización antes de que acabe la era: 24 épocas de un minuto a 1×. | changed; takes in the old `howto6` |
| `howto2` | **Your species.** It starts as one population and grows, spreads and dies on its own. You guide its genes. | **Tu especie.** Empieza como una población y crece, se extiende y muere por sí sola. Tú guías sus genes. | changed; the old `howto1` |
| `howto3` | **The map.** Drag it and pinch to zoom. Tap a region to see who lives there and why they grow or shrink. | **El mapa.** Arrástralo y pellizca para acercarlo. Toca una región para ver quién vive en ella y por qué crece o mengua. | changed; the old `howto4`, with dragging and zooming |
| `howto4` | **EP.** Evolution Points come on their own: a large population and harsh places give more. Tap the bonuses on the map. | **PE.** Los Puntos de Evolución llegan solos: una población grande y los lugares duros dan más. Toca las bonificaciones del mapa. | changed; new content |
| `howto5` | **Genes.** Spend EP on genes. Each one helps in some places, costs food in all, and makes the next ones cost more. | **Genes.** Gasta PE en genes. Cada uno ayuda en algunos sitios, cuesta alimento en todos y encarece los siguientes. | changed; the old `howto2`, with the rising price |
| `howto6` | **The world.** The climate shifts, routes open and close, rivals arrive. Big events are warned one epoch ahead. | **El mundo.** Cambia el clima, se abren y cierran rutas, llegan rivales. Los grandes eventos se avisan una época antes. | changed; the old `howto3` |
| `howto7` | **Society.** Intelligence 3, Cooperation and Communication form a society. The World button shows what you still need. | **Sociedad.** Inteligencia 3, Cooperación y Comunicación forman una sociedad. El botón Mundo muestra lo que te falta. | new |
| `howto8` | **Civilization.** Knowledge grows while your society holds together. Fill its bar and you have a civilization. | **Civilización.** El conocimiento crece mientras tu sociedad se mantiene unida. Llena su barra y tendrás una civilización. | new |

### 17.14 Tutorial

Seven beats instead of six: `tutorialMap` is new and shows right after beat 1. The others keep their number and their moment (08 §6.13).

| Key | Points at | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|:--|
| `tutorial1` | the first circle | This is your species. It grows and spreads on its own. The goal: a civilization before the era ends. | Esta es tu especie. Crece y se extiende sola. Tu meta: una civilización antes del fin de la era. | 100 | changed: says the goal |
| `tutorialMap` | the map view button, from its left; paused | Zoom in with two fingers or this button, then drag the map. Tap a region to see what happens there. | Amplía el mapa con dos dedos o este botón y arrástralo. Toca una región para ver qué pasa en ella. | 100 | new |
| `tutorial2` | the Genes button | You have EP for a gene. Choose it in Genes: it helps in some places and costs food in all. | Tienes PE para un gen. Elígelo en Genes: ayuda en algunos sitios y cuesta alimento en todos. | 100 | changed: names the button |
| `tutorial3` | the new population | Hunger and stress push life into new regions. Each one leaves a bonus on the map: tap it. | Hambre y estrés empujan la vida a otras regiones. Cada una da una bonificación: tócala. | 90 | changed: the EP come from the bonus |
| `tutorialMigrationDone` | the new population, in place of `tutorial3` when its bonus is already collected | Hunger and stress push life into new regions. | Hambre y estrés empujan la vida a otras regiones. | 90 | new |
| `tutorial4` | the stage chip | Complex life. The way to a civilization is a society: see what it needs here or in World. | Vida compleja. A la civilización se llega con una sociedad: mira aquí o en Mundo qué necesita. | 90 | changed: names World |
| `tutorial5` | inside the first climate card (Long Winter or Warm Pulse) | A gene against {cause}, developed now, is ready in time. When it's over, you can drop it in Genes. | Un gen contra {cause} que desarrolles ahora llegará a tiempo. Cuando acabe, puedes descartarlo en Genes. | 105 | only when a gene is ready in time; `cause`: `behindHeat` or `behindCold` |
| `tutorial6` | the stage chip | Fill the knowledge bar and you have a civilization. It only grows while cohesion holds. | Llena la barra de conocimiento y tendrás una civilización. Solo crece si hay cohesión. | 90 | changed: says how to win; the cost of spreading is in `societyTipSpread` |

### 17.15 Decisions

- **«Bonus», not «pickup», on screen.** It says what it is worth to the player; «pickup» is a word of the genre and has no short Spanish.
- **«Region», not «land».** The glossary, the events and the genes already say it.
- **«Apacible / Hostil»** instead of «Suave / Duro»: they describe a world, agree with everything, and leave «lugares duros» its meaning.
- **Epochs stay the unit,** with their seconds once, where a gene is bought. Seconds alone would lose the link with «next epoch».
- **The gene's upkeep keeps its word.** It is still upkeep; the line now says whose it is.
- **The summary's line says what the stage needed, not what the player did wrong.**
- **Tier numbers leave the screen.** «Level» belongs to traits alone.
- **«Good pick», never «best» or «recommended».** It is advice for the world as it is now and the player may know better; «best» would be an order. The team says «best picks» among itself.
- **«Opens 1 region» and «Could also live in»** say the life *could*, not that it will: it still has to spread there.
- **«Pasa calor / Pasa frío»**: what is said in Spanish of someone who is too hot or too cold, and it is half as long as «demasiado».
- **An origin's lines in Spanish have no pronoun for it.** «Lo alimenta» (el Fuego) and «la alimenta» (la Tierra, la vida) can't agree across four cards; «se nutre de» can.
- **«Nueva etapa», not «Siguiente etapa»**, on a card: with «▼ 2» after it, the long one doesn't fit in Spanish on the smallest phone. The legend and the reader say it whole.

## 18. Notebook, achievements and summary (CR-20)

The texts of the field notebook (`08-landscape-ux.md` §6.15), the news of an achievement (§6.16), the finished summary (§6.10) and the Title's tile (§6.1). **Where a key is here, this section wins over §2–§17.** Same format as §17; every key is **new** unless its note says otherwise. Words: §17.1.

**The voice here:** a naturalist's notes. It says what was seen and when, and leaves the rest blank. It never congratulates, counts what is missing or hurries. Nothing is «unlocked»: it is noted.

The names and descriptions of the 24 achievements are content: `assets/data/achievements.json`, copied in `10-achievements.md` §3.

### 18.1 Title and sections

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `titleNotebook` | Notebook | Cuaderno | 10 | the tile and the notebook's own title |
| `a11yNotebook` | Notebook{hasNew, select, true{, new entries} other{}} | Cuaderno{hasNew, select, true{, entradas nuevas} other{}} | | the tile |
| `notebookAchievements` | Achievements | Logros | 12 | |
| `notebookGenes` | Genes | Genes | 8 | |
| `notebookWorld` | World | Mundo | 8 | |
| `a11yNotebookTab` | {name}, {done} of {total}{hasNew, select, true{, new entries} other{}}{selected, select, true{, selected} other{}} | {name}, {done} de {total}{hasNew, select, true{, entradas nuevas} other{}}{selected, select, true{, seleccionada} other{}} | | the three sections and the three trees («seleccionada» agrees with «pestaña») |
| `a11yNotebookGroup` | {name}, {done} of {total} | {name}, {done} de {total} | | added: the headings of World, where «3/4» would be read as a fraction |
| `notebookOrigins` | Origins | Orígenes | 12 | |
| `notebookRivals` | Rivals | Rivales | 12 | |
| `notebookEvents` | Events | Eventos | 12 | |

### 18.2 An achievement

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `notebookNoted` | Noted | Anotado | 12 | status |
| `notebookNew` | new | nuevo | 8 | after «Noted · », in lower case |
| `notebookNotYet` | Not yet | Todavía no | 14 | status; also a stage not reached with an origin |
| `notebookHard` | hard | difícil | 10 | after the status, in lower case |
| `notebookHidden` | Hidden achievement | Logro oculto | 20 | its name for now, and its label in the page |
| `notebookHiddenHelp` | It will show itself when it happens. | Se mostrará cuando ocurra. | 50 | |
| `notebookDate` | Date | Fecha | 11 | |
| `notebookOrigin` | Origin | Origen | 11 | also the line under an origin's name in the pane |
| `notebookDifficulty` | Difficulty | Dificultad | 11 | |
| `notebookEpoch` | Epoch | Época | 11 | |
| `notebookFromRecords` | From your earlier eras | De tus eras anteriores | 28 | a line of its own, in place of the epoch, without a row name |
| `notebookProgressOrigins` | {n} of {total} origins | {n} de {total} orígenes | 28 | no period, here and in the summary |
| `notebookProgressGenes` | {n} of {total} genes | {n} de {total} genes | 28 | |
| `notebookProgressHarsh` | {n} of {total} origins on Harsh | {n} de {total} orígenes en Hostil | 28 | |
| `a11yAchievement` | {name}{earned, select, true{, noted} other{, not yet}}{isNew, select, true{, new} other{}}{hard, select, true{, hard} other{}} | {name}{earned, select, true{, anotado} other{, todavía no}}{isNew, select, true{, nuevo} other{}}{hard, select, true{, difícil} other{}} | | the entry. «The Second Summit, not yet, hard». For the hidden one, `notebookHidden` alone |

Read the specimen label row by row, name and value joined by a comma: «Epoch, 17».

### 18.3 A gene

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `notebookFirst` | First time | Primera vez | 12 | row name: the date of the first time; also rivals and events |
| `notebookGeneSeen` | Not developed yet | Aún sin desarrollar | 24 | |
| `notebookGeneUnknown` | Not found yet | Sin descubrir | 24 | the same text as `geneUnknown`: use that key |
| `notebookGrowsFrom` | Grows from {genes}. | Nace de {genes}. | 80 | `genes`: only parents already seen, joined with `listAnd`, in semibold |
| `notebookGrowsFromMore` | Grows from {genes} and another gene. | Nace de {genes} y de otro gen. | 80 | while the other parent hasn't been seen |
| `notebookCombination` | Combination gene | Gen combinado | 22 | |
| `a11yNotebookGene` | {gene}, {trait}, {developed, select, true{developed} other{not developed yet}}{isNew, select, true{, new} other{}} | {gene}, {trait}, {developed, select, true{desarrollado} other{aún sin desarrollar}}{isNew, select, true{, nuevo} other{}} | | added: the node, which shows the trait only as an icon. `trait` is its name, or `notebookCombination` |
| `a11yNotebookUnknownGene` | Gene not found yet | Gen sin descubrir | | the «?» node |

Good when and bad when keep `geneGoodWhen` and `geneBadWhen` (in Spanish «Conviene» and «No conviene», not the mockups' words).

### 18.4 Origins, rivals and events

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `notebookFarthest` | Farthest stage reached | Etapa más avanzada | 24 | heading; the rows are the `difficulty*` names, each with its stage or `notebookNotYet` |
| `notebookNotPlayed` | Nothing noted yet | Aún nada anotado | 24 | under the origin's name. «Not played yet» would be false for someone whose species died out as Cells |
| `notebookOriginUnknownHelp` | It's noted when you reach Complex life with this origin. | Se anota al llegar a la Vida compleja con este origen. | 60 | added: under the flavor of an origin not noted; says why it is still blank |
| `notebookRivalUnknown` | Rival | Rival | 10 | also the line under a rival's name in the pane |
| `notebookRivalUnknownHelp` | Other species reach your world as the era goes on. | Otras especies llegan a tu mundo según avanza la era. | 60 | they come in the end even if your species doesn't grow, so it doesn't say «when it has grown» |
| `notebookCategoryClimate` | Climate | Clima | 11 | |
| `notebookCategoryFood` | Food | Alimento | 11 | |
| `notebookCategoryDisaster` | Disaster | Desastre | 11 | |
| `notebookCategoryRoute` | Route | Ruta | 11 | |
| `notebookCategoryDisease` | Disease | Enfermedad | 11 | |
| `notebookCategoryCosmic` | Sky | Cielo | 11 | a noun like the others, and a plainer word than «Cosmic» |
| `notebookEventUnknownHelp` | It's noted when it happens in an era of yours. | Se anota cuando ocurre en una de tus eras. | 60 | doesn't say it never happened: eras from before the notebook may have had it |
| `a11yNotebookEntry` | {name}{noted, select, true{} other{, not noted yet}}{isNew, select, true{, new entry} other{}} | {name}{noted, select, true{} other{, sin anotar}}{isNew, select, true{, entrada nueva} other{}} | | added: an origin, rival or event. Not met, `name` is what the page shows: «Rival, not noted yet», «Climate, not noted yet» |

### 18.5 First launch and recovered notebook

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `notebookEmptyTitle` | Nothing noted yet | Aún no hay nada anotado | 28 | |
| `notebookEmptyBody` | What your species does and meets is written here, era after era. Tap any mark to read about it. | Aquí se anota lo que tu especie logra y encuentra, era tras era. Toca cualquier marca para saber más. | 110 | |
| `notebookRecovered` | Your notebook couldn't be read. This is what was recovered. | No se ha podido leer tu cuaderno. Esto es lo que se ha recuperado. | 70 | its ✕ uses the existing «Close» label |

### 18.6 News during the era

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `newsNoted` | Noted: {name} | Anotado: {name} | 45 | `name` in semibold |
| `newsNotedMore` | Noted: {name} and {n} more | Anotado: {name} y {n} más | 45 | only `name` in semibold; `n` counts the others |

### 18.7 Summary

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `summaryNewHere` | Noted in this era | Anotado en esta era | 24 | heading |
| `summaryNewEntries` | {n, plural, one{1 new entry in your notebook} other{{n} new entries in your notebook}} | {n, plural, one{1 entrada nueva en tu cuaderno} other{{n} entradas nuevas en tu cuaderno}} | 36 | `n` int; the row is a button |
| `summaryOpenNotebook` | Open the notebook | Abrir el cuaderno | 30 | the same row when `n` is 0 |
| `summaryPartsTitle` | How the score adds up | De dónde sale la puntuación | 30 | heading |
| `summaryNudge` | To try: {name}. | Por anotar: {name}. | 32 | in semibold; then the description, then the progress if any, on its own line |
| `summaryTooShort` | Not in Best eras: you closed it before epoch {n}. | No entra en Mejores eras: la cerraste antes de la época {n}. | 70 | in place of the rank. `n` = `MIN_ERA_EPOCHS` + 1. Only an era the player closed can be too short |
| `summaryAgain` | {origin} again | Otra vez {origin} | 16 | |
| `a11ySummaryAgain` | {origin} again, {difficulty}, choose where life begins | Otra vez {origin}, {difficulty}, elige dónde empieza la vida | | starts with the words on the button, so voice control finds it |

- **The nudge's progress** shows only from 1: «0 of 4 origins» would count what is missing.
- **Screen reader:** the score is `summaryScore` and the number, joined by a comma. A new achievement is `a11yAchievement` (with `isNew` false: the heading already says it) and then its description. The nudge is one button that reads its three texts in order.

### 18.8 A saved era too short to rank

`titleSaveIncompatible` says «Its score is in Best eras». From RANK-1 on that is false when the saved era hadn't reached its fourth epoch. In that case:

| Key | EN | ES | Limit | Note |
|:--|:--|:--|:--|:--|
| `titleSaveIncompatibleShort` | Your saved era is from an older version and can't continue. You can start a new one. | Tu era guardada es de una versión anterior y no puede continuar. Puedes empezar una nueva. | 110 | added |

### 18.9 Decisions

- **«Noted», not «earned» or «unlocked».** The word belongs to the notebook, and the news, the status and the summary's heading share it.
- **«To try» / «Por anotar»** instead of «Still to do» / «Por hacer»: an invitation, not a chore. With the longest name, «Still to do» was also over its 32.
- **The stages as something to do** follow the summary's story («formed a society») and the World panel («hacia la Civilización»): in Spanish «llega a Sociedad» reads as a place name.
- **The first achievements say how, not only what.** «Reach Complex life» alone told a first-time player nothing. Only core values are named (Intelligence 3, two regions); the population isn't, because tuning can move it.
- **Region names without an article in the Spanish descriptions** («vive en Corona Pálida»), as every line of the game writes them. With articles, `embers_in_the_snow` doesn't fit in 90.
- **Names changed**, ids unchanged:

| Id | Was | Is | Why |
|:--|:--|:--|:--|
| `grown_together` | ES Dos en uno | ES Raíces unidas | A phrase of supermarket labels |
| `first_society` | EN Held Together | EN Life in Common | Stood beside «Grown Together» |
| `lighter_again` | ES Menos peso | ES Soltar lastre | Read as a diet |
| `first_civilization` | ES Memoria compartida | ES Memoria de todos | A term from computing |
| `carried_by_wind` | EN Carried by Wind | EN Carried by the Wind | Idiom |
| `set_in_stone` | ES Firme como la roca | ES Firme como una roca | Idiom |
| `still_here` | ES Aquí seguimos | ES Todavía aquí | The observer doesn't say «we» |
| `back_from_little` | Back From Little · De casi nada | The Long Way Back · El largo regreso | Half a population isn't «almost nothing» |
| `few_and_enough` | EN Few and Enough | EN Just Enough | Didn't read as English |
| `full_notebook` | The Full Notebook · El cuaderno entero | A Full Page · Una página llena | It fills the genes page, not the notebook |
| `twice_over` | Twice Over · Dos veces hostil | The Second Summit · La segunda cumbre | Says what it feels like, as its mark does |
