import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomi_app/src/accounts/account_api.dart';
import 'package:tomi_app/src/accounts/account_controller.dart';
import 'package:tomi_app/src/accounts/account_widgets.dart';
import 'package:tomi_app/src/voice_rooms/room_badges.dart';
import 'package:tomi_app/src/voice_rooms/room_controller.dart';
import 'package:tomi_app/src/voice_rooms/room_screens.dart';
import 'account_fakes.dart';
import 'rooms_test.dart' show RoomFakeApi, FakeRoomAudio, roomId, myId, peerId;

class RichRoomApi extends RoomFakeApi {
  final features = <String, dynamic>{
    'level': 3,
    'xp': 320,
    'remaining': 380,
    'next': 700,
    'floor': 300,
    'progress': .05,
    'background': 'ocean',
    'theme': 'gold',
    'announcement': 'هلا بكل أهل السالفة',
    'category': 'الأصدقاء',
    'companionEnabled': true,
    'chatDisabled': false,
    'imagesDisabled': false,
    'highQuality': true,
    'seats': [],
    'events': [],
  };
  final sends = <Map<String, dynamic>>[];
  bool failGift = false, ownerAbsent = false;
  int? seatCountOverride;
  int? maxModeratorsOverride;
  int? maxDeputiesOverride;
  String? tierOverride;
  List<Map<String, dynamic>> topSupporters = const [];
  Completer<void>? giftGate, giftLoadGate;
  int coins = 1000;
  bool followingState = false;
  int prefRevision = 0;
  final interactions = <String>[];
  int claimedChestsCount = 0;

  Map<String, dynamic> _dailyTasksPayload() => {
    'isVip': role == 'owner' || role == 'deputy',
    'chests': [
      {
        'index': 0,
        'requiredSeconds': 60,
        'rewardCoins': 15,
        'status': claimedChestsCount > 0 ? 'claimed' : 'claimable',
        'remainingSeconds': 0,
      },
      {
        'index': 1,
        'requiredSeconds': 300,
        'rewardCoins': 25,
        'status': 'countdown',
        'remainingSeconds': 240,
      },
      {
        'index': 2,
        'requiredSeconds': 600,
        'rewardCoins': 40,
        'status': 'queued',
        'remainingSeconds': 600,
      },
      {
        'index': 3,
        'requiredSeconds': 900,
        'rewardCoins': 60,
        'status': 'queued',
        'remainingSeconds': 900,
      },
      {
        'index': 4,
        'requiredSeconds': 1500,
        'rewardCoins': 90,
        'status': 'queued',
        'remainingSeconds': 1500,
      },
      {
        'index': 5,
        'requiredSeconds': 2400,
        'rewardCoins': 130,
        'status': 'queued',
        'remainingSeconds': 2400,
      },
    ],
    'vipChests': [
      {
        'index': 0,
        'requiredSeconds': 300,
        'rewardCoins': 100,
        'status': 'locked',
        'remainingSeconds': 300,
      },
      {
        'index': 1,
        'requiredSeconds': 1200,
        'rewardCoins': 220,
        'status': 'locked',
        'remainingSeconds': 1200,
      },
    ],
    'tasks': [
      {'id': 'follow', 'title': 'متابعة غرفة', 'done': followingState},
      {'id': 'gift', 'title': 'إرسال هدية واحدة في الغرفة', 'done': false},
      {'id': 'message', 'title': 'إرسال رسالة واحدة في الغرفة', 'done': false},
    ],
  };

  @override
  Map<String, dynamic> get snapshot {
    final d = super.snapshot;
    final f = Map<String, dynamic>.from(features);
    f['totalMembers'] = 42;
    f['todayXp'] = 2374;
    f['todayStayXp'] = 15;
    f['todayStayMax'] = 5000;
    f['myTodayStayXp'] = 5;
    f['todayGiftXp'] = 2359;
    f['todayGiftMax'] = 120000;
    f['myTodayGiftXp'] = 60;
    f['todayMaxXp'] = 125000;
    f['region'] = 'العراق';
    if (topSupporters.isNotEmpty) f['topSupporters'] = topSupporters;
    d['features'] = f;
    d['preferences'] = {
      'favorite': false,
      'following': followingState,
      'revision': prefRevision,
      'followers': followingState ? 1 : 0,
    };
    if (tierOverride != null) d['tier'] = tierOverride;
    if (f['level'] != null) d['level'] = f['level'];
    if (f['xp'] != null) d['levelXp'] = f['xp'];
    if (f['floor'] != null) d['levelStart'] = f['floor'];
    if (f.containsKey('next')) d['levelNext'] = f['next'];
    if (seatCountOverride != null) d['seatCount'] = seatCountOverride;
    if (maxModeratorsOverride != null) {
      d['maxModerators'] = maxModeratorsOverride;
    }
    if (maxDeputiesOverride != null) d['maxDeputies'] = maxDeputiesOverride;
    if (role == 'owner') {
      d['ownerId'] = myId;
      d['owner'] = accountJson();
      (d['members'] as List).first['role'] = 'member';
      (d['members'] as List).first['seat'] = 0;
    } else {
      d['owner'] = accountJson(id: peerId, name: 'مالك الغرفة');
    }
    if (ownerAbsent)
      (d['members'] as List).removeWhere((m) => m['role'] == 'owner');
    return d;
  }

  @override
  Future<Map<String, dynamic>> chatRequest(
    String token,
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    if (path == '/v1/rooms/gifts') {
      await giftLoadGate?.future;
      return {
        'gifts': [
          {
            'id': 'rose',
            'name': 'وردة',
            'icon': 'rose',
            'category': 'شائعة',
            'price': 1,
          },
          {
            'id': 'diamond',
            'name': 'ألماسة',
            'icon': 'diamond',
            'category': 'مميزة',
            'price': 100,
          },
          {
            'id': 'bow',
            'name': 'قوس ملكي',
            'icon': 'bow',
            'category': 'فاخرة',
            'price': 300,
          },
        ],
        'thresholds': [0, 100, 300, 700, 1500, 3000, 6000, 10000, 16000, 25000],
      };
    }
    if (path.endsWith('/preferences')) {
      followingState = body?['following'] == true;
      prefRevision++;
      version++;
      return {
        'roomId': roomId,
        'preferences': {
          'favorite': false,
          'following': followingState,
          'revision': prefRevision,
          'followers': followingState ? 1 : 0,
        },
      };
    }
    if (path.endsWith('/daily-tasks')) {
      return _dailyTasksPayload();
    }
    if (path.endsWith('/daily-tasks/claim')) {
      claimedChestsCount++;
      coins += 15;
      return {
        'claimed': true,
        'rewardCoins': 15,
        'wallet': {'coins': coins, 'nextClaim': '2026-10-16T10:00:00.000Z'},
        'dailyTasks': _dailyTasksPayload(),
      };
    }
    if (path.endsWith('/interact')) {
      final kind = body?['kind'] as String? ?? 'dice';
      interactions.add(kind);
      final evList = List<Map<String, dynamic>>.from(
        (features['events'] as List? ?? const []).whereType<Map<String, dynamic>>(),
      );
      evList.add({
        'sequence': evList.length + 1,
        'kind': 'reaction',
        'text': '🎲 6\nرمى النرد وحصل على 6',
        'actor': accountJson(),
        'createdAt': '2026-12-28T12:00:00.000Z',
      });
      features['events'] = evList;
      version++;
      return {
        'room': copy(),
        'reaction': {'kind': kind, 'badge': '🎲 6', 'text': 'رمى النرد'},
      };
    }
    if (path.endsWith('/ranking')) {
      return {
        'period': query?['period'] ?? 'daily',
        'myPoints': 300,
        'leaders': [
          {
            'rank': 1,
            'points': 15000,
            'user': accountJson(
              id: 'sup-1',
              name: 'أبو علي الداعم',
              username: 'abuali',
            ),
          },
          {
            'rank': 2,
            'points': 6000,
            'user': accountJson(
              id: 'sup-2',
              name: 'نور الهدى',
              username: 'noorh',
            ),
          },
          {
            'rank': 3,
            'points': 3200,
            'user': accountJson(
              id: 'sup-3',
              name: 'سجاد البصراوي',
              username: 'sajjad',
            ),
          },
          {
            'rank': 4,
            'points': 1400,
            'user': accountJson(
              id: 'sup-4',
              name: 'مريم ستار',
              username: 'mariam',
            ),
          },
        ],
      };
    }
    if (path == '/v1/rooms/wallet')
      return {
        'wallet': {'coins': coins, 'nextClaim': '2026-10-16T10:00:00.000Z'},
      };
    if (path.endsWith('/gift')) {
      sends.add(Map<String, dynamic>.from(body!));
      await giftGate?.future;
      if (failGift) throw const AccountFailure('NETWORK', 'اتصال متقطع');
      coins -= 100;
      return {
        'room': copy(),
        'wallet': {'coins': coins, 'nextClaim': '2026-10-16T10:00:00.000Z'},
        'receiptId': 'test-receipt',
      };
    }
    if (path.endsWith('/seat-control')) {
      features['seats'] = [];
      version++;
      return {'room': copy()};
    }
    if (path.endsWith('/settings')) {
      features.addAll(body!);
      if (body.containsKey('password')) {
        features['passwordRequired'] = (body['password'] as String).isNotEmpty;
      }
      version++;
      return {'room': copy()};
    }
    if (path.endsWith('/answer-invite')) {
      features.remove('invitation');
      seat = -2;
      allowed = true;
      version++;
      return {'room': copy()};
    }
    return super.chatRequest(token, method, path, body: body, query: query);
  }
}

Future<(AccountController, VoiceRoomsController, RichRoomApi, FakeRoomAudio)>
richRoom({bool owner = false, String? customRole}) async {
  final api = RichRoomApi(), audio = FakeRoomAudio();
  if (owner) {
    api.role = 'owner';
    api.seat = -1;
    api.allowed = true;
    audio.canPublish = true;
  } else if (customRole != null) {
    api.role = customRole;
  }
  final a = AccountController(
    api: api,
    vault: MemoryTokenVault('test-token'),
    realtimeEnabled: false,
    roomAudioFactory: () => audio,
  );
  await a.restore();
  final c = a.voiceRooms;
  await c.join(roomId);
  return (a, c, api, audio);
}

Widget roomApp(Widget page, {double scale = 1}) => MaterialApp(
  locale: const Locale('ar'),
  supportedLocales: const [Locale('ar')],
  localizationsDelegates: GlobalMaterialLocalizations.delegates,
  theme: ThemeData.dark(useMaterial3: true),
  builder: (context, child) => MediaQuery(
    data: MediaQuery.of(context).copyWith(textScaler: TextScaler.linear(scale)),
    child: child!,
  ),
  home: page,
);
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test(
    'uncertain gift retries reuse the same request id and confirmed response updates wallet',
    () async {
      final (a, c, api, _) = await richRoom();
      addTearDown(a.dispose);
      api.failGift = true;
      expect(await c.sendGift(peerId, 'diamond', 1), false);
      expect(api.sends.length, 2);
      expect(c.pendingGift, isNotNull);
      api.failGift = false;
      expect(await c.retrySend('gift'), true);
      expect(c.pendingGift, isNull);
      expect(c.coins, 900);
      expect(api.sends.map((d) => d['requestId']).toSet().length, 1);
    },
  );
  test(
    'late gift response after leaving cannot change a newer wallet or recreate room membership',
    () async {
      final (a, c, api, _) = await richRoom();
      addTearDown(a.dispose);
      final gate = Completer<void>();
      api.giftGate = gate;
      c.coins = 123;
      final send = c.sendGift(peerId, 'diamond', 1);
      await Future<void>.delayed(Duration.zero);
      await c.leave();
      gate.complete();
      expect(await send, false);
      expect(c.active, isNull);
      expect(c.coins, 123);
    },
  );
  test(
    'accepting a special-seat invitation never starts microphone capture',
    () async {
      final (a, c, api, audio) = await richRoom();
      addTearDown(a.dispose);
      api.features['invitation'] = {
        'seat': -2,
        'expiresAt': '2030-01-01T00:00:00Z',
      };
      await c.tick();
      expect(c.active!.invitation, isNotNull);
      expect(await c.action('answer-invite', body: {'accept': true}), true);
      expect(c.me!.seat, -2);
      expect(audio.enables, 0);
      expect(c.microphoneOn, false);
    },
  );
  test(
    'gallery handoff mutes capture and returning does not unmute; normal background still leaves',
    () async {
      final (a, c, api, audio) = await richRoom(owner: true);
      addTearDown(a.dispose);
      await c.toggleMicrophone();
      expect(audio.micEnabled, true);
      final gate = Completer<String?>();
      final picking = c.mediaPicker(() => gate.future);
      await Future<void>.delayed(Duration.zero);
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      expect(audio.micEnabled, false);
      expect(c.active, isNotNull);
      c.didChangeAppLifecycleState(AppLifecycleState.resumed);
      gate.complete('test-image');
      expect(await picking, 'test-image');
      expect(c.microphoneOn, false);
      c.didChangeAppLifecycleState(AppLifecycleState.paused);
      await c.releaseTail;
      expect(c.active, isNull);
    },
  );
  test(
    'leaving during gift loading releases loading state and a late response cannot overwrite a new room',
    () async {
      final (a, c, api, _) = await richRoom();
      addTearDown(a.dispose);
      final gate = Completer<void>();
      api.giftLoadGate = gate;
      final loading = c.loadGifts();
      await Future<void>.delayed(Duration.zero);
      expect(c.extrasLoading, true);
      await c.leave();
      expect(c.extrasLoading, false);
      c.coins = 77;
      gate.complete();
      await loading;
      expect(c.coins, 77);
      expect(c.gifts, isEmpty);
      api.giftLoadGate = null;
      expect(await c.join(roomId), true);
      await c.loadGifts();
      expect(c.gifts, isNotEmpty);
    },
  );
  testWidgets(
    'owner absence keeps a reserved seat with identity visible and no claimant control',
    (tester) async {
      final (a, c, api, _) = await richRoom();
      addTearDown(a.dispose);
      api.ownerAbsent = true;
      api.version++;
      await c.tick();
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-seat--1')), findsOneWidget);
      expect(find.text('المالك • محجوز دائمًا'), findsOneWidget);
      await tester.tap(find.byKey(const Key('room-seat--1')));
      await tester.pump();
      expect(find.textContaining('مكان المالك'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'gift picker selects recipient and gift then sends correct quantity with trial wallet',
    (tester) async {
      final (a, c, api, _) = await richRoom();
      addTearDown(a.dispose);
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('الهدايا'));
      await tester.pumpAndSettle();
      expect(find.text('عملات تجريبية'), findsOneWidget);
      await tester.tap(find.byKey(const Key('gift-diamond')));
      await tester.tap(find.byKey(const Key('send-room-gift')));
      await tester.pumpAndSettle();
      expect(api.sends.single['giftId'], 'diamond');
      expect(api.sends.single['recipientId'], peerId);
      expect(api.sends.single['quantity'], 1);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'white room settings toggle persists and remains usable at large Arabic text',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      tester.view.physicalSize = const Size(320, 760);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(
        roomApp(RoomSettingsPage(controller: c), scale: 1.8),
      );
      await tester.pumpAndSettle();
      final control = find.widgetWithText(
        SwitchListTile,
        'تعطيل الدردشة العامة',
      );
      await tester.scrollUntilVisible(control, 300);
      await tester.ensureVisible(control);
      await tester.pumpAndSettle();
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(api.features['chatDisabled'], true);
      expect(c.active!.chatDisabled, true);
      api.features['seats'] = [
        {'seat': 0, 'muted': true, 'locked': false},
      ];
      api.version++;
      await c.tick();
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room-seat-0')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إلغاء كتم المقعد'));
      await tester.pumpAndSettle();
      expect(c.active!.seatMuted(0), false);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'room landscape and gift sheet fit narrow screen at double text size',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      tester.view.physicalSize = const Size(740, 360);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.view.physicalSize = const Size(320, 760);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c), scale: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('الهدايا'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Phase 2: all 10 level badges render and Level 10 24-seat room fits standard and compact viewports',
    (tester) async {
      await tester.pumpWidget(
        roomApp(
          Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var lvl = 1; lvl <= 10; lvl++)
                    RoomLevelBadge(lvl, showLabel: true),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      for (var lvl = 1; lvl <= 10; lvl++) {
        expect(find.byKey(ValueKey('room-level-badge-$lvl')), findsOneWidget);
      }
      expect(tester.takeException(), isNull);

      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.features['level'] = 10;
      api.features['xp'] = 30000000;
      api.features['floor'] = 30000000;
      api.features['next'] = null;
      api.features['remaining'] = 0;
      api.features['progress'] = 1.0;
      api.features['companionUnlocked'] = true;
      api.features['companionEnabled'] = true;
      api.seatCountOverride = 24;
      api.maxModeratorsOverride = 10;
      api.maxDeputiesOverride = 5;
      api.topSupporters = [
        {
          'rank': 1,
          'points': 15000,
          'user': accountJson(id: 'sup-1', name: 'أبو علي', username: 'abuali'),
        },
        {
          'rank': 2,
          'points': 6000,
          'user': accountJson(id: 'sup-2', name: 'نور', username: 'noorh'),
        },
      ];
      api.version++;
      await c.tick();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-seat--1')), findsOneWidget);
      expect(find.byKey(const Key('room-seat--2')), findsOneWidget);
      expect(find.byKey(const Key('room-seat-23')), findsOneWidget);
      expect(find.byKey(const Key('room-supporter-orbs')), findsOneWidget);
      expect(find.byKey(const ValueKey('room-level-badge-10')), findsOneWidget);
      expect(tester.takeException(), isNull);

      tester.view.physicalSize = const Size(320, 760);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c), scale: 2));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-supporter-orbs')), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Phase 2: tapping supporter orbs opens daily/weekly/all supporters sheet',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.topSupporters = [
        {
          'rank': 1,
          'points': 15000,
          'user': accountJson(
            id: 'sup-1',
            name: 'أبو علي الداعم',
            username: 'abuali',
          ),
        },
      ];
      api.version++;
      await c.tick();
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room-supporter-orbs')));
      await tester.pumpAndSettle();
      expect(find.text('داعمو الغرفة'), findsOneWidget);
      expect(find.text('يومي'), findsOneWidget);
      expect(find.text('أسبوعي'), findsOneWidget);
      expect(find.text('كلي'), findsOneWidget);
      expect(find.text('أبو علي الداعم'), findsAtLeastNWidgets(1));
      expect(find.text('@abuali'), findsAtLeastNWidgets(1));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Phase 2: deputy accesses basic room settings and moderators without owner-only controls',
    (tester) async {
      final (a, c, api, _) = await richRoom(customRole: 'deputy');
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.features['level'] = 6;
      api.maxModeratorsOverride = 7;
      api.maxDeputiesOverride = 1;
      api.version++;
      await c.tick();
      expect(c.isDeputy, true);
      expect(c.isOwner, false);
      expect(c.canEditRoomBasic, true);
      expect(c.canManageModerators, true);
      final ownerMember = c.active!.members.firstWhere(
        (m) => m.role == 'owner',
      );
      expect(c.canModerate(ownerMember), false);

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(RoomSettingsPage(controller: c)));
      await tester.pumpAndSettle();
      expect(find.text('إعدادات نائب الروم'), findsOneWidget);
      expect(find.text('اسم الغرفة'), findsOneWidget);
      expect(find.text('وصف وإشعار الغرفة'), findsOneWidget);
      expect(find.text('مشرفو الغرفة'), findsOneWidget);
      expect(find.text('القائمة السوداء'), findsOneWidget);
      expect(find.text('خلفية الغرفة'), findsNothing);
      expect(find.text('كلمة مرور الغرفة'), findsNothing);
      expect(find.text('إغلاق الغرفة نهائيًا'), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Phase 2 royal layout: seats unlock cleanly across L1 (4), L3 (10), L6 (12), and L8 (18)',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      for (final (lv, seats, companion) in [
        (1, 4, false),
        (3, 10, true),
        (6, 12, true),
        (8, 18, true),
      ]) {
        api.features['level'] = lv;
        api.features['companionUnlocked'] = companion;
        api.features['companionEnabled'] = companion;
        api.seatCountOverride = seats;
        api.version++;
        await c.tick();

        await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('room-seat--1')), findsOneWidget);
        expect(
          find.byKey(const Key('room-seat--2')),
          companion ? findsOneWidget : findsNothing,
        );
        expect(find.byKey(Key('room-seat-${seats - 1}')), findsOneWidget);
        expect(find.byKey(Key('room-seat-$seats')), findsNothing);
        expect(tester.takeException(), isNull);
      }
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Voice Rooms 2.0: follow heart, daily chests, emoji seat reaction bubble, entertainment tools, room info, and luxury gifts',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.version++;
      await c.tick();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();

      // 1. Purple heart follow toggle
      expect(c.active!.following, false);
      await tester.tap(find.byKey(const Key('room-follow-heart')));
      await tester.pumpAndSettle();
      expect(api.followingState, true);
      expect(c.active!.following, true);

      // 2. Daily tasks & treasure chests sheet (periodic Timer -> avoid pumpAndSettle while open)
      await tester.tap(find.byKey(const Key('room-chest-button')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text('المهام اليومية'), findsOneWidget);
      expect(find.text('متابعة غرفة'), findsOneWidget);
      await tester.tap(find.byKey(const Key('claim-chest-0')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(api.claimedChestsCount, 1);
      ScaffoldMessenger.of(
        tester.element(find.text('المهام اليومية')),
      ).clearSnackBars();
      Navigator.of(tester.element(find.text('المهام اليومية'))).pop();
      await tester.pumpAndSettle();

      // 3. Emoji sheet + live seat reaction bubble
      await tester.tap(find.byKey(const Key('room-emoji-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-emoji-grid')), findsOneWidget);
      expect(find.byKey(const ValueKey('room-emoji-dice')), findsOneWidget);
      await tester.tap(find.byKey(const ValueKey('room-emoji-dice')));
      await tester.pump(const Duration(milliseconds: 350));
      expect(api.interactions, contains('dice'));
      expect(find.byKey(const Key('seat-reaction-bubble')), findsOneWidget);
      // Expire the 4-second local reaction timer cleanly.
      await tester.pump(const Duration(seconds: 5));

      // 4. 4-squares entertainment & room tools sheet
      await tester.tap(find.byKey(const Key('room-grid-tools-button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('أدوات الترفيه'), findsOneWidget);
      expect(find.text('مغلف أحمر'), findsOneWidget);
      expect(find.text('طابور'), findsOneWidget);
      Navigator.of(tester.element(find.text('مغلف أحمر'))).pop();
      await tester.pumpAndSettle();

      // 5. Redesigned Room Info sheet
      await tester.tap(find.text(c.active!.title).first);
      await tester.pumpAndSettle();
      expect(find.text('خبرة اليوم'), findsOneWidget);
      expect(find.text('اونلاين'), findsOneWidget);
      expect(find.text('الأعضاء'), findsOneWidget);
      expect(find.byKey(const Key('room-info-join-follow')), findsOneWidget);
      Navigator.of(tester.element(find.text('خبرة اليوم'))).pop();
      await tester.pumpAndSettle();

      // 6. Redesigned luxury gift sheet
      await tester.tap(find.byKey(const Key('room-gift-button')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('gift-bow')), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Voice Rooms 2.1: official 10-level medallions, مستوى الغرفة sheet with remaining XP and daily XP tasks, and خبرة اليوم capsule',
    (tester) async {
      // All 10 standalone medallions render without exception.
      await tester.pumpWidget(
        roomApp(
          Scaffold(
            body: SingleChildScrollView(
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (var lvl = 1; lvl <= 10; lvl++)
                    RoomLevelMedallion(lvl, size: 46, heroGlow: lvl == 10),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(RoomLevelMedallion), findsNWidgets(10));
      expect(tester.takeException(), isNull);

      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.features['level'] = 3;
      api.features['xp'] = 35000;
      api.features['floor'] = 25000;
      api.features['next'] = 100000;
      api.version++;
      await c.tick();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();

      // 1. Tap header room level pill -> opens مستوى الغرفة with remaining XP and daily tasks
      await tester.tap(find.byKey(const ValueKey('room-level-badge-3')));
      await tester.pumpAndSettle();
      expect(find.text('مستوى الغرفة'), findsOneWidget);
      expect(find.text('المستوى الحالي'), findsOneWidget);
      expect(find.text('باقي 65,000 خبرة للترقية'), findsOneWidget);
      expect(find.text('البقاء في الغرفة الصوتية'), findsOneWidget);
      expect(find.text('إرسال الهدايا أو المغلفات الحمراء'), findsOneWidget);
      expect(find.text('15 / 5,000'), findsOneWidget);
      expect(find.text('2,359 / 120,000'), findsOneWidget);

      // 2. Switch to شرح المستويات tab -> official gallery + perks
      await tester.tap(find.byKey(const Key('room-level-tab-guide')));
      await tester.pumpAndSettle();
      expect(find.text('قالب شارات مستويات الغرف — tomi'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('متطلبات الترقية ومزايا كل مستوى (1 — 10)'),
        200,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('متطلبات الترقية ومزايا كل مستوى (1 — 10)'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.byKey(const Key('close-room-level-sheet')));
      await tester.pumpAndSettle();

      // 3. Open Room Info -> verify new خبرة اليوم capsule opens مستوى الغرفة
      await tester.tap(find.text(c.active!.title).first);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-info-daily-xp')), findsOneWidget);
      expect(find.text('خبرة اليوم'), findsOneWidget);
      expect(find.text('2,374'), findsOneWidget);
      await tester.tap(find.byKey(const Key('room-info-daily-xp')));
      await tester.pumpAndSettle();
      expect(find.text('مستوى الغرفة'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // 4. Verify compact 320px at 2.0x text scale has zero overflow
      await tester.tap(find.byKey(const Key('close-room-level-sheet')));
      await tester.pumpAndSettle();
      Navigator.of(
        tester.element(find.byKey(const Key('room-info-daily-xp'))),
      ).pop();
      await tester.pumpAndSettle();
      tester.view.physicalSize = const Size(320, 760);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c), scale: 2));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('room-level-badge-3')));
      await tester.pumpAndSettle();
      expect(find.text('مستوى الغرفة'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byKey(const Key('room-level-tab-guide')),
        160,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.ensureVisible(find.byKey(const Key('room-level-tab-guide')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room-level-tab-guide')));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Voice Rooms 2.2: header orbs cap to top 3 while supporters sheet lists all across daily/weekly/all',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.topSupporters = [
        {
          'rank': 1,
          'points': 15000,
          'user': accountJson(
            id: 'sup-1',
            name: 'أبو علي الداعم',
            username: 'abuali',
          ),
        },
        {
          'rank': 2,
          'points': 6000,
          'user': accountJson(
            id: 'sup-2',
            name: 'نور الهدى',
            username: 'noorh',
          ),
        },
        {
          'rank': 3,
          'points': 3200,
          'user': accountJson(
            id: 'sup-3',
            name: 'سجاد البصراوي',
            username: 'sajjad',
          ),
        },
        {
          'rank': 4,
          'points': 1400,
          'user': accountJson(
            id: 'sup-4',
            name: 'مريم ستار',
            username: 'mariam',
          ),
        },
      ];
      api.version++;
      await c.tick();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();

      final orbsAvatars = find.descendant(
        of: find.byKey(const Key('room-supporter-orbs')),
        matching: find.byType(AccountAvatar),
      );
      expect(orbsAvatars, findsNWidgets(3));
      expect(find.text('أبرز 3'), findsOneWidget);

      await tester.tap(find.byKey(const Key('room-supporter-orbs')));
      await tester.pumpAndSettle();
      expect(find.text('داعمو الغرفة'), findsOneWidget);
      expect(find.text('جميع الداعمين (4)'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('مريم ستار'),
        180,
        scrollable: find.byType(Scrollable).last,
      );
      expect(find.text('مريم ستار'), findsOneWidget);

      await tester.tap(find.byKey(const Key('supporters-tab-weekly')));
      await tester.pumpAndSettle();
      expect(find.text('هذا الأسبوع'), findsOneWidget);

      await tester.tap(find.byKey(const Key('supporters-tab-all')));
      await tester.pumpAndSettle();
      expect(find.text('كل الأوقات'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Voice Rooms 2.2: speaking bubbles appear around mic ONLY while speaking and disappear when silent',
    (tester) async {
      final (a, c, api, audio) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.version++;
      await c.tick();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(VoiceRoomPage(controller: c)));
      await tester.pumpAndSettle();

      expect(
        find.descendant(
          of: find.byKey(const Key('room-seat--1')),
          matching: find.byType(AccountAvatar),
        ),
        findsOneWidget,
      );
      expect(find.byKey(const Key('seat-speaking-bubbles--1')), findsNothing);

      // Start speaking -> bubbles appear and animate cleanly
      audio.speakers = {'my-identity'};
      c.notify();
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.byKey(const Key('seat-speaking-bubbles--1')), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);

      // Stop speaking -> bubbles unmount immediately and pumpAndSettle completes
      audio.speakers = {};
      c.notify();
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('seat-speaking-bubbles--1')), findsNothing);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
  testWidgets(
    'Voice Rooms 2.2: redesigned RoomSettingsPage edits photo preset, name, description, password, and text chat without overflow',
    (tester) async {
      final (a, c, api, _) = await richRoom(owner: true);
      addTearDown(a.dispose);
      api.tierOverride = 'advanced';
      api.version++;
      await c.tick();

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(roomApp(RoomSettingsPage(controller: c)));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-settings-hero')), findsOneWidget);

      // 1. Change room photo preset to crown
      await tester.tap(find.text('صورة الغرفة'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('room-photo-preset-crown')));
      await tester.pumpAndSettle();
      expect(api.features['picture'], 'crown');

      // 2. Edit room description / announcement
      await tester.tap(find.text('وصف وإشعار الغرفة'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'أهلاً بكم بالروم الملكي');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(api.features['announcement'], 'أهلاً بكم بالروم الملكي');

      // 3. Enable room password & confirm status updates
      final passSwitch = find.widgetWithText(
        SwitchListTile,
        'كلمة مرور الغرفة',
      );
      await tester.scrollUntilVisible(passSwitch, 240);
      await tester.ensureVisible(passSwitch);
      await tester.pumpAndSettle();
      await tester.tap(passSwitch);
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '5566');
      await tester.tap(find.text('حفظ'));
      await tester.pumpAndSettle();
      expect(api.features['passwordRequired'], true);
      expect(find.text('تغيير كلمة المرور'), findsOneWidget);

      // 4. Confirm zero overflow at compact 320x760 scale 2.0
      tester.view.physicalSize = const Size(320, 760);
      await tester.pumpWidget(
        roomApp(
          RoomSettingsPage(key: const ValueKey('settings-compact'), controller: c),
          scale: 2,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('room-settings-hero')), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('تغيير كلمة المرور'),
        220,
      );
      expect(find.text('تغيير كلمة المرور'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
    },
  );
}


