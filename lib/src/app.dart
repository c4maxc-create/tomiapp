import 'preferences/network_media_image.dart';
import 'social/story_screens.dart';
import 'social/home_controller.dart';
import 'social/social_models.dart';
import 'experience/community_pages.dart';
import 'experience/share_code_page.dart';
import 'gaming/csharp_games_page.dart';
import 'experience/performance_monitor.dart';
import 'experience/experience_pages.dart';
import 'design/tomi_theme.dart';
import 'social/activity_screen.dart';
import 'messaging/chat_screens.dart';
import 'messaging/chat_models.dart';
import 'calling/call_models.dart';
import 'calling/call_screens.dart';
import 'voice_rooms/room_screens.dart';
import 'dart:async';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'chat.dart';
import 'games.dart';
import 'home.dart';
import 'social/social_screens.dart';
import 'model.dart';
import 'profile.dart';
import 'rooms.dart';
import 'widgets.dart';
import 'accounts/account_api.dart';
import 'accounts/account_controller.dart';
import 'accounts/account_profile.dart';
import 'accounts/auth_screen.dart';

class TomiApp extends StatefulWidget {
  const TomiApp({
    super.key,
    this.store,
    this.textScaler,
    this.accounts,
    this.previewMode = const bool.fromEnvironment('TOMI_PREVIEW_MODE'),
    this.apiUrl = const String.fromEnvironment('TOMI_API_URL'),
  });
  final TomiStore? store;
  final TextScaler? textScaler;
  final AccountController? accounts;
  final bool previewMode;
  final String apiUrl;

  @override
  State<TomiApp> createState() => _TomiAppState();
}

class _TomiAppState extends State<TomiApp> {
  late final TomiStore store = widget.store ?? TomiStore();
  final navigator = GlobalKey<NavigatorState>();
  AccountController? accounts;
  String? previousUserId;
  String? previousRecoveryCode;
  String? shownCallId;
  bool previewSelected = false;

  @override
  void initState() {
    super.initState();
    accounts = widget.accounts;
    if (accounts == null &&
        widget.store == null &&
        !widget.previewMode &&
        widget.apiUrl.isNotEmpty) {
      accounts = AccountController(api: AccountApi(widget.apiUrl));
    }
    previousUserId = accounts?.user?.id;
    previousRecoveryCode = accounts?.pendingRecoveryCode;
    accounts?.addListener(accountChanged);
    if (accounts != null) {
      accounts!.calls.onShow = showCall;
      accounts!.push.onOpenNotice = openNotice;
      accounts!.push.onOpenTomiLink = openTomiLink;
      accounts!.push.onOpen = openPushChat;
      accounts!.push.onOpenCall = openPushCall;
      accounts!.push.onOpenActivity = openPushActivity;
      accounts!.push.onOpenActivityItem = (id, activity) =>
          openPushActivity(id, activity);
    }
    if (accounts?.phase == AccountPhase.restoring)
      unawaited(accounts!.restore());
  }

  void showCall(DirectCall call) {
    final controller = accounts;
    if (controller == null || shownCallId == call.id) return;
    final revision = controller.sessionRevision, userId = controller.user?.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          userId == null ||
          controller.user?.id != userId ||
          controller.sessionRevision != revision ||
          shownCallId == call.id)
        return;
      final nav = navigator.currentState;
      if (nav == null) return;
      shownCallId = call.id;
      unawaited(
        nav
            .push<void>(
              MaterialPageRoute<void>(
                builder: (_) =>
                    CallPage(calls: controller.calls, initialCall: call),
              ),
            )
            .whenComplete(() {
              if (shownCallId == call.id) shownCallId = null;
            }),
      );
    });
  }

  Future<void> openNotice(String accountId, String id) async {
    final a = accounts, nav = navigator.currentState;
    if (a?.user?.id != accountId || nav == null || !mounted) return;
    final session = a!.sessionRevision;
    try {
      final d = await a.chatRequest('GET', '/v1/me/notices/$id'),
          notice = d['notice'] as Map;
      await a.chatRequest('PUT', '/v1/me/notices/$id', body: {});
      if (!mounted || a.user?.id != accountId || a.sessionRevision != session)
        return;
      if (notice['kind'] == 'mention_post') {
        final p = await a.chatRequest('GET', '/v1/posts/${notice['targetId']}');
        if (mounted && a.user?.id == accountId && a.sessionRevision == session)
          await nav.push(
            MaterialPageRoute<void>(
              builder: (_) => SocialPostPage(
                accounts: a,
                initialPost: SocialPost.fromJson(
                  (p['post'] as Map).cast<String, dynamic>(),
                ),
              ),
            ),
          );
      } else if (notice['kind'] == 'mention_story') {
        final data = await a.chatRequest(
          'GET',
          '/v1/stories/${notice['targetId']}',
        );
        if (!mounted || a.user?.id != accountId || a.sessionRevision != session)
          return;
        final story = StoryItem((data['story'] as Map).cast<String, dynamic>());
        await nav.push(
          MaterialPageRoute<void>(
            builder: (_) => StoryViewerPage(
              accounts: a,
              groups: [
                StoryGroup(author: story.author, stories: [story]),
              ],
            ),
          ),
        );
      } else
        await nav.push(
          MaterialPageRoute<void>(
            builder: (_) => CommunityPage(
              accounts: a,
              kind: notice['kind'] == 'support' ? 'support' : 'notices',
              targetId: notice['kind'] == 'support'
                  ? notice['targetId'] as String
                  : null,
              title: notice['kind'] == 'support' ? 'ردود الدعم' : 'التنبيهات',
            ),
          ),
        );
    } on AccountFailure catch (f) {
      if (mounted && a.user?.id == accountId) showNote(nav.context, f.message);
    } catch (_) {
      if (mounted && a.user?.id == accountId)
        showNote(nav.context, 'تعذّر فتح التنبيه.');
    }
  }

  Future<void> openTomiLink(String accountId, String url) async {
    final a = accounts,
        link = TomiLink.parse(url),
        nav = navigator.currentState;
    if (!mounted || a?.user?.id != accountId || link == null || nav == null)
      return;
    final revision = a!.sessionRevision;
    final ok = await showDialog<bool>(
      context: nav.context,
      builder: (c) => AlertDialog(
        title: const Text('فتح رابط TOMI'),
        content: Text(
          'تريد تفتح ${link.kind == 'profile'
              ? 'الملف الشخصي'
              : link.kind == 'room'
              ? 'الغرفة الصوتية'
              : 'طاولة اللعبة'}؟',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('فتح'),
          ),
        ],
      ),
    );
    if (ok != true ||
        !mounted ||
        a.user?.id != accountId ||
        a.sessionRevision != revision)
      return;
    try {
      if (link.kind == 'profile') {
        final user = await a.userById(link.target);
        if (mounted && a.user?.id == accountId && a.sessionRevision == revision)
          await nav.push(
            MaterialPageRoute<void>(
              builder: (_) => UserAccountPage(accounts: a, initialUser: user),
            ),
          );
      } else if (link.kind == 'game') {
        await nav.push(
          MaterialPageRoute<void>(
            builder: (_) =>
                CSharpGamesPage(accounts: a, initialCode: link.target),
          ),
        );
      } else {
        await openLinkedRoom(nav.context, a, link.target);
      }
    } on AccountFailure catch (f) {
      if (mounted && a.user?.id == accountId) showNote(nav.context, f.message);
    } catch (_) {
      if (mounted && a.user?.id == accountId)
        showNote(
          nav.context,
          'تعذّر فتح الرابط؛ تأكد من صلاحياتك وتوفر الغرفة أو اللعبة.',
        );
    }
  }

  Future<void> openPushActivity(String accountId, [String? activityId]) async {
    final a = accounts;
    if (!mounted || a?.user?.id != accountId) return;
    final nav = navigator.currentState;
    if (nav == null) return;
    await nav.push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ActivityPage(accounts: a!, initialActivityId: activityId),
      ),
    );
  }

  Future<void> openPushCall(String callId, String accountId) async {
    if (accounts?.user?.id == accountId) await accounts!.calls.open(callId);
  }

  Future<void> openPushChat(String threadId, String accountId) async {
    final controller = accounts;
    if (controller == null || controller.user?.id != accountId) return;
    final revision = controller.sessionRevision;
    final d = await controller.chatRequest('GET', '/v1/chats/$threadId');
    if (!mounted ||
        controller.user?.id != accountId ||
        controller.sessionRevision != revision)
      return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted &&
          controller.user?.id == accountId &&
          controller.sessionRevision == revision)
        navigator.currentState?.push(
          MaterialPageRoute<void>(
            builder: (_) => PrivateChatPage(
              chats: controller.chats,
              conversation: DirectConversation.fromJson(
                d['conversation'] as Map<String, dynamic>,
              ),
            ),
          ),
        );
    });
  }

  void accountChanged() {
    final id = accounts?.user?.id;
    final code = accounts?.pendingRecoveryCode;
    if ((previousUserId != null && previousUserId != id) ||
        (code != null && code != previousRecoveryCode)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) navigator.currentState?.popUntil((route) => route.isFirst);
      });
    }
    previousUserId = id;
    previousRecoveryCode = code;
  }

  Widget accountHome() {
    final controller = accounts;
    if (widget.store != null || widget.previewMode || previewSelected) {
      return TomiShell(
        store: store,
        onExitPreview: !widget.previewMode && widget.store == null
            ? () => setState(() => previewSelected = false)
            : null,
      );
    }
    if (controller == null) {
      return Scaffold(
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: ListView(
                padding: const EdgeInsets.all(24),
                shrinkWrap: true,
                children: [
                  const Center(child: TomiBrandMark(fontSize: 38)),
                  const SizedBox(height: 24),
                  TomiCard(
                    gradient: TomiGradients.subtleSurface,
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'خدمة الحسابات قيد التجهيز',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'تگدر تتصفّح التصميم الآن، وتسجيل الحساب يتفعّل عند اتصال النسخة بالخدمة.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            height: 1.7,
                            color: TomiColors.muted,
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton(
                          onPressed: () =>
                              setState(() => previewSelected = true),
                          child: const Text('تجربة التصميم'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        if (controller.phase == AccountPhase.restoring) {
          return const Scaffold(
            body: Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TomiBrandMark(fontSize: 34),
                    SizedBox(height: 26),
                    SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(strokeWidth: 2.6),
                    ),
                    SizedBox(height: 16),
                    Text(
                      'نتحقق من جلسة حسابك…',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: TomiColors.muted, fontSize: 13.5),
                    ),
                  ],
                ),
              ),
            ),
          );
        }
        if (controller.phase == AccountPhase.connectionError) {
          return Scaffold(
            body: SafeArea(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 440),
                  child: ListView(
                    padding: const EdgeInsets.all(24),
                    shrinkWrap: true,
                    children: [
                      TomiCard(
                        gradient: TomiGradients.subtleSurface,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Center(
                              child: Container(
                                width: 64,
                                height: 64,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: TomiColors.accent.withValues(
                                    alpha: .14,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.cloud_off_rounded,
                                  size: 32,
                                  color: TomiColors.accent,
                                ),
                              ),
                            ),
                            const SizedBox(height: 18),
                            Text(
                              controller.error ?? 'تعذّر الاتصال حاليًا.',
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                height: 1.7,
                                fontSize: 15,
                              ),
                            ),
                            const SizedBox(height: 20),
                            FilledButton(
                              key: const Key('restore-retry'),
                              onPressed: controller.restore,
                              child: const Text('إعادة المحاولة'),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }
        if (controller.phase == AccountPhase.signedOut)
          return AuthScreen(accounts: controller);
        if (controller.pendingRecoveryCode != null) {
          return RecoveryCodeScreen(
            code: controller.pendingRecoveryCode!,
            onSaved: controller.acknowledgeRecoveryCode,
          );
        }
        return AccountShell(
          key: ValueKey(controller.user!.id),
          accounts: controller,
        );
      },
    );
  }

  @override
  void dispose() {
    accounts?.removeListener(accountChanged);
    if (accounts != null) {
      accounts!.push.onOpenNotice = null;
      accounts!.push.onOpenTomiLink = null;
      accounts!.push.onOpen = null;
      accounts!.push.onOpenCall = null;
      accounts!.push.onOpenActivity = null;
      accounts!.push.onOpenActivityItem = null;
      accounts!.calls.onShow = null;
    }
    if (widget.accounts == null) accounts?.dispose();
    if (widget.store == null) store.dispose();
    super.dispose();
  }

  Widget roomOverlay(Widget child) {
    final c = accounts?.voiceRooms;
    if (c == null) return child;
    return AnimatedBuilder(
      animation: c,
      builder: (context, _) => Stack(
        children: [
          child,
          if (c.minimized && c.active != null)
            Positioned(
              left: 16,
              right: 16,
              bottom: MediaQuery.paddingOf(context).bottom + 84,
              child: Container(
                decoration: BoxDecoration(
                  gradient: TomiGradients.hero,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(
                    color: TomiColors.accent.withValues(alpha: .48),
                  ),
                  boxShadow: TomiShadows.floating,
                ),
                clipBehavior: Clip.antiAlias,
                child: Material(
                  type: MaterialType.transparency,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 10),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: TomiColors.accent.withValues(alpha: .16),
                            border: Border.all(
                              color: TomiColors.accent.withValues(alpha: .5),
                            ),
                          ),
                          child: ClipOval(
                            child: c.active!.image?['url'] != null
                                ? NetworkMediaImage(
                                    c.active!.image!['url'] as String,
                                    width: 34,
                                    height: 34,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => const Icon(
                                      Icons.headphones_rounded,
                                      size: 18,
                                      color: TomiColors.accent,
                                    ),
                                  )
                                : const Icon(
                                    Icons.headphones_rounded,
                                    size: 18,
                                    color: TomiColors.accent,
                                  ),
                          ),
                        ),
                      ),
                      Expanded(
                        child: InkWell(
                          onTap: () {
                            c.expand();
                            navigator.currentState?.push(
                              MaterialPageRoute<void>(
                                builder: (_) => VoiceRoomPage(controller: c),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 8,
                                  height: 8,
                                  decoration: const BoxDecoration(
                                    color: TomiColors.accent,
                                    shape: BoxShape.circle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    c.active!.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: TomiColors.text,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      Semantics(
                        label: 'مغادرة الغرفة نهائيًا',
                        button: true,
                        child: IconButton(
                          key: const Key('mini-room-leave'),
                          onPressed: () => c.leave(),
                          icon: const Icon(
                            Icons.close_rounded,
                            color: TomiColors.pink,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<ThemeMode>(
    valueListenable: TomiThemeController.instance,
    builder: (context, mode, _) => MaterialApp(
      title: 'TOMI',
      navigatorKey: navigator,
      navigatorObservers: [chatRouteObserver],
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) {
        final p = TomiPalette.of(context);
        return ColoredBox(
          color: p.background,
          child: SafeArea(
            child: Builder(
              builder: (safeContext) {
                final media = MediaQuery.of(safeContext);
                return MediaQuery(
                  data: media.copyWith(
                    textScaler: widget.textScaler ?? media.textScaler,
                  ),
                  child: roomOverlay(child!),
                );
              },
            ),
          ),
        );
      },
      theme: TomiTheme.light(),
      darkTheme: TomiTheme.dark(),
      themeMode: mode,
      home: accountHome(),
    ),
  );
}

class AccountShell extends StatefulWidget {
  const AccountShell({super.key, required this.accounts});
  final AccountController accounts;
  @override
  State<AccountShell> createState() => _AccountShellState();
}

class _AccountShellState extends State<AccountShell> {
  final store = TomiStore();
  StreamSubscription<Map<String, dynamic>>? securityEvents;
  final telemetryOwner = Object();
  @override
  void initState() {
    super.initState();
    synchronize();
    widget.accounts.addListener(synchronize);
    PerformanceMonitor.instance.bind((metrics) async {
      if (widget.accounts.user != null)
        await widget.accounts.chatRequest(
          'POST',
          '/v1/diagnostics/metrics',
          body: {'metrics': metrics},
        );
    }, owner: telemetryOwner);
    securityEvents = widget.accounts.chats.realtimeEvents.stream.listen((
      event,
    ) {
      if (event['type'] == 'security.new-login' &&
          mounted &&
          widget.accounts.user != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('تسجيل دخول جديد لحسابك. راجع أجهزتك.'),
            action: SnackBarAction(
              label: 'الأجهزة',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      SessionSecurityPage(accounts: widget.accounts),
                ),
              ),
            ),
          ),
        );
      }
    });
  }

  void synchronize() {
    final user = widget.accounts.user;
    if (user != null &&
        (store.username != user.username ||
            store.displayName != user.displayName ||
            store.bio != user.bio)) {
      store.updateProfile(user.displayName, user.username, user.bio);
    }
  }

  @override
  void dispose() {
    securityEvents?.cancel();
    PerformanceMonitor.instance.unbind(telemetryOwner);
    widget.accounts.removeListener(synchronize);
    store.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      TomiShell(store: store, accounts: widget.accounts);
}

class TomiShell extends StatefulWidget {
  const TomiShell({
    super.key,
    required this.store,
    this.accounts,
    this.onExitPreview,
  });
  final TomiStore store;
  final AccountController? accounts;
  final VoidCallback? onExitPreview;

  @override
  State<TomiShell> createState() => _TomiShellState();
}

class _TomiShellState extends State<TomiShell> {
  int selected = 0;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: Listenable.merge([
      widget.store,
      if (widget.accounts != null) widget.accounts!.chats,
    ]),
    builder: (context, _) {
      final unread = widget.accounts == null
          ? widget.store.chats.fold<int>(0, (sum, c) => sum + c.unread)
          : widget.accounts!.chats.totalUnread;
      return Scaffold(
        backgroundColor: TomiColors.background,
        extendBody: true,
        body: Stack(
          children: [
            SafeArea(
              bottom: false,
              child: IndexedStack(
                index: selected,
                children: [
                  widget.accounts == null
                      ? HomeScreen(store: widget.store)
                      : SocialFeedScreen(
                          accounts: widget.accounts!,
                          visible: selected == 0,
                        ),
                  widget.accounts == null
                      ? RoomsScreen(store: widget.store)
                      : VoiceRoomsScreen(
                          accounts: widget.accounts!,
                          visible: selected == 1,
                        ),
                  GamesScreen(
                    store: widget.store,
                    accounts: widget.accounts,
                    visible: selected == 2,
                  ),
                  widget.accounts == null
                      ? ChatsScreen(store: widget.store)
                      : PrivateChatsScreen(accounts: widget.accounts!),
                  widget.accounts == null
                      ? ProfileScreen(store: widget.store)
                      : AccountProfileScreen(
                          accounts: widget.accounts!,
                          visible: selected == 4,
                        ),
                ],
              ),
            ),
            if (widget.onExitPreview != null)
              PositionedDirectional(
                top: MediaQuery.paddingOf(context).top + 54,
                start: 16,
                child: Material(
                  color: TomiColors.surface.withValues(alpha: .9),
                  borderRadius: BorderRadius.circular(TomiRadius.pill),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(TomiRadius.pill),
                    onTap: widget.onExitPreview,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(TomiRadius.pill),
                        border: Border.all(
                          color: TomiColors.accent.withValues(alpha: .35),
                        ),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 14,
                            color: TomiColors.accent,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'الحسابات',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                              color: TomiColors.accentSoft,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
        bottomNavigationBar: _TomiFloatingNavDock(
          selectedIndex: selected,
          unreadChats: unread,
          onSelected: (index) => setState(() => selected = index),
        ),
      );
    },
  );
}

class _TomiFloatingNavDock extends StatelessWidget {
  const _TomiFloatingNavDock({
    required this.selectedIndex,
    required this.unreadChats,
    required this.onSelected,
  });
  final int selectedIndex;
  final int unreadChats;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    const items = [
      (
        key: Key('nav-home'),
        label: 'الرئيسية',
        icon: Icons.home_outlined,
        activeIcon: Icons.home_rounded,
      ),
      (
        key: Key('nav-rooms'),
        label: 'الرومات',
        icon: Icons.mic_none_rounded,
        activeIcon: Icons.mic_rounded,
      ),
      (
        key: Key('nav-games'),
        label: 'الألعاب',
        icon: Icons.sports_esports_outlined,
        activeIcon: Icons.sports_esports_rounded,
      ),
      (
        key: Key('nav-chats'),
        label: 'المحادثات',
        icon: Icons.chat_bubble_outline_rounded,
        activeIcon: Icons.chat_bubble_rounded,
      ),
      (
        key: Key('nav-profile'),
        label: 'حسابي',
        icon: Icons.person_outline_rounded,
        activeIcon: Icons.person_rounded,
      ),
    ];
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(34),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
            child: Builder(
              builder: (context) {
                final p = TomiPalette.of(context);
                return Container(
                  height: 64,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: p.dockBackground,
                    borderRadius: BorderRadius.circular(34),
                    border: Border.all(
                      color: p.isDark
                          ? Colors.white.withValues(alpha: .14)
                          : p.border,
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.isDark
                            ? Colors.black.withValues(alpha: .55)
                            : const Color(0xFF8C6B2F).withValues(alpha: .16),
                        blurRadius: 28,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: MediaQuery.withNoTextScaling(
                    child: Row(
                      children: [
                        for (var i = 0; i < items.length; i++)
                          Expanded(
                            child: _NavDockItem(
                              key: items[i].key,
                              label: items[i].label,
                              icon: i == selectedIndex
                                  ? items[i].activeIcon
                                  : items[i].icon,
                              selected: i == selectedIndex,
                              badgeCount: i == 3 ? unreadChats : 0,
                              onTap: () => onSelected(i),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _NavDockItem extends StatelessWidget {
  const _NavDockItem({
    super.key,
    required this.label,
    required this.icon,
    required this.selected,
    required this.badgeCount,
    required this.onTap,
  });
  final String label;
  final IconData icon;
  final bool selected;
  final int badgeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final activeFg = p.isDark ? Colors.white : const Color(0xFFFAF7F2);
    final idleFg = p.isDark ? const Color(0xFF9EA3B0) : p.muted;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOutCubic,
          height: double.infinity,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          decoration: BoxDecoration(
            color: selected ? p.dockActive : Colors.transparent,
            borderRadius: BorderRadius.circular(26),
            border: selected
                ? Border.all(
                    color: p.isDark
                        ? Colors.white.withValues(alpha: .10)
                        : TomiColors.accent.withValues(alpha: .35),
                  )
                : null,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(
                      icon,
                      size: 22,
                      color: selected ? activeFg : idleFg,
                    ),
                    if (badgeCount > 0)
                      Positioned(
                        top: -4,
                        left: -6,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 4,
                            vertical: 1,
                          ),
                          constraints: const BoxConstraints(
                            minWidth: 15,
                            minHeight: 15,
                          ),
                          decoration: BoxDecoration(
                            color: TomiColors.accent,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: p.dockBackground,
                              width: 1.2,
                            ),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            badgeCount > 99 ? '99+' : '$badgeCount',
                            style: const TextStyle(
                              color: Color(0xFF07080B),
                              fontSize: 8.5,
                              fontWeight: FontWeight.w900,
                              height: 1.0,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  style: TextStyle(
                    fontSize: 10.5,
                    height: 1.1,
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    color: selected ? activeFg : idleFg,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class SearchPage extends StatefulWidget {
  const SearchPage({super.key, required this.store});
  final TomiStore store;

  @override
  State<SearchPage> createState() => _SearchPageState();
}

class _SearchPageState extends State<SearchPage> {
  String query = '';

  @override
  Widget build(BuildContext context) {
    final results = widget.store.chats
        .where(
          (chat) => '${chat.name} ${chat.username}'.toLowerCase().contains(
            query.toLowerCase(),
          ),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: const Text('البحث عن أشخاص')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          TextField(
            autofocus: true,
            onChanged: (value) => setState(() => query = value),
            decoration: const InputDecoration(
              hintText: 'اكتب الاسم أو اليوزر',
              prefixIcon: Icon(Icons.search),
            ),
          ),
          const SizedBox(height: 16),
          if (results.isEmpty)
            const Padding(
              padding: EdgeInsets.all(24),
              child: Text('ما لقينا نتيجة بهذا الاسم.'),
            ),
          for (final chat in results)
            ListTile(
              leading: Avatar(chat.name),
              title: Text(chat.name),
              subtitle: Text(
                '@${chat.username}',
                textDirection: TextDirection.ltr,
              ),
              onTap: () {
                widget.store.markRead(chat);
                Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => ChatPage(store: widget.store, chat: chat),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
