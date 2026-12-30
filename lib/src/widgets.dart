import 'package:flutter/material.dart';

import 'design/tomi_tokens.dart';
export 'design/tomi_tokens.dart';

void showNote(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
}

Future<void> showInfo(BuildContext context, String title, String body) {
  return showDialog<void>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext),
          child: const Text('تمام'),
        ),
      ],
    ),
  );
}

class TomiCard extends StatelessWidget {
  const TomiCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.gradient,
    this.borderColor,
  });
  final Widget child;
  final EdgeInsetsGeometry padding;
  final Gradient? gradient;
  final Color? borderColor;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        color: gradient == null ? p.surface : null,
        gradient: gradient,
        borderRadius: BorderRadius.circular(TomiRadius.card),
        border: Border.all(
          color: borderColor ?? p.border.withValues(alpha: p.isDark ? .72 : .9),
        ),
        boxShadow: p.isDark
            ? TomiShadows.card
            : [
                BoxShadow(
                  color: const Color(0xFF9C7A3C).withValues(alpha: .08),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Geometric concentric gold diamond emblem used for Official TOMI notifications and rooms.
class TomiEmblemLogo extends StatelessWidget {
  const TomiEmblemLogo({super.key, this.size = 44, this.roundedSquare = false});
  final double size;
  final bool roundedSquare;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: const Color(0xFF0E111A),
      shape: roundedSquare ? BoxShape.rectangle : BoxShape.circle,
      borderRadius: roundedSquare ? BorderRadius.circular(size * .28) : null,
      border: Border.all(
        color: TomiColors.accent.withValues(alpha: .58),
        width: 1.3,
      ),
      boxShadow: [
        BoxShadow(
          color: TomiColors.accent.withValues(alpha: .22),
          blurRadius: 10,
        ),
      ],
    ),
    child: CustomPaint(painter: _TomiEmblemPainter()),
  );
}

class _TomiEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * .32;
    final p = Paint()
      ..color = TomiColors.accent
      ..style = PaintingStyle.stroke
      ..strokeWidth = (size.width * .055).clamp(1.6, 3.0)
      ..strokeJoin = StrokeJoin.round;

    Path diamond(double radius) => Path()
      ..moveTo(c.dx, c.dy - radius)
      ..lineTo(c.dx + radius, c.dy)
      ..lineTo(c.dx, c.dy + radius)
      ..lineTo(c.dx - radius, c.dy)
      ..close();

    canvas.drawPath(diamond(r), p);
    canvas.drawPath(diamond(r * .56), p..color = TomiColors.accentSoft);
    canvas.drawCircle(c, size.width * .05, Paint()..color = TomiColors.gold);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

String formatTomiCoins(int value) {
  final raw = value.abs().toString();
  final buf = StringBuffer();
  for (var i = 0; i < raw.length; i++) {
    final pos = raw.length - i;
    if (i > 0 && pos % 3 == 0) buf.write(',');
    buf.write(raw[i]);
  }
  return value < 0 ? '-$buf' : buf.toString();
}

String formatTomiCompact(int value) {
  if (value >= 1000000) {
    final m = value / 1000000;
    return '${m >= 10 ? m.toStringAsFixed(0) : m.toStringAsFixed(1)}M';
  }
  if (value >= 1000) {
    final k = value / 1000;
    return '${k >= 10 ? k.toStringAsFixed(1).replaceAll('.0', '') : k.toStringAsFixed(1)}K';
  }
  return '$value';
}

class TomiBrandMark extends StatelessWidget {
  const TomiBrandMark({
    super.key,
    this.fontSize = 36,
    this.showEmblem = true,
    this.subtitle,
  });
  final double fontSize;
  final bool showEmblem;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final wordmark = Text(
      'tomi',
      textDirection: TextDirection.ltr,
      style: TextStyle(
        fontSize: fontSize,
        fontWeight: FontWeight.w900,
        letterSpacing: showEmblem ? -.8 : -.6,
        height: 1.0,
        color: p.text,
      ),
    );
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (showEmblem) ...[
          const TomiEmblemLogo(size: 64, roundedSquare: true),
          const SizedBox(height: 14),
          ShaderMask(
            shaderCallback: (bounds) =>
                TomiGradients.brand.createShader(bounds),
            blendMode: BlendMode.srcIn,
            child: wordmark,
          ),
        ] else
          wordmark,
        if (subtitle != null) ...[
          const SizedBox(height: 6),
          Text(
            subtitle!,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.muted,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

class TomiCoinIcon extends StatelessWidget {
  const TomiCoinIcon({super.key, this.size = 18});
  final double size;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: const RadialGradient(
        center: Alignment(-.3, -.35),
        colors: [Color(0xFFFFF3B0), Color(0xFFF5B727), Color(0xFFC58211)],
      ),
      border: Border.all(
        color: const Color(0xFFFFE08A).withValues(alpha: .75),
        width: .8,
      ),
      boxShadow: [
        BoxShadow(color: TomiColors.gold.withValues(alpha: .42), blurRadius: 8),
      ],
    ),
  );
}

class TomiCoinPill extends StatelessWidget {
  const TomiCoinPill({
    super.key,
    required this.coins,
    this.onTap,
    this.showCharge = false,
  });
  final int coins;
  final VoidCallback? onTap;
  final bool showCharge;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TomiRadius.pill),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: showCharge ? 12 : 10,
            vertical: showCharge ? 7 : 5,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [p.coinBgStart, p.coinBgEnd],
            ),
            borderRadius: BorderRadius.circular(TomiRadius.pill),
            border: Border.all(
              color: p.accent.withValues(alpha: p.isDark ? .42 : .55),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: p.accent.withValues(alpha: .14),
                blurRadius: 12,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showCharge) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: p.accent.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(TomiRadius.pill),
                      border: Border.all(
                        color: p.accent.withValues(alpha: .35),
                      ),
                    ),
                    child: Text(
                      '+ شحن',
                      style: TextStyle(
                        color: p.accentSoft,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Text(
                  formatTomiCoins(coins),
                  textDirection: TextDirection.ltr,
                  style: TextStyle(
                    color: p.accentSoft,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 6),
                const TomiCoinIcon(size: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TomiTopBar extends StatelessWidget {
  const TomiTopBar({
    super.key,
    this.coins = 1450,
    this.onWalletTap,
    this.onSearchTap,
    this.onNotificationsTap,
    this.hasNotificationDot = true,
    this.actions = const [],
    this.showWallet = true,
  });
  final int coins;
  final VoidCallback? onWalletTap;
  final VoidCallback? onSearchTap;
  final VoidCallback? onNotificationsTap;
  final bool hasNotificationDot;
  final List<Widget> actions;
  final bool showWallet;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          const Expanded(
            child: Align(
              alignment: AlignmentDirectional.centerStart,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: TomiBrandMark(fontSize: 24, showEmblem: false),
              ),
            ),
          ),
          if (showWallet)
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: TomiCoinPill(coins: coins, onTap: onWalletTap),
              ),
            ),
          ...actions,
          if (onSearchTap != null)
            IconButton(
              tooltip: 'البحث',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
              onPressed: onSearchTap,
              icon: Icon(
                Icons.search_rounded,
                color: p.text,
                size: 24,
              ),
            ),
          if (onNotificationsTap != null)
            IconButton(
              key: const Key('topbar-activity-center'),
              tooltip: 'مركز الأنشطة',
              visualDensity: VisualDensity.compact,
              constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
              onPressed: onNotificationsTap,
              icon: Stack(
                clipBehavior: Clip.none,
                children: [
                  Icon(
                    Icons.event_available_rounded,
                    color: p.gold,
                    size: 24,
                  ),
                  if (hasNotificationDot)
                    Positioned(
                      top: -1,
                      left: -1,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          color: TomiColors.pink,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.background, width: 1.2),
                        ),
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class TomiFilterPill extends StatelessWidget {
  const TomiFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.badgeCount,
    this.icon,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final int? badgeCount;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TomiRadius.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 8),
          decoration: BoxDecoration(
            color: selected ? p.pillActiveBg : p.pillInactiveBg,
            borderRadius: BorderRadius.circular(TomiRadius.pill),
            border: Border.all(
              color: selected
                  ? p.pillActiveBg
                  : (p.isDark
                      ? Colors.white.withValues(alpha: .12)
                      : p.border),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[
                Icon(
                  icon,
                  size: 14,
                  color: selected ? p.pillActiveFg : p.accent,
                ),
                const SizedBox(width: 5),
              ],
              Text(
                label,
                style: TextStyle(
                  color: selected ? p.pillActiveFg : p.pillInactiveFg,
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
              if (badgeCount != null && badgeCount! > 0) ...[
                const SizedBox(width: 7),
                Container(
                  constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: TomiColors.accent,
                    borderRadius: BorderRadius.circular(TomiRadius.pill),
                  ),
                  child: Text(
                    '$badgeCount',
                    style: const TextStyle(
                      color: Color(0xFF0A0B0E),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class TomiSubTabItem {
  const TomiSubTabItem({required this.id, required this.label, this.key});
  final String id;
  final String label;
  final Key? key;
}

class TomiSubTabBar extends StatelessWidget {
  const TomiSubTabBar({
    super.key,
    required this.items,
    required this.activeId,
    required this.onSelected,
  });
  final List<TomiSubTabItem> items;
  final String activeId;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.divider),
        ),
      ),
      child: Row(
        children: [
          for (final item in items)
            Expanded(
              child: InkWell(
                key: item.key,
                onTap: () => onSelected(item.id),
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: item.id == activeId ? p.text : p.muted,
                          fontSize: 15,
                          fontWeight: item.id == activeId
                              ? FontWeight.w800
                              : FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        height: 2.5,
                        width: item.id == activeId ? 68 : 0,
                        decoration: BoxDecoration(
                          gradient: TomiGradients.brand,
                          borderRadius: BorderRadius.circular(2),
                          boxShadow: item.id == activeId
                              ? [
                                  BoxShadow(
                                    color: p.accent.withValues(alpha: .55),
                                    blurRadius: 8,
                                  ),
                                ]
                              : null,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class TomiAmbientBackdrop extends StatelessWidget {
  const TomiAmbientBackdrop({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return ColoredBox(
      color: p.background,
      child: Stack(
        children: [
          Positioned(
            top: -90,
            right: -60,
            child: IgnorePointer(
              child: Container(
                width: 280,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: RadialGradient(
                    colors: [
                      TomiColors.accent.withValues(
                        alpha: p.isDark ? .14 : .18,
                      ),
                      TomiColors.accent.withValues(
                        alpha: p.isDark ? .04 : .05,
                      ),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 44, this.highlight = false});
  final String name;
  final double size;
  final bool highlight;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    padding: EdgeInsets.all(highlight ? 2.5 : 1.2),
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: LinearGradient(
        begin: Alignment.topRight,
        end: Alignment.bottomLeft,
        colors: highlight
            ? const [TomiColors.accentSoft, TomiColors.accent, TomiColors.pink]
            : const [Color(0xFF3A362C), Color(0xFF23252F)],
      ),
    ),
    child: Container(
      decoration: const BoxDecoration(
        color: TomiColors.surface,
        shape: BoxShape.circle,
      ),
      alignment: Alignment.center,
      child: Text(
        name.isEmpty ? 'T' : String.fromCharCode(name.runes.first),
        style: TextStyle(
          fontSize: size * .38,
          fontWeight: FontWeight.w800,
          color: TomiColors.accent,
        ),
      ),
    ),
  );
}

class SectionHeading extends StatelessWidget {
  const SectionHeading(this.title, {super.key, this.subtitle, this.action});
  final String title;
  final String? subtitle;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 6, bottom: 14),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: TomiColors.text,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 4),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    color: TomiColors.muted,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ],
          ),
        ),
        if (action != null) action!,
      ],
    ),
  );
}

class TinyLabel extends StatelessWidget {
  const TinyLabel(this.text, {super.key, this.color = TomiColors.accent});
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(TomiRadius.pill),
      border: Border.all(color: color.withValues(alpha: .32)),
    ),
    child: Text(
      text,
      style: TextStyle(color: color, fontSize: 11, fontWeight: FontWeight.w700),
    ),
  );
}

class LandscapeArt extends StatelessWidget {
  const LandscapeArt({super.key, this.video = false});
  final bool video;

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1.6,
    child: ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const CustomPaint(painter: SunsetPainter()),
          if (video)
            const Center(
              child: Icon(
                Icons.play_circle_fill_rounded,
                color: Colors.white,
                size: 68,
              ),
            ),
          Positioned(
            right: 14,
            bottom: 14,
            child: Text(
              video ? 'بطاقة فيديو تجريبية' : 'لحظات تقرّبنا',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (video)
            const Positioned(left: 12, top: 12, child: TinyLabel('00:24')),
        ],
      ),
    ),
  );
}

class SunsetPainter extends CustomPainter {
  const SunsetPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final area = Offset.zero & size;
    final sky = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFF594581), Color(0xFFD78CA3), Color(0xFFF2C6AD)],
      ).createShader(area);
    canvas.drawRect(area, sky);
    canvas.drawCircle(
      Offset(size.width * .73, size.height * .38),
      size.height * .13,
      Paint()..color = const Color(0xFFFFDDB2),
    );
    for (var i = 0; i < 3; i++) {
      final base = size.height * (.62 + i * .1);
      final path = Path()..moveTo(0, base);
      path.cubicTo(
        size.width * .25,
        base - 62,
        size.width * .38,
        base + 44,
        size.width * .54,
        base - 16,
      );
      path.cubicTo(
        size.width * .76,
        base - 64,
        size.width * .88,
        base + 34,
        size.width,
        base - 22,
      );
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..color = [
            const Color(0xFF625078),
            const Color(0xFF3F3B63),
            const Color(0xFF272C4B),
          ][i],
      );
    }
  }

  @override
  bool shouldRepaint(covariant SunsetPainter oldDelegate) => false;
}

class FeaturePlaceholder extends StatelessWidget {
  const FeaturePlaceholder({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });
  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => TomiCard(
    child: Column(
      children: [
        Icon(icon, size: 54, color: TomiColors.accent),
        const SizedBox(height: 18),
        Text(
          title,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 12),
        Text(
          body,
          textAlign: TextAlign.center,
          style: const TextStyle(color: TomiColors.muted, height: 1.8),
        ),
      ],
    ),
  );
}
