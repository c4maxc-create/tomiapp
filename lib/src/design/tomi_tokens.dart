import 'package:flutter/material.dart';

/// Shared visual language for every TOMI screen: auth, feed, messages, rooms,
/// games, live and profile.
class TomiColors {
  static const background = Color(0xFF0B111E);
  static const surface = Color(0xFF131C2E);
  static const raised = Color(0xFF1B273F);
  static const border = Color(0xFF283754);
  static const accent = Color(0xFF5EEAD4);
  static const accentSoft = Color(0xFF38BDF8);
  static const violet = Color(0xFFA78BFA);
  static const pink = Color(0xFFFB7185);
  static const gold = Color(0xFFFBBF24);
  static const text = Color(0xFFF8FAFC);
  static const muted = Color(0xFF94A3B8);
  static const outgoing = Color(0xFF164E54);
}

class TomiRadius {
  static const card = 22.0;
  static const control = 16.0;
  static const sheet = 28.0;
  static const pill = 999.0;
}

class TomiGradients {
  static const brand = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [TomiColors.accent, TomiColors.accentSoft],
  );

  static const hero = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF1A2942), Color(0xFF161E35), Color(0xFF231D3A)],
  );

  static const subtleSurface = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF162238), Color(0xFF121A2B)],
  );

  static const storyRing = SweepGradient(
    colors: [
      TomiColors.accent,
      TomiColors.accentSoft,
      TomiColors.violet,
      TomiColors.gold,
      TomiColors.accent,
    ],
    transform: GradientRotation(.8),
  );

  static const goldBadge = LinearGradient(
    begin: Alignment.topRight,
    end: Alignment.bottomLeft,
    colors: [Color(0xFF332A16), Color(0xFF211C15)],
  );
}

class TomiShadows {
  static final card = [
    BoxShadow(
      color: Colors.black.withValues(alpha: .22),
      blurRadius: 18,
      offset: const Offset(0, 8),
    ),
  ];

  static final floating = [
    BoxShadow(
      color: Colors.black.withValues(alpha: .34),
      blurRadius: 24,
      offset: const Offset(0, 10),
    ),
  ];

  static final accentGlow = [
    BoxShadow(
      color: TomiColors.accent.withValues(alpha: .22),
      blurRadius: 20,
      offset: const Offset(0, 6),
    ),
  ];
}

