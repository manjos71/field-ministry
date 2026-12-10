import 'package:flutter/material.dart';

import '../models/visit.dart';

/// Avatar ilustrado (vetorial) da pessoa: gênero, faixa etária e tom de pele.
/// Usado nos cards e também renderizado em PNG para o Android Auto
/// (ver test/tool/render_avatars_test.dart).
class PersonAvatar extends StatelessWidget {
  const PersonAvatar({
    super.key,
    this.gender,
    this.category,
    this.skinTone,
    this.size = 64,
  });

  final Gender? gender;
  final PersonCategory? category;
  final SkinTone? skinTone;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(
        painter: PersonAvatarPainter(
          female: gender == Gender.female,
          elderly: category == PersonCategory.elderly,
          skinTone: skinTone,
        ),
      ),
    );
  }
}

class PersonAvatarPainter extends CustomPainter {
  const PersonAvatarPainter({
    required this.female,
    required this.elderly,
    this.skinTone,
  });

  final bool female;
  final bool elderly;
  final SkinTone? skinTone;

  // Paleta
  static const _youngBg = [Color(0xFF4ADE80), Color(0xFF16A34A)];
  static const _elderBg = [Color(0xFFFF7A6B), Color(0xFFDC3B2F)];

  (Color, Color, Color) get _skin => switch (skinTone) {
        SkinTone.dark => (const Color(0xFF9A6142), const Color(0xFF7A4A30), const Color(0xFF6A3E27)),
        SkinTone.medium => (const Color(0xFFE3A878), const Color(0xFFC98A5A), const Color(0xFFB07446)),
        _ => (const Color(0xFFFFD9BC), const Color(0xFFF3B98F), const Color(0xFFE5A479)),
      };

  Color get _hair => elderly
      ? const Color(0xFFD9DCE1)
      : (female ? const Color(0xFF7A4528) : const Color(0xFF3A2A22));
  Color get _hairShade => elderly
      ? const Color(0xFFB4B9C2)
      : (female ? const Color(0xFF5C321C) : const Color(0xFF241913));

  List<Color> get _shirt => elderly
      ? (female
          ? const [Color(0xFF8B7FD9), Color(0xFF6A5BC7)]
          : const [Color(0xFF5A8DB8), Color(0xFF3E6E98)])
      : (female
          ? const [Color(0xFFFF8FB1), Color(0xFFE5578A)]
          : const [Color(0xFF4AA8FF), Color(0xFF1C7EE6)]);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 100.0;
    canvas.save();
    canvas.scale(s);

    final circle = Path()..addOval(const Rect.fromLTWH(0, 0, 100, 100));
    final bg = elderly ? _elderBg : _youngBg;

    // Fundo com gradiente e reflexo
    canvas.drawPath(
      circle,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: bg,
        ).createShader(const Rect.fromLTWH(0, 0, 100, 100)),
    );
    canvas.save();
    canvas.clipPath(circle);

    canvas.drawCircle(
      const Offset(28, 22),
      46,
      Paint()
        ..shader = RadialGradient(
          colors: [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: const Offset(28, 22), radius: 46)),
    );

    final (skin, skinShade, skinLine) = _skin;

    // Cabelo de trás (longo/coque) — atrás da cabeça
    if (female && !elderly) {
      final back = Path()
        ..moveTo(30, 40)
        ..cubicTo(27, 56, 30, 70, 24, 80)
        ..lineTo(76, 80)
        ..cubicTo(70, 70, 73, 56, 70, 40)
        ..close();
      canvas.drawPath(back, Paint()..color = _hairShade);
    }
    if (female && elderly) {
      canvas.drawCircle(const Offset(50, 21), 8.5, Paint()..color = _hairShade);
      canvas.drawCircle(const Offset(50, 20.5), 7.5, Paint()..color = _hair);
      final back = Path()
        ..moveTo(31, 42)
        ..cubicTo(29, 52, 31, 60, 32, 64)
        ..lineTo(68, 64)
        ..cubicTo(69, 60, 71, 52, 69, 42)
        ..close();
      canvas.drawPath(back, Paint()..color = _hairShade);
    }

    // Tronco (camisa) com ombros arredondados
    final torso = Path()
      ..moveTo(10, 104)
      ..lineTo(10, 94)
      ..cubicTo(10, 81, 22, 74, 37, 72)
      ..lineTo(63, 72)
      ..cubicTo(78, 74, 90, 81, 90, 94)
      ..lineTo(90, 104)
      ..close();
    canvas.drawPath(
      torso,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _shirt,
        ).createShader(const Rect.fromLTWH(10, 72, 80, 32)),
    );

    // Pescoço
    final neck = RRect.fromRectAndRadius(const Rect.fromLTWH(43, 56, 14, 19), const Radius.circular(5));
    canvas.drawRRect(neck, Paint()..color = skinShade);

    // Gola em V
    final collar = Path()
      ..moveTo(41, 72)
      ..lineTo(50, 83)
      ..lineTo(59, 72)
      ..close();
    canvas.drawPath(collar, Paint()..color = skinShade);
    canvas.drawPath(
      Path()
        ..moveTo(38.5, 71.5)
        ..lineTo(50, 85)
        ..lineTo(61.5, 71.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round
        ..color = Colors.white.withValues(alpha: 0.85),
    );

    // Orelhas
    for (final x in [32.5, 67.5]) {
      canvas.drawOval(Rect.fromCenter(center: Offset(x, 46), width: 7, height: 10), Paint()..color = skinShade);
    }

    // Cabeça
    final head = Rect.fromCenter(center: const Offset(50, 43), width: 35, height: 40);
    canvas.drawOval(
      head,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.4),
          radius: 0.9,
          colors: [skin, skinShade],
        ).createShader(head),
    );

    // Cabelo da frente
    final hairPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [_hair, _hairShade],
      ).createShader(const Rect.fromLTWH(28, 18, 44, 32));
    if (!female && !elderly) {
      final p = Path()
        ..moveTo(32.2, 44)
        ..cubicTo(29.5, 26, 40, 19, 51, 19.5)
        ..cubicTo(63, 19.5, 71.5, 27, 67.8, 44)
        ..cubicTo(66, 35.5, 61, 31, 54, 31.5)
        ..cubicTo(48, 33.5, 41, 33, 37, 30.5)
        ..cubicTo(34.5, 34, 33, 38.5, 32.2, 44)
        ..close();
      canvas.drawPath(p, hairPaint);
    } else if (!female && elderly) {
      // Calvície no topo, laterais grisalhas
      for (final side in [-1.0, 1.0]) {
        final x = 50 + side * 17.5;
        final p = Path()
          ..moveTo(x, 47)
          ..cubicTo(x - side * 1.5, 38, x - side * 3, 31, x - side * 8, 27.5)
          ..cubicTo(x - side * 6, 33, x - side * 5, 39, x - side * 4, 46)
          ..close();
        canvas.drawPath(p, hairPaint);
      }
      final tuft = Path()
        ..moveTo(44, 25)
        ..cubicTo(47, 22.5, 53, 22.5, 56, 25)
        ..cubicTo(53, 24.4, 47, 24.4, 44, 25)
        ..close();
      canvas.drawPath(tuft, hairPaint);
    } else {
      // Feminino: franja lateral
      final p = Path()
        ..moveTo(32.2, 46)
        ..cubicTo(30, 26, 41, 19.5, 51, 20)
        ..cubicTo(63, 20, 71.5, 28, 67.8, 47)
        ..cubicTo(66.5, 38, 62, 32.5, 57, 31)
        ..cubicTo(51, 35.5, 42, 37, 36, 36.5)
        ..cubicTo(34, 39, 33, 42, 32.2, 46)
        ..close();
      canvas.drawPath(p, hairPaint);
    }

    // Sobrancelhas
    final brow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round
      ..color = elderly ? const Color(0xFF9EA3AB) : _hairShade;
    canvas.drawPath(Path()..moveTo(39.5, 40.5)..quadraticBezierTo(43, 38.6, 46.5, 40), brow);
    canvas.drawPath(Path()..moveTo(53.5, 40)..quadraticBezierTo(57, 38.6, 60.5, 40.5), brow);

    // Olhos
    final eye = Paint()..color = const Color(0xFF2B211C);
    canvas.drawOval(Rect.fromCenter(center: const Offset(43, 46), width: 3.4, height: 4.2), eye);
    canvas.drawOval(Rect.fromCenter(center: const Offset(57, 46), width: 3.4, height: 4.2), eye);
    final shine = Paint()..color = Colors.white.withValues(alpha: 0.9);
    canvas.drawCircle(const Offset(43.7, 45.2), 0.7, shine);
    canvas.drawCircle(const Offset(57.7, 45.2), 0.7, shine);

    // Bochechas
    final blush = Paint()..color = const Color(0xFFFF7A7A).withValues(alpha: 0.22);
    canvas.drawCircle(const Offset(39.5, 52), 3.2, blush);
    canvas.drawCircle(const Offset(60.5, 52), 3.2, blush);

    // Nariz e sorriso
    canvas.drawPath(
      Path()..moveTo(50, 47.5)..quadraticBezierTo(51.8, 51.5, 49.6, 52),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round
        ..color = skinLine,
    );
    canvas.drawPath(
      Path()..moveTo(45, 55)..quadraticBezierTo(50, 59.3, 55, 55),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeCap = StrokeCap.round
        ..color = const Color(0xFFB4533F),
    );

    // Óculos (idosos)
    if (elderly) {
      final frame = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = const Color(0xFF3A3A3C);
      final lens = Paint()..color = Colors.white.withValues(alpha: 0.18);
      for (final cx in [43.0, 57.0]) {
        final r = RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx, 46.5), width: 10.5, height: 8),
          const Radius.circular(3.2),
        );
        canvas.drawRRect(r, lens);
        canvas.drawRRect(r, frame);
      }
      canvas.drawLine(const Offset(48.25, 46), const Offset(51.75, 46), frame);
      canvas.drawLine(const Offset(37.75, 45.5), const Offset(33.5, 44.5), frame);
      canvas.drawLine(const Offset(62.25, 45.5), const Offset(66.5, 44.5), frame);
    }

    canvas.restore(); // clip
    // Borda especular fina
    canvas.drawCircle(
      const Offset(50, 50),
      49.4,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = Colors.white.withValues(alpha: 0.35),
    );
    canvas.restore();
  }

  @override
  bool shouldRepaint(PersonAvatarPainter old) =>
      old.female != female || old.elderly != elderly || old.skinTone != skinTone;
}
