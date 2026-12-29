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

