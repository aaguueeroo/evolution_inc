---
type: form
project: Evolution Inc
document: D7.3 playtest form (phase 7)
status: ready
owner: team lead
date: 2026-12-07
inputs:
  - docs/GAME_PLAN.md §4.3 (E1, E2, E4, E8), phase 7
  - docs/design/04c-balance-report-v2.md §5 (questions only people can answer)
---

# Playtest form

One form per tester per run. A run is one era from «New era» to the summary, at any speed. Testers play on their own phone or a simulator, in the language they prefer, with nobody explaining the game. Rounds of 3–5 testers; 2–3 rounds in phase 7.

The person running the test fills in part A while watching (or from the tester's screen recording); the tester fills in part B right after the run.

## A. Observer (timings and facts)

| # | Question | Answer |
|---|---|---|
| A1 | Seconds from tapping «New era» to the first gene bought (E1: ≤ 60 s) | |
| A2 | Minutes the era took at the speeds the tester used, pauses included (E2: 20–30 min at 1×) | |
| A3 | Highest stage reached: Cells · Complex life · Society · Civilization (E4: ≥ 70% of first runs reach Complex life) | |
| A4 | How it ended: era end · extinct · ended by the tester · Civilization and kept going | |
| A5 | Origin and build: which genes did they buy most (Survival, Body, Mind)? Did they buy Mobility on flat ground? | |
| A6 | Moments the tester looked stuck or confused (screen, what they tried) | |
| A7 | Did they open «Why?», the Log or the Society sheet without being told? | |

## B. Tester (in their words)

| # | Question (EN) | Pregunta (ES) | Answer |
|---|---|---|---|
| B1 | How did your era end, and why? | ¿Cómo terminó tu era y por qué? | |
| B2 | How fun was it, 1–5? What was the best moment? | ¿Cuánto te divertiste, del 1 al 5? ¿Cuál fue el mejor momento? | |
| B3 | Was anything unclear? What did you not understand? | ¿Hubo algo poco claro? ¿Qué no entendiste? | |
| B4 | Pacing: were there stretches where nothing happened, or where too much happened at once? | Ritmo: ¿hubo ratos en los que no pasaba nada, o en los que pasaba demasiado a la vez? | |
| B5 | Did your choices matter? Name one that changed how the era went. | ¿Importaron tus decisiones? Di una que cambiara cómo fue la era. | |
| B6 | Was reaching Civilization too easy, about right, or too hard? | ¿Llegar a la Civilización fue demasiado fácil, adecuado o demasiado difícil? | |
| B7 | Did you ever feel your species was in danger of dying out? | ¿Sentiste alguna vez que tu especie podía extinguirse? | |
| B8 | Would you play another era? With which origin? | ¿Jugarías otra era? ¿Con qué origen? | |

## How the answers are used

- **E1, E2, E4** from A1–A3 across testers.
- **E8, people half:** B1 is «explained» when it names a real cause the game showed (a region lost to hunger, the Long Winter, a rival). Target: 4 of 5 testers.
- **OI-38 difficulty** from A3 and B6: if testers who play attentively reach Civilization in nearly every era and say «too easy», raise `K_CIV` or `C_MIN` (`04c` §5).
- **OI-39 danger** from B7 and A4: if nobody ever feels at risk, try the levers in `04-balance-report.md` §5.3.
- **The wide trap** from A5: if testers buy Mobility on flat ground despite the preview and fall behind, the gene sheet needs to say so louder.
