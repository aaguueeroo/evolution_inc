---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: needs-review
depends: ["[[app-shell]]"]
updated: 2026-12-24
---

# App icon and launch screen

## Behavior

How the game looks before it runs: on the home screen and while it starts.

- **Icon:** the game's own mark on iOS and Android, at every size the systems ask for. Android shows it as an adaptive icon (any mask the launcher uses) and as a themed, one-color icon where the player turned those on.
- **Launch screen:** the dark canvas with the mark in the middle, in landscape, on iOS and on Android (the Android 12+ splash included). No text, so it needs no language.
- **Hand-over:** on a cold start the mark fades into Title; the Title's buttons work from the first frame. With reduce motion the Title simply replaces it. The start never flashes white or black, and no band shows beside the notch.
- Coming back from the background shows the game as it was, never the launch screen.

## Design

![The icon at every size, on light and dark home screens, and the launch screen](../../design/brand/preview.png)

### The mark

**Purpose:** find the game on a full home screen at a glance, and know it's the same game when it opens.

A circle of life between two lands: a cold land top left, a scorching one bottom right, and the player's circle joining them. It is the map seen up close, with the map's own rules: lands are rounded rectangles, temperature is color plus texture, the player is a teal circle with a `canvas` halo.

| Part | Token | Hex |
|---|---|---|
| Background and the circle's halo | `canvas` | #0E1020 |
| Life | `accent` | #3DDBB7 |
| Cold land | `tempCold` | #5EA6F0 |
| Its frost hatching | `tempCold` at 82% over `canvas` | #508BCB |
| Scorching land | `tempScorching` | #F07A3E |
| Its heat ripples | `tempScorching` at 82% over `canvas` | #C76739 |

- The lands use the temperature colors at full strength, not at the map's 40% fill: at 29 pt the fill is too dark to read. Contrast on `canvas`: 10.8, 7.4 and 6.8 to 1.
- The textures are quiet on purpose: they show on large icons and melt into the land at 29 pt, where the three shapes are enough.
- No text, no gradient, no shadow, no outline, no other colors. Never redraw, recolor, rotate or crop the mark: export it from its master.

### Masters

In `docs/design/brand/`. `python3 tool/brand/render.py` rebuilds every image below from them: change a master, never a PNG.

| Master | Canvas | Holds |
|---|---|---|
| `icon.svg` | 1024 × 1024, opaque | The mark on `canvas`, 80% of the width. Square: no rounded corners |
| `icon-foreground.svg` | 1080 = 108 dp, transparent | The mark, inside the 66 dp safe circle |
| `icon-background.svg` | 1080 = 108 dp | Flat `canvas` (install it as a color) |
| `icon-monochrome.svg` | 1080 = 108 dp, transparent | One-color silhouette; the halo is a real hole |
| `launch-mark.svg` | 512 = 128 pt, transparent | The mark alone, edge to edge |
| `preview.png` | | The preview above |

### App icon, iOS

Every file is `icon.svg` rendered at the size below: PNG, sRGB, **no alpha channel**, square. They replace the files with the same name in `ios/Runner/Assets.xcassets/AppIcon.appiconset/`; `Contents.json` doesn't change.

| File | Pixels |
|---|---|
| `Icon-App-20x20@1x` · `@2x` · `@3x` | 20 · 40 · 60 |
| `Icon-App-29x29@1x` · `@2x` · `@3x` | 29 · 58 · 87 |
| `Icon-App-40x40@1x` · `@2x` · `@3x` | 40 · 80 · 120 |
| `Icon-App-60x60@2x` · `@3x` | 120 · 180 |
| `Icon-App-76x76@1x` · `@2x` | 76 · 152 |
| `Icon-App-83.5x83.5@2x` | 167 |
| `Icon-App-1024x1024@1x` | 1024 |

The icon is already dark, so it has no separate dark or tinted version.

### App icon, Android

In `android/app/src/main/res/`. Pixels are for mdpi · hdpi · xhdpi · xxhdpi · xxxhdpi.

| File | From | Size |
|---|---|---|
| `values/colors.xml`: color `canvas` | | `#0E1020` |
| `mipmap-<density>/ic_launcher_foreground.png` | `icon-foreground.svg` | 108 dp: 108 · 162 · 216 · 324 · 432 |
| `mipmap-<density>/ic_launcher_monochrome.png` | `icon-monochrome.svg` | 108 dp, same pixels |
| `mipmap-anydpi-v26/ic_launcher.xml` | | `<adaptive-icon>`: `background` `@color/canvas`, `foreground` and `monochrome` the two files above |
| `mipmap-<density>/ic_launcher.png` (replaces; Android 7) | `icon.svg`, corners rounded at 22% of the side, transparent outside | 48 dp: 48 · 72 · 96 · 144 · 192 |

The mark reaches 32 dp from the center, inside the 33 dp safe radius, so no launcher shape cuts it. No inset: the master already has the margin. `android:icon="@mipmap/ic_launcher"` stays; no `roundIcon`.

**Store:** Google Play's 512 × 512 icon is `icon.svg` at 512, square; the App Store uses the 1024 file.

### Launch screen

**Purpose:** the game is opening; nothing to read, nothing to do.

```
[Whole screen, edge to edge: canvas #0E1020]
[Launch mark, 128 × 128 pt, centered on the screen (not on the safe area)]
```

One layout for every phone, both landscape directions, light and dark system themes. No text, so nothing to translate; no spinner. On the smallest phone (667 × 375) the mark takes a third of the height.

**iOS**

- `ios/Runner/Assets.xcassets/LaunchImage.imageset/`: `LaunchImage.png`, `@2x`, `@3x` from `launch-mark.svg` at 128, 256, 384 px, transparent.
- `ios/Runner/Base.lproj/LaunchScreen.storyboard`: background from white to `canvas`, sRGB red 0.0549, green 0.0627, blue 0.1255, alpha 1. The image view keeps `contentMode="center"` and its two centering constraints to the view. `<image name="LaunchImage">` becomes 128 × 128.

**Android 7 to 11**

- `drawable-<density>/launch_mark.png` from `launch-mark.svg`, 128 dp: 128 · 192 · 256 · 384 · 512.
- `drawable/launch_background.xml`: a `layer-list` with `@color/canvas`, and over it a `<bitmap android:gravity="center" android:src="@drawable/launch_mark" />`. Delete `drawable-v21/launch_background.xml`: it would win over this one.
- `values/styles.xml`: `LaunchTheme` and `NormalTheme`, both on `Theme.Black.NoTitleBar`. `LaunchTheme` shows `@drawable/launch_background`; `NormalTheme`'s window background is `@color/canvas`. In both, `statusBarColor` and `navigationBarColor` are `@color/canvas`, and `windowLayoutInDisplayCutoutMode` is `shortEdges` (Android 9 and later): without it a black band shows beside the notch in landscape.
- Delete `values-night/styles.xml`: the game has one theme, and a night style would win over `values-v31`.

**Android 12 and later**

- `drawable-<density>/splash_icon.png`: `launch-mark.svg` at 128 dp, centered on a transparent 288 dp square (80 dp of margin on each side): 288 · 432 · 576 · 864 · 1152. The mark stays inside the 192 dp circle the system shows.
- `values-v31/styles.xml`: `LaunchTheme` as above plus `windowSplashScreenBackground` `@color/canvas` and `windowSplashScreenAnimatedIcon` `@drawable/splash_icon`. No icon background color, no branding image, no animation.

### From the launch screen to Title

The Title's background is the same `canvas`, so only the mark changes. So that it doesn't blink out where the wordmark appears, the first Title after a cold start opens with the launch mark still drawn at the same place and size, then cross-fades to the Title.

- **Asset:** `assets/brand/launch_mark.png` with `2.0x/` and `3.0x/`, the same pixels as iOS (128, 256, 384), 128 × 128 logical, centered on the whole screen.
- **Motion:** the mark fades out while the Title's content (drift, wordmark, tagline, buttons) fades in, together, `motionSlow` (400 ms, easeInOut). It starts on the first frame: it never holds the player. With reduce motion there is no mark and no fade: the Title is simply there.
- **Interactions:** the buttons work from the first frame; the mark ignores touches.
- **Only once:** coming back to Title from another screen, or the app from the background, shows no mark.
- **Accessibility:** the mark is decorative and hidden from screen readers.
- **Content error screen** (debug builds): no mark, no fade.

## Screens

To be added by QA.

## How to test

1. Install on iOS and on Android: the home screen, the app library or drawer, Settings and the recent-apps view show the mark, never Flutter's logo.
2. Android: the icon keeps the whole mark inside round, squircle and rounded-square masks; with themed icons on, it shows the one-color version.
3. Cold start in landscape, both ways: dark canvas with the centered mark, then Title, with no white or black flash and no band beside the notch.
4. During the hand-over a tap on New era already works.
5. Reduce motion: no cross-fade.
6. Send the game to the background mid-run and come back: no launch screen.
7. An automated check that every icon file the Design section lists exists at its exact pixel size.

---

## Context for agents

- **Colors are copied into the platform files** (`colors.xml`, the storyboard) because they show before Flutter runs. If `canvas` changes in `lib/theme/tokens.dart`, change them too or the start flashes again.
- **Why the lands are cold and scorching:** the game's question is whether life can hold both. Blue against orange also stays apart for color-blind players, and the textures repeat the difference.
- **The mark is never cropped to fill the icon.** A close-up with the lands bleeding off the edges was tried: in a round mask it turns into colored quarters around a circle, like a car badge, and on a dark home screen it breaks apart.
- **No triangle in the mark:** triangles are rivals; the icon is about the player's life.
- iOS and Android keep old launch screens and icons in a cache: delete the app before checking a change.
- **The cross-fade is `LaunchHandover`,** around the app's first screen in `lib/ui/app.dart`, so Title knows nothing about it. `main.dart` decodes the mark before the first frame (`loadLaunchMark`); otherwise it would blink out while the image loads.
- The launch screen follows the orientation allowed in `Info.plist` and the Android manifest.
