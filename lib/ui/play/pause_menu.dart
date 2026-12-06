// Pause menu (05 §5.13): Resume, How to play, Settings, End this era (asks
// first), Save and quit.

import 'package:flutter/material.dart';

import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../widgets/app_sheet.dart';
import '../widgets/buttons.dart';

enum PauseChoice { resume, howToPlay, settings, endRun, saveQuit }

Future<PauseChoice?> showPauseMenu(BuildContext context) => showAppSheet<PauseChoice>(
      context,
      builder: (context, scroll) {
        final l10n = context.l10n;
        void pick(PauseChoice c) => Navigator.of(context).pop(c);
        return ListView(
          controller: scroll,
          children: [
            SheetHeader(title: l10n.pauseTitle),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: AppSpace.screenMargin),
              child: Column(
                children: [
                  PrimaryButton(label: l10n.pauseResume, onPressed: () => pick(PauseChoice.resume)),
                  const SizedBox(height: AppSpace.s),
                  SecondaryButton(label: l10n.pauseHowToPlay, onPressed: () => pick(PauseChoice.howToPlay)),
                  const SizedBox(height: AppSpace.s),
                  SecondaryButton(label: l10n.pauseSettings, onPressed: () => pick(PauseChoice.settings)),
                  const SizedBox(height: AppSpace.s),
                  SecondaryButton(label: l10n.pauseSaveQuit, onPressed: () => pick(PauseChoice.saveQuit)),
                  const SizedBox(height: AppSpace.m),
                  AppTextButton(label: l10n.pauseEndRun, destructive: true, onPressed: () => pick(PauseChoice.endRun)),
                ],
              ),
            ),
          ],
        );
      },
    );

/// dialog.endRun: true when the player confirms.
Future<bool> confirmEndRun(BuildContext context) async {
  final l10n = context.l10n;
  final yes = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(l10n.dialogEndRunTitle),
      content: Text(l10n.dialogEndRunBody),
      actionsOverflowDirection: VerticalDirection.down,
      actionsOverflowButtonSpacing: AppSpace.s,
      actions: [
        AppTextButton(label: l10n.dialogEndRunConfirm, destructive: true, onPressed: () => Navigator.of(context).pop(true)),
        AppTextButton(label: l10n.dialogEndRunCancel, onPressed: () => Navigator.of(context).pop(false)),
      ],
    ),
  );
  return yes ?? false;
}
