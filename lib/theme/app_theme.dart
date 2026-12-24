// The one ThemeData (06 §9): dark only (UX-13), explicit tokens.

import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';

import 'tokens.dart';

/// Buttons take their style as it comes, not over the text theme: without a
/// family they would be in another letter than the rest.
TextStyle _ofButton(TextStyle style) =>
    style.copyWith(fontFamily: Typography.material2021(platform: defaultTargetPlatform).white.labelLarge!.fontFamily);

/// A text button that is the thing to do where it stands: larger than the
/// theme's, in the accent.
ButtonStyle accentTextButton({required EdgeInsetsGeometry padding, OutlinedBorder? shape}) => TextButton.styleFrom(
      foregroundColor: AppColors.accent,
      disabledForegroundColor: AppColors.textDisabled,
      textStyle: _ofButton(AppType.button),
      padding: padding,
      shape: shape,
    );

/// Buttons click as Android's own do only for a [screenReader]: otherwise the
/// game has its sounds.
ThemeData buildAppTheme({bool screenReader = false}) {
  const scheme = ColorScheme.dark(
    primary: AppColors.accent,
    onPrimary: AppColors.onAccent,
    surface: AppColors.surface,
    onSurface: AppColors.textPrimary,
    error: AppColors.danger,
    outline: AppColors.outline,
    surfaceContainerHigh: AppColors.surfaceRaised,
    secondary: AppColors.accent,
    onSecondary: AppColors.onAccent,
  );
  final text = TextTheme(
    displayLarge: AppType.display,
    titleLarge: AppType.title,
    titleMedium: AppType.headline,
    bodyLarge: AppType.body,
    bodyMedium: AppType.body,
    labelLarge: AppType.label,
    labelMedium: AppType.label,
    bodySmall: AppType.caption,
  ).apply(bodyColor: AppColors.textPrimary, displayColor: AppColors.textPrimary);
  final button = _ofButton(AppType.button);
  final buttonShape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card));
  return ThemeData(
    // The same sizes when it runs on a computer, for checking.
    visualDensity: VisualDensity.standard,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: AppColors.canvas,
    canvasColor: AppColors.canvas,
    textTheme: text,
    extensions: const [GameColors.standard],
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        enableFeedback: screenReader,
        backgroundColor: AppColors.accent,
        foregroundColor: AppColors.onAccent,
        disabledBackgroundColor: AppColors.surfaceRaised,
        disabledForegroundColor: AppColors.textDisabled,
        minimumSize: const Size.fromHeight(AppSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        textStyle: button,
        shape: buttonShape,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        enableFeedback: screenReader,
        foregroundColor: AppColors.textPrimary,
        side: const BorderSide(color: AppColors.outline),
        minimumSize: const Size.fromHeight(AppSize.buttonHeight),
        padding: const EdgeInsets.symmetric(horizontal: AppSpace.m, vertical: AppSpace.s),
        textStyle: button,
        shape: buttonShape,
      ),
    ),
    iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(enableFeedback: screenReader)),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        enableFeedback: screenReader,
        foregroundColor: AppColors.textPrimary,
        minimumSize: const Size(AppSize.touchTarget, AppSize.textButtonHeight),
        textStyle: _ofButton(AppType.label),
      ),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: AppColors.surface,
      barrierColor: AppColors.scrim,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppRadius.card)),
      titleTextStyle: AppType.title.copyWith(color: AppColors.textPrimary),
      contentTextStyle: AppType.body.copyWith(color: AppColors.textPrimary),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.onAccent : AppColors.textSecondary),
      trackColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? AppColors.accent : AppColors.surfaceRaised),
    ),
    dividerColor: AppColors.outline,
    splashFactory: InkSparkle.splashFactory,
  );
}
