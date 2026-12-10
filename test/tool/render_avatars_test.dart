// Gera os PNGs dos avatares (assets/icons/card_*.png) a partir do desenho
// vetorial em lib/design/person_avatar.dart. Rode:
//   flutter test test/tool/render_avatars_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:field_ministry/design/person_avatar.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('renderiza avatares em alta resolução', () async {
    const px = 512.0;
    for (final female in [false, true]) {
      for (final elderly in [false, true]) {
        final recorder = ui.PictureRecorder();
        final canvas = Canvas(recorder);
        PersonAvatarPainter(female: female, elderly: elderly)
            .paint(canvas, const Size(px, px));
        final image =
            await recorder.endRecording().toImage(px.toInt(), px.toInt());
        final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
        final name =
            'assets/icons/card_${female ? 'female' : 'male'}_${elderly ? 'old' : 'now'}.png';
        File(name).writeAsBytesSync(bytes!.buffer.asUint8List());
      }
    }
  });
}
