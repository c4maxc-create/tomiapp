import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tomi_app/src/accounts/account_controller.dart';
import 'package:tomi_app/src/calling/call_screens.dart';
import 'package:tomi_app/src/messaging/chat_link_text.dart';
import 'package:tomi_app/src/messaging/chat_models.dart';
import 'package:tomi_app/src/messaging/chat_screens.dart';
import 'package:tomi_app/src/messaging/chat_widgets.dart';
import 'account_fakes.dart';
import 'calls_test.dart' show CallFakeApi, FakeCallMedia;
import 'chat_test.dart' show ChatFakeApi, threadId;

class _GiphyChatApi extends ChatFakeApi {
  final gifQueries = <String>[];
  @override
  Future<Map<String, dynamic>> chatRequest(
    String token,
    String method,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    if (path == '/v1/chat/gifs') {
      gifQueries.add(query?['q'] ?? '');
      return {
        'configured': true,
        'provider': 'giphy',
        'items': [
          {
            'id': 'giphy:3oEjI6SIIHBdRxXI40',
            'giphyId': '3oEjI6SIIHBdRxXI40',
            'title': 'Funny Cat',
            'previewUrl': 'https://media.giphy.com/media/3oEjI6SIIHBdRxXI40/100w.gif',
            'url': 'https://media.giphy.com/media/3oEjI6SIIHBdRxXI40/200w.gif',
            'width': 100,
            'height': 80,
          },
        ],
      };
    }
    if (path.endsWith('/messages') && method == 'POST' && body?['stickerId'] != null) {
      final m = {
        ...row(rows.length + 1, mine: true),
        'text': '',
        'stickerId': body!['stickerId'],
      };
      rows.add(m);
      return {'conversation': conversation, 'message': m};
    }
    return super.chatRequest(token, method, path, body: body, query: query);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('ChatLinkText.parseHttpUri validates HTTP(S)/www URLs and rejects malformed ones', () {
    expect(
      ChatLinkText.parseHttpUri('https://tomi.app/room/123')?.toString(),
      'https://tomi.app/room/123',
    );
    expect(
      ChatLinkText.parseHttpUri('http://example.com/a')?.toString(),
      'http://example.com/a',
    );
    expect(
      ChatLinkText.parseHttpUri('www.example.com/path')?.toString(),
      'https://www.example.com/path',
    );
    expect(ChatLinkText.parseHttpUri('https://'), isNull);
    expect(ChatLinkText.parseHttpUri('javascript:alert(1)'), isNull);
  });

  testWidgets('ChatLinkText renders clickable links and strips trailing Arabic punctuation', (
    tester,
  ) async {
    final opened = <Uri>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Directionality(
            textDirection: TextDirection.rtl,
            child: ChatLinkText(
              'زوروا https://tomi.app/live، أو www.example.com! ولا https://',
              style: const TextStyle(color: Colors.white, fontSize: 15),
              linkColor: Colors.cyan,
              onOpenLink: (uri) async {
                opened.add(uri);
                return true;
              },
            ),
          ),
        ),
      ),
    );
    final rich = tester.widget<RichText>(find.byType(RichText));
    final tappables = <TextSpan>[];
    rich.text.visitChildren((span) {
      if (span is TextSpan && span.recognizer is TapGestureRecognizer) {
        tappables.add(span);
      }
      return true;
    });
    expect(tappables.map((s) => s.text).toList(), [
      'https://tomi.app/live',
      'www.example.com',
    ]);
    for (final span in tappables) {
      (span.recognizer! as TapGestureRecognizer).onTap?.call();
    }
    await tester.pump();
    expect(opened.map((u) => u.toString()).toList(), [
      'https://tomi.app/live',
      'https://www.example.com',
    ]);
  });

  testWidgets('Phase 3: GIPHY picker searches, sends giphy:<id>, and renders cleanly on compact screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = _GiphyChatApi();
    final account = AccountController(
      api: api,
      vault: MemoryTokenVault('token'),
      realtimeEnabled: false,
    );
    await account.restore();
    final thread = account.chats.thread(
      DirectConversation.fromJson(api.conversation),
    );
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(
              context,
            ).copyWith(textScaler: const TextScaler.linear(2)),
            child: child!,
          ),
          home: PrivateChatPage(
            chats: account.chats,
            conversation: thread.conversation,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('chat-emoji-toggle')));
      await tester.pump(const Duration(milliseconds: 250));
      await tester.tap(find.text('GIF'));
      await tester.pumpAndSettle();
      expect(find.text('GIPHY • متصل'), findsOneWidget);
      expect(find.byKey(const Key('chat-giphy-search')), findsOneWidget);
      final gifTile = find.byKey(const ValueKey('chat-giphy-giphy:3oEjI6SIIHBdRxXI40'));
      final giphyScroll = find.descendant(
        of: find.byKey(const Key('chat-expression-panel')),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        gifTile,
        80,
        scrollable: giphyScroll,
      );
      await tester.pumpAndSettle();
      await tester.tap(gifTile);
      await tester.pumpAndSettle();
      expect(
        api.rows.any((m) => m['stickerId'] == 'giphy:3oEjI6SIIHBdRxXI40'),
        isTrue,
      );
      expect(isGiphyStickerId('giphy:3oEjI6SIIHBdRxXI40'), isTrue);
      expect(
        giphyMediaUrl('giphy:3oEjI6SIIHBdRxXI40'),
        'https://media.giphy.com/media/3oEjI6SIIHBdRxXI40/200w.gif',
      );
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      account.dispose();
    }
  });

  testWidgets('Phase 3: CallPage peer-consented audio-to-video upgrade card fits compact enlarged screen', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final api = CallFakeApi()..resetCall(incoming: false);
    api.call['state'] = 'connected';
    api.call['kind'] = 'audio';
    api.call['mediaChange'] = {
      'requestId': '44444444-4444-4444-8444-444444444444',
      'kind': 'video',
      'state': 'pending',
      'revision': 1,
      'requestedByMe': false,
    };
    final media = FakeCallMedia();
    final account = AccountController(
      api: api,
      vault: MemoryTokenVault('token'),
      realtimeEnabled: false,
      callMediaFactory: () => media,
    );
    await account.restore();
    await account.calls.start(threadId);
    api.call['state'] = 'connected';
    api.call['mediaChange'] = {
      'requestId': '44444444-4444-4444-8444-444444444444',
      'kind': 'video',
      'state': 'pending',
      'revision': 1,
      'requestedByMe': false,
    };
    await account.calls.tick();
    try {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(useMaterial3: true),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 640),
              textScaler: TextScaler.linear(2),
            ),
            child: CallPage(
              calls: account.calls,
              initialCall: account.calls.active!,
            ),
          ),
        ),
      );
      await tester.pump();
      expect(find.byKey(const Key('call-media-request')), findsOneWidget);
      expect(find.byKey(const Key('call-video-accept')), findsOneWidget);
      expect(find.byKey(const Key('call-video-decline')), findsOneWidget);
      expect(find.text('الكاميرا تشتغل بعد موافقتك.'), findsOneWidget);
      expect(tester.takeException(), isNull);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      account.dispose();
      await tester.pump();
    }
  });
}
