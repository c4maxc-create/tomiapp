import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'tomi_tokens.dart';

/// Atmospheric Obsidian & Gold vector artwork used for room cards, live cards,
/// and game cards when no remote photo is present (and in preview mode).
enum TomiRoomScene { baghdad, poetry, coffee, jackaroo }

TomiRoomScene roomSceneFor({String category = '', int seed = 0}) {
  final c = category.toLowerCase();
  if (c.contains('شعر') || c.contains('ديوان') || c.contains('أدب')) {
    return TomiRoomScene.poetry;
  }
  if (c.contains('موسيق') || c.contains('قهو') || c.contains('طرب')) {
    return TomiRoomScene.coffee;
  }
  if (c.contains('ألعاب') || c.contains('العاب') || c.contains('جاكارو')) {
    return TomiRoomScene.jackaroo;
  }
  const all = TomiRoomScene.values;
  return all[seed.abs() % all.length];
}

class TomiRoomSceneArt extends StatelessWidget {
  const TomiRoomSceneArt({super.key, required this.scene});
  final TomiRoomScene scene;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: _RoomScenePainter(scene), child: const SizedBox.expand());
}

class _RoomScenePainter extends CustomPainter {
  const _RoomScenePainter(this.scene);
  final TomiRoomScene scene;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    switch (scene) {
      case TomiRoomScene.baghdad:
        _paintBaghdad(canvas, size, rect);
      case TomiRoomScene.poetry:
        _paintPoetry(canvas, size, rect);
      case TomiRoomScene.coffee:
        _paintCoffee(canvas, size, rect);
      case TomiRoomScene.jackaroo:
        _paintJackaroo(canvas, size, rect);
    }
  }

  void _paintBaghdad(Canvas canvas, Size s, Rect r) {
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A0E1B), Color(0xFF1A2236), Color(0xFF3A2C1D)],
        ).createShader(r),
    );
    // Distant horizon glow
    canvas.drawCircle(
      Offset(s.width * .48, s.height * .56),
      s.width * .55,
      Paint()
        ..shader = RadialGradient(
          colors: [
            const Color(0xFFF5B654).withValues(alpha: .36),
            Colors.transparent,
          ],
        ).createShader(r),
    );
    // Silhouette skyline
    final bPaint = Paint()..color = const Color(0xFF0E121A);
    final buildings = [
      (0.0, 0.56, 0.14),
      (0.13, 0.44, 0.12),
      (0.24, 0.50, 0.10),
      (0.35, 0.37, 0.13),
      (0.49, 0.46, 0.11),
      (0.61, 0.34, 0.15),
      (0.76, 0.47, 0.13),
      (0.88, 0.42, 0.14),
    ];
    for (final (x, top, w) in buildings) {
      final bx = x * s.width;
      final bw = w * s.width;
      final by = top * s.height;
      canvas.drawRect(Rect.fromLTWH(bx, by, bw, s.height - by), bPaint);
      final lit = Paint()..color = const Color(0xFFFFD47D).withValues(alpha: .65);
      for (var wy = by + 8; wy < s.height * .72; wy += 9) {
        for (var wx = bx + 4; wx < bx + bw - 5; wx += 7) {
          if (((wx + wy).round() % 3) != 0) {
            canvas.drawRect(Rect.fromLTWH(wx, wy, 2.6, 3.2), lit);
          }
        }
      }
    }
    // River reflection stripes
    final riverY = s.height * .68;
    canvas.drawRect(
      Rect.fromLTWH(0, riverY, s.width, s.height - riverY),
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF1D1E28), Color(0xFF090A0D)],
        ).createShader(Rect.fromLTWH(0, riverY, s.width, s.height - riverY)),
    );
    final glint = Paint()..color = const Color(0xFFF6C26B).withValues(alpha: .28);
    for (var i = 0; i < 14; i++) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(
            (i * 19.0) % s.width,
            riverY + 4 + (i * 5.0) % (s.height * .22),
            12 + (i % 3) * 8,
            2,
          ),
          const Radius.circular(2),
        ),
        glint,
      );
    }
  }

  void _paintPoetry(Canvas canvas, Size s, Rect r) {
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF281911), Color(0xFF3E2616), Color(0xFF140D09)],
        ).createShader(r),
    );
    // Bookshelf silhouettes
    final shelf = Paint()..color = const Color(0xFF190F0A).withValues(alpha: .72);
    for (var y = s.height * .16; y < s.height * .65; y += s.height * .18) {
      canvas.drawRect(Rect.fromLTWH(0, y, s.width, 4), shelf);
    }
    // Candles
    void drawCandle(double cx, double top, double h, double w) {
      canvas.drawCircle(
        Offset(cx, top - 6),
        w * 4.5,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFCF6E).withValues(alpha: .55),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, top - 6), radius: w * 4.5)),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(cx - w / 2, top, w, h),
          const Radius.circular(3),
        ),
        Paint()..color = const Color(0xFFF3DEC0),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, top - 5), width: 6, height: 11),
        Paint()..color = const Color(0xFFFFE590),
      );
    }
    drawCandle(s.width * .28, s.height * .40, s.height * .22, 10);
    drawCandle(s.width * .38, s.height * .32, s.height * .28, 8);
    drawCandle(s.width * .72, s.height * .46, s.height * .16, 12);
    // Open book
    final book = Paint()..color = const Color(0xFFE7CEAF).withValues(alpha: .85);
    final bTop = s.height * .62;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(s.width * .18, bTop, s.width * .58, 12),
        const Radius.circular(4),
      ),
      book,
    );
  }

  void _paintCoffee(Canvas canvas, Size s, Rect r) {
    canvas.drawRect(
      r,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF1D222B), Color(0xFF2D2118), Color(0xFF0E0C0B)],
        ).createShader(r),
    );
    // Warm bokeh lights
    final bokeh = [
      (0.20, 0.25, 18.0, 0.34),
      (0.45, 0.18, 12.0, 0.28),
      (0.76, 0.28, 22.0, 0.30),
      (0.62, 0.38, 10.0, 0.26),
    ];
    for (final (x, y, rad, a) in bokeh) {
      canvas.drawCircle(
        Offset(s.width * x, s.height * y),
        rad,
        Paint()..color = const Color(0xFFFFD07A).withValues(alpha: a),
      );
    }
    // Guitar silhouette on right
    final gCenter = Offset(s.width * .77, s.height * .52);
    canvas.drawCircle(gCenter, 22, Paint()..color = const Color(0xFF9C6635));
    canvas.drawCircle(
      Offset(gCenter.dx, gCenter.dy - 24),
      15,
      Paint()..color = const Color(0xFFA9703C),
    );
    canvas.drawCircle(
      Offset(gCenter.dx, gCenter.dy - 2),
      6,
      Paint()..color = const Color(0xFF26170C),
    );
    canvas.drawRect(
      Rect.fromLTWH(gCenter.dx - 3, gCenter.dy - 70, 6, 48),
      Paint()..color = const Color(0xFF3E2614),
    );
    // Table & steaming coffee cup
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * .38, s.height * .72),
        width: s.width * .76,
        height: s.height * .26,
      ),
      Paint()..color = const Color(0xFF422C1D),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(
          center: Offset(s.width * .42, s.height * .58),
          width: 34,
          height: 24,
        ),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFF3E4CE),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(s.width * .42, s.height * .48),
        width: 30,
        height: 8,
      ),
      Paint()..color = const Color(0xFF6B3E22),
    );
  }

  void _paintJackaroo(Canvas canvas, Size s, Rect r) {
    canvas.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -.1),
          radius: .9,
          colors: [Color(0xFF3B2819), Color(0xFF17120F), Color(0xFF0A0A0D)],
        ).createShader(r),
    );
    canvas.save();
    canvas.translate(s.width * .5, s.height * .48);
    canvas.rotate(math.pi / 4);
    final side = math.min(s.width, s.height) * .54;
    final board = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(10)),
      Paint()..color = const Color(0xFF2B1C12),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(10)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = TomiColors.accent.withValues(alpha: .72),
    );
    // Cross track
    final track = Paint()..color = const Color(0xFFDFC496).withValues(alpha: .82);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: side * .22, height: side * .84), track);
    canvas.drawRect(Rect.fromCenter(center: Offset.zero, width: side * .84, height: side * .22), track);
    // Marbles
    final marbles = [
      (Offset(-side * .28, -side * .28), const Color(0xFFE5BA63)),
      (Offset(side * .28, -side * .28), const Color(0xFF2A2B31)),
      (Offset(-side * .28, side * .28), const Color(0xFFE5BA63)),
      (Offset(side * .28, side * .28), const Color(0xFFE5BA63)),
    ];
    for (final (o, c) in marbles) {
      canvas.drawCircle(o, side * .065, Paint()..color = c);
      canvas.drawCircle(
        o + Offset(-side * .02, -side * .02),
        side * .02,
        Paint()..color = Colors.white.withValues(alpha: .45),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _RoomScenePainter oldDelegate) =>
      oldDelegate.scene != scene;
}

class TomiLiveCardArt extends StatelessWidget {
  const TomiLiveCardArt({super.key, required this.seed, required this.inPk});
  final int seed;
  final bool inPk;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _LiveArtPainter(seed: seed, inPk: inPk),
    child: const SizedBox.expand(),
  );
}

class _LiveArtPainter extends CustomPainter {
  const _LiveArtPainter({required this.seed, required this.inPk});
  final int seed;
  final bool inPk;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    final palettes = const [
      [Color(0xFF3A291C), Color(0xFF1A1618), Color(0xFF0C0B0F)],
      [Color(0xFF232C3B), Color(0xFF1D1821), Color(0xFF0C0D12)],
      [Color(0xFF3B241A), Color(0xFF181414), Color(0xFF0B0A0D)],
      [Color(0xFF2C2332), Color(0xFF1B191F), Color(0xFF0D0C10)],
    ];
    final colors = palettes[seed.abs() % palettes.length];
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: colors,
        ).createShader(r),
    );
    if (inPk) {
      // Split glowing PK stage
      canvas.drawLine(
        Offset(s.width / 2, 0),
        Offset(s.width / 2, s.height),
        Paint()
          ..color = TomiColors.pink.withValues(alpha: .75)
          ..strokeWidth = 2,
      );
      canvas.drawCircle(
        Offset(s.width * .28, s.height * .42),
        s.width * .22,
        Paint()..color = const Color(0xFFE5BA63).withValues(alpha: .20),
      );
      canvas.drawCircle(
        Offset(s.width * .72, s.height * .42),
        s.width * .22,
        Paint()..color = const Color(0xFFFF4D67).withValues(alpha: .22),
      );
      _drawSilhouette(canvas, Offset(s.width * .28, s.height * .46), s.width * .17);
      _drawSilhouette(canvas, Offset(s.width * .72, s.height * .46), s.width * .17);
    } else {
      // Warm fairy bokeh glow
      for (var i = 0; i < 6; i++) {
        canvas.drawCircle(
          Offset(
            s.width * ((0.18 + i * 0.16) % 0.92),
            s.height * (0.16 + (i % 3) * 0.14),
          ),
          10.0 + (i % 3) * 6,
          Paint()..color = const Color(0xFFFFCF75).withValues(alpha: .20),
        );
      }
      _drawSilhouette(canvas, Offset(s.width * .5, s.height * .48), s.width * .24);
    }
  }

  void _drawSilhouette(Canvas canvas, Offset center, double radius) {
    final p = Paint()..color = Colors.white.withValues(alpha: .16);
    canvas.drawCircle(Offset(center.dx, center.dy - radius * .55), radius * .48, p);
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx, center.dy + radius * .62),
        width: radius * 1.65,
        height: radius * 1.35,
      ),
      p,
    );
  }

  @override
  bool shouldRepaint(covariant _LiveArtPainter oldDelegate) =>
      oldDelegate.seed != seed || oldDelegate.inPk != inPk;
}

class TomiGameCardArt extends StatelessWidget {
  const TomiGameCardArt({super.key, required this.gameKey});
  final String gameKey;

  @override
  Widget build(BuildContext context) => CustomPaint(
    painter: _GameArtPainter(gameKey),
    child: const SizedBox.expand(),
  );
}

class _GameArtPainter extends CustomPainter {
  const _GameArtPainter(this.gameKey);
  final String gameKey;

  @override
  void paint(Canvas canvas, Size s) {
    final r = Offset.zero & s;
    canvas.drawRect(
      r,
      Paint()
        ..shader = const RadialGradient(
          center: Alignment(0, -.2),
          radius: .85,
          colors: [Color(0xFF231F18), Color(0xFF121318), Color(0xFF0A0B0F)],
        ).createShader(r),
    );
    switch (gameKey) {
      case 'domino':
        _paintDomino(canvas, s);
      case 'ludo':
        _paintLudo(canvas, s);
      case 'chess':
        _paintChess(canvas, s);
      case 'draw':
        _paintDraw(canvas, s);
      case 'jackaroo':
        _RoomScenePainter(TomiRoomScene.jackaroo).paint(canvas, s);
      case 'uno':
        _paintUno(canvas, s);
      case 'snakes':
        _paintSnakes(canvas, s);
      case 'camel':
        _paintCamel(canvas, s);
      case 'roulette':
      default:
        _paintRoulette(canvas, s);
    }
  }

  void _paintDomino(Canvas canvas, Size s) {
    final tiles = [
      (Offset(s.width * .34, s.height * .38), -.25),
      (Offset(s.width * .62, s.height * .40), .42),
      (Offset(s.width * .48, s.height * .52), .12),
    ];
    for (final (center, angle) in tiles) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final rect = Rect.fromCenter(center: Offset.zero, width: 32, height: 56);
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()..color = const Color(0xFF18191E),
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, const Radius.circular(6)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6
          ..color = TomiColors.accent.withValues(alpha: .85),
      );
      canvas.drawLine(
        const Offset(-12, 0),
        const Offset(12, 0),
        Paint()
          ..color = TomiColors.accent.withValues(alpha: .7)
          ..strokeWidth = 1.2,
      );
      final pip = Paint()..color = const Color(0xFFF6CB6F);
      for (final o in const [
        Offset(-6, -15),
        Offset(6, -15),
        Offset(0, -10),
        Offset(-6, 12),
        Offset(6, 18),
      ]) {
        canvas.drawCircle(o, 2.4, pip);
      }
      canvas.restore();
    }
  }

  void _paintLudo(Canvas canvas, Size s) {
    canvas.save();
    canvas.translate(s.width * .5, s.height * .40);
    canvas.rotate(math.pi / 4);
    final side = math.min(s.width, s.height) * .52;
    final board = Rect.fromCenter(center: Offset.zero, width: side, height: side);
    canvas.drawRRect(
      RRect.fromRectAndRadius(board, const Radius.circular(8)),
      Paint()..color = const Color(0xFF221F1D),
    );
    final quads = [
      (Offset(-side * .25, -side * .25), const Color(0xFF2E9E5B)),
      (Offset(side * .25, -side * .25), const Color(0xFFE0484D)),
      (Offset(-side * .25, side * .25), const Color(0xFF3982E5)),
      (Offset(side * .25, side * .25), const Color(0xFFE5BA4A)),
    ];
    for (final (o, c) in quads) {
      canvas.drawRect(
        Rect.fromCenter(center: o, width: side * .42, height: side * .42),
        Paint()..color = c.withValues(alpha: .82),
      );
      canvas.drawCircle(o, side * .08, Paint()..color = Colors.white.withValues(alpha: .9));
    }
    canvas.restore();
  }

  void _paintChess(Canvas canvas, Size s) {
    final c = Offset(s.width * .5, s.height * .42);
    // Perspective grid
    canvas.save();
    canvas.translate(c.dx, c.dy);
    final bw = math.min(s.width, s.height) * .62;
    final bh = bw * .56;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset.zero, width: bw, height: bh),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF29221A),
    );
    final gold = Paint()
      ..shader = TomiGradients.brand.createShader(
        Rect.fromCenter(center: Offset.zero, width: bw, height: bh),
      );
    // Stylized king & pieces
    for (final (dx, h, isGold) in const [
      (-24.0, 34.0, false),
      (0.0, 46.0, true),
      (24.0, 30.0, true),
    ]) {
      final p = isGold ? gold : (Paint()..color = const Color(0xFF333642));
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(dx, 6), width: 16, height: 10),
          const Radius.circular(4),
        ),
        p,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(dx - 5, 6 - h, 10, h),
          const Radius.circular(5),
        ),
        p,
      );
      canvas.drawCircle(Offset(dx, 6 - h), 7.5, p);
    }
    canvas.restore();
  }

  void _paintDraw(Canvas canvas, Size s) {
    final easel = Rect.fromCenter(
      center: Offset(s.width * .5, s.height * .38),
      width: s.width * .48,
      height: s.height * .36,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(easel, const Radius.circular(8)),
      Paint()..color = const Color(0xFF141820),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(easel, const Radius.circular(8)),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = const Color(0xFFFFB86B),
    );
    final neon = Path()
      ..moveTo(easel.left + 12, easel.center.dy + 8)
      ..cubicTo(
        easel.left + 26,
        easel.top + 8,
        easel.center.dx,
        easel.bottom - 6,
        easel.right - 14,
        easel.top + 14,
      );
    canvas.drawPath(
      neon,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF42E8E0), Color(0xFFFF5C8A), Color(0xFFF5C96B)],
        ).createShader(easel),
    );
    // Palette dots
    final dots = [
      const Color(0xFFFF5C8A),
      const Color(0xFF42E8E0),
      const Color(0xFFF5C96B),
      const Color(0xFF7B61FF),
    ];
    for (var i = 0; i < dots.length; i++) {
      canvas.drawCircle(
        Offset(s.width * .32 + i * 16, s.height * .62),
        5,
        Paint()..color = dots[i],
      );
    }
  }

  void _paintUno(Canvas canvas, Size s) {
    final cards = [
      (Offset(s.width * .42, s.height * .40), -.26, const Color(0xFFE0484D)),
      (Offset(s.width * .56, s.height * .40), .20, const Color(0xFFE5BA63)),
    ];
    for (final (center, angle, color) in cards) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(angle);
      final card = Rect.fromCenter(center: Offset.zero, width: 38, height: 56);
      canvas.drawRRect(
        RRect.fromRectAndRadius(card, const Radius.circular(8)),
        Paint()..color = color,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(card, const Radius.circular(8)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5
          ..color = Colors.white.withValues(alpha: .9),
      );
      canvas.drawOval(
        Rect.fromCenter(center: Offset.zero, width: 28, height: 38),
        Paint()..color = Colors.white.withValues(alpha: .25),
      );
      canvas.restore();
    }
  }

  void _paintSnakes(Canvas canvas, Size s) {
    final path = Path()
      ..moveTo(s.width * .24, s.height * .56)
      ..cubicTo(
        s.width * .42,
        s.height * .22,
        s.width * .58,
        s.height * .68,
        s.width * .76,
        s.height * .28,
      );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 9
        ..strokeCap = StrokeCap.round
        ..shader = const LinearGradient(
          colors: [Color(0xFF3FD598), Color(0xFFE5BA63)],
        ).createShader(Offset.zero & s),
    );
    canvas.drawCircle(
      Offset(s.width * .76, s.height * .28),
      8,
      Paint()..color = const Color(0xFFE5BA63),
    );
  }

  void _paintCamel(Canvas canvas, Size s) {
    canvas.drawCircle(
      Offset(s.width * .5, s.height * .36),
      28,
      Paint()..color = TomiColors.accent.withValues(alpha: .22),
    );
    final dune = Path()
      ..moveTo(0, s.height * .62)
      ..quadraticBezierTo(s.width * .35, s.height * .40, s.width * .70, s.height * .56)
      ..quadraticBezierTo(s.width * .88, s.height * .62, s.width, s.height * .52)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close();
    canvas.drawPath(dune, Paint()..color = const Color(0xFF47331C));
    canvas.drawCircle(
      Offset(s.width * .5, s.height * .32),
      12,
      Paint()..color = const Color(0xFFF3D48B),
    );
  }

  void _paintRoulette(Canvas canvas, Size s) {
    final c = Offset(s.width * .5, s.height * .40);
    final rad = math.min(s.width, s.height) * .30;
    for (var i = 0; i < 8; i++) {
      canvas.drawArc(
        Rect.fromCircle(center: c, radius: rad),
        i * math.pi / 4,
        math.pi / 4,
        true,
        Paint()
          ..color = i.isEven ? const Color(0xFF1A1D26) : const Color(0xFFBF3048),
      );
    }
    canvas.drawCircle(
      c,
      rad,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3
        ..color = TomiColors.accent,
    );
    canvas.drawCircle(c, rad * .36, Paint()..color = const Color(0xFF282012));
    canvas.drawCircle(c, rad * .18, Paint()..color = TomiColors.accent);
  }

  @override
  bool shouldRepaint(covariant _GameArtPainter oldDelegate) =>
      oldDelegate.gameKey != gameKey;
}
