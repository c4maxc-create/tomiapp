import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomi_app/src/accounts/account_api.dart';
import 'package:tomi_app/src/accounts/account_controller.dart';
import 'package:tomi_app/src/design/tomi_theme.dart';
import 'package:tomi_app/src/live/live_pages.dart';
import 'account_fakes.dart';
import 'chat_test.dart' show ChatFakeApi;

class _Phase6LiveApi extends ChatFakeApi {
  int minCharisma;
  int myCharisma;
  bool isOwner;
  List<Map<String, dynamic>> activeLives;
  final List<Map<String, dynamic>> sentGifts = [];
  int? updatedMinCharisma;

  _Phase6LiveApi({
    this.minCharisma = 500,
    this.myCharisma = 120,
    this.isOwner = false,
    List<Map<String, dynamic>>? activeLives,
  }) : activeLives = activeLives ?? [];

  @override
  Future<Map<String, dynamic>> chatRequest(
    String token,
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    if (path == '/v1/lives' && method == 'GET') {
      return {
        'configured': true,
        'serverNow': DateTime.now().millisecondsSinceEpoch,
        'minCharisma': minCharisma,
        'myCharisma': myCharisma,
        'canGoLive': isOwner || myCharisma >= minCharisma,
        'isOwner': isOwner,
        'battleDurationSeconds': 180,
        'lives': activeLives,
      };
    }
    if (path == '/v1/lives/settings' && method == 'PUT') {
      updatedMinCharisma = (body?['minCharisma'] as num?)?.toInt();
      if (updatedMinCharisma != null) minCharisma = updatedMinCharisma!;
      return {'ok': true, 'minCharisma': minCharisma};
    }
    if (path.endsWith('/gift') && method == 'POST') {
      sentGifts.add(Map<String, dynamic>.from(body ?? {}));
      return {
        'ok': true,
        'gift': body?['gift'] ?? 100,
        'charismaAdded': ((body?['gift'] as num? ?? 100).toInt() * 20) ~/ 100,
        'live': {
          'id': '11111111-1111-4111-8111-111111111111',
          'title': 'سهرة بغداد',
          'status': 'live',
          'isMine': false,
          'viewerCount': 12,
          'giftsCoins': 300,
          'host': {'id': 'host-1', 'displayName': 'نور'},
          'battle': null,
        },
      };
    }
    if (path.endsWith('/join') || path.endsWith('/heartbeat')) {
      throw const AccountFailure(
        'LIVE_PREVIEW',
        'معاينة واجهة البث',
        status: 503,
      );
    }
    return super.chatRequest(token, method, path, body: body, query: query);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'Phase 6: LiveHub shows charisma gate progress, owner settings dialog, and PK stream badge at 320x640 2.0x',
    (t) async {
      t.view.physicalSize = const Size(320, 640);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);

      final api = _Phase6LiveApi(
        minCharisma: 500,
        myCharisma: 120,
        isOwner: true,
        activeLives: [
          {
            'id': '11111111-1111-4111-8111-111111111111',
            'title': 'سهرة بغداد',
            'status': 'live',
            'isMine': false,
            'viewerCount': 24,
            'giftsCoins': 600,
            'host': {'id': 'host-1', 'displayName': 'نور'},
            'battle': {
              'id': '22222222-2222-4222-8222-222222222222',
              'aId': '11111111-1111-4111-8111-111111111111',
              'bId': '33333333-3333-4333-8333-333333333333',
              'state': 'playing',
              'durationSeconds': 180,
              'endsAt': DateTime.now().millisecondsSinceEpoch + 150000,
              'aScore': 420,
              'bScore': 210,
            },
          },
        ],
      );
      final a = AccountController(
        api: api,
        vault: MemoryTokenVault('token'),
        realtimeEnabled: false,
      );
      await a.restore();

      await t.pumpWidget(
        MaterialApp(
          theme: TomiTheme.dark(),
          builder: (c, child) => MediaQuery(
            data: MediaQuery.of(c).copyWith(
              textScaler: const TextScaler.linear(2.0),
            ),
            child: child!,
          ),
          home: LiveHub(accounts: a),
        ),
      );
      await t.pumpAndSettle();

      expect(find.byKey(const Key('live-charisma-gate')), findsOneWidget);
      expect(find.byKey(const Key('live-owner-settings')), findsOneWidget);
      expect(find.textContaining('جولات PK • 3 دقائق'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.tap(find.byKey(const Key('live-owner-settings')));
      await t.pumpAndSettle();
      await t.enterText(
        find.byKey(const Key('live-min-charisma-input')),
        '1500',
      );
      await t.tap(find.byKey(const Key('live-min-charisma-save')));
      await t.pumpAndSettle();
      expect(api.updatedMinCharisma, 1500);
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      a.dispose();
    },
  );

  testWidgets(
    'Phase 6: LiveRoomPage sends direct viewer gifts and renders 3-minute PK tug-of-war HUD',
    (t) async {
      final api = _Phase6LiveApi();
      final a = AccountController(
        api: api,
        vault: MemoryTokenVault('token'),
        realtimeEnabled: false,
      );
      await a.restore();

      final soloLive = {
        'id': '11111111-1111-4111-8111-111111111111',
        'title': 'سهرة بغداد',
        'status': 'live',
        'isMine': false,
        'viewerCount': 12,
        'giftsCoins': 0,
        'host': {'id': 'host-1', 'displayName': 'نور'},
        'battle': null,
      };
      api.activeLives = [soloLive];

      await t.pumpWidget(
        MaterialApp(
          theme: TomiTheme.dark(),
          home: LiveRoomPage(accounts: a, initial: soloLive),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const Key('live-direct-gift')), findsOneWidget);
      await t.tap(find.text('🎁 300'));
      await t.pump(const Duration(milliseconds: 100));
      expect(api.sentGifts.length, 1);
      expect(api.sentGifts.first['gift'], 300);
      expect(t.takeException(), isNull);

      final pkLive = {
        ...soloLive,
        'battle': {
          'id': '22222222-2222-4222-8222-222222222222',
          'aId': '11111111-1111-4111-8111-111111111111',
          'bId': '33333333-3333-4333-8333-333333333333',
          'state': 'playing',
          'durationSeconds': 180,
          'endsAt': DateTime.now().millisecondsSinceEpoch + 120000,
          'aScore': 750,
          'bScore': 320,
        },
      };
      await t.pumpWidget(
        MaterialApp(
          theme: TomiTheme.dark(),
          home: LiveRoomPage(
            key: const ValueKey('pk-stage'),
            accounts: a,
            initial: pkLive,
          ),
        ),
      );
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('live-pk-hud')), findsOneWidget);
      expect(find.text('PK VS'), findsOneWidget);
      expect(find.text('750'), findsOneWidget);
      expect(find.text('320'), findsOneWidget);
      expect(t.takeException(), isNull);

      await t.pumpWidget(const SizedBox());
      await t.pump();
      a.dispose();
    },
  );
}
