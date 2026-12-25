// News (08 §2.3): one line at a time at the bottom of the map, 4 s each (8 s
// above 130% text), tap for the place it names, swipe down to dismiss; a
// newer one of the same kind replaces a queued one. And the stage moment.

import 'dart:async';

import 'package:flutter/material.dart';

import '../../theme/icons.dart';
import '../../theme/tokens.dart';
import '../context_ext.dart';
import '../names.dart';
import '../sounds.dart';
import '../widgets/cross_fade.dart';
import '../widgets/map_first.dart';
import '../widgets/tap_ink.dart';

/// What goes first. From [loss] on, it doesn't wait for the one showing.
enum NewsRank {
  /// Waits until there is nothing else to say, and a tap doesn't answer.
  quiet,
  plain,

  /// The species lost a land.
  loss,

  /// The species collapses: it asks to act.
  urgent,
}

@immutable
final class NewsItem {
  const NewsItem({
    required this.kind,
    required this.text,
    this.icon,
    this.mark,
    this.strong,
    this.warning = false,
    this.rank = NewsRank.plain,
    this.stands = _always,
    this.showFor,
    this.onTap,
  });

  final String kind;
  final String text;
  final GameIcon? icon;

  /// In the icon's place.
  final Widget? mark;

  /// The part of [text] in semibold.
  final String? strong;
  final bool warning;

  final NewsRank rank;

  /// Whether it is still so: news that waited until it isn't is never told.
  final bool Function() stands;
  static bool _always() => true;

  /// Longer than the queue's own time, for what must not be missed.
  final Duration? showFor;
  final VoidCallback? onTap;
}

final class NewsQueue extends ChangeNotifier {
  final List<NewsItem> _queue = [];
  NewsItem? _current;
  Timer? _timer;

  /// The one showing was up long enough to be read: once interrupted, it
  /// doesn't come back.
  bool _read = false;
  Timer? _reading;

  /// How long an item shows; set by the screen from the text size.
  Duration showFor = AppMotion.banner;

  NewsItem? get current => _current;

  /// While held (a card is up) nothing shows.
  bool get held => _held;
  bool _held = false;
  set held(bool value) {
    if (value == _held) return;
    _held = value;
    if (value) {
      _timer?.cancel();
      _giveWay();
      notifyListeners();
    } else {
      _next();
    }
  }

  void add(NewsItem item) {
    _queue.removeWhere((b) => b.kind == item.kind);
    _insert(item);
    if (_held) return;
    if (_current case final current?) {
      if (item.rank.index < NewsRank.loss.index || item.rank.index <= current.rank.index) return;
      _giveWay();
      _next();
      return;
    }
    if (item.rank == NewsRank.quiet) {
      // Something else may have happened in the same tick.
      _timer?.cancel();
      _timer = Timer(Duration.zero, _next);
    } else {
      _next();
    }
  }

  /// By rank; among its own, last or [first].
  void _insert(NewsItem item, {bool first = false}) {
    final after = _queue.indexWhere((b) => first ? b.rank.index <= item.rank.index : b.rank.index < item.rank.index);
    _queue.insert(after < 0 ? _queue.length : after, item);
  }

  /// The one showing waits first of its rank, unless it was read.
  void _giveWay() {
    _reading?.cancel();
    if (_current case final current? when !_read) _insert(current, first: true);
    _current = null;
  }

  /// The world changed: what is no longer so goes, also while it shows.
  void refresh() {
    if (_current case final current? when !current.stands()) dismiss();
  }

  void dismiss() {
    _timer?.cancel();
    _current = null;
    if (!_held) _next();
  }

  void _next() {
    _timer?.cancel();
    _reading?.cancel();
    _queue.removeWhere((item) => !item.stands());
    if (_queue.isEmpty) {
      notifyListeners();
      return;
    }
    _current = _queue.removeAt(0);
    final time = _current!.showFor ?? showFor;
    _timer = Timer(time, dismiss);
    _read = false;
    _reading = Timer(time ~/ 2, () => _read = true);
    notifyListeners();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _reading?.cancel();
    super.dispose();
  }
}

final class NewsArea extends StatelessWidget {
  const NewsArea({super.key, required this.queue, this.idle});

  final NewsQueue queue;

  /// What stands there while there is no news.
  final Widget? idle;

  static const _secondHalf = Interval(0.5, 1);

  @override
  Widget build(BuildContext context) => MapFirst(
        bonuses: true,
        child: ListenableBuilder(
          listenable: queue,
          builder: (context, _) {
            final item = queue.current;
            return AnimatedSwitcher(
              // Two halves: the old line goes before the new one comes.
              duration: (context.reduceMotion ? AppMotion.fast : AppMotion.medium) * 2,
              switchInCurve: _secondHalf,
              switchOutCurve: _secondHalf,
              transitionBuilder: crossFade,
              child: item == null
                  ? idle ?? const SizedBox.shrink()
                  : Dismissible(
                      key: ValueKey(item),
                      direction: DismissDirection.down,
                      onDismissed: (_) => queue.dismiss(),
                      child: NewsLine(
                        item: item,
                        // The land it opens has its own sound.
                        onTap: item.rank == NewsRank.quiet
                            ? null
                            : context.withSound(() {
                                queue.dismiss();
                                item.onTap?.call();
                              }, item.onTap == null ? SoundCue.tap : null),
                      ),
                    ),
            );
          },
        ),
      );
}

/// One line of news, as wide as its text.
final class NewsLine extends StatelessWidget {
  const NewsLine({super.key, required this.item, required this.onTap});

  final NewsItem item;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => MediaQuery.withClampedTextScaling(
        maxScaleFactor: AppSize.maxTextScaleHud,
        child: Semantics(
          liveRegion: true,
          button: item.onTap != null,
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: AppSize.touchTarget, maxWidth: AppSize.newsMaxWidth),
              // The line at the bottom of its touch height.
              child: Align(
                alignment: Alignment.bottomCenter,
                widthFactor: 1,
                heightFactor: 1,
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  constraints: const BoxConstraints(minHeight: AppSize.newsHeight),
                  decoration: BoxDecoration(color: AppColors.surfaceRaised, borderRadius: BorderRadius.circular(AppRadius.card)),
                  foregroundDecoration: BoxDecoration(
                    border: item.warning ? const Border(left: BorderSide(color: AppColors.warning, width: 4)) : null,
                  ),
                  padding: EdgeInsets.fromLTRB(item.mark == null ? AppSpace.m : 6, AppSpace.xs, AppSpace.m, AppSpace.xs),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (item.mark case final mark?) ...[mark, const SizedBox(width: AppSpace.s)],
                      if (item.icon != null) ...[
                        GameIconView(item.icon!, color: item.warning ? AppColors.warning : AppColors.accent, size: 20),
                        const SizedBox(width: AppSpace.s),
                      ],
                      Flexible(
                        child: Text.rich(
                          item.strong == null ? TextSpan(text: item.text) : withStrong(item.text, item.strong!),
                          // Two lines on a phone, more beside a panel: it is
                          // never cut, for its end says where or why.
                          style: AppType.label.copyWith(color: AppColors.textPrimary),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
}

/// StageMoment (08 §6.4): a card under the strip for 3 s. Tap: what comes
/// next.
final class StageMoment extends StatelessWidget {
  const StageMoment({super.key, required this.title, required this.line, required this.onTap});

  final String title;
  final String line;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        liveRegion: true,
        button: true,
        child: DecoratedBox(
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(AppRadius.card), boxShadow: AppElevation.shadow),
          child: Material(
            color: AppColors.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.card),
              side: const BorderSide(color: AppColors.accent),
            ),
            clipBehavior: Clip.antiAlias,
            child: TapInk(
              onTap: context.withSound(onTap, SoundCue.open),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpace.l, vertical: AppSpace.m),
                child: Row(
                  children: [
                    const GameIconView(GameIcon.stage, color: AppColors.accent, size: 32),
                    const SizedBox(width: AppSpace.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(title, style: AppType.title),
                          Text(line, style: AppType.label.copyWith(color: AppColors.textPrimary)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
}
