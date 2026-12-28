import 'dart:async';

import 'package:flutter/material.dart';

import '../accounts/account_controller.dart';
import '../accounts/account_models.dart';
import '../accounts/account_profile.dart';
import '../accounts/account_widgets.dart';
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
    badgeLabel: 'رمادي',
    perkSummary: '4 مقاعد مايك • 2 مشرفين',
  ),
  RoomLevelSpec(
    level: 2,
    charisma: 5000,
    seats: 4,
    companionSeat: true,
    maxModerators: 3,
    maxDeputies: 0,
    badgeLabel: 'أصفر',
    perkSummary: 'مقعد جنب المالك • خلفية شركة (شفق تومي) • 3 مشرفين',
  ),
  RoomLevelSpec(
    level: 3,
    charisma: 25000,
    seats: 10,
    companionSeat: true,
    maxModerators: 4,
    maxDeputies: 0,
    badgeLabel: 'برتقالي',
    perkSummary: '10 مقاعد مايك • 4 مشرفين',
  ),
  RoomLevelSpec(
    level: 4,
    charisma: 100000,
    seats: 10,
    companionSeat: true,
    maxModerators: 5,
    maxDeputies: 0,
    badgeLabel: 'ماسة',
    perkSummary: 'خلفية شركة (قصر الألماس) • 5 مشرفين',
  ),
  RoomLevelSpec(
    level: 5,
    charisma: 300000,
    seats: 10,
    companionSeat: true,
    maxModerators: 6,
    maxDeputies: 1,
    badgeLabel: 'درع بنفسجي',
    perkSummary: 'نائب روم (1) • 6 مشرفين',
  ),
  RoomLevelSpec(
    level: 6,
    charisma: 900000,
    seats: 12,
    companionSeat: true,
    maxModerators: 7,
    maxDeputies: 1,
    badgeLabel: 'درع ذهبي',
    perkSummary: '12 مقعد مايك • خلفية شركة (العرش الذهبي) • 7 مشرفين',
  ),
  RoomLevelSpec(
    level: 7,
    charisma: 2000000,
    seats: 12,
    companionSeat: true,
    maxModerators: 8,
    maxDeputies: 2,
    badgeLabel: 'ماسة بأجنحة نارية',
    perkSummary: 'خلفية شركة (أجنحة اللهب) • 2 نواب • 8 مشرفين',
  ),
  RoomLevelSpec(
    level: 8,
    charisma: 5600000,
    seats: 18,
    companionSeat: true,
    maxModerators: 8,
    maxDeputies: 3,
    badgeLabel: 'جمرة مشتعلة',
    perkSummary: '18 مقعد مايك • 3 نواب • 8 مشرفين',
  ),
  RoomLevelSpec(
    level: 9,
    charisma: 12000000,
    seats: 18,
    companionSeat: true,
    maxModerators: 9,
    maxDeputies: 4,
    badgeLabel: 'جمرة بنار ذهبية',
    perkSummary: 'خلفية مخصصة من مالك الروم • 4 نواب • 9 مشرفين',
  ),
  RoomLevelSpec(
    level: 10,
    charisma: 30000000,
    seats: 24,
    companionSeat: true,
    maxModerators: 10,
    maxDeputies: 5,
    badgeLabel: 'جمرة حمراء مطعمة بالذهبي',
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

/// Iconic Room Level 1–10 badge matching every exact visual requested:
/// L1 Gray, L2 Yellow, L3 Orange, L4 Diamond, L5 Purple Shield,
/// L6 Gold Shield, L7 Diamond with Fiery Wings, L8 Burning Ember,
/// L9 Golden-Fire Ember, L10 Crimson-and-Gold-Inlaid Flame Ember.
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
    final badge = MediaQuery.withNoTextScaling(
      child: Container(
        key: ValueKey('room-level-badge-$clamped'),
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 10,
          vertical: compact ? 3 : 5,
        ),
        decoration: BoxDecoration(
          gradient: arabicTitle
              ? const LinearGradient(
                  colors: [Color(0xFF3E3119), Color(0xFF261E10)],
                )
              : LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: style.gradient,
                ),
          borderRadius: BorderRadius.circular(TomiRadius.pill),
          border: Border.all(
            color: arabicTitle
                ? const Color(0xFFD9A74A).withValues(alpha: .65)
                : style.border,
            width: clamped >= 7 || arabicTitle ? 1.2 : 1.0,
          ),
          boxShadow: clamped >= 4 && !arabicTitle
              ? [
                  BoxShadow(
                    color: style.glow.withValues(
                      alpha: clamped >= 8 ? .42 : .26,
                    ),
                    blurRadius: clamped >= 8 ? 12 : 8,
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
              if (arabicTitle) ...[
                const Icon(
                  Icons.star_rounded,
                  size: 13,
                  color: Color(0xFFF6D379),
                ),
                const SizedBox(width: 3),
                Text(
                  'مستوى $clamped',
                  style: const TextStyle(
                    color: Color(0xFFF6D379),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ] else ...[
                if (clamped >= 4) ...[
                  SizedBox(
                    width: clamped == 7
                        ? (compact ? 22 : 26)
                        : (compact ? 15 : 18),
                    height: compact ? 15 : 18,
                    child: CustomPaint(painter: _LevelEmblemPainter(clamped)),
                  ),
                  SizedBox(width: compact ? 4 : 6),
                ] else ...[
                  Container(
                    width: compact ? 7 : 8,
                    height: compact ? 7 : 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: style.textColor.withValues(alpha: .85),
                    ),
                  ),
                  SizedBox(width: compact ? 4 : 5),
                ],
                Text(
                  showLabel ? 'Lv.$clamped • ${spec.badgeLabel}' : 'Lv.$clamped',
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: style.textColor,
                    fontSize: compact ? 10.5 : 11.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: .3,
                  ),
                ),
              ],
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
    gradient: [Color(0xFF64748B), Color(0xFF475569)],
    border: Color(0xFF94A3B8),
    glow: Color(0xFF64748B),
    textColor: Color(0xFFF8FAFC),
  ),
  2 => const _LevelStyle(
    gradient: [Color(0xFFFDE047), Color(0xFFEAB308)],
    border: Color(0xFFFEF08A),
    glow: Color(0xFFFACC15),
    textColor: Color(0xFF2B2103),
  ),
  3 => const _LevelStyle(
    gradient: [Color(0xFFFB923C), Color(0xFFEA580C)],
    border: Color(0xFFFED7AA),
    glow: Color(0xFFF97316),
    textColor: Colors.white,
  ),
  4 => const _LevelStyle(
    gradient: [Color(0xFF0EA5E9), Color(0xFF4F46E5)],
    border: Color(0xFFBAE6FD),
    glow: Color(0xFF38BDF8),
    textColor: Colors.white,
  ),
  5 => const _LevelStyle(
    gradient: [Color(0xFF9333EA), Color(0xFF581C87)],
    border: Color(0xFFD8B4FE),
    glow: Color(0xFFA855F7),
    textColor: Colors.white,
  ),
  6 => const _LevelStyle(
    gradient: [Color(0xFFF59E0B), Color(0xFF92400E)],
    border: Color(0xFFFDE68A),
    glow: Color(0xFFFBBF24),
    textColor: Color(0xFFFFFBEB),
  ),
  7 => const _LevelStyle(
    gradient: [Color(0xFF1E3A8A), Color(0xFF9A3412), Color(0xFF7C2D12)],
    border: Color(0xFFFDBA74),
    glow: Color(0xFFF97316),
    textColor: Color(0xFFFFF7ED),
  ),
  8 => const _LevelStyle(
    gradient: [Color(0xFFEA580C), Color(0xFF991B1B)],
    border: Color(0xFFFDBA74),
    glow: Color(0xFFEF4444),
    textColor: Colors.white,
  ),
  9 => const _LevelStyle(
    gradient: [Color(0xFFFACC15), Color(0xFFD97706), Color(0xFF78350F)],
    border: Color(0xFFFEF08A),
    glow: Color(0xFFFBBF24),
    textColor: Color(0xFFFFFBEB),
  ),
  _ => const _LevelStyle(
    gradient: [Color(0xFFDC2626), Color(0xFF7F1D1D), Color(0xFFB45309)],
    border: Color(0xFFFDE047),
    glow: Color(0xFFEF4444),
    textColor: Color(0xFFFEF9C3),
  ),
};

class _LevelEmblemPainter extends CustomPainter {
  const _LevelEmblemPainter(this.level);
  final int level;

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width, h = size.height, cx = w / 2, cy = h / 2;
    switch (level) {
      case 4:
        _drawDiamond(
          canvas,
          Rect.fromLTWH(w * .08, h * .08, w * .84, h * .84),
          const [Color(0xFFE0F2FE), Color(0xFF38BDF8), Color(0xFF1D4ED8)],
          const Color(0xFFFFFFFF),
        );
        break;
      case 5:
        _drawShield(
          canvas,
          size,
          const [Color(0xFFD8B4FE), Color(0xFF9333EA), Color(0xFF4C1D95)],
          const Color(0xFFF3E8FF),
        );
        break;
      case 6:
        _drawShield(
          canvas,
          size,
          const [Color(0xFFFEF08A), Color(0xFFF59E0B), Color(0xFF92400E)],
          const Color(0xFFFFFBEB),
        );
        break;
      case 7:
        // Fiery wings on both sides + central glowing diamond.
        final wingPaint = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFDE047), Color(0xFFF97316), Color(0xFFDC2626)],
          ).createShader(Offset.zero & size);
        for (final dir in [-1.0, 1.0]) {
          final wing = Path()
            ..moveTo(cx + dir * w * .12, cy + h * .14)
            ..quadraticBezierTo(
              cx + dir * w * .38,
              h * .02,
              cx + dir * w * .49,
              h * .16,
            )
            ..quadraticBezierTo(
              cx + dir * w * .38,
              cy + h * .05,
              cx + dir * w * .43,
              h * .52,
            )
            ..quadraticBezierTo(
              cx + dir * w * .31,
              h * .66,
              cx + dir * w * .12,
              h * .76,
            )
            ..close();
          canvas.drawPath(wing, wingPaint);
        }
        _drawDiamond(
          canvas,
          Rect.fromCenter(center: Offset(cx, cy), width: w * .44, height: h * .78),
          const [Color(0xFFE0F2FE), Color(0xFF38BDF8), Color(0xFF2563EB)],
          Colors.white,
        );
        break;
      case 8:
        _drawEmber(
          canvas,
          size,
          outer: const [Color(0xFFFDE047), Color(0xFFF97316), Color(0xFFDC2626)],
          core: const Color(0xFFFFEDD5),
          goldInlay: false,
        );
        break;
      case 9:
        _drawEmber(
          canvas,
          size,
          outer: const [Color(0xFFFEF9C3), Color(0xFFFACC15), Color(0xFFD97706)],
          core: Colors.white,
          goldInlay: false,
        );
        break;
      default:
        _drawEmber(
          canvas,
          size,
          outer: const [Color(0xFFF87171), Color(0xFFDC2626), Color(0xFF7F1D1D)],
          core: const Color(0xFFFDE047),
          goldInlay: true,
        );
    }
  }

  void _drawDiamond(
    Canvas canvas,
    Rect r,
    List<Color> colors,
    Color highlight,
  ) {
    final p = Path()
      ..moveTo(r.center.dx, r.top)
      ..lineTo(r.right, r.top + r.height * .36)
      ..lineTo(r.center.dx, r.bottom)
      ..lineTo(r.left, r.top + r.height * .36)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: colors,
        ).createShader(r),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = highlight.withValues(alpha: .75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
    canvas.drawLine(
      Offset(r.left + 1, r.top + r.height * .36),
      Offset(r.right - 1, r.top + r.height * .36),
      Paint()
        ..color = highlight.withValues(alpha: .6)
        ..strokeWidth = .9,
    );
  }

  void _drawShield(
    Canvas canvas,
    Size size,
    List<Color> colors,
    Color border,
  ) {
    final w = size.width, h = size.height;
    final p = Path()
      ..moveTo(w * .5, h * .05)
      ..lineTo(w * .9, h * .22)
      ..quadraticBezierTo(w * .88, h * .68, w * .5, h * .95)
      ..quadraticBezierTo(w * .12, h * .68, w * .1, h * .22)
      ..close();
    canvas.drawPath(
      p,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: colors,
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      p,
      Paint()
        ..color = border.withValues(alpha: .85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );
  }

  void _drawEmber(
    Canvas canvas,
    Size size, {
    required List<Color> outer,
    required Color core,
    required bool goldInlay,
  }) {
    final w = size.width, h = size.height;
    final flame = Path()
      ..moveTo(w * .5, h * .04)
      ..quadraticBezierTo(w * .78, h * .26, w * .85, h * .56)
      ..quadraticBezierTo(w * .88, h * .92, w * .5, h * .96)
      ..quadraticBezierTo(w * .12, h * .92, w * .15, h * .56)
      ..quadraticBezierTo(w * .22, h * .26, w * .5, h * .04)
      ..close();
    canvas.drawPath(
      flame,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: outer,
        ).createShader(Offset.zero & size),
    );
    final inner = Path()
      ..moveTo(w * .5, h * .34)
      ..quadraticBezierTo(w * .68, h * .52, w * .64, h * .74)
      ..quadraticBezierTo(w * .5, h * .88, w * .36, h * .74)
      ..quadraticBezierTo(w * .32, h * .52, w * .5, h * .34)
      ..close();
    canvas.drawPath(inner, Paint()..color = core.withValues(alpha: .92));
    if (goldInlay) {
      canvas.drawPath(
        flame,
        Paint()
          ..color = const Color(0xFFFDE047)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.35,
      );
      canvas.drawLine(
        Offset(w * .5, h * .14),
        Offset(w * .5, h * .84),
        Paint()
          ..color = const Color(0xFFFEF08A)
          ..strokeWidth = 1.1,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LevelEmblemPainter oldDelegate) =>
      oldDelegate.level != level;
}

/// Three circular top-supporter avatar orbs displayed in the room header.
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
    RoomSupporter? at(int i) => i < supporters.length ? supporters[i] : null;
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
              color: const Color(0xFF10131C).withValues(alpha: .72),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: const Color(0xFFD9A74A).withValues(alpha: .36),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 78,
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
                          size: 30,
                          ring: const Color(0xFFF6D379),
                          supporter: at(0),
                        ),
                      ),
                      const Positioned(
                        top: -5,
                        child: Icon(
                          Icons.workspace_premium_rounded,
                          size: 13,
                          color: Color(0xFFFDE047),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 1),
                const Text(
                  'المتصدرين',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFD6CEC0),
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
              color: ring.withValues(alpha: rank == 1 ? .45 : .18),
              blurRadius: rank == 1 ? 8 : 3,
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
  backgroundColor: TomiColors.surface,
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
      return SizedBox(
        height: MediaQuery.sizeOf(context).height * .82,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: TomiGradients.goldBadge,
                      border: Border.all(
                        color: TomiColors.gold.withValues(alpha: .35),
                      ),
                    ),
                    child: const Icon(
                      Icons.emoji_events_rounded,
                      color: TomiColors.gold,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'داعمو الغرفة',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: TomiColors.text,
                          ),
                        ),
                        Text(
                          widget.room.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TomiColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.room.advanced)
                    RoomLevelBadge(widget.room.level ?? 1, compact: true),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: SegmentedButton<String>(
                showSelectedIcon: false,
                segments: const [
                  ButtonSegment(value: 'daily', label: Text('يومي')),
                  ButtonSegment(value: 'weekly', label: Text('أسبوعي')),
                  ButtonSegment(value: 'all', label: Text('كلي')),
                ],
                selected: {model.period},
                onSelectionChanged: (s) => model.load(selected: s.first),
              ),
            ),
            const SizedBox(height: 10),
            if (model.loading && model.data == null)
              const LinearProgressIndicator(minHeight: 2),
            if (model.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: AccountErrorMessage(model.error!),
              ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: model.load,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                  children: [
                    if (model.data != null)
                      TomiCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        gradient: TomiGradients.subtleSurface,
                        child: SizedBox(
                          width: double.infinity,
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              Text(
                                'مجموع دعمك: ${model.data!['myPoints'] ?? 0} كوينز',
                                style: const TextStyle(
                                  color: TomiColors.gold,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                              Text(
                                '${((model.data!['myPoints'] as num? ?? 0) * 0.2).floor()} كارزما',
                                style: const TextStyle(
                                  color: TomiColors.accent,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (top3.isNotEmpty) ...[
                      const SizedBox(height: 12),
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
                    const SizedBox(height: 12),
                    if (!model.loading &&
                        model.error == null &&
                        model.leaders.isEmpty)
                      const Padding(
                        padding: EdgeInsets.symmetric(vertical: 34),
                        child: Text(
                          'لا يوجد داعمُون في هذه الفترة بعد؛ أرسل أول هدية للغرفة!',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: TomiColors.muted),
                        ),
                      ),
                    for (final row in model.leaders)
                      _supporterRow(row),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    },
  );

  Widget _podiumTile(Map<String, dynamic> row, int rank) {
    final user = AccountUser.fromJson(row['user'] as Map<String, dynamic>);
    final points = (row['points'] as num?)?.toInt() ?? 0;
    final color = switch (rank) {
      1 => TomiColors.gold,
      2 => const Color(0xFFCBD5E1),
      _ => const Color(0xFFFB923C),
    };
    return InkWell(
      onTap: () => openUser(user),
      borderRadius: BorderRadius.circular(18),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 4),
        padding: EdgeInsets.fromLTRB(8, rank == 1 ? 14 : 10, 8, 10),
        decoration: BoxDecoration(
          color: TomiColors.raised.withValues(alpha: rank == 1 ? .9 : .65),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: color.withValues(alpha: rank == 1 ? .55 : .3),
          ),
        ),
        child: Column(
          children: [
            Text(
              '#$rank',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w900,
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 6),
            MediaQuery.withNoTextScaling(
              child: Container(
                padding: const EdgeInsets.all(2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: color, width: 2),
                ),
                child: AccountAvatar(user, size: rank == 1 ? 46 : 38),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              user.displayName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: TomiColors.text,
                fontWeight: FontWeight.w700,
                fontSize: 12,
              ),
            ),
            Text(
              '@${user.username}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textDirection: TextDirection.ltr,
              style: const TextStyle(color: TomiColors.muted, fontSize: 10),
            ),
            const SizedBox(height: 4),
            Text(
              '${formatCompactCount(points)} 🪙',
              style: TextStyle(
                color: color,
                fontWeight: FontWeight.w800,
                fontSize: 11.5,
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
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TomiCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        child: InkWell(
          onTap: () => openUser(user),
          borderRadius: BorderRadius.circular(14),
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '$rank',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: rank <= 3 ? TomiColors.gold : TomiColors.muted,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              MediaQuery.withNoTextScaling(
                child: AccountAvatar(user, size: 40),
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
                        color: TomiColors.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                      ),
                    ),
                    Text(
                      '@${user.username}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: TomiColors.muted,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    '$points كوينز',
                    style: const TextStyle(
                      color: TomiColors.gold,
                      fontWeight: FontWeight.w800,
                      fontSize: 12.5,
                    ),
                  ),
                  Text(
                    '+${(points * 0.2).floor()} كارزما',
                    style: const TextStyle(
                      color: TomiColors.accent,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ],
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
  showDragHandle: true,
  backgroundColor: TomiColors.surface,
  builder: (_) {
    final current = room.level ?? 1;
    final progress = room.levelNext == null
        ? 1.0
        : ((room.levelXp - room.levelStart) /
                  (room.levelNext! - room.levelStart))
              .clamp(0.0, 1.0);
    return SizedBox(
      height: MediaQuery.sizeOf(context).height * .84,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(18, 4, 18, 28),
        children: [
          TomiCard(
            gradient: TomiGradients.hero,
            borderColor: TomiColors.gold.withValues(alpha: .3),
            child: Column(
              children: [
                RoomLevelBadge(current, showLabel: true),
                const SizedBox(height: 12),
                Text(
                  room.levelNext == null
                      ? 'وصلت الغرفة إلى المستوى الأقصى (10)'
                      : 'كارزما الغرفة: ${formatCompactCount(room.levelXp)} / ${formatCompactCount(room.levelNext!)}',
                  style: const TextStyle(
                    color: TomiColors.text,
                    fontWeight: FontWeight.w800,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'كل هدية تُرسل داخل الغرفة المتقدمة تمنح 20% من قيمتها كارزما لرفع مستوى الغرفة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: TomiColors.muted,
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(TomiRadius.pill),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 8,
                    color: TomiColors.accent,
                    backgroundColor: TomiColors.background.withValues(
                      alpha: .65,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          const Text(
            'مزايا مستويات الغرفة المتقدمة (1 — 10)',
            style: TextStyle(
              color: TomiColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 10),
          for (final spec in roomLevelSpecs)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TomiCard(
                padding: const EdgeInsets.all(14),
                borderColor: spec.level == current
                    ? TomiColors.accent.withValues(alpha: .7)
                    : spec.level < current
                    ? TomiColors.gold.withValues(alpha: .28)
                    : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          RoomLevelBadge(spec.level, showLabel: true),
                          Text(
                            spec.charisma == 0
                                ? 'البداية'
                                : '${formatCompactCount(spec.charisma)} كارزما',
                            style: TextStyle(
                              color: spec.level <= current
                                  ? TomiColors.accent
                                  : TomiColors.muted,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      spec.perkSummary,
                      style: const TextStyle(
                        color: TomiColors.text,
                        fontSize: 12.5,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  },
);
