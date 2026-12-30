import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomi_app/src/chat.dart';
import 'package:tomi_app/src/design/tomi_theme.dart';
import 'package:tomi_app/src/gaming/game_controller.dart';
import 'package:tomi_app/src/gaming/game_lobby_template.dart';
import 'package:tomi_app/src/home.dart';
import 'package:tomi_app/src/model.dart';
import 'package:tomi_app/src/voice_rooms/room_badges.dart';
import 'package:tomi_app/src/voice_rooms/room_screens.dart';

import 'games17_test.dart' show GameMemoryIntents;
import 'room_features_test.dart' show richRoom;

Widget _themedApp(Widget home, {required bool light}) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: light ? TomiTheme.light() : TomiTheme.dark(),
  home: home,
);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TomiThemeController.instance.setDark(true);
  });

  testWidgets('StoryPage maintains high text contrast in Light and Dark modes', (
    tester,
  ) async {
    const storyText = 'مساء الخير من بغداد ✨ تجربة الستوري بالوضع الفاتح والداكن';

    // 1) Light Mode: text must be dark ink on light ivory card.
    await tester.pumpWidget(
      _themedApp(
        const StoryPage(name: 'نور', text: storyText),
        light: true,
      ),
    );
    await tester.pumpAndSettle();

    final lightTextWidget = tester.widget<Text>(find.text(storyText));
    expect(lightTextWidget.style?.color, isNotNull);
    expect(
      lightTextWidget.style!.color!.computeLuminance(),
      lessThan(0.2),
      reason: 'Light Mode story text should be dark high-contrast ink',
    );
    final lightScaffold = tester.widget<Scaffold>(find.byType(Scaffold));
    expect(
      lightScaffold.backgroundColor!.computeLuminance(),
      greaterThan(0.8),
      reason: 'Light Mode story scaffold should be bright warm ivory',
    );

    // 2) Dark Mode: text must be crisp white on dark glass card.
    await tester.pumpWidget(
      _themedApp(
        const StoryPage(name: 'نور', text: storyText),
        light: false,
      ),
    );
    await tester.pumpAndSettle();

    final darkTextWidget = tester.widget<Text>(find.text(storyText));
    expect(darkTextWidget.style?.color, isNotNull);
    expect(
      darkTextWidget.style!.color!.computeLuminance(),
      greaterThan(0.85),
      reason: 'Dark Mode story text should be bright white',
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'VoiceRoomPage renders 24-seat reference layout and inherits Light Mode everywhere',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(412, 915);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final (a, c, api, audio) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.features['level'] = 10;
      api.features['companionEnabled'] = true;
      api.seatCountOverride = 22;
      api.maxModeratorsOverride = 10;
      api.maxDeputiesOverride = 5;
      api.version++;
      await c.tick();
      final ownerIdentity = c.me?.identity ?? c.active!.owner?.id;
      if (ownerIdentity != null) {
        audio.speakers.add(ownerIdentity);
      }

      await tester.pumpWidget(
        _themedApp(
          VoiceRoomPage(controller: c),
          light: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));

      // Verify VoiceRoomPage is genuinely in Light Mode (no forced dark wrapper).
      final stageCtx = tester.element(find.byType(VoiceRoomPage));
      expect(Theme.of(stageCtx).brightness, Brightness.light);

      // Verify 2 host seats + 22 guest seats = 24 total seats exist, follow
      // strict 3-tier sizing (hosts > 1-8 > 9-22), and fit on screen WITHOUT scrolling.
      final hostSeat = find.byKey(const ValueKey('room-seat--1'));
      final vipSeat = find.byKey(const ValueKey('room-seat-0'));
      final lowerSeat = find.byKey(const ValueKey('room-seat-8'));
      final lastSeat = find.byKey(const ValueKey('room-seat-21'));
      expect(hostSeat, findsOneWidget);
      expect(find.byKey(const ValueKey('room-seat--2')), findsOneWidget);
      expect(vipSeat, findsOneWidget);
      expect(find.byKey(const ValueKey('room-seat-7')), findsOneWidget);
      expect(lowerSeat, findsOneWidget);
      expect(lastSeat, findsOneWidget);
      expect(tester.getTopLeft(hostSeat).dy, greaterThan(0));
      expect(
        tester.getSize(hostSeat).width,
        greaterThan(tester.getSize(vipSeat).width),
      );
      expect(
        tester.getSize(vipSeat).width,
        greaterThan(tester.getSize(lowerSeat).width),
      );
      final lastSeatBottom = tester.getBottomLeft(lastSeat).dy;
      expect(
        lastSeatBottom,
        lessThan(680),
        reason: 'All 24 mics must be visible on screen without scrolling',
      );

      // Verify changing room background in Light Mode visibly changes the sky gradient.
      List<Color> activeSkyColors() {
        final container = tester.widget<Container>(
          find
              .descendant(
                of: find.byType(VoiceRoomPage),
                matching: find.byWidgetPredicate(
                  (w) =>
                      w is Container &&
                      w.decoration is BoxDecoration &&
                      (w.decoration! as BoxDecoration).gradient
                          is LinearGradient,
                ),
              )
              .first,
        );
        return ((container.decoration! as BoxDecoration).gradient!
                as LinearGradient)
            .colors;
      }

      api.features['background'] = 'ocean';
      api.version++;
      await c.tick();
      await tester.pump(const Duration(milliseconds: 100));
      final oceanSky = activeSkyColors();

      api.features['background'] = 'company_phoenix';
      api.version++;
      await c.tick();
      await tester.pump(const Duration(milliseconds: 100));
      final phoenixSky = activeSkyColors();

      api.features['background'] = 'company_royal';
      api.version++;
      await c.tick();
      await tester.pump(const Duration(milliseconds: 100));
      final royalSky = activeSkyColors();

      expect(oceanSky, isNot(equals(phoenixSky)));
      expect(phoenixSky, isNot(equals(royalSky)));
      expect(oceanSky, isNot(equals(royalSky)));

      // Verify RoomSettingsPage single unified control selects Section 1 (1-8)
      // and hides seats beyond 8 on VoiceRoomPage cleanly.
      await tester.pumpWidget(
        _themedApp(
          RoomSettingsPage(controller: c),
          light: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      final settingsCtx = tester.element(find.byType(RoomSettingsPage));
      expect(Theme.of(settingsCtx).brightness, Brightness.light);

      final visibleSeatsRow = find.byKey(const Key('room-visible-seats-row'));
      await tester.scrollUntilVisible(visibleSeatsRow, 150);
      await tester.tap(visibleSeatsRow);
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room-seat-section-sec1')));
      await tester.pumpAndSettle();
      expect(api.features['visibleSeats'], 8);

      await tester.pumpWidget(
        _themedApp(
          VoiceRoomPage(controller: c),
          light: true,
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      expect(find.byKey(const ValueKey('room-seat-7')), findsOneWidget);
      expect(find.byKey(const ValueKey('room-seat-8')), findsNothing);

      // Verify tapping an empty seat as staff exposes lock-without-hide & mute.
      await tester.tap(find.byKey(const ValueKey('room-seat-7')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('إغلاق المقعد (بدون إخفائه)'), findsOneWidget);
      expect(find.text('كتم المقعد'), findsOneWidget);
      Navigator.of(tester.element(find.text('كتم المقعد'))).pop();
      await tester.pump(const Duration(milliseconds: 350));

      // Verify Room Levels Roadmap sheet inherits Light Mode cleanly.
      showRoomLevelsRoadmapSheet(
        tester.element(find.byType(VoiceRoomPage)),
        c.active!,
      );
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.textContaining('مستوى الغرفة'), findsWidgets);
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'Private Chat wallpapers, Call Preview, and Game Lobby all follow Light Mode cleanly',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(390, 844);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final store = TomiStore();
      final (a, _, _, _) = await richRoom();
      addTearDown(a.dispose);
      final games = GamesController(
        a,
        intents: GameMemoryIntents(),
        autoPoll: false,
      );
      addTearDown(games.dispose);

      await tester.pumpWidget(
        _themedApp(
          ChatPage(store: store, chat: store.chats.first),
          light: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(ChatPage))).brightness,
        Brightness.light,
      );

      // Open wallpaper picker, select curated 'ذهبي ملكي' (index 6) and save.
      await tester.tap(find.byKey(const Key('preview-chat-wallpaper')));
      await tester.pumpAndSettle();
      expect(find.text('الخلفيات المقترحة'), findsOneWidget);
      expect(find.text('صورة من الاستوديو'), findsOneWidget);
      await tester.tap(find.text('ذهبي ملكي'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('حفظ الخلفية'));
      await tester.pumpAndSettle();
      expect(store.chats.first.wallpaper, 6);

      await tester.pumpWidget(
        _themedApp(
          const CallPreviewPage(name: 'نور', video: true),
          light: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(CallPreviewPage))).brightness,
        Brightness.light,
      );

      await tester.pumpWidget(
        _themedApp(
          GameLobbyPage(
            kind: 'jackaroo',
            controller: games,
            onEnterTable: () async {},
          ),
          light: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(GameLobbyPage))).brightness,
        Brightness.light,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
