import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:tomi_app/src/design/tomi_theme.dart';
import 'package:tomi_app/src/gaming/game_controller.dart';
import 'package:tomi_app/src/gaming/game_hub.dart';
import 'package:tomi_app/src/gaming/game_lobby_template.dart';
import 'games17_test.dart'
    show GameMemoryIntents, gameAccount, gameSummary, ready, reply, viewport;

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Phase 4: GameHub renders bespoke templates for all 5 games at 320x640 2.0x without overflow',
    (t) async {
      viewport(t, const Size(320, 640));
      final a = await gameAccount(
        handler: (r) async {
          if (r.url.path == '/v1/games') {
            return reply({
              ...gameSummary(),
              'availableGames': ['uno', 'snakes', 'jackaroo', 'camel'],
            });
          }
          return reply({});
        },
      );
      addTearDown(a.dispose);

      await t.pumpWidget(
        MaterialApp(
          theme: TomiTheme.dark(),
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: Scaffold(body: GameHub(accounts: a)),
        ),
      );
      await t.pumpAndSettle();

      expect(find.byKey(const Key('games-metrics')), findsOneWidget);
      expect(find.byKey(const Key('game-join')), findsOneWidget);
      for (final kind in ['uno', 'snakes', 'jackaroo', 'camel', 'roulette']) {
        final tile = find.byKey(ValueKey('game-tile-$kind'));
        await t.scrollUntilVisible(
          tile,
          180,
          scrollable: find.byType(Scrollable).first,
        );
        expect(tile, findsOneWidget);
      }
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );

  testWidgets(
    'Phase 4: Per-game lobby template supports random online matchmaking, cancellation, and friends options',
    (t) async {
      viewport(t, const Size(390, 844));
      final calls = <String>[];
      var searching = false;
      final a = await gameAccount(
        handler: (r) async {
          calls.add('${r.method} ${r.url.path}');
          if (r.url.path == '/v1/games/search') {
            searching = true;
            return reply({
              ...gameSummary(),
              'availableGames': ['uno', 'snakes', 'jackaroo', 'camel'],
              'search': {'status': 'searching', 'kind': 'jackaroo'},
            });
          }
          if (r.url.path == '/v1/games/search/cancel') {
            searching = false;
            return reply({
              ...gameSummary(),
              'availableGames': ['uno', 'snakes', 'jackaroo', 'camel'],
              'search': null,
            });
          }
          if (r.url.path == '/v1/games') {
            return reply({
              ...gameSummary(),
              'availableGames': ['uno', 'snakes', 'jackaroo', 'camel'],
              if (searching)
                'search': {'status': 'searching', 'kind': 'jackaroo'},
            });
          }
          return http.Response(jsonEncode({}), 200);
        },
      );
      addTearDown(a.dispose);
      final c = GamesController(
        a,
        intents: GameMemoryIntents(),
        autoPoll: false,
      );
      addTearDown(c.dispose);
      await t.pump();
      await t.runAsync(() => ready(c));

      await t.pumpWidget(
        MaterialApp(
          theme: TomiTheme.dark(),
          home: GameLobbyPage(
            kind: 'jackaroo',
            controller: c,
            onEnterTable: () async {},
          ),
        ),
      );
      await t.pumpAndSettle();

      expect(find.byKey(const ValueKey('game-lobby-jackaroo')), findsOneWidget);
      expect(find.byKey(const Key('lobby-mode-online')), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const Key('lobby-mode-friends')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('lobby-mode-friends')), findsOneWidget);
      expect(find.byKey(const Key('lobby-create-friends')), findsOneWidget);
      expect(find.byKey(const Key('lobby-join-code')), findsOneWidget);
      await t.scrollUntilVisible(
        find.byKey(const Key('lobby-mode-practice')),
        160,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byKey(const Key('lobby-mode-practice')), findsOneWidget);

      await t.scrollUntilVisible(
        find.byKey(const Key('lobby-mode-online')),
        -160,
        scrollable: find.byType(Scrollable).first,
      );
      await t.tap(find.byKey(const Key('lobby-mode-online')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));

      expect(calls, contains('POST /v1/games/search'));
      expect(find.byKey(const Key('game-searching-banner')), findsOneWidget);

      await t.ensureVisible(find.byKey(const Key('game-cancel-search')));
      await t.tap(find.byKey(const Key('game-cancel-search')));
      await t.pump();
      await t.pump(const Duration(milliseconds: 200));

      expect(calls, contains('POST /v1/games/search/cancel'));
      expect(find.byKey(const Key('game-searching-banner')), findsNothing);
      expect(t.takeException(), isNull);
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
}
