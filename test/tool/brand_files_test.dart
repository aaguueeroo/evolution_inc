import 'dart:io';
import 'dart:typed_data';

import 'package:evolution_inc/theme/tokens.dart';
import 'package:flutter_test/flutter_test.dart';

const _icons = 'ios/Runner/Assets.xcassets/AppIcon.appiconset';
const _launch = 'ios/Runner/Assets.xcassets/LaunchImage.imageset';
const _res = 'android/app/src/main/res';

/// Every image docs/features/shell/app-icon-and-splash.md lists, with its side
/// in pixels.
final _files = <String, int>{
  for (final (name, size) in const [
    ('20x20@1x', 20), ('20x20@2x', 40), ('20x20@3x', 60), //
    ('29x29@1x', 29), ('29x29@2x', 58), ('29x29@3x', 87),
    ('40x40@1x', 40), ('40x40@2x', 80), ('40x40@3x', 120),
    ('60x60@2x', 120), ('60x60@3x', 180), ('76x76@1x', 76), ('76x76@2x', 152),
    ('83.5x83.5@2x', 167), ('1024x1024@1x', 1024),
  ])
    '$_icons/Icon-App-$name.png': size,
  for (final (suffix, folder, size) in const [('', '', 128), ('@2x', '2.0x/', 256), ('@3x', '3.0x/', 384)]) ...{
    '$_launch/LaunchImage$suffix.png': size,
    'assets/brand/${folder}launch_mark.png': size,
  },
  for (final (density, layer, legacy, mark, splash) in const [
    ('mdpi', 108, 48, 128, 288),
    ('hdpi', 162, 72, 192, 432),
    ('xhdpi', 216, 96, 256, 576),
    ('xxhdpi', 324, 144, 384, 864),
    ('xxxhdpi', 432, 192, 512, 1152),
  ]) ...{
    '$_res/mipmap-$density/ic_launcher_foreground.png': layer,
    '$_res/mipmap-$density/ic_launcher_monochrome.png': layer,
    '$_res/mipmap-$density/ic_launcher.png': legacy,
    '$_res/drawable-$density/launch_mark.png': mark,
    '$_res/drawable-$density/splash_icon.png': splash,
  },
};

void main() {
  test('every icon and launch image has its exact size, and the iOS icon no alpha', () {
    for (final MapEntry(key: path, value: size) in _files.entries) {
      // The PNG header: width, height, depth, color type (2 is opaque RGB).
      final header = ByteData.sublistView(File(path).readAsBytesSync(), 16, 26);
      expect((header.getUint32(0), header.getUint32(4)), (size, size), reason: path);
      expect(header.getUint8(9), path.startsWith(_icons) ? 2 : 6, reason: '$path: color type');
    }
  });

  test('the systems start on the same canvas as the game, or the start would flash', () {
    final hex = AppColors.canvas.toARGB32().toRadixString(16).substring(2).toUpperCase();
    expect(File('$_res/values/colors.xml').readAsStringSync(), contains('<color name="canvas">#$hex</color>'));
    final storyboard = File('ios/Runner/Base.lproj/LaunchScreen.storyboard').readAsStringSync();
    final background = RegExp('<color key="backgroundColor" red="(.*?)" green="(.*?)" blue="(.*?)" alpha="1"').firstMatch(storyboard)!;
    final channels = [for (var i = 1; i <= 3; i++) (double.parse(background.group(i)!) * 255).round()];
    expect(channels.map((c) => c.toRadixString(16).padLeft(2, '0')).join().toUpperCase(), hex);
  });
}
