import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../accounts/account_controller.dart';
import '../accounts/account_models.dart';
import '../accounts/account_profile.dart';
import '../accounts/account_widgets.dart';
import '../design/tomi_theme.dart';
import '../identity/ranking_controller.dart';
import '../widgets.dart';
import 'room_models.dart';

class RoomLevelSpec {
  const RoomLevelSpec({
    required this.level,
    required this.charisma,
    required this.seats,
    required this.companionSeat,
    required this.maxModerators,
    required this.maxDeputies,
    required this.badgeLabel,
    required this.perkSummary,
  });
  final int level, charisma, seats, maxModerators, maxDeputies;
  final bool companionSeat;
  final String badgeLabel, perkSummary;
}

const roomLevelSpecs = <RoomLevelSpec>[
  RoomLevelSpec(
    level: 1,
    charisma: 0,
    seats: 4,
    companionSeat: false,
    maxModerators: 2,
    maxDeputies: 0,
    badgeLabel: 'وسام الحديد',
    perkSummary: '4 مقاعد مايك • 2 مشرفين',
  ),
  RoomLevelSpec(
    level: 2,
    charisma: 5000,
    seats: 4,
    companionSeat: true,
    maxModerators: 3,
    maxDeputies: 0,
    badgeLabel: 'بوصلة الفولاذ',
    perkSummary: 'مقعد جنب المالك • خلفية شركة (شفق تومي) • 3 مشرفين',
  ),
  RoomLevelSpec(
    level: 3,
    charisma: 25000,
    seats: 10,
    companionSeat: true,
    maxModerators: 4,
    maxDeputies: 0,
    badgeLabel: 'نجمة الفضة',
    perkSummary: '10 مقاعد مايك • 4 مشرفين',
  ),
  RoomLevelSpec(
    level: 4,
    charisma: 100000,
    seats: 10,
    companionSeat: true,
    maxModerators: 5,
    maxDeputies: 0,
    badgeLabel: 'نجمة البرونز',
    perkSummary: 'خلفية شركة (قصر الألماس) • 5 مشرفين',
  ),
  RoomLevelSpec(
    level: 5,
    charisma: 300000,
    seats: 10,
    companionSeat: true,
    maxModerators: 6,
    maxDeputies: 1,
    badgeLabel: 'نجمة النحاس الوردي',
    perkSummary: 'نائب روم (1) • 6 مشرفين',
  ),
  RoomLevelSpec(
    level: 6,
    charisma: 900000,
    seats: 12,
    companionSeat: true,
    maxModerators: 7,
    maxDeputies: 1,
    badgeLabel: 'نجمة الشامبانيا',
    perkSummary: '12 مقعد مايك • خلفية شركة (العرش الذهبي) • 7 مشرفين',
  ),
  RoomLevelSpec(
    level: 7,
    charisma: 2000000,
    seats: 12,
    companionSeat: true,
    maxModerators: 8,
    maxDeputies: 2,
    badgeLabel: 'النجمة الملكية',
    perkSummary: 'خلفية شركة (أجنحة اللهب) • 2 نواب • 8 مشرفين',
  ),
  RoomLevelSpec(
    level: 8,
    charisma: 5600000,
    seats: 18,
    companionSeat: true,
    maxModerators: 8,
    maxDeputies: 3,
    badgeLabel: 'نجمة الإمبراطور',
    perkSummary: '18 مقعد مايك • 3 نواب • 8 مشرفين',
  ),
  RoomLevelSpec(
    level: 9,
    charisma: 12000000,
    seats: 18,
    companionSeat: true,
    maxModerators: 9,
    maxDeputies: 4,
    badgeLabel: 'أجنحة التاج الذهبي',
    perkSummary: 'خلفية مخصصة من مالك الروم • 4 نواب • 9 مشرفين',
  ),
  RoomLevelSpec(
    level: 10,
    charisma: 30000000,
    seats: 24,
    companionSeat: true,
    maxModerators: 10,
    maxDeputies: 5,
    badgeLabel: 'التاج الأسطوري المجنّح',
    perkSummary: '24 مقعد مايك • 5 نواب • 10 مشرفين',
  ),
];

class RoomBackgroundSpec {
  const RoomBackgroundSpec({
    required this.id,
    required this.name,
    required this.minLevel,
    required this.colors,
    this.company = false,
    this.custom = false,
  });
  final String id, name;
  final int minLevel;
  final List<Color> colors;
  final bool company, custom;
}

const roomBackgroundSpecs = <RoomBackgroundSpec>[
  RoomBackgroundSpec(
    id: 'ocean',
    name: 'المحيط الليلي',
    minLevel: 1,
    colors: [Color(0xFF0A1428), Color(0xFF12233E), Color(0xFF09111F)],
  ),
  RoomBackgroundSpec(
    id: 'dusk',
    name: 'الغروب البنفسجي',
    minLevel: 1,
    colors: [Color(0xFF281242), Color(0xFF562564), Color(0xFF170D28)],
  ),
  RoomBackgroundSpec(
    id: 'forest',
    name: 'الغابة الهادئة',
    minLevel: 1,
    colors: [Color(0xFF07252B), Color(0xFF125452), Color(0xFF071824)],
  ),
  RoomBackgroundSpec(
    id: 'midnight',
    name: 'منتصف الليل',
    minLevel: 1,
    colors: [Color(0xFF090E22), Color(0xFF1D294D), Color(0xFF070B1A)],
  ),
  RoomBackgroundSpec(
    id: 'company_aurora',
    name: 'شفق تومي الملكي',
    minLevel: 2,
    company: true,
    colors: [Color(0xFF072A3A), Color(0xFF0F6B74), Color(0xFF1A1F4A)],
  ),
  RoomBackgroundSpec(
    id: 'company_diamond',
    name: 'قصر الألماس',
    minLevel: 4,
    company: true,
    colors: [Color(0xFF0E1D45), Color(0xFF1E4D8A), Color(0xFF2A1F5E)],
  ),
  RoomBackgroundSpec(
    id: 'company_royal',
    name: 'العرش الذهبي',
    minLevel: 6,
    company: true,
    colors: [Color(0xFF241A0B), Color(0xFF5E4212), Color(0xFF17131B)],
  ),
  RoomBackgroundSpec(
    id: 'company_phoenix',
    name: 'أجنحة اللهب',
    minLevel: 7,
    company: true,
    colors: [Color(0xFF2B0B14), Color(0xFF7B2118), Color(0xFF1A0F24)],
  ),
  RoomBackgroundSpec(
    id: 'custom',
    name: 'خلفية المالك المخصصة',
    minLevel: 9,
    custom: true,
    colors: [Color(0xFF1C1628), Color(0xFF3E2949), Color(0xFF101322)],
  ),
];

RoomBackgroundSpec roomBackgroundSpec(String id) => roomBackgroundSpecs
    .firstWhere((b) => b.id == id, orElse: () => roomBackgroundSpecs.first);

String formatCompactCount(int value) {
  if (value >= 1000000) {
    final m = value / 1000000;
    return m == m.roundToDouble()
        ? '${m.round()}M'
        : '${m.toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    final k = value / 1000;
    return k == k.roundToDouble()
        ? '${k.round()}K'
        : '${k.toStringAsFixed(1)}K';
  }
  return '$value';
}

String formatNumberWithCommas(int value) {
  final negative = value < 0;
  final digits = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) buf.write(',');
    buf.write(digits[i]);
  }
  return negative ? '-$buf' : buf.toString();
}

/// Official TOMI Room Level 1–10 Medallion (`قالب شارات مستويات الغرف — tomi`):
/// L1 Iron diamond, L2 Steel double-ring compass, L3 Silver octagram,
/// L4 Bronze octagram, L5 Rose-copper octagram, L6 Champagne octagram,
/// L7 Royal gold crimson-core octagram, L8 Imperial gold octagram + 4 studs,
/// L9 Golden winged crown diamond, L10 Supreme platinum-gold winged crown.
class RoomLevelMedallion extends StatelessWidget {
  const RoomLevelMedallion(
    this.level, {
    super.key,
    this.size = 48,
    this.showNumber = true,
    this.heroGlow = false,
  });

  final int level;
  final double size;
  final bool showNumber;
  final bool heroGlow;

  @override
  Widget build(BuildContext context) {
    final clamped = level.clamp(1, 10);
    final style = _levelStyle(clamped);
    final hasWings = clamped >= 9;
    final paintWidth = hasWings ? size * 1.24 : size;
    final paintHeight = hasWings ? size * 1.08 : size;
    final fontSize = clamped == 10 ? size * 0.29 : size * 0.36;

    return MediaQuery.withNoTextScaling(
      child: SizedBox(
        width: paintWidth,
        height: paintHeight,
        child: Stack(
          alignment: Alignment.center,
          clipBehavior: Clip.none,
          children: [
            if (heroGlow)
              Container(
                width: size * 1.15,
                height: size * 1.15,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      style.glow.withValues(alpha: .42),
                      style.glow.withValues(alpha: .10),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            Positioned.fill(
              child: CustomPaint(painter: _TomiLevelMedallionPainter(clamped)),
            ),
            if (showNumber)
              Padding(
                padding: EdgeInsets.only(top: hasWings ? size * 0.14 : 0),
                child: Text(
                  '$clamped',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                    height: 1.0,
                    color: _medallionNumberColor(clamped),
                    shadows: [
                      Shadow(
                        color: Colors.black.withValues(alpha: .88),
                        blurRadius: math.max(2, size * 0.08),
                        offset: const Offset(0, 1),
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Color _medallionNumberColor(int level) => switch (level) {
  1 || 2 || 3 => const Color(0xFFE6EDF5),
  4 => const Color(0xFFF3C696),
  5 => const Color(0xFFFFD8C2),
  6 => const Color(0xFFFFF1D0),
  7 || 8 => const Color(0xFFFFF6CC),
  _ => const Color(0xFFFFFDF0),
};

class RoomLevelBadge extends StatelessWidget {
  const RoomLevelBadge(
    this.level, {
    super.key,
    this.compact = false,
    this.showLabel = false,
    this.arabicTitle = false,
    this.onTap,
  });
  final int level;
  final bool compact, showLabel, arabicTitle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final clamped = level.clamp(1, 10);
    final spec = roomLevelSpecs[clamped - 1];
    final style = _levelStyle(clamped);
    final medallionSize = compact ? 18.0 : 22.0;
    final labelText = arabicTitle || !showLabel
        ? 'مستوى $clamped'
        : 'مستوى $clamped • ${spec.badgeLabel}';

    final badge = MediaQuery.withNoTextScaling(
      child: Container(
        key: ValueKey('room-level-badge-$clamped'),
        padding: EdgeInsets.fromLTRB(
          compact ? 8 : 10,
          compact ? 2.5 : 4,
          compact ? 5 : 6,
          compact ? 2.5 : 4,
        ),
        decoration: BoxDecoration(
          gradient: arabicTitle
              ? const LinearGradient(
                  colors: [Color(0xFF342A18), Color(0xFF1E1911)],
                )
              : LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: style.gradient,
                ),
          borderRadius: BorderRadius.circular(TomiRadius.pill),
          border: Border.all(
            color: arabicTitle
                ? style.border.withValues(alpha: .78)
                : style.border,
            width: clamped >= 7 || arabicTitle ? 1.15 : 1.0,
          ),
          boxShadow: clamped >= 5 && !arabicTitle
              ? [
                  BoxShadow(
                    color: style.glow.withValues(
                      alpha: clamped >= 9 ? .42 : .24,
                    ),
                    blurRadius: clamped >= 9 ? 12 : 7,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: AlignmentDirectional.centerStart,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              RoomLevelMedallion(
                clamped,
                size: medallionSize,
                showNumber: !compact,
              ),
              SizedBox(width: compact ? 4 : 6),
              Text(
                labelText,
                style: TextStyle(
                  color: arabicTitle ? const Color(0xFFF6D379) : style.textColor,
                  fontSize: compact ? 10.5 : 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    if (onTap == null) return badge;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TomiRadius.pill),
      child: badge,
    );
  }
}

class _LevelStyle {
  const _LevelStyle({
    required this.gradient,
    required this.border,
    required this.glow,
    required this.textColor,
  });
  final List<Color> gradient;
  final Color border, glow, textColor;
}

_LevelStyle _levelStyle(int level) => switch (level) {
  1 => const _LevelStyle(
    gradient: [Color(0xFF3E444E), Color(0xFF232830)],
    border: Color(0xFF8A94A3),
    glow: Color(0xFF64748B),
    textColor: Color(0xFFF1F5F9),
  ),
  2 => const _LevelStyle(
    gradient: [Color(0xFF3B4A5B), Color(0xFF1E2631)],
    border: Color(0xFF9FB4CB),
    glow: Color(0xFF64748B),
    textColor: Color(0xFFF1F5F9),
  ),
  3 => const _LevelStyle(
    gradient: [Color(0xFF4F5D6E), Color(0xFF28313D)],
    border: Color(0xFFC4D1DF),
    glow: Color(0xFF94A3B8),
    textColor: Color(0xFFF8FAFC),
  ),
  4 => const _LevelStyle(
    gradient: [Color(0xFF6E4325), Color(0xFF351E10)],
    border: Color(0xFFD59B66),
    glow: Color(0xFFB46935),
    textColor: Color(0xFFFFF1E2),
  ),
  5 => const _LevelStyle(
    gradient: [Color(0xFF7B4837), Color(0xFF3B2018)],
    border: Color(0xFFE7A98E),
    glow: Color(0xFFD08568),
    textColor: Color(0xFFFFF1EA),
  ),
  6 => const _LevelStyle(
    gradient: [Color(0xFF6C5939), Color(0xFF342A1B)],
    border: Color(0xFFE4CFA2),
    glow: Color(0xFFCBB07A),
    textColor: Color(0xFFFFF9EB),
  ),
  7 => const _LevelStyle(
    gradient: [Color(0xFF5A3E14), Color(0xFF2E1216)],
    border: Color(0xFFF1C666),
    glow: Color(0xFFE5AA3E),
    textColor: Color(0xFFFFF4CC),
  ),
  8 => const _LevelStyle(
    gradient: [Color(0xFF785216), Color(0xFF3B260A)],
    border: Color(0xFFFAD774),
    glow: Color(0xFFF5B83D),
    textColor: Color(0xFFFFF9DC),
  ),
  9 => const _LevelStyle(
    gradient: [Color(0xFF634817), Color(0xFF1F1D21)],
    border: Color(0xFFFDE07A),
    glow: Color(0xFFF4BF45),
    textColor: Color(0xFFFFFBEB),
  ),
  _ => const _LevelStyle(
    gradient: [Color(0xFF6D5829), Color(0xFF20222A)],
    border: Color(0xFFFFF1B8),
    glow: Color(0xFFFDE68A),
    textColor: Color(0xFFFFFEF2),
  ),
};

class _TomiLevelMedallionPainter extends CustomPainter {
  const _TomiLevelMedallionPainter(this.level);
  final int level;

  Path _squarePath(Offset c, double half, {double angle = 0}) {
    final p = Path();
    for (var i = 0; i < 4; i++) {
      final a = angle + math.pi / 4 + i * math.pi / 2;
      final r = half * math.sqrt2;
      final pt = Offset(c.dx + math.cos(a) * r, c.dy + math.sin(a) * r);
      if (i == 0) {
        p.moveTo(pt.dx, pt.dy);
      } else {
        p.lineTo(pt.dx, pt.dy);
      }
    }
    return p..close();
  }

  void _drawSparkle(Canvas canvas, Offset center, double radius, Color color) {
    final p = Path()
      ..moveTo(center.dx, center.dy - radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx + radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy + radius)
      ..quadraticBezierTo(center.dx, center.dy, center.dx - radius, center.dy)
      ..quadraticBezierTo(center.dx, center.dy, center.dx, center.dy - radius)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  void _drawOctagram(
    Canvas canvas,
    Offset c,
    double r, {
    required List<Color> metalColors,
    required Color highlight,
    required Color shadow,
    required List<Color> coreColors,
    bool doubleRim = false,
  }) {
    final rect = Rect.fromCircle(center: c, radius: r);
    final metalShader = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: metalColors,
    ).createShader(rect);

    final sq = _squarePath(c, r * 0.60, angle: 0);
    final dia = _squarePath(c, r * 0.60, angle: math.pi / 4);

    canvas.drawPath(sq, Paint()..shader = metalShader);
    canvas.drawPath(dia, Paint()..shader = metalShader);

    final rimStroke = Paint()
      ..color = highlight.withValues(alpha: .88)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, r * 0.045);
    canvas.drawPath(sq, rimStroke);
    canvas.drawPath(dia, rimStroke);

    // Inner recessed bevel frame.
    final innerSq = _squarePath(c, r * 0.46, angle: 0);
    final innerDia = _squarePath(c, r * 0.46, angle: math.pi / 4);
    final groovePaint = Paint()
      ..color = shadow.withValues(alpha: .86)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, r * 0.075);
    canvas.drawPath(innerSq, groovePaint);
    canvas.drawPath(innerDia, groovePaint);

    if (doubleRim) {
      final glintPaint = Paint()
        ..color = highlight.withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.028);
      canvas.drawPath(innerSq, glintPaint);
      canvas.drawPath(innerDia, glintPaint);
    }

    // Core dark medallion.
    final core = _squarePath(c, r * 0.40, angle: math.pi / 4);
    canvas.drawPath(
      core,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.2, -0.3),
          colors: coreColors,
        ).createShader(Rect.fromCircle(center: c, radius: r * 0.56)),
    );
    canvas.drawPath(
      core,
      Paint()
        ..color = highlight.withValues(alpha: .55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.03),
    );
  }

  void _drawWing(
    Canvas canvas,
    Offset c,
    double r, {
    required double dir,
    required List<Color> colors,
    required Color stroke,
    required int feathers,
  }) {
    final shader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: colors,
    ).createShader(Rect.fromCircle(center: c, radius: r * 1.15));
    final fill = Paint()..shader = shader;
    final edge = Paint()
      ..color = stroke
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, r * 0.025);

    for (var i = 0; i < feathers; i++) {
      final t = i / (feathers - 1);
      final tipX = c.dx + dir * r * (1.16 - t * 0.16);
      final tipY = c.dy - r * (0.34 - t * 0.42);
      final baseX = c.dx + dir * r * 0.44;
      final baseY = c.dy - r * (0.04 - t * 0.24);
      final ctrlX = c.dx + dir * r * (0.86 - t * 0.10);
      final ctrlY = tipY + r * 0.12;
      final blade = Path()
        ..moveTo(baseX, baseY - r * 0.08)
        ..quadraticBezierTo(ctrlX, tipY - r * 0.08, tipX, tipY)
        ..quadraticBezierTo(ctrlX, ctrlY + r * 0.08, baseX, baseY + r * 0.12)
        ..close();
      canvas.drawPath(blade, fill);
      canvas.drawPath(blade, edge);
    }
  }

  void _drawCrown(
    Canvas canvas,
    Offset c,
    double r, {
    required bool fivePoints,
    required List<Color> colors,
    required Color stroke,
  }) {
    final w = fivePoints ? r * 0.72 : r * 0.56;
    final h = fivePoints ? r * 0.42 : r * 0.34;
    final baseY = c.dy - r * 0.56;
    final p = Path()..moveTo(c.dx - w / 2, baseY);
    if (fivePoints) {
      p
        ..lineTo(c.dx - w * 0.56, baseY - h * 0.72)
        ..lineTo(c.dx - w * 0.27, baseY - h * 0.32)
        ..lineTo(c.dx - w * 0.18, baseY - h * 0.85)
        ..lineTo(c.dx - w * 0.05, baseY - h * 0.40)
        ..lineTo(c.dx, baseY - h * 1.12)
        ..lineTo(c.dx + w * 0.05, baseY - h * 0.40)
        ..lineTo(c.dx + w * 0.18, baseY - h * 0.85)
        ..lineTo(c.dx + w * 0.27, baseY - h * 0.32)
        ..lineTo(c.dx + w * 0.56, baseY - h * 0.72)
        ..lineTo(c.dx + w / 2, baseY)
        ..close();
    } else {
      p
        ..lineTo(c.dx - w * 0.52, baseY - h * 0.72)
        ..lineTo(c.dx - w * 0.18, baseY - h * 0.28)
        ..lineTo(c.dx, baseY - h * 1.05)
        ..lineTo(c.dx + w * 0.18, baseY - h * 0.28)
        ..lineTo(c.dx + w * 0.52, baseY - h * 0.72)
        ..lineTo(c.dx + w / 2, baseY)
        ..close();
    }
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Rect.fromLTWH(c.dx - w / 2, baseY - h * 1.1, w, h * 1.2)),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = stroke
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.03),
    );
    canvas.drawCircle(
      Offset(c.dx, baseY - h * 0.22),
      math.max(1.2, r * 0.065),
      Paint()..color = const Color(0xFF1F242D),
    );
  }

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(
      size.width / 2,
      level >= 9 ? size.height * 0.58 : size.height / 2,
    );
    final r = math.min(size.width, size.height) * (level >= 9 ? 0.42 : 0.48);

    switch (level) {
      case 1:
        // Gunmetal iron diamond with small square corner spurs peeking behind.
        final iron = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF8C94A0), Color(0xFF474E59), Color(0xFF282C33)],
          ).createShader(Rect.fromCircle(center: c, radius: r));
        canvas.drawPath(_squarePath(c, r * 0.50, angle: 0), iron);
        final outerDia = _squarePath(c, r * 0.64, angle: math.pi / 4);
        canvas.drawPath(outerDia, iron);
        canvas.drawPath(
          outerDia,
          Paint()
            ..color = const Color(0xFFB3BCC8).withValues(alpha: .7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.8, r * 0.045),
        );
        final core = _squarePath(c, r * 0.44, angle: math.pi / 4);
        canvas.drawPath(
          core,
          Paint()
            ..shader = const LinearGradient(
              colors: [Color(0xFF3A404A), Color(0xFF1D2127)],
            ).createShader(Rect.fromCircle(center: c, radius: r * 0.6)),
        );
        canvas.drawPath(
          core,
          Paint()
            ..color = const Color(0xFF9AA3B2).withValues(alpha: .5)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.6, r * 0.025),
        );
        break;
      case 2:
        // Steel double-ring compass with 4 cardinal diamond studs.
        final steelShader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFCAD6E2), Color(0xFF6B798B), Color(0xFF3A4452)],
        ).createShader(Rect.fromCircle(center: c, radius: r));
        canvas.drawCircle(
          c,
          r * 0.80,
          Paint()
            ..shader = steelShader
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.14,
        );
        canvas.drawCircle(
          c,
          r * 0.62,
          Paint()
            ..color = const Color(0xFF1B212B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.06,
        );
        canvas.drawCircle(
          c,
          r * 0.56,
          Paint()
            ..color = const Color(0xFF94A5B8).withValues(alpha: .7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * 0.045,
        );
        canvas.drawPath(
          _squarePath(c, r * 0.40, angle: math.pi / 4),
          Paint()..color = const Color(0xFF212834),
        );
        for (var i = 0; i < 4; i++) {
          final a = i * math.pi / 2;
          final studC = Offset(
            c.dx + math.cos(a) * r * 0.78,
            c.dy + math.sin(a) * r * 0.78,
          );
          final stud = _squarePath(studC, r * 0.12, angle: math.pi / 4);
          canvas.drawPath(stud, Paint()..shader = steelShader);
          canvas.drawPath(
            stud,
            Paint()
              ..color = const Color(0xFFE2EBF4).withValues(alpha: .8)
              ..style = PaintingStyle.stroke
              ..strokeWidth = math.max(0.6, r * 0.025),
          );
        }
        break;
      case 3:
        _drawOctagram(
          canvas,
          c,
          r,
          metalColors: const [Color(0xFFEDF3F8), Color(0xFF8C9BAE), Color(0xFF3E4856)],
          highlight: const Color(0xFFF1F5F9),
          shadow: const Color(0xFF1B212B),
          coreColors: const [Color(0xFF475364), Color(0xFF1F252F)],
        );
        break;
      case 4:
        _drawOctagram(
          canvas,
          c,
          r,
          metalColors: const [Color(0xFFEBB47E), Color(0xFF995B2E), Color(0xFF4E2A12)],
          highlight: const Color(0xFFFFD8B0),
          shadow: const Color(0xFF261206),
          coreColors: const [Color(0xFF6B3E1F), Color(0xFF2B170B)],
          doubleRim: true,
        );
        break;
      case 5:
        _drawOctagram(
          canvas,
          c,
          r,
          metalColors: const [Color(0xFFFCD8C0), Color(0xFFCC7F5E), Color(0xFF6A3623)],
          highlight: const Color(0xFFFFEBDD),
          shadow: const Color(0xFF30150B),
          coreColors: const [Color(0xFF8A4F38), Color(0xFF321A12)],
          doubleRim: true,
        );
        break;
      case 6:
        _drawOctagram(
          canvas,
          c,
          r,
          metalColors: const [Color(0xFFFCF0CE), Color(0xFFC5A46D), Color(0xFF69522F)],
          highlight: const Color(0xFFFFF8E2),
          shadow: const Color(0xFF2A2112),
          coreColors: const [Color(0xFF7B6442), Color(0xFF2A2218)],
          doubleRim: true,
        );
        break;
      case 7:
        _drawOctagram(
          canvas,
          c,
          r,
          metalColors: const [Color(0xFFFFF0A8), Color(0xFFD69E39), Color(0xFF785112)],
          highlight: const Color(0xFFFFF6C9),
          shadow: const Color(0xFF3A1214),
          coreColors: const [Color(0xFF47151A), Color(0xFF14131A)],
          doubleRim: true,
        );
        _drawSparkle(canvas, Offset(c.dx + r * 0.68, c.dy - r * 0.64), r * 0.14, const Color(0xFFFFF3B8));
        _drawSparkle(canvas, Offset(c.dx - r * 0.72, c.dy + r * 0.56), r * 0.10, const Color(0xFFFFE590));
        break;
      case 8:
        _drawOctagram(
          canvas,
          c,
          r * 0.94,
          metalColors: const [Color(0xFFFFF5B8), Color(0xFFE6AC3A), Color(0xFF8A5912)],
          highlight: const Color(0xFFFFF9CE),
          shadow: const Color(0xFF3E2607),
          coreColors: const [Color(0xFF664413), Color(0xFF23190B)],
          doubleRim: true,
        );
        for (var i = 0; i < 4; i++) {
          final a = math.pi / 4 + i * math.pi / 2;
          final sc = Offset(
            c.dx + math.cos(a) * r * 0.84,
            c.dy + math.sin(a) * r * 0.84,
          );
          final stud = _squarePath(sc, r * 0.11, angle: math.pi / 4);
          canvas.drawPath(stud, Paint()..color = const Color(0xFFFDE07A));
        }
        _drawSparkle(canvas, Offset(c.dx - r * 0.86, c.dy - r * 0.25), r * 0.13, const Color(0xFFFFF6C2));
        _drawSparkle(canvas, Offset(c.dx + r * 0.88, c.dy + r * 0.22), r * 0.11, const Color(0xFFFFEA99));
        break;
      case 9:
        const goldWing = [Color(0xFFFFF4BC), Color(0xFFDDA135), Color(0xFF7D5410)];
        _drawWing(canvas, c, r, dir: -1, colors: goldWing, stroke: const Color(0xFF5A3B08), feathers: 3);
        _drawWing(canvas, c, r, dir: 1, colors: goldWing, stroke: const Color(0xFF5A3B08), feathers: 3);
        _drawOctagram(
          canvas,
          c,
          r * 0.86,
          metalColors: const [Color(0xFFFFF3B5), Color(0xFFE0A639), Color(0xFF754E10)],
          highlight: const Color(0xFFFFF9CF),
          shadow: const Color(0xFF281C08),
          coreColors: const [Color(0xFF1F2636), Color(0xFF0C1018)],
          doubleRim: true,
        );
        _drawCrown(
          canvas,
          c,
          r,
          fivePoints: false,
          colors: const [Color(0xFFFFF6BE), Color(0xFFE0A739), Color(0xFF8A5D12)],
          stroke: const Color(0xFF563806),
        );
        _drawSparkle(canvas, Offset(c.dx + r * 0.84, c.dy - r * 0.56), r * 0.14, const Color(0xFFFFF8CC));
        _drawSparkle(canvas, Offset(c.dx - r * 0.84, c.dy + r * 0.50), r * 0.11, const Color(0xFFFFEB9E));
        break;
      default:
        const platWing = [Color(0xFFFFFFFF), Color(0xFFF6E3AB), Color(0xFFC8963A)];
        _drawWing(canvas, c, r, dir: -1, colors: platWing, stroke: const Color(0xFF8A6520), feathers: 4);
        _drawWing(canvas, c, r, dir: 1, colors: platWing, stroke: const Color(0xFF8A6520), feathers: 4);
        _drawOctagram(
          canvas,
          c,
          r * 0.88,
          metalColors: const [Color(0xFFFFFFFF), Color(0xFFF7E2A5), Color(0xFFC59337)],
          highlight: Colors.white,
          shadow: const Color(0xFF3E2B0D),
          coreColors: const [Color(0xFF222938), Color(0xFF0B0E16)],
          doubleRim: true,
        );
        _drawCrown(
          canvas,
          c,
          r * 1.02,
          fivePoints: true,
          colors: const [Color(0xFFFFFFFF), Color(0xFFFBE18C), Color(0xFFB88022)],
          stroke: const Color(0xFF6B480C),
        );
        _drawSparkle(canvas, Offset(c.dx - r * 0.92, c.dy - r * 0.62), r * 0.16, Colors.white);
        _drawSparkle(canvas, Offset(c.dx + r * 0.96, c.dy - r * 0.52), r * 0.14, const Color(0xFFFFF6C7));
        _drawSparkle(canvas, Offset(c.dx + r * 0.72, c.dy + r * 0.68), r * 0.12, const Color(0xFFFFF2B8));
        _drawSparkle(canvas, Offset(c.dx - r * 0.78, c.dy + r * 0.64), r * 0.10, Colors.white);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _TomiLevelMedallionPainter oldDelegate) =>
      oldDelegate.level != level;
}

/// Displays strictly the top 3 room supporters as circular metallic orbs in the header.
/// Tapping opens the full daily/weekly/all-time supporter leaderboard sheet.
class RoomSupporterOrbs extends StatelessWidget {
  const RoomSupporterOrbs({
    super.key,
    required this.supporters,
    required this.onTap,
  });
  final List<RoomSupporter> supporters;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final top = supporters.take(3).toList();
    RoomSupporter? at(int i) => i < top.length ? top[i] : null;
    return MediaQuery.withNoTextScaling(
      child: Semantics(
        button: true,
        label: 'داعمو الغرفة',
        child: InkWell(
          key: const Key('room-supporter-orbs'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.fromLTRB(7, 4, 7, 3),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  const Color(0xFF1A1E2B).withValues(alpha: .86),
                  const Color(0xFF0E1119).withValues(alpha: .82),
                ],
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFD9A74A).withValues(alpha: .46),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFD9A74A).withValues(alpha: .16),
                  blurRadius: 10,
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 80,
                  height: 36,
                  child: Stack(
                    alignment: Alignment.center,
                    clipBehavior: Clip.none,
                    children: [
                      // #2 Silver (Left)
                      Positioned(
                        left: 0,
                        top: 9,
                        child: _orb(
                          rank: 2,
                          size: 25,
                          ring: const Color(0xFFD5DFEC),
                          supporter: at(1),
                        ),
                      ),
                      // #3 Bronze (Right)
                      Positioned(
                        right: 0,
                        top: 9,
                        child: _orb(
                          rank: 3,
                          size: 25,
                          ring: const Color(0xFFE09768),
                          supporter: at(2),
                        ),
                      ),
                      // #1 Royal Gold (Center Elevated + Crown)
                      Positioned(
                        top: 4,
                        child: _orb(
                          rank: 1,
                          size: 31,
                          ring: const Color(0xFFF6D379),
                          supporter: at(0),
                        ),
                      ),
                      const Positioned(
                        top: -5,
                        child: Icon(
                          Icons.workspace_premium_rounded,
                          size: 13.5,
                          color: Color(0xFFFDE047),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                const Text(
                  'أبرز 3',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF3D48B),
                    height: 1.0,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _orb({
    required int rank,
    required double size,
    required Color ring,
    required RoomSupporter? supporter,
  }) => Stack(
    alignment: Alignment.bottomCenter,
    clipBehavior: Clip.none,
    children: [
      Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(rank == 1 ? 1.8 : 1.4),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [ring, ring.withValues(alpha: .55), ring],
          ),
          boxShadow: [
            BoxShadow(
              color: ring.withValues(alpha: rank == 1 ? .48 : .22),
              blurRadius: rank == 1 ? 9 : 4,
            ),
          ],
        ),
        child: Container(
          decoration: const BoxDecoration(
            shape: BoxShape.circle,
            color: Color(0xFF141822),
          ),
          child: supporter == null
              ? Icon(
                  Icons.person_rounded,
                  size: size * .54,
                  color: ring.withValues(alpha: .88),
                )
              : ClipOval(
                  child: AccountAvatar(supporter.user, size: size - 4),
                ),
        ),
      ),
      Positioned(
        bottom: -3,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: .4),
          decoration: BoxDecoration(
            color: ring,
            borderRadius: BorderRadius.circular(5),
            border: Border.all(color: const Color(0xFF0B111E), width: .8),
          ),
          child: Text(
            '$rank',
            style: const TextStyle(
              fontSize: 7.5,
              fontWeight: FontWeight.w900,
              color: Color(0xFF0B111E),
              height: 1.0,
            ),
          ),
        ),
      ),
    ],
  );
}

Future<void> showRoomSupportersSheet(
  BuildContext context,
  AccountController accounts,
  VoiceRoom room,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  backgroundColor: const Color(0xFF0E1119),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (_) => _RoomSupportersSheet(accounts: accounts, room: room),
);

class _RoomSupportersSheet extends StatefulWidget {
  const _RoomSupportersSheet({required this.accounts, required this.room});
  final AccountController accounts;
  final VoiceRoom room;
  @override
  State<_RoomSupportersSheet> createState() => _RoomSupportersSheetState();
}

class _RoomSupportersSheetState extends State<_RoomSupportersSheet> {
  static const _obsidianCard = Color(0xFF151924);
  static const _gold = Color(0xFFD9A74A);
  static const _goldBright = Color(0xFFF6D379);

  late final model = RankingController(
    widget.accounts,
    roomId: widget.room.id,
  );
  @override
  void initState() {
    super.initState();
    unawaited(model.load(selected: 'daily'));
  }

  @override
  void dispose() {
    model.dispose();
    super.dispose();
  }

  void openUser(AccountUser user) {
    if (user.id == widget.accounts.user?.id) return;
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            UserAccountPage(accounts: widget.accounts, initialUser: user),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: model,
    builder: (context, _) {
      final top3 = model.leaders.take(3).toList();
      final myPoints = (model.data?['myPoints'] as num?)?.toInt() ?? 0;
      final myCharisma = (myPoints * 0.2).floor();
      return Container(
        height: MediaQuery.sizeOf(context).height * .84,
        decoration: BoxDecoration(
          color: const Color(0xFF0E1119),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(
            top: BorderSide(color: _gold.withValues(alpha: .32), width: 1),
          ),
        ),
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 12),
              child: Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF332713), Color(0xFF1A1610)],
                      ),
                      border: Border.all(
                        color: _gold.withValues(alpha: .55),
                        width: 1.1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: _gold.withValues(alpha: .18),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: _goldBright,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 3,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            const Text(
                              'داعمو الغرفة',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: Colors.white,
                              ),
                            ),
                            if (model.data != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: _gold.withValues(alpha: .16),
                                  borderRadius: BorderRadius.circular(10),
                                  border: Border.all(
                                    color: _gold.withValues(alpha: .42),
                                    width: .8,
                                  ),
                                ),
                                child: Text(
                                  '${model.leaders.length} داعم',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: _goldBright,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.room.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFFB5AEA0),
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.room.advanced)
                    RoomLevelMedallion(widget.room.level ?? 1, size: 38),
                ],
              ),
            ),
            // Royal Obsidian & Gold Period Switcher
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: _obsidianCard,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: _gold.withValues(alpha: .28),
                    width: 1,
                  ),
                ),
                child: Row(
                  children: [
                    for (final (value, label) in const [
                      ('daily', 'يومي'),
                      ('weekly', 'أسبوعي'),
                      ('all', 'كلي'),
                    ])
                      Expanded(
                        child: _periodTab(
                          key: Key('supporters-tab-$value'),
                          label: label,
                          selected: model.period == value,
                          onTap: () => model.load(selected: value),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            if (model.loading && model.data == null)
              const LinearProgressIndicator(
                minHeight: 2,
                color: _goldBright,
                backgroundColor: Color(0xFF1E2332),
              ),
            if (model.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AccountErrorMessage(model.error!),
              ),
            Expanded(
              child: RefreshIndicator(
                color: _goldBright,
                backgroundColor: _obsidianCard,
                onRefresh: model.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 26),
                  children: [
                    if (model.data != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topRight,
                            end: Alignment.bottomLeft,
                            colors: [Color(0xFF251E12), Color(0xFF141824)],
                          ),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: _gold.withValues(alpha: .35),
                          ),
                        ),
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 10,
                          runSpacing: 4,
                          children: [
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  Icons.monetization_on_rounded,
                                  size: 16,
                                  color: _goldBright,
                                ),
                                const SizedBox(width: 6),
                                Flexible(
                                  child: Text(
                                    'مجموع دعمك: ${formatNumberWithCommas(myPoints)} كوينز',
                                    style: const TextStyle(
                                      color: _goldBright,
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFF12303B),
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: const Color(0xFF38BDF8)
                                      .withValues(alpha: .42),
                                ),
                              ),
                              child: Text(
                                '+${formatNumberWithCommas(myCharisma)} كارزما',
                                style: const TextStyle(
                                  color: Color(0xFF7DD3FC),
                                  fontWeight: FontWeight.w800,
                                  fontSize: 11.5,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (top3.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: [
                          for (final idx in [1, 0, 2])
                            Expanded(
                              child: idx < top3.length
                                  ? _podiumTile(top3[idx], idx + 1)
                                  : const SizedBox(),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 16),
                    if (model.leaders.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.groups_rounded,
                              size: 16,
                              color: _goldBright,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                'جميع الداعمين (${model.leaders.length})',
                                style: const TextStyle(
                                  color: Color(0xFFF3D48B),
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              switch (model.period) {
                                'daily' => 'اليوم',
                                'weekly' => 'هذا الأسبوع',
                                _ => 'كل الأوقات',
                              },
                              style: const TextStyle(
                                color: Color(0xFF94A3B8),
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    if (!model.loading &&
                        model.error == null &&
                        model.leaders.isEmpty)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 34,
                        ),
                        decoration: BoxDecoration(
                          color: _obsidianCard,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: Colors.white10),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.card_giftcard_rounded,
                              size: 36,
                              color: Color(0xFF7B7364),
                            ),
                            SizedBox(height: 10),
                            Text(
                              'لا يوجد داعمُون في هذه الفترة بعد؛ أرسل أول هدية للغرفة!',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFFB5AEA0),
                                fontSize: 13,
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (final row in model.leaders) _supporterRow(row),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _periodTab({
    required Key key,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) => InkWell(
    key: key,
    onTap: onTap,
    borderRadius: BorderRadius.circular(12),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
      decoration: BoxDecoration(
        gradient: selected
            ? const LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [Color(0xFFF6D379), Color(0xFFC88B2E)],
              )
            : null,
        borderRadius: BorderRadius.circular(12),
        boxShadow: selected
            ? [
                BoxShadow(
                  color: _gold.withValues(alpha: .32),
                  blurRadius: 8,
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
          color: selected ? const Color(0xFF231604) : const Color(0xFFB5AEA0),
        ),
      ),
    ),
  );

  Widget _podiumTile(Map<String, dynamic> row, int rank) {
    final user = AccountUser.fromJson(row['user'] as Map<String, dynamic>);
    final points = (row['points'] as num?)?.toInt() ?? 0;
    final color = switch (rank) {
      1 => _goldBright,
      2 => const Color(0xFFD5DFEC),
      _ => const Color(0xFFE09768),
    };
    final bgTop = switch (rank) {
      1 => const Color(0xFF332611),
      2 => const Color(0xFF202735),
      _ => const Color(0xFF2A1D16),
    };
    return InkWell(
      onTap: () => openUser(user),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: EdgeInsets.fromLTRB(6, rank == 1 ? 12 : 10, 6, 10),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [bgTop, const Color(0xFF131722)],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withValues(alpha: rank == 1 ? .68 : .38),
            width: rank == 1 ? 1.3 : 1,
          ),
          boxShadow: [
            if (rank == 1)
              BoxShadow(
                color: _gold.withValues(alpha: .22),
                blurRadius: 14,
              ),
          ],
        ),
        child: Column(
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (rank == 1)
                  const Padding(
                    padding: EdgeInsets.only(left: 2),
                    child: Icon(
                      Icons.workspace_premium_rounded,
                      size: 14,
                      color: Color(0xFFFDE047),
                    ),
                  ),
                Text(
                  '#$rank',
                  style: TextStyle(
                    color: color,
                    fontWeight: FontWeight.w900,
                    fontSize: rank == 1 ? 13 : 11.5,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            MediaQuery.withNoTextScaling(
              child: Container(
                padding: const EdgeInsets.all(2.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: rank == 1 ? 2.4 : 1.8),
                  boxShadow: [
                    BoxShadow(
                      color: color.withValues(alpha: rank == 1 ? .36 : .18),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: AccountAvatar(user, size: rank == 1 ? 48 : 38),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              user.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
              ),
            ),
            Text(
              '@${user.username}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 9.5),
            ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: color.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: color.withValues(alpha: .35)),
              ),
              child: Text(
                '${formatCompactCount(points)} 🪙',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w900,
                  fontSize: 10.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _supporterRow(Map<String, dynamic> row) {
    final user = AccountUser.fromJson(row['user'] as Map<String, dynamic>);
    final rank = (row['rank'] as num?)?.toInt() ?? 0;
    final points = (row['points'] as num?)?.toInt() ?? 0;
    final rankColor = switch (rank) {
      1 => _goldBright,
      2 => const Color(0xFFD5DFEC),
      3 => const Color(0xFFE09768),
      _ => const Color(0xFF94A3B8),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => openUser(user),
          borderRadius: BorderRadius.circular(16),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: _obsidianCard,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: rank <= 3
                    ? rankColor.withValues(alpha: .36)
                    : Colors.white.withValues(alpha: .07),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: rank <= 3
                        ? rankColor.withValues(alpha: .16)
                        : Colors.white.withValues(alpha: .05),
                    border: Border.all(
                      color: rank <= 3
                          ? rankColor.withValues(alpha: .55)
                          : Colors.white12,
                    ),
                  ),
                  child: Text(
                    '$rank',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: rankColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                MediaQuery.withNoTextScaling(
                  child: Container(
                    padding: const EdgeInsets.all(1.5),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: rank <= 3
                            ? rankColor.withValues(alpha: .72)
                            : Colors.white12,
                        width: 1.4,
                      ),
                    ),
                    child: AccountAvatar(user, size: 38),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        user.displayName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                          fontSize: 13.5,
                        ),
                      ),
                      Text(
                        '@${user.username}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        textDirection: TextDirection.ltr,
                        style: const TextStyle(
                          color: Color(0xFF94A3B8),
                          fontSize: 11,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      '${formatNumberWithCommas(points)} كوينز',
                      style: const TextStyle(
                        color: _goldBright,
                        fontWeight: FontWeight.w800,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      '+${formatNumberWithCommas((points * 0.2).floor())} كارزما',
                      style: const TextStyle(
                        color: Color(0xFF7DD3FC),
                        fontWeight: FontWeight.w600,
                        fontSize: 10.5,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showRoomLevelsRoadmapSheet(
  BuildContext context,
  VoiceRoom room,
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0xFF0D1017),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
  ),
  builder: (_) => Theme(
    data: TomiTheme.dark(),
    child: _RoomLevelSheet(room: room),
  ),
);

class _RoomLevelSheet extends StatefulWidget {
  const _RoomLevelSheet({required this.room});
  final VoiceRoom room;

  @override
  State<_RoomLevelSheet> createState() => _RoomLevelSheetState();
}

class _RoomLevelSheetState extends State<_RoomLevelSheet> {
  int _tab = 0; // 0 = مهام اليوم, 1 = شرح المستويات

  @override
  Widget build(BuildContext context) {
    final r = widget.room;
    final current = (r.level ?? 1).clamp(1, 10);
    final nextLevel = r.levelNext == null ? null : (current + 1).clamp(1, 10);
    final denom = r.levelNext == null
        ? 1
        : math.max(1, r.levelNext! - r.levelStart);
    final progress = r.levelNext == null
        ? 1.0
        : ((r.levelXp - r.levelStart) / denom).clamp(0.0, 1.0);
    final remaining = r.levelNext == null
        ? 0
        : math.max(0, r.levelRemaining);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .88,
      child: Column(
        children: [
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.white24,
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
            child: Row(
              children: [
                IconButton(
                  key: const Key('close-room-level-sheet'),
                  tooltip: 'إغلاق',
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(
                    Icons.chevron_right_rounded,
                    color: Color(0xFFD6CEC0),
                    size: 26,
                  ),
                ),
                const Expanded(
                  child: Text(
                    'مستوى الغرفة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          Container(
            height: 1,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  const Color(0xFFD9A74A).withValues(alpha: .42),
                  Colors.transparent,
                ],
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
              children: [
                // Hero Current Level & Remaining XP Card
                Container(
                  key: const Key('room-level-hero-card'),
                  padding: const EdgeInsets.fromLTRB(16, 20, 16, 18),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1D1A15), Color(0xFF10131C)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(
                      color: const Color(0xFFD9A74A).withValues(alpha: .38),
                      width: 1.15,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE5B35C).withValues(alpha: .10),
                        blurRadius: 22,
                        spreadRadius: 1,
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      RoomLevelMedallion(
                        current,
                        size: 98,
                        heroGlow: true,
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'المستوى الحالي',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFD8C292),
                        ),
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Text(
                            'Lv $current',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                              color: Color(0xFFF6D379),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _goldProgressBar(
                              progress == 0 ? 0.04 : progress,
                              height: 9,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            nextLevel == null ? 'MAX' : 'Lv $nextLevel',
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF94A3B8),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 4,
                        children: r.levelNext == null
                            ? [
                                Text(
                                  '${formatNumberWithCommas(r.levelXp)} خبرة • الحد الأقصى',
                                  style: const TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFF6D379),
                                  ),
                                ),
                              ]
                            : [
                                Text(
                                  formatNumberWithCommas(r.levelXp),
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFFF6D379),
                                  ),
                                ),
                                Text(
                                  ' / ${formatNumberWithCommas(r.levelNext!)} خبرة',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFB5BDCB),
                                  ),
                                ),
                              ],
                      ),
                      const SizedBox(height: 12),
                      Container(
                        key: const Key('room-level-remaining-pill'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF261F14),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFFD9A74A).withValues(alpha: .52),
                          ),
                        ),
                        child: Text(
                          r.levelNext == null
                              ? 'وصلت الغرفة إلى المستوى الأقصى (10) 👑'
                              : 'باقي ${formatNumberWithCommas(remaining)} خبرة للترقية',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFFF3D48B),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                // Two-Tab Switcher: مهام اليوم | شرح المستويات
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: const Color(0xFF141822),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _tabButton(
                          key: const Key('room-level-tab-daily'),
                          label: 'مهام اليوم',
                          active: _tab == 0,
                          onTap: () => setState(() => _tab = 0),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Expanded(
                        child: _tabButton(
                          key: const Key('room-level-tab-guide'),
                          label: 'شرح المستويات',
                          active: _tab == 1,
                          onTap: () => setState(() => _tab = 1),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                if (_tab == 0) ..._buildDailyTab(r) else ..._buildGuideTab(r, current),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _tabButton({
    required Key key,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) => InkWell(
    key: key,
    onTap: onTap,
    borderRadius: BorderRadius.circular(14),
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
      decoration: BoxDecoration(
        gradient: active
            ? const LinearGradient(
                colors: [Color(0xFFE7BC64), Color(0xFFC28E33)],
              )
            : null,
        borderRadius: BorderRadius.circular(14),
        boxShadow: active
            ? [
                BoxShadow(
                  color: const Color(0xFFE5B35C).withValues(alpha: .32),
                  blurRadius: 10,
                ),
              ]
            : null,
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w900,
          color: active ? const Color(0xFF231804) : const Color(0xFFB5BDCB),
        ),
      ),
    ),
  );

  Widget _goldProgressBar(double value, {double height = 7}) => LayoutBuilder(
    builder: (context, box) {
      final clamped = value.clamp(0.0, 1.0);
      return Container(
        height: height,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: .10),
          borderRadius: BorderRadius.circular(height),
        ),
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: clamped,
          child: Container(
            height: height,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFC99235), Color(0xFFF6D984), Color(0xFFFFF4C8)],
              ),
              borderRadius: BorderRadius.circular(height),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFF5C451).withValues(alpha: .42),
                  blurRadius: 6,
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  List<Widget> _buildDailyTab(VoiceRoom r) {
    final stayRatio = r.todayStayMax > 0
        ? (r.todayStayXp / r.todayStayMax).clamp(0.0, 1.0)
        : 0.0;
    final giftRatio = r.todayGiftMax > 0
        ? (r.todayGiftXp / r.todayGiftMax).clamp(0.0, 1.0)
        : 0.0;
    return [
      _dailyXpCard(
        key: const Key('room-daily-xp-stay-card'),
        icon: Icons.mic_rounded,
        title: 'البقاء في الغرفة الصوتية',
        subtitle: '5 دقائق / 5 خبرة (خبرة مضاعفة لـ VIP)',
        myContribution: r.myTodayStayXp,
        current: r.todayStayXp,
        max: r.todayStayMax,
        progress: stayRatio == 0 && r.todayStayXp == 0 ? 0.0 : math.max(0.03, stayRatio),
      ),
      const SizedBox(height: 12),
      _dailyXpCard(
        key: const Key('room-daily-xp-gift-card'),
        icon: Icons.card_giftcard_rounded,
        title: 'إرسال الهدايا أو المغلفات الحمراء',
        subtitle: '5 عملات ذهبية / 1 خبرة',
        myContribution: r.myTodayGiftXp,
        current: r.todayGiftXp,
        max: r.todayGiftMax,
        progress: giftRatio == 0 && r.todayGiftXp == 0 ? 0.0 : math.max(0.03, giftRatio),
      ),
      const SizedBox(height: 16),
      const Padding(
        padding: EdgeInsets.symmetric(horizontal: 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '1. خبرة البقاء تُحتسب مرة كل ساعة لكل عضو.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFB5BDCB),
                height: 1.7,
              ),
            ),
            Text(
              '2. الحد الأقصى اليومي للغرفة 125K خبرة.',
              style: TextStyle(
                fontSize: 12,
                color: Color(0xFFB5BDCB),
                height: 1.7,
              ),
            ),
          ],
        ),
      ),
    ];
  }

  Widget _dailyXpCard({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required int myContribution,
    required int current,
    required int max,
    required double progress,
  }) => Container(
    key: key,
    padding: const EdgeInsets.all(14),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: [Color(0xFF1A1E29), Color(0xFF12151E)],
      ),
      borderRadius: BorderRadius.circular(18),
      border: Border.all(
        color: const Color(0xFFD9A74A).withValues(alpha: .32),
      ),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.start,
          spacing: 8,
          runSpacing: 6,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: const Color(0xFFD9A74A).withValues(alpha: .14),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: const Color(0xFFD9A74A).withValues(alpha: .40),
                    ),
                  ),
                  child: Icon(icon, size: 19, color: const Color(0xFFF6D379)),
                ),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: .06),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                'مساهماتي: ${formatNumberWithCommas(myContribution)}',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB5BDCB),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          subtitle,
          style: const TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: Color(0xFFD9B871),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _goldProgressBar(progress, height: 6.5)),
            const SizedBox(width: 10),
            Text(
              '${formatNumberWithCommas(current)} / ${formatNumberWithCommas(max)}',
              textDirection: TextDirection.ltr,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: Color(0xFFF6D379),
              ),
            ),
          ],
        ),
      ],
    ),
  );

  List<Widget> _buildGuideTab(VoiceRoom r, int current) => [
    // Official Tomi 10-Badge Gallery Showcase
    Container(
      padding: const EdgeInsets.fromLTRB(12, 14, 12, 14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF171822), Color(0xFF10131C)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFD9A74A).withValues(alpha: .36),
        ),
      ),
      child: Column(
        children: [
          const Text(
            'قالب شارات مستويات الغرف — tomi',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: Color(0xFFF6D379),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 14,
            children: [
              for (var lvl = 1; lvl <= 10; lvl++)
                SizedBox(
                  width: 60,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      RoomLevelMedallion(
                        lvl,
                        size: 46,
                        heroGlow: lvl == current,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        'مستوى $lvl',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: lvl == current
                              ? FontWeight.w900
                              : FontWeight.w600,
                          color: lvl == current
                              ? const Color(0xFFF6D379)
                              : const Color(0xFFD6CEC0),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
    const SizedBox(height: 14),
    const Text(
      'متطلبات الترقية ومزايا كل مستوى (1 — 10)',
      style: TextStyle(
        color: Colors.white,
        fontSize: 14.5,
        fontWeight: FontWeight.w900,
      ),
    ),
    const SizedBox(height: 10),
    for (final spec in roomLevelSpecs)
      Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Container(
          padding: const EdgeInsets.all(13),
          decoration: BoxDecoration(
            color: const Color(0xFF141822),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: spec.level == current
                  ? const Color(0xFFF6D379).withValues(alpha: .82)
                  : spec.level < current
                  ? const Color(0xFFD9A74A).withValues(alpha: .28)
                  : Colors.white12,
              width: spec.level == current ? 1.4 : 1.0,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              RoomLevelMedallion(spec.level, size: 42),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          'مستوى ${spec.level} • ${spec.badgeLabel}',
                          style: TextStyle(
                            color: spec.level == current
                                ? const Color(0xFFF6D379)
                                : Colors.white,
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: spec.level <= current
                                ? const Color(0xFF2DD4BF).withValues(alpha: .14)
                                : const Color(0xFFD9A74A).withValues(alpha: .14),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(
                            spec.charisma == 0
                                ? 'البداية'
                                : spec.level <= current
                                ? '${formatNumberWithCommas(spec.charisma)} خبرة ✓'
                                : 'باقي ${formatNumberWithCommas((spec.charisma - r.levelXp).clamp(0, spec.charisma))} خبرة',
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              color: spec.level <= current
                                  ? const Color(0xFF5EEAD4)
                                  : const Color(0xFFF3D48B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 5),
                    Text(
                      spec.perkSummary,
                      style: const TextStyle(
                        color: Color(0xFFB5BDCB),
                        fontSize: 12,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
  ];
}
