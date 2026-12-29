import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flame/components.dart';
import 'package:flutter/material.dart' hide DayPeriod;
import 'package:flutter_test/flutter_test.dart';
import 'package:lifetrail/game/view/first_person_view.dart';
import 'package:lifetrail/game/weather.dart';
import 'package:lifetrail/game/world/interior_data.dart';
import 'package:lifetrail/game/world/interior_world.dart';
import 'package:lifetrail/models/game_time.dart';

const Size _screen = Size(640, 320);

class _Shot {
  const _Shot(this.x, this.y, this.yaw, [this.pitch = 0]);
  final double x;
  final double y;
  final double yaw;
  final double pitch;
}

/// One framing per interior, chosen to put that venue's hero set-piece in
/// view from an angle that exercises the depth sorting of mounted decor.
const _shots = <String, _Shot>{
  'home': _Shot(1030, 720, 1.15),
  'school': _Shot(450, 640, -1.32),
  'plaza': _Shot(1120, 560, 0.52),
  'church': _Shot(800, 600, 0.0, -0.04),
  'park': _Shot(1010, 740, 0.99),
  'workplace': _Shot(800, 640, 0.0),
  'bank': _Shot(1000, 480, 0.0),
  'mall': _Shot(800, 800, 0.0, -0.16),
  'repair': _Shot(760, 830, -1.72),
  'bookstore': _Shot(1010, 620, 1.5),
  'supermarket': _Shot(840, 780, -0.46),
  'pizzahut': _Shot(1170, 620, 1.35),
  'hospital': _Shot(1060, 400, 0.0),
  'restaurant': _Shot(1200, 480, 1.55),
  'laundry': _Shot(800, 800, 0.0, -0.05),
  'police': _Shot(860, 560, 0.27),
  'computer': _Shot(1250, 520, 1.46),
  'amusement': _Shot(800, 760, 0.0, -0.16),
  'beach': _Shot(810, 780, -0.77),
  'fishing': _Shot(560, 720, -1.05, -0.14),
  'hotel': _Shot(1220, 540, 1.7),
};

Future<Uint8List> _render(
  FirstPersonView view,
  String id,
  _Shot shot, {
  required DayPeriod period,
}) async {
  final layout = buildInterior(id);
  final world = InteriorWorld(layout: layout, onNearestChanged: (_) {});
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(Offset.zero & _screen, Paint()..color = Colors.black);
  view.render(
    canvas,
    screen: _screen,
    player: Vector2(shot.x, shot.y),
    yaw: shot.yaw,
    pitch: shot.pitch,
    time: 2.7,
    period: period,
    weather: TownWeather.sunny,
    interior: world,
  );
  final image = await recorder.endRecording().toImage(
    _screen.width.toInt(),
    _screen.height.toInt(),
  );
  final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
  image.dispose();
  return data!.buffer.asUint8List();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('every interior renders a varied non-blank frame', () async {
    final view = FirstPersonView();
    final w = _screen.width.toInt();
    final h = _screen.height.toInt();
    for (final entry in _shots.entries) {
      final pixels = await _render(
        view,
        entry.key,
        entry.value,
        period: DayPeriod.evening,
      );
      expect(pixels.length, w * h * 4, reason: entry.key);
      final colors = <int>{};
      var bright = 0;
      var samples = 0;
      for (var y = 0; y < h; y += 4) {
        for (var x = 0; x < w; x += 4) {
          final i = (y * w + x) * 4;
          final r = pixels[i];
          final g = pixels[i + 1];
          final b = pixels[i + 2];
          colors.add((r << 16) | (g << 8) | b);
          if (r + g + b > 30) bright++;
          samples++;
        }
      }
      expect(
        colors.length,
        greaterThan(24),
        reason: '${entry.key} frame looks blank',
      );
      expect(
        bright / samples,
        greaterThan(0.9),
        reason: '${entry.key} frame is mostly dark',
      );
    }
  });

  test('day periods change the interior lighting', () async {
    final view = FirstPersonView();
    final shot = _shots['home']!;
    final day = await _render(view, 'home', shot, period: DayPeriod.morning);
    final night = await _render(view, 'home', shot, period: DayPeriod.night);
    var changed = 0;
    final count = day.length ~/ 4;
    for (var i = 0; i < day.length; i += 4) {
      if (day[i] != night[i] ||
          day[i + 1] != night[i + 1] ||
          day[i + 2] != night[i + 2]) {
        changed++;
      }
    }
    expect(changed / count, greaterThan(0.05));
  });
}
