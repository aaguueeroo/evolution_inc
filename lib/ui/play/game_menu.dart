// The menu (05 §5.13, 08 §6.9): two columns over the paused game. Resume,
// How to play, Settings and Save and quit at the right; «End this era» (asks
// first) at the left, far from them.

import 'package:flutter/material.dart';

import '../../sim/sim.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../routes.dart';
import '../widgets/buttons.dart';
import '../widgets/confirm_card.dart';
import '../widgets/game_frame.dart';
import '../widgets/pointing_card.dart';

enum MenuChoice { resume, endRun, saveQuit }

/// How to play and Settings open over the menu, so their back returns to it.
/// Null when it was closed without choosing. Whoever opens it gives it the
/// sounds of opening and closing, Resume's too.
Future<MenuChoice?> showGameMenu(BuildContext context, Snapshot snapshot) => showGameCard<MenuChoice>(
      context,
      scrim: true,
      dismissible: true,
      builder: (context) => _GameMenu(snapshot: snapshot),
    );

final class _GameMenu extends StatelessWidget {
  const _GameMenu({required this.snapshot});

  final Snapshot snapshot;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final frame = GameFrame.of(context);
    final names = Names(context);
    final origin = context.services.controller.origin;
    final epoch = '${(snapshot.epoch + 1).clamp(1, snapshot.epochsPerEra)}';
    void pick(MenuChoice c) => Navigator.of(context).pop(c);
    final secondary = AppType.label.copyWith(color: AppColors.textSecondary);
    final buttons = [
      PrimaryButton(label: l10n.pauseResume, sound: null, onPressed: () => pick(MenuChoice.resume)),
      SecondaryButton(label: l10n.pauseHowToPlay, onPressed: () => Routes.howToPlay(context)),
      SecondaryButton(label: l10n.pauseSettings, onPressed: () => Routes.settings(context)),
      SecondaryButton(label: l10n.pauseSaveQuit, onPressed: () => pick(MenuChoice.saveQuit)),
    ];
    return Padding(
      padding: EdgeInsets.fromLTRB(frame.side, frame.padding.top + AppSpace.s, frame.side, frame.bottom + AppSpace.s),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: frame.wide ? AppSize.menuWidthWide : AppSize.menuWidth),
          child: Semantics(
            scopesRoute: true,
            namesRoute: true,
            explicitChildNodes: true,
            label: l10n.pauseTitle,
            child: Material(
              color: AppColors.surface,
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.card),
                side: const BorderSide(color: AppColors.outline),
              ),
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(AppSpace.l),
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 4,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Semantics(header: true, child: Text(l10n.pauseTitle, style: AppType.title)),
                            const SizedBox(height: AppSpace.s),
                            for (final line in [
                              if (origin != null) l10n.pauseEra(names.origin(origin), names.formats.difficulty(snapshot.difficulty)),
                              l10n.pauseEpoch(epoch, '${snapshot.epochsPerEra}', names.formats.stage(snapshot.stage)),
                            ])
                              Text(line, style: secondary, semanticsLabel: spoken(line)),
                            const SizedBox(height: AppSpace.m),
                            const Spacer(),
                            AppTextButton(label: l10n.pauseEndRun, destructive: true, onPressed: () => pick(MenuChoice.endRun)),
                          ],
                        ),
                      ),
                      const SizedBox(width: AppSpace.l),
                      Expanded(
                        flex: 5,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            for (var i = 0; i < buttons.length; i++) ...[
                              if (i > 0) const SizedBox(height: AppSpace.s),
                              buttons[i],
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// dialog.endRun: true when the player confirms.
Future<bool> confirmEndRun(BuildContext context) async {
  final l10n = context.l10n;
  final yes = await showConfirmCard(
    context,
    title: l10n.dialogEndRunTitle,
    body: l10n.dialogEndRunBody,
    keep: l10n.dialogEndRunCancel,
    confirm: l10n.dialogEndRunConfirm,
    confirmSound: null,
  );
  return yes ?? false;
}

/// «Save and quit» couldn't save. True: quit anyway; false: try again; null:
/// back to the game.
Future<bool?> confirmQuitUnsaved(BuildContext context) {
  final l10n = context.l10n;
  return showConfirmCard(
    context,
    title: l10n.saveFailedTitle,
    body: l10n.saveFailedBody,
    keep: l10n.saveFailedRetry,
    confirm: l10n.saveFailedQuit,
  );
}
