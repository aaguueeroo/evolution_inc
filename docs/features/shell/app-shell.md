---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: shipped
milestone: M2
depends: ["[[sim-core]]"]
updated: 2026-12-22
---

# App shell, theme and Title

## Behavior

The app's frame: it starts, looks like Evolution Inc., speaks English or Spanish, and opens on the Title screen.

- **Landscape only, both ways** (CR-06), on phones from 667×375 to 932×430; tablets work. Nothing sits under the notch or the home indicator, and turning the phone round moves nothing.
- **Composition** (docs/design/02-architecture.md §13): `AppScope` (an `InheritedWidget`) wires the `GameController`, repositories (save, leaderboard, settings), `SeedSource`, `Clock`, `TickSource` and the content catalog once.
- **Theme:** dark only (OI-40), from the tokens in `docs/design/06-design-system.md` (`AppColors`, `AppType`, `AppSpace`, `AppRadius`, `AppMotion`, `ThemeExtension<GameColors>`); Space Grotesk bundled (SIL OFL) for display and numbers.
- **Languages:** ARB files `app_en.arb` and `app_es.arb` with the keys of `docs/design/07-ui-copy.md`; content texts through `LocalizedText`; the language follows the phone unless Settings says otherwise.
- **Content errors:** in debug builds, content that fails to parse or validate shows the errors on a plain screen instead of the Title.
- **Navigation** (`docs/design/05-ux-ui-spec.md` §3): Title → Origin pick → Start placement → Game → Run summary; panels and cards over the game; back closes what is on top, and on the map opens the menu.
- **Title** (`docs/design/05-ux-ui-spec.md` §5.1): wordmark, tagline, New era, and three tiles: Notebook ([[achievements]]), Best eras, Settings (layout: `docs/design/08-landscape-ux.md` §6.1); the Continue card and save states come with [[save-and-resume]].

## Copy

`docs/design/07-ui-copy.md` §2 (Title) and §15 (common screen reader labels).

## Design

`docs/design/08-landscape-ux.md` §2, §6.1, §7; navigation in `docs/design/05-ux-ui-spec.md` §2, §3; tokens and components in `docs/design/06-design-system.md` §1–§9 and `08-landscape-ux.md` §8. After a cold start Title fades in from the launch screen: [[app-icon-and-splash]].

## Screens

| Title, iOS, Spanish phone | Title, Android, English phone |
|---|---|
| ![](app-shell-screens/title-ios-es.png) | ![](app-shell-screens/title-android-en.png) |

## How to test

1. The app starts on Title in under 3 s on a mid-range phone (E9).
2. Turning the phone upside down in landscape keeps the game upright; portrait never shows.
3. Switching the phone between English and Spanish switches every interface text.
4. No hard-coded color, size or duration in `lib/ui` (code review against `docs/design/06-design-system.md`).
5. Design checks: 667×375 and 932×430, both landscape directions; text at 130% (strip and map) and 200% (panels and cards); reduce motion; color-blind simulation; English and Spanish; VoiceOver and TalkBack order (08 §7, §12).

---

## Context for agents

- Dark only is a founder decision (G3); a light theme needs her yes.
- Space Grotesk's license file ships with the font in `assets/fonts/`.
- Landscape both ways is set in three places that must agree: `lib/main.dart`, `AndroidManifest.xml` (`sensorLandscape`) and `Info.plist` (both orientation keys; `UIRequiresFullScreen`, or an iPad ignores the lock).
- Screens not yet designed for landscape sit in `CenteredPage`, a centered column; each gets its own layout in a later run.
- The Title's map is `WorldBackdrop` (`lib/game`, injected as `AppServices.backdropBuilder`): the game's own drawing with a map controller and a world of its own, never the saved era's. It drifts as a finished picture; the map isn't drawn again.
- New era is disabled until the save slot is read (`runs.saved` is null before), or it could replace an era without asking. The rest of the Title works from the first frame.
- `Routes.notebook` is null until the notebook exists; the Title's tile appears when it isn't.
