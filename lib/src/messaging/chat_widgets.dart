import '../design/tomi_tokens.dart';
import '../preferences/network_media_image.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';

final _giphyStickerRegex = RegExp(r'^giphy:([A-Za-z0-9_-]{4,64})$');

bool isGiphyStickerId(String? id) =>
    id != null && _giphyStickerRegex.hasMatch(id);

String? giphyMediaUrl(String id, {bool preview = false}) {
  final match = _giphyStickerRegex.firstMatch(id);
  if (match == null) return null;
  final giphyId = match.group(1)!;
  return 'https://media.giphy.com/media/$giphyId/${preview ? '100w' : '200w'}.gif';
}

class ChatPalette {
  ChatPalette(this.dark);
  factory ChatPalette.of(BuildContext c) =>
      ChatPalette(Theme.of(c).brightness == Brightness.dark);
  final bool dark;
  Color get background =>
      dark ? TomiColors.background : TomiPalette.light.background;
  Color get surface => dark ? TomiColors.surface : TomiPalette.light.surface;
  Color get raised => dark ? TomiColors.raised : TomiPalette.light.raised;
  Color get outgoing =>
      dark ? TomiColors.outgoing : const Color(0xFFF9EED4);
  Color get outgoingBorder =>
      dark ? const Color(0xFF4B3D22) : const Color(0xFFDFC48B);
  Color get incoming => dark ? TomiColors.surface : TomiPalette.light.surface;
  Color get incomingBorder => dark
      ? TomiColors.border.withValues(alpha: .65)
      : TomiPalette.light.border;
  Color get text => dark ? TomiColors.text : TomiPalette.light.text;
  Color get muted => dark ? TomiColors.muted : TomiPalette.light.muted;
  Color get line => dark ? TomiColors.border : TomiPalette.light.border;
  Color get accent => dark ? TomiColors.accent : TomiPalette.light.accent;
  Color get linkOutgoing =>
      dark ? TomiColors.accentSoft : const Color(0xFF8C5F12);
  Color get linkIncoming =>
      dark ? TomiColors.accent : const Color(0xFF9C6D1A);
}

class ChatSurface extends StatelessWidget {
  const ChatSurface({super.key, required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final p = ChatPalette.of(context), base = Theme.of(context);
    return Theme(
      data: base.copyWith(
        scaffoldBackgroundColor: p.background,
        colorScheme: base.colorScheme.copyWith(
          primary: p.accent,
          onPrimary: p.dark ? TomiColors.background : Colors.white,
          surface: p.surface,
          onSurface: p.text,
        ),
        appBarTheme: base.appBarTheme.copyWith(
          backgroundColor: p.surface,
          foregroundColor: p.text,
          titleSpacing: 0,
          scrolledUnderElevation: 0,
          elevation: 0,
        ),
        dividerColor: p.line,
        iconTheme: IconThemeData(color: p.text),
        textTheme: base.textTheme.apply(
          bodyColor: p.text,
          displayColor: p.text,
        ),
        popupMenuTheme: PopupMenuThemeData(
          color: p.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: p.line.withValues(alpha: .7)),
          ),
        ),
        bottomSheetTheme: BottomSheetThemeData(
          backgroundColor: p.surface,
          showDragHandle: true,
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: p.raised,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: p.line.withValues(alpha: .45)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(18),
            borderSide: BorderSide(color: p.accent, width: 1.2),
          ),
          hintStyle: TextStyle(color: p.muted),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 13,
          ),
        ),
      ),
      child: child,
    );
  }
}

String chatTime(DateTime? time, {bool inbox = false}) {
  if (time == null) return '';
  final d = time.toLocal(),
      now = DateTime.now(),
      today = DateTime(now.year, now.month, now.day),
      day = DateTime(d.year, d.month, d.day),
      age = today.difference(day).inDays;
  if (inbox && age == 1) return 'أمس';
  if (inbox && age > 1) return '${d.day}/${d.month}';
  return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

String chatDay(DateTime? date) {
  if (date == null) return '';
  final d = date.toLocal(),
      n = DateTime.now(),
      days = DateTime(
        n.year,
        n.month,
        n.day,
      ).difference(DateTime(d.year, d.month, d.day)).inDays;
  return days == 0
      ? 'اليوم'
      : days == 1
      ? 'أمس'
      : '${d.day}/${d.month}/${d.year}';
}

String documentSize(int bytes) => bytes >= 1024 * 1024
    ? '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB'
    : '${(bytes / 1024).ceil()} KB';
const animatedStickerIds = ['gif_heart', 'gif_wave', 'gif_party'];
const tomiStickers = {
  'gif_heart': ('قلب متحرك', Icons.favorite_rounded),
  'gif_wave': ('هلا متحركة', Icons.waving_hand_rounded),
  'gif_party': ('احتفال متحرك', Icons.celebration_rounded),
  'hello': ('هلا', Icons.waving_hand_rounded),
  'love': ('أحبك', Icons.favorite_rounded),
  'laugh': ('هههه', Icons.sentiment_very_satisfied_rounded),
  'thanks': ('تسلم', Icons.auto_awesome_rounded),
  'wow': ('واو!', Icons.star_rounded),
  'sad': ('زعلان', Icons.water_drop_rounded),
  'sleep': ('تصبح على خير', Icons.bedtime_rounded),
  'party': ('مبروك!', Icons.celebration_rounded),
  'angry': ('معصّب', Icons.whatshot_rounded),
  'cool': ('على راحتك', Icons.face_retouching_natural_rounded),
  'coffee': ('قهوة؟', Icons.coffee_rounded),
  'hug': ('حضن كبير', Icons.handshake_rounded),
};

class TomiSticker extends StatelessWidget {
  const TomiSticker({super.key, required this.id, this.size = 128});
  final String id;
  final double size;
  @override
  Widget build(BuildContext context) {
    final giphyUrl = giphyMediaUrl(id);
    if (giphyUrl != null) {
      final p = ChatPalette.of(context);
      final width = size * 1.25;
      return Semantics(
        label: 'صورة GIF من GIPHY',
        image: true,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: Container(
            width: width,
            height: size,
            decoration: BoxDecoration(
              color: p.raised,
              border: Border.all(color: p.line.withValues(alpha: .55)),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              fit: StackFit.expand,
              children: [
                NetworkMediaImage(
                  giphyUrl,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.gif_box_rounded,
                          size: 32,
                          color: p.accent,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'GIF',
                          style: TextStyle(
                            color: p.muted,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                PositionedDirectional(
                  bottom: 6,
                  start: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .62),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'GIPHY',
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: .6,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }
    final s = tomiStickers[id] ?? tomiStickers['hello']!;
    if (animatedStickerIds.contains(id) &&
        !MediaQuery.disableAnimationsOf(context)) {
      return Semantics(
        label: 'GIF ${s.$1}',
        image: true,
        child: Image.asset(
          'assets/stickers/$id.gif',
          width: size,
          height: size,
          fit: BoxFit.contain,
          gaplessPlayback: true,
        ),
      );
    }
    return Semantics(
      label: 'ملصق ${s.$1}',
      image: true,
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(child: CustomPaint(painter: _StickerPainter(id))),
            Positioned(
              top: size * .04,
              right: size * .02,
              child: Icon(
                s.$2,
                size: size * .25,
                color: id == 'love'
                    ? const Color(0xFFFF7FA8)
                    : const Color(0xFFFFD979),
              ),
            ),
            Positioned(
              bottom: size * .02,
              left: 0,
              right: 0,
              child: Text(
                s.$1,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: math.max(10, size * .11),
                  height: 1.1,
                  fontWeight: FontWeight.w800,
                  color: ChatPalette.of(context).dark
                      ? const Color(0xFFBBDCFF)
                      : TomiColors.outgoing,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StickerPainter extends CustomPainter {
  _StickerPainter(this.id);
  final String id;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 128, size.height / 128);
    final body = RRect.fromRectAndRadius(
          const Rect.fromLTWH(25, 28, 80, 77),
          const Radius.circular(31),
        ),
        white = Paint()..color = const Color(0xFFEAF4FF),
        blue = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF94C9FF), Color(0xFF488AE8), Color(0xFF4165C7)],
          ).createShader(body.outerRect);
    canvas.drawShadow(
      Path()..addRRect(body),
      const Color(0xFF0C274A),
      5,
      false,
    );
    final outline = Paint()
      ..color = const Color(0xFFD8EBFF)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4;
    canvas.drawCircle(const Offset(24, 59), 10, blue);
    canvas.drawCircle(const Offset(106, 59), 10, blue);
    canvas.drawRRect(body, blue);
    canvas.drawRRect(body, outline);
    canvas.drawLine(const Offset(63, 29), const Offset(63, 18), outline);
    canvas.drawCircle(
      const Offset(63, 15),
      6,
      Paint()..color = const Color(0xFFFFD979),
    );
    for (final x in [48.0, 80.0]) {
      if (id == 'sleep') {
        canvas.drawLine(
          Offset(x - 6, 60),
          Offset(x + 6, 60),
          Paint()
            ..color = const Color(0xFF19395D)
            ..strokeWidth = 4
            ..strokeCap = StrokeCap.round,
        );
      } else {
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x, 59), width: 19, height: 24),
          white,
        );
        canvas.drawOval(
          Rect.fromCenter(center: Offset(x + 1, 61), width: 8, height: 13),
          Paint()..color = const Color(0xFF153659),
        );
        canvas.drawCircle(Offset(x + 3, 57), 2, white);
      }
    }
    final mouth = Paint()
      ..color = const Color(0xFF183958)
      ..strokeWidth = 3.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    if (id == 'wow')
      canvas.drawOval(const Rect.fromLTWH(57, 77, 14, 19), mouth);
    else if (id == 'sad' || id == 'angry')
      canvas.drawArc(
        const Rect.fromLTWH(52, 81, 25, 16),
        math.pi,
        math.pi,
        false,
        mouth,
      );
    else
      canvas.drawArc(
        const Rect.fromLTWH(49, 70, 30, 24),
        0,
        math.pi,
        false,
        mouth,
      );
    canvas.drawOval(
      const Rect.fromLTWH(32, 72, 13, 7),
      Paint()..color = const Color(0xFFFFB1C6).withValues(alpha: .7),
    );
    canvas.drawOval(
      const Rect.fromLTWH(86, 72, 13, 7),
      Paint()..color = const Color(0xFFFFB1C6).withValues(alpha: .7),
    );
    if (id == 'angry') {
      canvas.drawLine(const Offset(40, 43), const Offset(55, 48), mouth);
      canvas.drawLine(const Offset(74, 48), const Offset(89, 43), mouth);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_StickerPainter old) => old.id != id;
}

class ChatWallpaperPreset {
  const ChatWallpaperPreset({
    required this.name,
    required this.darkColors,
    required this.lightColors,
    required this.accent,
  });

  final String name;
  final List<Color> darkColors;
  final List<Color> lightColors;
  final Color accent;

  List<Color> colorsFor(bool isDark) => isDark ? darkColors : lightColors;
}

const chatWallpaperPresets = <ChatWallpaperPreset>[
  ChatWallpaperPreset(
    name: 'الافتراضية',
    darkColors: [Color(0xFF0A0B0F), Color(0xFF10131B)],
    lightColors: [Color(0xFFFAF7F2), Color(0xFFF3ECE0)],
    accent: Color(0xFFE5BA63),
  ),
  ChatWallpaperPreset(
    name: 'ليل بنفسجي',
    darkColors: [Color(0xFF211338), Color(0xFF331B54), Color(0xFF140D24)],
    lightColors: [Color(0xFFEDE0FC), Color(0xFFF5E9FC), Color(0xFFFAF4FF)],
    accent: Color(0xFFA855F7),
  ),
  ChatWallpaperPreset(
    name: 'محيط',
    darkColors: [Color(0xFF0C2338), Color(0xFF13415E), Color(0xFF091A2B)],
    lightColors: [Color(0xFFCDE7FC), Color(0xFFE2F2FE), Color(0xFFF3FAFF)],
    accent: Color(0xFF38BDF8),
  ),
  ChatWallpaperPreset(
    name: 'غابة',
    darkColors: [Color(0xFF0C2B24), Color(0xFF154D40), Color(0xFF091E19)],
    lightColors: [Color(0xFFC7EFE0), Color(0xFFE0F7EE), Color(0xFFF2FCF8)],
    accent: Color(0xFF22C55E),
  ),
  ChatWallpaperPreset(
    name: 'وردي',
    darkColors: [Color(0xFF38192C), Color(0xFF56233E), Color(0xFF22111D)],
    lightColors: [Color(0xFFFCD9E5), Color(0xFFFEEAF0), Color(0xFFFFF5F8)],
    accent: Color(0xFFFF4D67),
  ),
  ChatWallpaperPreset(
    name: 'فحمي',
    darkColors: [Color(0xFF17191F), Color(0xFF232732), Color(0xFF111318)],
    lightColors: [Color(0xFFE6E9F0), Color(0xFFF1F3F7), Color(0xFFF8F9FB)],
    accent: Color(0xFF94A3B8),
  ),
  ChatWallpaperPreset(
    name: 'ذهبي ملكي',
    darkColors: [Color(0xFF2A200E), Color(0xFF473514), Color(0xFF15120C)],
    lightColors: [Color(0xFFFAE5B4), Color(0xFFFDF0CE), Color(0xFFFFF9EA)],
    accent: Color(0xFFE5BA63),
  ),
  ChatWallpaperPreset(
    name: 'قهوة بغداد',
    darkColors: [Color(0xFF261811), Color(0xFF432A1C), Color(0xFF16100D)],
    lightColors: [Color(0xFFF0D9C2), Color(0xFFF7E9D9), Color(0xFFFDF6EE)],
    accent: Color(0xFFD98A54),
  ),
];

ChatWallpaperPreset chatWallpaperPreset(int index) =>
    chatWallpaperPresets[index.clamp(0, chatWallpaperPresets.length - 1)];

class ChatWallpaperBackdrop extends StatelessWidget {
  const ChatWallpaperBackdrop({
    super.key,
    required this.presetIndex,
    required this.isDark,
    required this.patternColor,
    this.imageProvider,
  });

  final int presetIndex;
  final bool isDark;
  final Color patternColor;
  final ImageProvider<Object>? imageProvider;

  @override
  Widget build(BuildContext context) {
    final preset = chatWallpaperPreset(presetIndex);
    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: preset.colorsFor(isDark),
            ),
          ),
          child: CustomPaint(painter: ChatWallpaper(patternColor)),
        ),
        if (imageProvider != null) ...[
          Image(
            image: imageProvider!,
            fit: BoxFit.cover,
            gaplessPlayback: true,
          ),
          ColoredBox(
            color: (isDark ? Colors.black : Colors.white).withValues(
              alpha: isDark ? .26 : .14,
            ),
          ),
        ],
      ],
    );
  }
}

class ChatWallpaper extends CustomPainter {
  ChatWallpaper(this.color);
  final Color color;
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 1.1
      ..style = PaintingStyle.stroke;
    for (double y = 20; y < s.height; y += 76) {
      for (double x = 18; x < s.width; x += 76) {
        c.save();
        c.translate(x + (y % 152 == 20 ? 0 : 24), y);
        c.rotate(-.18);
        c.drawRRect(
          RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, 24, 18),
            const Radius.circular(6),
          ),
          p,
        );
        c.drawLine(const Offset(6, 18), const Offset(4, 24), p);
        c.drawLine(const Offset(4, 24), const Offset(14, 18), p);
        c.drawCircle(const Offset(42, 33), 7, p);
        c.drawLine(const Offset(40, 44), const Offset(45, 51), p);
        c.drawLine(const Offset(45, 44), const Offset(40, 51), p);
        c.restore();
      }
    }
  }

  @override
  bool shouldRepaint(ChatWallpaper old) => old.color != color;
}
