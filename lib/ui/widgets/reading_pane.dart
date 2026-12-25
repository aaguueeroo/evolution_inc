// The pane beside a page (08 §6.6, §6.15): what is selected there, to read.

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart' show FocusSemanticEvent;

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../sounds.dart';
import 'cross_fade.dart';
import 'first_line_icon.dart';
import 'game_frame.dart';

/// The pane's place, at the right, through the inset. Its [pane] cross-fades
/// when it changes: give each one a key.
final class ReadingPaneSlot extends StatelessWidget {
  const ReadingPaneSlot({super.key, required this.pane});

  final Widget pane;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: GameFrame.of(context).genePaneTotal,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(left: BorderSide(color: AppColors.outline)),
          ),
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            transitionBuilder: crossFade,
            layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: pane,
          ),
        ),
      );
}

/// A pane that scrolls over what stays [pinned] at its bottom.
final class ReadingPane extends StatelessWidget {
  const ReadingPane({
    super.key,
    required this.title,
    this.titleStyle = AppType.title,
    this.takeFocus = false,
    this.onClose,
    this.mark,
    this.sign,
    this.status,
    required this.children,
    this.pinned,
  });

  final String title;
  final TextStyle titleStyle;

  /// The screen reader goes to the title when the pane appears.
  final bool takeFocus;
  final VoidCallback? onClose;

  /// Left of the title.
  final Widget? mark;

  /// Before the title, on its first line.
  final Widget? sign;

  /// Under the title.
  final Widget? status;
  final List<Widget> children;
  final Widget? pinned;

  static const _afterSign = 10.0;

  /// Clear of the inset at the right and the bottom.
  static EdgeInsets paddingOf(BuildContext context) {
    final f = GameFrame.of(context);
    return EdgeInsets.fromLTRB(AppSpace.panel, AppSpace.s, AppSpace.panel + f.inset, math.max(AppSpace.s, f.bottom));
  }

  @override
  Widget build(BuildContext context) {
    final padding = paddingOf(context);
    final name = _Title(title, style: titleStyle, takeFocus: takeFocus);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: SingleChildScrollView(
            padding: padding.copyWith(bottom: pinned == null ? padding.bottom + AppSpace.s : AppSpace.s),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    if (mark case final mark?) ...[mark, const SizedBox(width: AppSpace.m)],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (sign case final sign?)
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                OnFirstLine(style: titleStyle, child: sign),
                                const SizedBox(width: _afterSign),
                                Expanded(child: name),
                              ],
                            )
                          else
                            name,
                          ?status,
                        ],
                      ),
                    ),
                    if (onClose != null)
                      IconButton(
                        tooltip: context.l10n.a11yClose,
                        onPressed: context.withSound(onClose, SoundCue.close),
                        constraints: const BoxConstraints.tightFor(width: AppSize.touchTarget, height: AppSize.touchTarget),
                        icon: const GameIconView(GameIcon.close, color: AppColors.textPrimary),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpace.xs),
                ...children,
              ],
            ),
          ),
        ),
        if (pinned != null)
          DecoratedBox(
            decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
            child: Padding(padding: padding, child: pinned),
          ),
      ],
    );
  }
}

/// A heading inside a pane.
final class PaneHeading extends StatelessWidget {
  const PaneHeading(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: AppSpace.s, bottom: 2),
        child: Semantics(
          header: true,
          child: Text(text, style: AppType.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        ),
      );
}

final class _Title extends StatefulWidget {
  const _Title(this.text, {required this.style, required this.takeFocus});

  final String text;
  final TextStyle style;
  final bool takeFocus;

  @override
  State<_Title> createState() => _TitleState();
}

final class _TitleState extends State<_Title> {
  @override
  void initState() {
    super.initState();
    if (!widget.takeFocus) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.findRenderObject()?.sendSemanticsEvent(const FocusSemanticEvent());
    });
  }

  @override
  Widget build(BuildContext context) =>
      Semantics(header: true, container: true, child: Text(widget.text, style: widget.style));
}
