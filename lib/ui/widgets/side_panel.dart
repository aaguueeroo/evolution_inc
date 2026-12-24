// SidePanel (08 §2, §6.5): a panel beside the map, always at the right, one
// at a time. It isn't modal: the map, the strip and Genes keep working.

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import 'cross_fade.dart';
import 'game_frame.dart';

/// The place of the side panel: slides its [panel] in and out (fades with
/// reduce motion) and cross-fades when it changes. Give each panel a key.
final class SidePanelSlot extends StatefulWidget {
  const SidePanelSlot({super.key, required this.panel});

  /// Null: no panel open.
  final Widget? panel;

  @override
  State<SidePanelSlot> createState() => _SidePanelSlotState();
}

final class _SidePanelSlotState extends State<SidePanelSlot> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this)
    ..addStatusListener((s) {
      if (s == AnimationStatus.dismissed) setState(() => _shown = null);
    });
  late final Animation<double> _curve = CurvedAnimation(parent: _c, curve: AppMotion.mediumCurve);

  /// The open panel, or the last one while it leaves.
  Widget? _shown;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _c.duration = context.reduceMotion ? AppMotion.fast : AppMotion.medium;
    _follow();
  }

  @override
  void didUpdateWidget(SidePanelSlot old) {
    super.didUpdateWidget(old);
    _follow();
  }

  void _follow() {
    if (widget.panel != null) {
      _shown = widget.panel;
      _c.forward();
    } else {
      _c.reverse();
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shown = _shown;
    if (shown == null) return const SizedBox.shrink();
    // While it leaves, a second tap on it doesn't reach what it uncovers.
    final panel = AbsorbPointer(
      absorbing: widget.panel == null,
      child: SizedBox(
        width: GameFrame.of(context).panelTotal,
        child: DecoratedBox(
          decoration: const BoxDecoration(
            color: AppColors.surface,
            border: Border(left: BorderSide(color: AppColors.outline)),
          ),
          child: AnimatedSwitcher(
            duration: AppMotion.fast,
            transitionBuilder: crossFade,
            layoutBuilder: (current, previous) => Stack(fit: StackFit.expand, children: [...previous, ?current]),
            child: shown,
          ),
        ),
      ),
    );
    return context.reduceMotion
        ? FadeTransition(opacity: _curve, child: panel)
        : ClipRect(
            child: SlideTransition(
              position: _curve.drive(Tween(begin: const Offset(1, 0), end: Offset.zero)),
              child: panel,
            ),
          );
  }
}

/// A panel's content: a [header] that stays, with the close button, over a
/// [child] that scrolls itself with [SidePanel.contentPadding].
final class SidePanel extends StatelessWidget {
  const SidePanel({super.key, required this.header, required this.onClose, required this.child, this.footer});

  /// A panel with a plain title; it grows as far as a strip's does, so a long
  /// word stays whole.
  SidePanel.titled({super.key, required String title, required this.onClose, required this.child, this.footer})
      : header = Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpace.s),
          child: MediaQuery.withClampedTextScaling(
            maxScaleFactor: AppSize.maxTextScaleHud,
            child: Semantics(header: true, child: Text(title, style: AppType.title)),
          ),
        );

  final Widget header;
  final VoidCallback onClose;
  final Widget child;

  /// What stays at the bottom, under the scrolling content: the panel's one
  /// action.
  final Widget? footer;

  /// Content stops before the inset and the home indicator (08 §2).
  static EdgeInsets contentPadding(BuildContext context) {
    final f = GameFrame.of(context);
    return EdgeInsets.fromLTRB(AppSpace.panel, AppSpace.xs, AppSpace.panel + f.inset, AppSpace.l + f.bottom);
  }

  @override
  Widget build(BuildContext context) {
    final frame = GameFrame.of(context);
    return Material(
      type: MaterialType.transparency,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(AppSpace.panel, AppSpace.xs, frame.inset, 0),
            child: Row(
              children: [
                Expanded(child: header),
                IconButton(
                  tooltip: context.l10n.a11yClose,
                  onPressed: onClose,
                  constraints: const BoxConstraints.tightFor(width: AppSize.touchTarget, height: AppSize.touchTarget),
                  icon: const GameIconView(GameIcon.close, color: AppColors.textPrimary),
                ),
              ],
            ),
          ),
          Expanded(child: child),
          if (footer case final footer?)
            Container(
              decoration: const BoxDecoration(border: Border(top: BorderSide(color: AppColors.outline))),
              padding: EdgeInsets.fromLTRB(AppSpace.panel, AppSpace.s, AppSpace.panel + frame.inset, AppSpace.s + frame.bottom),
              child: footer,
            ),
        ],
      ),
    );
  }
}

/// A section's heading inside a panel.
final class PanelHeading extends StatelessWidget {
  const PanelHeading(this.text, {super.key, this.first = false});

  final String text;

  /// At the panel's top: no space above it.
  final bool first;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: first ? 0 : AppSpace.l, bottom: AppSpace.s),
        child: Semantics(
          header: true,
          child: Text(text, style: AppType.label.copyWith(color: AppColors.textSecondary, fontWeight: FontWeight.w600)),
        ),
      );
}
