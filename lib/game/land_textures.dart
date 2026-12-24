// The textures that fill a land (06 §2.3, 08 §4.7): small tiles drawn once
// and repeated by the GPU, so a land costs one fill whatever its size. They
// keep their size in pt at every zoom.
//
// Made with `toImage`, never `toImageSync`: the latter's images live on the
// GPU, and with the Skia renderer, letting go of one on the UI thread while
// the raster thread draws can abort the app.

import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import '../theme/tokens.dart';
import 'brush.dart';

final class LandTextures {
  LandTextures._(this._ratio);

  /// The textures in [colors], sharp at [pixelRatio].
  static Future<LandTextures> make(GameColors colors, double pixelRatio) async {
    final made = LandTextures._(pixelRatio);
    try {
      await made._makeAll(colors);
    } catch (_) {
      made.dispose();
      rethrow;
    }
    return made;
  }

  Future<void> _makeAll(GameColors colors) => Future.wait([
    for (var t = -3; t <= 3; t++)
      if (t != 0) (t < 0 ? _frost(colors.texture(t), t) : _heat(colors.texture(t), t)).then((p) => _byTemperature[t] = p),
    _tile(const Size(46, 38), _drawCracks).then((p) => _cracks = p),
    _tile(const Size(22, 20), _drawRings).then((p) => _rings = p),
    _tile(const Size(40, 34), _drawSparkles).then((p) => _sparkles = p),
  ]);

  final double _ratio;
  final List<Image> _images = [];
  final Map<int, Paint> _byTemperature = {};
  late final Paint _cracks, _rings, _sparkles;

  /// None for Mild.
  Paint? ofTemperature(int t) => _byTemperature[t.clamp(-3, 3)];
  Paint get cracks => _cracks;
  Paint get rings => _rings;
  Paint get sparkles => _sparkles;

  void dispose() {
    for (final i in _images) {
      i.dispose();
    }
  }

  /// A paint that repeats what [draw] puts in a tile of [size] pt.
  Future<Paint> _tile(Size size, void Function(Canvas canvas) draw) async {
    final width = (size.width * _ratio).ceil(), height = (size.height * _ratio).ceil();
    final recorder = PictureRecorder();
    final canvas = Canvas(recorder)..scale(width / size.width, height / size.height);
    draw(canvas);
    final picture = recorder.endRecording();
    final image = await picture.toImage(width, height);
    picture.dispose();
    _images.add(image);
    final toPt = Float64List(16);
    toPt[0] = size.width / width;
    toPt[5] = size.height / height;
    toPt[10] = toPt[15] = 1;
    return Paint()..shader = ImageShader(image, TileMode.repeated, TileMode.repeated, toPt, filterQuality: FilterQuality.low);
  }

  /// Hatching in one direction (Cold), two (Frozen), or two and dense
  /// (Glacial).
  Future<Paint> _frost(Color color, int t) {
    final g = t <= -3 ? 5.0 : 8.0;
    return _tile(Size.square(g), (canvas) {
      final paint = stroke(color, 1);
      for (final x in [-g, 0.0, g]) {
        canvas.drawLine(Offset(x - 1, g + 1), Offset(x + g + 1, -1), paint);
        if (t <= -2) canvas.drawLine(Offset(x - 1, -1), Offset(x + g + 1, g + 1), paint);
      }
    });
  }

  /// Ripples, dense from Scorching on, with embers when Infernal.
  Future<Paint> _heat(Color color, int t) {
    final height = t == 1 ? 11.0 : 7.0;
    return _tile(Size(16, height), (canvas) {
      final wave = Path()..moveTo(-8, height / 2);
      for (var x = -8.0; x < 24; x += 16) {
        wave
          ..quadraticBezierTo(x + 4, height / 2 + 3.5, x + 8, height / 2)
          ..quadraticBezierTo(x + 12, height / 2 - 3.5, x + 16, height / 2);
      }
      canvas.drawPath(wave, stroke(color, 1));
      if (t >= 3) canvas.drawCircle(const Offset(4, 1.5), 1, fill(color));
    });
  }

  static void _drawCracks(Canvas canvas) {
    final cracks = Path()
      ..addPolygon(const [Offset(0, 10), Offset(14, 14), Offset(20, 4), Offset(34, 8), Offset(46, 2)], false)
      ..addPolygon(const [Offset(14, 14), Offset(12, 28), Offset(24, 38)], false)
      ..addPolygon(const [Offset(12, 28), Offset(0, 30)], false)
      ..addPolygon(const [Offset(34, 8), Offset(36, 24), Offset(46, 30)], false)
      ..addPolygon(const [Offset(36, 24), Offset(24, 38)], false);
    canvas.drawPath(cracks, stroke(AppColors.canvas.withValues(alpha: 0.7), 1.5));
  }

  static void _drawRings(Canvas canvas) {
    final paint = stroke(AppColors.textPrimary.withValues(alpha: 0.35), 1.2);
    canvas
      ..drawCircle(const Offset(5, 5), 2.4, paint)
      ..drawCircle(const Offset(16, 13), 3.2, paint)
      ..drawCircle(const Offset(6, 16), 1.4, paint);
  }

  static void _drawSparkles(Canvas canvas) {
    final paint = fill(AppColors.textPrimary.withValues(alpha: 0.38));
    for (final (center, r) in [(const Offset(8, 10), 6.0), (const Offset(29, 24.5), 4.5)]) {
      final star = Path();
      for (var i = 0; i < 8; i++) {
        final p = center + Offset.fromDirection(i * math.pi / 4 - math.pi / 2, i.isEven ? r : r * 0.38);
        i == 0 ? star.moveTo(p.dx, p.dy) : star.lineTo(p.dx, p.dy);
      }
      canvas.drawPath(star..close(), paint);
    }
  }
}
