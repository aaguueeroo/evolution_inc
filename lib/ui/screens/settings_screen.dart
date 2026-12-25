// Settings (05 §5.16, 08 §6.12): one centered column of rows, the name and its
// help at the left, the control at the right. Every change applies at once;
// there is no Save button.

import 'package:flutter/material.dart';

import '../../app/app_version.dart';
import '../../app/settings.dart';
import '../../theme/app_theme.dart';
import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../routes.dart';
import '../sounds.dart';
import '../widgets/game_frame.dart';
import '../widgets/page_strip.dart';
import '../widgets/segment_tabs.dart';

final class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.services.settings;
    return ValueListenableBuilder<AppSettings>(
      valueListenable: controller,
      builder: (context, s, _) => _build(context, s, controller.update),
    );
  }

  Widget _build(BuildContext context, AppSettings s, Future<void> Function(AppSettings Function(AppSettings)) set) {
    final l10n = context.l10n;
    final frame = GameFrame.of(context);
    final rows = [
      _Choice<LanguageSetting>(
        title: l10n.settingsLanguage,
        value: s.language,
        options: [
          SegmentTab(LanguageSetting.system, l10n.settingsLanguageSystem),
          // Each language in its own words.
          const SegmentTab(LanguageSetting.english, 'English'),
          const SegmentTab(LanguageSetting.spanish, 'Español'),
        ],
        onChanged: (v) => set((s) => s.copyWith(language: v)),
      ),
      _Toggle(
        title: l10n.settingsPauseForDecisions,
        help: l10n.settingsPauseForDecisionsHelp,
        value: s.pauseForDecisions,
        onChanged: (v) => set((s) => s.copyWith(pauseForDecisions: v)),
      ),
      _Toggle(
        title: l10n.settingsAutoCollect,
        help: l10n.settingsAutoCollectHelp,
        value: s.collectPickups,
        onChanged: (v) => set((s) => s.copyWith(collectPickups: v)),
      ),
      _Toggle(
        title: l10n.settingsHaptics,
        value: s.haptics,
        onChanged: (v) => set((s) => s.copyWith(haptics: v)),
      ),
      _Toggle(
        title: l10n.settingsSound,
        help: l10n.settingsSoundHelp,
        value: s.sound,
        touch: null, // turning it on taps by itself, as proof
        onChanged: (v) => set((s) => s.copyWith(sound: v)),
      ),
      _Choice<ReduceMotionSetting>(
        title: l10n.settingsReduceMotion,
        value: s.reduceMotion,
        options: [
          SegmentTab(ReduceMotionSetting.system, l10n.settingsReduceMotionSystem),
          SegmentTab(ReduceMotionSetting.on, l10n.settingsReduceMotionOn),
          SegmentTab(ReduceMotionSetting.off, l10n.settingsReduceMotionOff),
        ],
        onChanged: (v) => set((s) => s.copyWith(reduceMotion: v)),
      ),
      _Action(title: l10n.howtoTitle, leadsOn: true, onTap: () => Routes.howToPlay(context)),
      // Off once the tutorial will show again anyway.
      _Action(
        title: l10n.settingsTutorialAgain,
        note: s.tutorialAgain ? l10n.settingsTutorialNext : null,
        onTap: s.tutorialSeen.isEmpty || s.tutorialAgain ? null : () => set((s) => s.copyWith(tutorialAgain: true)),
      ),
    ];
    return Scaffold(
      body: Column(
        children: [
          PageStrip(title: l10n.settingsTitle),
          Expanded(
            child: ListView(
              padding: EdgeInsets.fromLTRB(frame.pageMargin, AppSpace.xs, frame.pageMargin, AppSpace.l + frame.bottom),
              children: [
                for (final row in rows)
                  _column(
                    DecoratedBox(
                      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.eraTrack))),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: AppSize.settingsRowHeight),
                        child: row,
                      ),
                    ),
                  ),
                _column(
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpace.l),
                    child: Text(
                      l10n.settingsAbout(appVersion, context.services.content.contentVersion),
                      style: AppType.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  static Widget _column(Widget child) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: AppSize.settingsWidth),
          child: SizedBox(width: double.infinity, child: child),
        ),
      );
}

final _name = AppType.body.copyWith(color: AppColors.textPrimary);

/// One choice of a few, all in sight.
final class _Choice<T> extends StatelessWidget {
  const _Choice({required this.title, required this.value, required this.options, required this.onChanged});

  final String title;
  final T value;
  final List<SegmentTab<T>> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    // With large text the options need the whole width, under the name.
    final under = MediaQuery.textScalerOf(context).scale(1) > AppSize.maxTextScaleHud;
    final name = Semantics(header: true, child: Text(title, style: _name));
    final control = SegmentTabs<T>(tabs: options, selected: value, onTab: onChanged, padding: under ? null : AppSpace.m);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpace.xs),
      child: under
          ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [name, const SizedBox(height: AppSpace.xs), control])
          : Row(children: [Expanded(child: name), const SizedBox(width: AppSpace.l), control]),
    );
  }
}

final class _Toggle extends StatelessWidget {
  const _Toggle({required this.title, required this.value, required this.onChanged, this.help, this.touch = SoundCue.tap});

  final String title;
  final String? help;

  /// Null: what it does sounds by itself.
  final SoundCue? touch;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: value,
        enableFeedback: context.readerOn,
        onChanged: (v) => context.withSound(() => onChanged(v), touch)!(),
        // Read as one: the name, the help, and the system's on or off.
        title: Text(title, semanticsLabel: help == null ? null : '$title, $help', style: _name),
        subtitle: help == null
            ? null
            : ExcludeSemantics(child: Text(help!, style: AppType.label.copyWith(color: AppColors.textSecondary))),
      );
}

/// Something to do; it [leadsOn] to another screen.
final class _Action extends StatelessWidget {
  const _Action({required this.title, required this.onTap, this.note, this.leadsOn = false});

  final String title;

  /// Under it, what the tap did.
  final String? note;
  final VoidCallback? onTap;
  final bool leadsOn;

  @override
  Widget build(BuildContext context) => TextButton(
        onPressed: context.withSound(onTap),
        style: accentTextButton(padding: EdgeInsets.zero, shape: const RoundedRectangleBorder()),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title),
                  if (note case final note?) Text(note, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
                ],
              ),
            ),
            if (leadsOn) const GameIconView(GameIcon.chevron, color: AppColors.textSecondary, size: 20),
          ],
        ),
      );
}
