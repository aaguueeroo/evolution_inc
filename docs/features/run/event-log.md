---
type: feature
project: Evolution Inc
tags: [feature, project/evolution-inc]
status: in-progress
milestone: M2
depends: ["[[hud-and-speed]]"]
updated: 2026-12-05
---

# Event log

## Behavior

What happened, and where, for players who look away.

- **Log sheet** (full height) from the dock: the run's significant SimEvents (`RunState.log`, bounded by `LOG_SIZE`, saved with the run), newest first, grouped by epoch, each line in the banner wording with the region named (OI-33) and an icon; population changes carry their main causes.
- Tapping a line about a region selects it and opens its Region sheet.
- Log badge: entries not seen since the Log was last opened («9+» cap).

## Copy

`docs/design/07-ui-copy.md` §10 (banner wording reused for log lines), §5 (Log badge label).

## Design

`docs/design/05-ux-ui-spec.md` §3 (navigation), §5.4 (dock badge), §5.10 (wording); components `AppSheet`, `AppBanner` styles for lines (`docs/design/06-design-system.md` §8).

## Screens

Added by QA when the feature passes (`event-log-screens/`).

## How to test

1. After a resume, the log shows the same entries as before quitting.
2. Every regional line names its region.
3. Design checks: 375 pt and 440 pt phones; 200% system text (sheets and lists) and 130% cap (HUD, map); reduce motion; color-blind simulation; Spanish; VoiceOver and TalkBack labels (UX/UI spec §8, §10).

---

## Context for agents

- The log reuses the banner texts of the UI copy, so wording stays the same in both places.
