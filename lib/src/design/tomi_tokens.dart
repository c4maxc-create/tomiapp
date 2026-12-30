import 'package:flutter/material.dart';

/// Shared visual language for every TOMI screen: auth, feed, messages, rooms,
/// games, live and profile.
class TomiColors {
  static const background = Color(0xFF07080B);
  static const surface = Color(0xFF13151C);
  static const raised = Color(0xFF1A1D26);
  static const border = Color(0xFF2A2E3B);
  static const accent = Color(0xFFE5BA63);
  static const accentSoft = Color(0xFFF3D48B);
  static const violet = Color(0xFFA78BFA);
  static const pink = Color(0xFFFF4D67);
  static const gold = Color(0xFFF0C25E);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFF9499A6);
  static const outgoing = Color(0xFF292113);
}

class TomiRadius {
  static const card = 20.0;
  static const control = 16.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

class TomiGradients {
  static const brand = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [TomiColors.accentSoft, TomiColors.accent, Color(0xFFC8983E)],
  );

  static const hero = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF231D12), Color(0xFF14151B), Color(0xFF121318)],
  );

  static const subtleSurface = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF191B23), Color(0xFF111319)],
  );

  static const storyRing = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFFFF4D67), Color(0xFFFF7A5C), Color(0xFFE5BA63)],
  );

  static const goldBadge = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF3A2D15), Color(0xFF1E1911)],
  );
}

class TomiShadows {
  static final card = [
    BoxShadow(
      color: Colors.black.withValues(alpha: .32),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];

  static final floating = [
    BoxShadow(
      color: Colors.black.withValues(alpha: .52),
      blurRadius: 28,
      offset: const Offset(0, 12),
    ),
  ];

  static final accentGlow = [
    BoxShadow(
      color: TomiColors.accent.withValues(alpha: .28),
      blurRadius: 22,
      offset: const Offset(0, 6),
    ),
  ];
}

/// Adaptive theme palette for both Obsidian & Warm Gold (Dark) and
/// Warm Ivory & Champagne Gold (Light / Standard) modes.
class TomiPalette {
  const TomiPalette._({
    required this.isDark,
    required this.background,
    required this.surface,
    required this.card,
    required this.raised,
    required this.border,
    required this.divider,
    required this.text,
    required this.muted,
    required this.accent,
    required this.accentSoft,
    required this.gold,
    required this.dockBackground,
    required this.dockActive,
    required this.pillActiveBg,
    required this.pillActiveFg,
    required this.pillInactiveBg,
    required this.pillInactiveFg,
    required this.coinBgStart,
    required this.coinBgEnd,
    required this.heroStart,
    required this.heroEnd,
  });

  final bool isDark;
  final Color background;
  final Color surface;
  final Color card;
  final Color raised;
  final Color border;
  final Color divider;
  final Color text;
  final Color muted;
  final Color accent;
  final Color accentSoft;
  final Color gold;
  final Color dockBackground;
  final Color dockActive;
  final Color pillActiveBg;
  final Color pillActiveFg;
  final Color pillInactiveBg;
  final Color pillInactiveFg;
  final Color coinBgStart;
  final Color coinBgEnd;
  final Color heroStart;
  final Color heroEnd;

  static const dark = TomiPalette._(
    isDark: true,
    background: TomiColors.background,
    surface: TomiColors.surface,
    card: Color(0xFF11131A),
    raised: TomiColors.raised,
    border: TomiColors.border,
    divider: Color(0x14FFFFFF),
    text: TomiColors.text,
    muted: TomiColors.muted,
    accent: TomiColors.accent,
    accentSoft: TomiColors.accentSoft,
    gold: TomiColors.gold,
    dockBackground: Color(0xE81A1C23),
    dockActive: Color(0xEE343742),
    pillActiveBg: Colors.white,
    pillActiveFg: Color(0xFF0A0B0E),
    pillInactiveBg: Color(0xFF15171F),
    pillInactiveFg: Color(0xFFE2E6EE),
    coinBgStart: Color(0xFF2B2314),
    coinBgEnd: Color(0xFF17140E),
    heroStart: Color(0xFF231D12),
    heroEnd: Color(0xFF13151D),
  );

  static const light = TomiPalette._(
    isDark: false,
    background: Color(0xFFFAF7F2),
    surface: Color(0xFFFFFFFF),
    card: Color(0xFFFFFFFF),
    raised: Color(0xFFF2ECE1),
    border: Color(0xFFE4D9C5),
    divider: Color(0x181A1712),
    text: Color(0xFF1A1712),
    muted: Color(0xFF6E6659),
    accent: Color(0xFFB8862B),
    accentSoft: Color(0xFF9C6D1A),
    gold: Color(0xFFC89328),
    dockBackground: Color(0xF5FFFFFF),
    dockActive: Color(0xFF1C1914),
    pillActiveBg: Color(0xFF1A1712),
    pillActiveFg: Color(0xFFFAF7F2),
    pillInactiveBg: Color(0xFFF1EBE0),
    pillInactiveFg: Color(0xFF3E382E),
    coinBgStart: Color(0xFFFFF6E3),
    coinBgEnd: Color(0xFFF7E7C4),
    heroStart: Color(0xFFFFF7E6),
    heroEnd: Color(0xFFF5EBDA),
  );

  static TomiPalette of(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark ? dark : light;
}


