import 'package:flutter/cupertino.dart' show CupertinoPageTransitionsBuilder;
import 'package:flutter/material.dart';
import 'tomi_tokens.dart';

class TomiTheme {
  static ThemeData dark() {
    final scheme =
        ColorScheme.fromSeed(
          seedColor: TomiColors.accent,
          brightness: Brightness.dark,
          surface: TomiColors.surface,
        ).copyWith(
          primary: TomiColors.accent,
          onPrimary: TomiColors.background,
          secondary: TomiColors.gold,
          onSecondary: TomiColors.background,
          tertiary: TomiColors.violet,
          surface: TomiColors.surface,
          surfaceContainerHighest: TomiColors.raised,
          onSurface: TomiColors.text,
          onSurfaceVariant: TomiColors.muted,
          outline: TomiColors.border,
          outlineVariant: TomiColors.border.withValues(alpha: .6),
          error: TomiColors.pink,
          onError: TomiColors.background,
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TomiRadius.control),
    );
    final subtleBorder = TomiColors.border.withValues(alpha: .55);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: scheme,
      scaffoldBackgroundColor: TomiColors.background,
      canvasColor: TomiColors.surface,
      dividerColor: subtleBorder,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: DividerThemeData(
        color: subtleBorder,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: TomiColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.card),
          side: BorderSide(color: subtleBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: TomiColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: subtleBorder),
        ),
        titleTextStyle: const TextStyle(
          color: TomiColors.text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: const TextStyle(
          color: TomiColors.muted,
          fontSize: 14,
          height: 1.65,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: TomiColors.accent,
        textColor: TomiColors.text,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: const TextStyle(
          color: TomiColors.text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: const TextStyle(
          color: TomiColors.muted,
          fontSize: 12.5,
          height: 1.5,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: TomiColors.background,
        foregroundColor: TomiColors.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: TomiColors.text,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: TomiColors.surface,
        surfaceTintColor: Colors.transparent,
        indicatorColor: TomiColors.accent.withValues(alpha: .16),
        indicatorShape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        iconTheme: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return IconThemeData(
            color: active ? TomiColors.accent : TomiColors.muted,
            size: active ? 24 : 22,
          );
        }),
        labelTextStyle: WidgetStateProperty.resolveWith((states) {
          final active = states.contains(WidgetState.selected);
          return TextStyle(
            color: active ? TomiColors.accent : TomiColors.muted,
            fontSize: 11.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
          );
        }),
      ),
      tabBarTheme: TabBarThemeData(
        labelColor: TomiColors.accent,
        unselectedLabelColor: TomiColors.muted,
        indicatorColor: TomiColors.accent,
        dividerColor: subtleBorder,
        labelStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
        unselectedLabelStyle: const TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 13.5,
        ),
      ),
      segmentedButtonTheme: SegmentedButtonThemeData(
        style: ButtonStyle(
          backgroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return TomiColors.accent.withValues(alpha: .18);
            }
            return TomiColors.surface;
          }),
          foregroundColor: WidgetStateProperty.resolveWith((states) {
            if (states.contains(WidgetState.selected)) {
              return TomiColors.accent;
            }
            return TomiColors.muted;
          }),
          side: WidgetStateProperty.all(BorderSide(color: subtleBorder)),
          shape: WidgetStateProperty.all(
            RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(TomiRadius.control),
            ),
          ),
          textStyle: WidgetStateProperty.all(
            const TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
          ),
        ),
      ),
      chipTheme: ChipThemeData(
        backgroundColor: TomiColors.raised,
        selectedColor: TomiColors.accent.withValues(alpha: .2),
        side: BorderSide(color: subtleBorder),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
        ),
        labelStyle: const TextStyle(
          color: TomiColors.text,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return TomiColors.background;
          return TomiColors.muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return TomiColors.accent;
          return TomiColors.raised;
        }),
        trackOutlineColor: WidgetStateProperty.all(subtleBorder),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: TomiColors.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: TomiColors.border,
        dragHandleSize: const Size(42, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TomiRadius.sheet),
          ),
        ),
      ),
      popupMenuTheme: PopupMenuThemeData(
        color: TomiColors.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          side: BorderSide(color: subtleBorder),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: TomiColors.raised,
        hintStyle: const TextStyle(color: TomiColors.muted),
        labelStyle: const TextStyle(color: TomiColors.muted),
        floatingLabelStyle: const TextStyle(
          color: TomiColors.accent,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: TomiColors.muted,
        suffixIconColor: TomiColors.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: BorderSide(color: subtleBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: BorderSide(color: subtleBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: const BorderSide(color: TomiColors.accent, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: const BorderSide(color: TomiColors.pink, width: 1.2),
        ),
        focusedErrorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: const BorderSide(color: TomiColors.pink, width: 1.6),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: TomiColors.accent,
          foregroundColor: TomiColors.background,
          disabledBackgroundColor: TomiColors.raised,
          disabledForegroundColor: TomiColors.muted,
          elevation: 0,
          shape: shape,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: TomiColors.text,
          backgroundColor: TomiColors.surface.withValues(alpha: .55),
          shape: shape,
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: subtleBorder),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: TomiColors.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: TomiColors.accent,
        foregroundColor: TomiColors.background,
        elevation: 4,
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: TomiColors.raised,
        contentTextStyle: const TextStyle(
          color: TomiColors.text,
          fontWeight: FontWeight.w500,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          side: BorderSide(color: subtleBorder),
        ),
      ),
      progressIndicatorTheme: const ProgressIndicatorThemeData(
        color: TomiColors.accent,
        linearTrackColor: TomiColors.raised,
      ),
    );
  }

  /// Warm Ivory & Champagne Gold light theme mirroring the obsidian layout.
  static ThemeData light() {
    const p = TomiPalette.light;
    final scheme =
        ColorScheme.fromSeed(
          seedColor: p.accent,
          brightness: Brightness.light,
          surface: p.surface,
        ).copyWith(
          primary: p.accent,
          onPrimary: Colors.white,
          secondary: p.gold,
          onSecondary: Colors.white,
          tertiary: const Color(0xFF7C3AED),
          surface: p.surface,
          surfaceContainerHighest: p.raised,
          onSurface: p.text,
          onSurfaceVariant: p.muted,
          outline: p.border,
          outlineVariant: p.border.withValues(alpha: .7),
          error: TomiColors.pink,
          onError: Colors.white,
        );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(TomiRadius.control),
    );
    final subtleBorder = p.border.withValues(alpha: .85);
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: scheme,
      scaffoldBackgroundColor: p.background,
      canvasColor: p.surface,
      dividerColor: subtleBorder,
      splashFactory: InkSparkle.splashFactory,
      dividerTheme: DividerThemeData(
        color: subtleBorder,
        thickness: 1,
        space: 1,
      ),
      cardTheme: CardThemeData(
        color: p.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        margin: const EdgeInsets.symmetric(vertical: 6),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.card),
          side: BorderSide(color: subtleBorder),
        ),
      ),
      dialogTheme: DialogThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(26),
          side: BorderSide(color: subtleBorder),
        ),
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 20,
          fontWeight: FontWeight.w800,
        ),
        contentTextStyle: TextStyle(
          color: p.muted,
          fontSize: 14,
          height: 1.65,
        ),
      ),
      listTileTheme: ListTileThemeData(
        iconColor: p.accent,
        textColor: p.text,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
        ),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
        subtitleTextStyle: TextStyle(
          color: p.muted,
          fontSize: 12.5,
          height: 1.5,
        ),
      ),
      pageTransitionsTheme: const PageTransitionsTheme(
        builders: {
          TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
          TargetPlatform.iOS: CupertinoPageTransitionsBuilder(),
          TargetPlatform.linux: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.windows: FadeUpwardsPageTransitionsBuilder(),
          TargetPlatform.macOS: CupertinoPageTransitionsBuilder(),
        },
      ),
      appBarTheme: AppBarTheme(
        backgroundColor: p.background,
        foregroundColor: p.text,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: false,
        titleTextStyle: TextStyle(
          color: p.text,
          fontSize: 19,
          fontWeight: FontWeight.w800,
        ),
      ),
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return Colors.white;
          return p.muted;
        }),
        trackColor: WidgetStateProperty.resolveWith((states) {
          if (states.contains(WidgetState.selected)) return p.accent;
          return p.raised;
        }),
        trackOutlineColor: WidgetStateProperty.all(subtleBorder),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: p.surface,
        surfaceTintColor: Colors.transparent,
        dragHandleColor: p.border,
        dragHandleSize: const Size(42, 4),
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(
            top: Radius.circular(TomiRadius.sheet),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: p.raised,
        hintStyle: TextStyle(color: p.muted),
        labelStyle: TextStyle(color: p.muted),
        floatingLabelStyle: TextStyle(
          color: p.accent,
          fontWeight: FontWeight.w600,
        ),
        prefixIconColor: p.muted,
        suffixIconColor: p.muted,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: BorderSide(color: subtleBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: BorderSide(color: subtleBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
          borderSide: BorderSide(color: p.accent, width: 1.5),
        ),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 16,
          vertical: 14,
        ),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: p.accent,
          foregroundColor: Colors.white,
          disabledBackgroundColor: p.raised,
          disabledForegroundColor: p.muted,
          elevation: 0,
          shape: shape,
          minimumSize: const Size(48, 48),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 15,
          ),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          foregroundColor: p.text,
          backgroundColor: p.surface,
          shape: shape,
          minimumSize: const Size(48, 46),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          side: BorderSide(color: subtleBorder),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w700,
            fontSize: 14,
          ),
        ),
      ),
      textButtonTheme: TextButtonThemeData(
        style: TextButton.styleFrom(
          foregroundColor: p.accent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      snackBarTheme: SnackBarThemeData(
        behavior: SnackBarBehavior.floating,
        backgroundColor: p.text,
        contentTextStyle: TextStyle(
          color: p.background,
          fontWeight: FontWeight.w600,
        ),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.control),
        ),
      ),
      progressIndicatorTheme: ProgressIndicatorThemeData(
        color: p.accent,
        linearTrackColor: p.raised,
      ),
    );
  }
}

/// Global Light / Dark appearance controller shared by all screens.
class TomiThemeController extends ValueNotifier<ThemeMode> {
  TomiThemeController._() : super(ThemeMode.dark);
  static final instance = TomiThemeController._();

  bool get isDark => value == ThemeMode.dark;
  void setDark(bool dark) {
    final next = dark ? ThemeMode.dark : ThemeMode.light;
    if (value != next) value = next;
  }

  void toggle() => setDark(!isDark);
}


