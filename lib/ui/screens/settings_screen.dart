// Settings (05 §5.16): language, pause for offers and warnings, automatic
// bonuses, vibration, sounds, reduce motion, the tutorial again, and the
// versions. Every change applies
// at once; there is no Save button.

import 'package:flutter/material.dart';

import '../../app/app_version.dart';
import '../../app/settings.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../play/how_to_play.dart';
import '../widgets/screen_header.dart';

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
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            ScreenHeader(title: l10n.settingsTitle),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(AppSpace.screenMargin, AppSpace.s, AppSpace.screenMargin, AppSpace.xl),
                children: [
                  _Label(l10n.settingsLanguage),
                  _Choices<LanguageSetting>(
                    value: s.language,
                    options: [
                      (LanguageSetting.system, l10n.settingsLanguageSystem),
                      // Each language in its own words.
                      (LanguageSetting.english, 'English'),
                      (LanguageSetting.spanish, 'Español'),
                    ],
                    onChanged: (v) => set((s) => s.copyWith(language: v)),
                  ),
                  const SizedBox(height: AppSpace.l),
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
                    onChanged: (v) => set((s) => s.copyWith(sound: v)),
                  ),
                  const SizedBox(height: AppSpace.l),
                  _Label(l10n.settingsReduceMotion),
                  _Choices<ReduceMotionSetting>(
                    value: s.reduceMotion,
                    options: [
                      (ReduceMotionSetting.system, l10n.settingsReduceMotionSystem),
                      (ReduceMotionSetting.on, l10n.settingsReduceMotionOn),
                      (ReduceMotionSetting.off, l10n.settingsReduceMotionOff),
                    ],
                    onChanged: (v) => set((s) => s.copyWith(reduceMotion: v)),
                  ),
                  const SizedBox(height: AppSpace.l),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HowToPlayScreen())),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        minimumSize: const Size(0, AppSize.touchTarget),
                        padding: EdgeInsets.zero,
                        textStyle: AppType.button,
                      ),
                      child: Text(l10n.howtoTitle),
                    ),
                  ),
                  // Off once the tutorial will show again anyway.
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton(
                      onPressed: s.tutorialSeen.isEmpty ? null : () => set((s) => s.copyWith(tutorialSeen: const {})),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.accent,
                        disabledForegroundColor: AppColors.textDisabled,
                        minimumSize: const Size(0, AppSize.touchTarget),
                        padding: EdgeInsets.zero,
                        textStyle: AppType.button,
                      ),
                      child: Text(l10n.settingsTutorialAgain),
                    ),
                  ),
                  const SizedBox(height: AppSpace.xl),
                  Text(
                    l10n.settingsAbout(appVersion, context.services.content.contentVersion),
                    style: AppType.caption.copyWith(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

final class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: AppSpace.s),
        child: Semantics(header: true, child: Text(text, style: AppType.headline)),
      );
}

/// One choice of a few, as chips that wrap (the selected one in accent).
final class _Choices<T> extends StatelessWidget {
  const _Choices({required this.value, required this.options, required this.onChanged});

  final T value;
  final List<(T, String)> options;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: AppSpace.s,
        runSpacing: AppSpace.s,
        children: [
          for (final (v, label) in options)
            Semantics(
              button: true,
              inMutuallyExclusiveGroup: true,
              selected: v == value,
              label: label,
              excludeSemantics: true,
              child: Material(
                color: v == value ? AppColors.accent : AppColors.surfaceRaised,
                borderRadius: BorderRadius.circular(AppRadius.chip),
                child: InkWell(
                  onTap: () => onChanged(v),
                  borderRadius: BorderRadius.circular(AppRadius.chip),
                  // As wide as its label, at least a touch target tall.
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: AppSize.touchTarget),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
                      child: Center(
                        widthFactor: 1,
                        heightFactor: 1,
                        child: Text(
                          label,
                          style: AppType.label.copyWith(color: v == value ? AppColors.onAccent : AppColors.textPrimary),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
}

final class _Toggle extends StatelessWidget {
  const _Toggle({required this.title, required this.value, required this.onChanged, this.help});

  final String title;
  final String? help;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: value,
        onChanged: onChanged,
        title: Text(title, style: AppType.body.copyWith(color: AppColors.textPrimary)),
        subtitle: help == null ? null : Text(help!, style: AppType.caption.copyWith(color: AppColors.textSecondary)),
      );
}
