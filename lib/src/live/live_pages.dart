import '../experience/send_invitation_page.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:livekit_client/livekit_client.dart' as lk;
import '../accounts/account_controller.dart';
import '../accounts/account_api.dart';
import '../social/social_models.dart' show newRequestId;
import '../widgets.dart';
import '../design/tomi_scene_art.dart';
import 'live_setup_page.dart';

class LiveHub extends StatefulWidget {
  const LiveHub({
    super.key,
    required this.accounts,
    this.visible = true,
    this.embedded = false,
  });
  final AccountController accounts;
  final bool visible;
  final bool embedded;
  @override
  State<LiveHub> createState() => _LiveHubState();
}

class _LiveHubState extends State<LiveHub> {
  List<Map<String, dynamic>> lives = [];
  bool configured = false, loading = false, canGoLive = true, isOwner = false;
  int minCharisma = 0, myCharisma = 0, battleDurationSeconds = 180;
  String? error;
  String categoryFilter = 'الكل';
  Timer? timer;
  Map<String, dynamic>? pending;
  LiveSetup? setup;
  bool creating = false;
  @override
  void initState() {
    super.initState();
    myCharisma = widget.accounts.user?.identity.charisma ?? 0;
    if (widget.visible) unawaited(load());
    timer = Timer.periodic(const Duration(seconds: 6), (_) {
      if (widget.visible) unawaited(load());
    });
  }

  @override
  void didUpdateWidget(covariant LiveHub old) {
    super.didUpdateWidget(old);
    if (widget.visible && !old.visible) unawaited(load());
  }

  Future<void> load() async {
    if (loading) return;
    loading = true;
    try {
      final d = await widget.accounts.chatRequest('GET', '/v1/lives');
      if (mounted)
        setState(() {
          configured = d['configured'] == true;
          minCharisma = (d['minCharisma'] as num?)?.toInt() ?? 0;
          myCharisma =
              (d['myCharisma'] as num?)?.toInt() ??
              widget.accounts.user?.identity.charisma ??
              0;
          isOwner = d['isOwner'] == true;
          canGoLive = d['canGoLive'] is bool
              ? d['canGoLive'] as bool
              : (isOwner || myCharisma >= minCharisma);
          battleDurationSeconds =
              (d['battleDurationSeconds'] as num?)?.toInt() ?? 180;
          lives = (d['lives'] as List)
              .map((x) => Map<String, dynamic>.from(x as Map))
              .toList();
          error = null;
        });
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      loading = false;
    }
  }

  Future<void> configureCharismaGate() async {
    var raw = '$minCharisma';
    final nextValue = await showDialog<int>(
      context: context,
      builder: (d) => AlertDialog(
        scrollable: true,
        title: const Text('شرط الكارزما للبث المباشر'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'حدّد الحد الأدنى من الكارزما الذي يسمح للمستخدم العادي بفتح بث مباشر (0 = مفتوح للجميع).',
              style: TextStyle(fontSize: 13, color: TomiColors.muted),
            ),
            const SizedBox(height: 12),
            TextFormField(
              key: const Key('live-min-charisma-input'),
              initialValue: raw,
              onChanged: (v) => raw = v,
              keyboardType: TextInputType.number,
              textDirection: TextDirection.ltr,
              decoration: const InputDecoration(
                labelText: 'الكارزما المطلوبة',
                prefixIcon: Icon(Icons.diamond_outlined),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(d),
            child: const Text('إلغاء'),
          ),
          FilledButton(
            key: const Key('live-min-charisma-save'),
            onPressed: () {
              final parsed = int.tryParse(raw.trim());
              if (parsed == null || parsed < 0) return;
              Navigator.pop(d, parsed);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
    if (nextValue == null || !mounted) return;
    try {
      await widget.accounts.chatRequest(
        'PUT',
        '/v1/lives/settings',
        body: {'minCharisma': nextValue},
      );
      if (mounted) showNote(context, 'تم تحديث شرط الكارزما إلى $nextValue');
      await load();
    } on AccountFailure catch (e) {
      if (mounted) showNote(context, e.message);
    }
  }

  Future<void> create() async {
    if (creating) return;
    if (!canGoLive) {
      showNote(
        context,
        'تحتاج $minCharisma كارزما لبدء البث المباشر (كارزماك الحالية $myCharisma).',
      );
      return;
    }
    if (widget.accounts.liveAudioBusy) {
      showNote(context, 'أنه المكالمة أو غادر الروم قبل تجهيز البث.');
      return;
    }
    if (pending == null) {
      var title = '';
      final result = await showDialog<String>(
        context: context,
        builder: (d) => AlertDialog(
          title: const Text('ابدأ بثًا مباشرًا'),
          content: TextField(
            onChanged: (value) => title = value,
            maxLength: 80,
            decoration: const InputDecoration(
              labelText: 'عنوان البث',
              prefixIcon: Icon(Icons.sensors_rounded),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(d),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(d, title.trim()),
              child: const Text('متابعة'),
            ),
          ],
        ),
      );
      if (result == null || !mounted) return;
      if (result.isEmpty) {
        showNote(context, 'اكتب عنوانًا للبث أولًا.');
        return;
      }
      pending = {'title': result, 'requestId': newRequestId()};
    }
    if (setup == null) {
      setup = await Navigator.push<LiveSetup>(
        context,
        MaterialPageRoute<LiveSetup>(
          builder: (_) => LiveSetupPage(
            accounts: widget.accounts,
            title: pending!['title'] as String,
          ),
        ),
      );
      if (setup == null) {
        pending = null;
        return;
      }
    }
    creating = true;
    try {
      final d = await widget.accounts.chatRequest(
        'POST',
        '/v1/lives',
        body: pending,
      );
      pending = null;
      if (mounted) await open(Map<String, dynamic>.from(d['live'] as Map));
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    }
    creating = false;
    setup = null;
    await load();
  }

  Future<void> open(Map<String, dynamic> live) async {
    if (widget.accounts.voiceRoomActive ||
        widget.accounts.calls.active?.ended == false) {
      showNote(context, 'غادر الروم أو أنهِ المكالمة قبل تشغيل صوت البث.');
      return;
    }
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => LiveRoomPage(
          accounts: widget.accounts,
          initial: live,
          setup: live['isMine'] == true ? setup : null,
        ),
      ),
    );
    await load();
  }

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  List<Map<String, dynamic>> _filteredLives() {
    if (categoryFilter == 'الكل') return lives;
    if (categoryFilter == 'تحدي PK') {
      return lives
          .where((l) => (l['battle'] as Map?)?['state'] == 'playing')
          .toList();
    }
    return lives.where((l) {
      final t = '${l['title'] ?? ''} ${l['category'] ?? ''}';
      if (categoryFilter == 'دردشة') {
        return t.contains('دردش') || t.contains('سوالف') || t.contains('جلسة');
      }
      return t.contains(categoryFilter);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final minutes = (battleDurationSeconds ~/ 60).clamp(1, 10);
    final progress = minCharisma <= 0
        ? 1.0
        : (myCharisma / minCharisma).clamp(0.0, 1.0);
    final remaining = (minCharisma - myCharisma).clamp(0, minCharisma);
    final filtered = _filteredLives();
    final content = RefreshIndicator(
      onRefresh: load,
      child: ListView(
        padding: EdgeInsets.fromLTRB(16, 14, 16, widget.embedded ? 110 : 28),
        children: [
          // Glowing "Start Live" Banner
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: [p.heroStart, p.heroEnd],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(
                color: p.accent.withValues(alpha: .48),
                width: 1.1,
              ),
              boxShadow: [
                BoxShadow(
                  color: p.accent.withValues(alpha: .14),
                  blurRadius: 22,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: TomiColors.pink.withValues(alpha: .16),
                        border: Border.all(
                          color: TomiColors.pink.withValues(alpha: .72),
                          width: 1.3,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: TomiColors.pink.withValues(alpha: .3),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.videocam_rounded,
                        color: TomiColors.pink,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ابدأ بث مباشر',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w900,
                              color: p.text,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'شارك لحظتك مباشرة • جولات PK • $minutes دقائق',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: p.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (isOwner && widget.embedded)
                      IconButton(
                        key: const Key('live-owner-settings'),
                        tooltip: 'شرط الكارزما للبث',
                        visualDensity: VisualDensity.compact,
                        onPressed: configureCharismaGate,
                        icon: const Icon(
                          Icons.tune_rounded,
                          color: TomiColors.gold,
                          size: 20,
                        ),
                      ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          key: const Key('live-start-btn'),
                          borderRadius: BorderRadius.circular(TomiRadius.pill),
                          onTap: configured ? create : null,
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 9,
                            ),
                            decoration: BoxDecoration(
                              color: canGoLive && configured
                                  ? TomiColors.pink
                                  : TomiColors.raised,
                              borderRadius: BorderRadius.circular(
                                TomiRadius.pill,
                              ),
                              boxShadow: canGoLive && configured
                                  ? [
                                      BoxShadow(
                                        color: TomiColors.pink.withValues(
                                          alpha: .42,
                                        ),
                                        blurRadius: 16,
                                        offset: const Offset(0, 4),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                pending == null
                                    ? 'بدء بث مباشر'
                                    : 'استعادة البث',
                                style: TextStyle(
                                  color: canGoLive && configured
                                      ? Colors.white
                                      : TomiColors.muted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (minCharisma > 0) ...[
                  const SizedBox(height: 12),
                  Container(
                    key: const Key('live-charisma-gate'),
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .35),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: canGoLive
                            ? TomiColors.accent.withValues(alpha: .38)
                            : TomiColors.gold.withValues(alpha: .38),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Icon(
                              canGoLive
                                  ? Icons.verified_rounded
                                  : Icons.lock_outline_rounded,
                              size: 15,
                              color: canGoLive
                                  ? TomiColors.accent
                                  : TomiColors.gold,
                            ),
                            const SizedBox(width: 6),
                            Expanded(
                              child: Text(
                                isOwner
                                    ? 'صلاحية المالك • الحد للعامة $minCharisma كارزما'
                                    : canGoLive
                                    ? 'مؤهّل للبث المباشر ($myCharisma / $minCharisma كارزما)'
                                    : 'كارزماك $myCharisma من $minCharisma • باقي $remaining لفتح البث',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w700,
                                  color: canGoLive
                                      ? TomiColors.accent
                                      : TomiColors.gold,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(999),
                          child: LinearProgressIndicator(
                            value: isOwner ? 1.0 : progress,
                            minHeight: 5,
                            backgroundColor: TomiColors.raised,
                            valueColor: AlwaysStoppedAnimation<Color>(
                              canGoLive ? TomiColors.accent : TomiColors.gold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
          // Filter Pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final cat in const [
                  'الكل',
                  'دردشة',
                  'تحدي PK',
                  'موسيقى',
                  'ألعاب',
                ]) ...[
                  TomiFilterPill(
                    label: cat,
                    selected: categoryFilter == cat,
                    onTap: () => setState(() => categoryFilter = cat),
                  ),
                  const SizedBox(width: 8),
                ],
              ],
            ),
          ),
          if (!configured)
            const Padding(
              padding: EdgeInsets.only(top: 14),
              child: TomiCard(
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, color: TomiColors.gold),
                    SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'خدمة البث غير مفعّلة حاليًا؛ انتظر تفعيلها من إدارة التطبيق.',
                        style: TextStyle(color: TomiColors.muted),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                error!,
                style: const TextStyle(
                  color: TomiColors.pink,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.fromLTRB(2, 16, 2, 10),
            child: Row(
              children: [
                const Expanded(
                  child: Text(
                    'البثوث الحالية',
                    style: TextStyle(
                      fontSize: 16.5,
                      fontWeight: FontWeight.w900,
                      color: TomiColors.text,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: TomiColors.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: TomiColors.border),
                  ),
                  child: Text(
                    '${filtered.length} مباشر',
                    style: const TextStyle(
                      fontSize: 11.5,
                      color: TomiColors.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (filtered.isEmpty)
            const TomiCard(
              child: Row(
                children: [
                  Icon(Icons.live_tv_rounded, color: TomiColors.muted),
                  SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'ماكو بثوث حاليًا.',
                      style: TextStyle(color: TomiColors.muted),
                    ),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: filtered.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 0.86,
              ),
              itemBuilder: (_, i) => _LiveStreamCard(
                live: filtered[i],
                seed: i,
                onTap: () => open(filtered[i]),
              ),
            ),
          const SizedBox(height: 16),
          const Divider(color: TomiColors.border),
          const SizedBox(height: 10),
          const Text(
            'الشحن الحقيقي غير مفعّل. هدايا البث المباشر وجولات PK تستخدم الكوينز التجريبية الحالية فقط.',
            style: TextStyle(
              fontSize: 12,
              color: TomiColors.muted,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
    if (widget.embedded) return content;
    return Scaffold(
      backgroundColor: TomiColors.background,
      appBar: AppBar(
        backgroundColor: TomiColors.background,
        title: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.sensors_rounded, color: TomiColors.pink, size: 22),
            SizedBox(width: 8),
            Flexible(
              child: Text('LIVE • مباشر', overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          if (isOwner)
            IconButton(
              key: const Key('live-owner-settings'),
              tooltip: 'شرط الكارزما للبث',
              onPressed: configureCharismaGate,
              icon: const Icon(Icons.tune_rounded, color: TomiColors.gold),
            ),
          IconButton(
            tooltip: 'تحديث',
            onPressed: load,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: content,
    );
  }
}

class _LiveStreamCard extends StatelessWidget {
  const _LiveStreamCard({
    required this.live,
    required this.onTap,
    this.seed = 0,
  });
  final Map<String, dynamic> live;
  final VoidCallback onTap;
  final int seed;

  @override
  Widget build(BuildContext context) {
    final hostName = ((live['host'] as Map?)?['displayName'] as String?) ?? '';
    final viewers = (live['viewerCount'] as num?)?.toInt() ?? 0;
    final gifts = (live['giftsCoins'] as num?)?.toInt() ?? 0;
    final inPk = (live['battle'] as Map?)?['state'] == 'playing';
    final title = (live['title'] as String?) ?? '';
    return Container(
      decoration: BoxDecoration(
        color: TomiColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: inPk
              ? TomiColors.accent.withValues(alpha: .52)
              : Colors.white.withValues(alpha: .10),
        ),
        boxShadow: TomiShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          child: Stack(
            fit: StackFit.expand,
            children: [
              TomiLiveCardArt(seed: seed + title.hashCode, inPk: inPk),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .32),
                      Colors.transparent,
                      Colors.black.withValues(alpha: .88),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
              Positioned(
                top: 9,
                right: 9,
                left: 9,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: TomiColors.pink,
                                borderRadius: BorderRadius.circular(
                                  TomiRadius.pill,
                                ),
                              ),
                              child: const Text(
                                '• مباشر',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            if (inPk) ...[
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  gradient: TomiGradients.brand,
                                  borderRadius: BorderRadius.circular(
                                    TomiRadius.pill,
                                  ),
                                ),
                                child: const Text(
                                  'PK',
                                  style: TextStyle(
                                    color: Color(0xFF13100A),
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),

                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: .58),
                            borderRadius: BorderRadius.circular(
                              TomiRadius.pill,
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.remove_red_eye_outlined,
                                size: 11,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 3),
                              Text(
                                formatTomiCompact(viewers),
                                textDirection: TextDirection.ltr,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 10,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 10,
                left: 10,
                bottom: 10,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      hostName.isEmpty ? title : '$hostName — $title',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (gifts > 0) ...[
                      const SizedBox(height: 2),
                      Row(
                        children: [
                          const Icon(
                            Icons.card_giftcard_rounded,
                            size: 12,
                            color: TomiColors.gold,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            formatTomiCompact(gifts),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: TomiColors.accentSoft,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class LiveRoomPage extends StatefulWidget {
  const LiveRoomPage({
    super.key,
    required this.accounts,
    required this.initial,
    this.setup,
  });
  final AccountController accounts;
  final Map<String, dynamic> initial;
  final LiveSetup? setup;
  @override
  State<LiveRoomPage> createState() => _LiveRoomPageState();
}

class _LiveRoomPageState extends State<LiveRoomPage>
    with WidgetsBindingObserver {
  late Map<String, dynamic> live = widget.initial;
  lk.Room? media;
  lk.EventsListener<lk.RoomEvent>? listener;
  Timer? poll, clock, update, tapFlush;
  final queuedTaps = <String, int>{};
  StreamSubscription<Map<String, dynamic>>? realtime;
  bool refreshing = false;
  bool disposed = false,
      busy = false,
      supporting = false,
      gifting = false,
      everPublished = false,
      microphoneOn = true,
      cameraOn = true,
      front = true;
  String? error, roomName;
  final lease = Object();
  Map<String, dynamic>? pendingSupport;
  int serverOffset = 0;
  String get id => live['id'] as String;
  bool get mine => live['isMine'] == true;
  Map? get battle => live['battle'] as Map?;
  @override
  void initState() {
    super.initState();
    microphoneOn = widget.setup?.microphone ?? true;
    front = widget.setup?.front ?? true;
    WidgetsBinding.instance.addObserver(this);
    realtime = widget.accounts.chats.realtimeEvents.stream.listen((e) {
      if (e['type'] == 'live.changed' &&
          (e['liveIds'] as List? ?? []).contains(id) &&
          update == null) {
        update = Timer(const Duration(milliseconds: 400), () {
          update = null;
          unawaited(refresh());
        });
      }
    });
    widget.accounts.liveMediaLease = lease;
    unawaited(join());
    poll = Timer.periodic(
      const Duration(seconds: 4),
      (_) => unawaited(refresh()),
    );
    clock = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  Future<void> join() async {
    if (busy || disposed) return;
    busy = true;
    try {
      final d = await widget.accounts.chatRequest(
        'POST',
        '/v1/lives/$id/join',
        body: {},
      );
      if (disposed) return;
      live = Map<String, dynamic>.from(d['live'] as Map);
      final c = Map<String, dynamic>.from(d['connection'] as Map);
      if (c['room'] == roomName &&
          media?.connectionState == lk.ConnectionState.connected)
        return;
      await listener?.dispose();
      await media?.disconnect();
      await media?.dispose();
      if (disposed) return;
      final r = lk.Room(
        roomOptions: lk.RoomOptions(
          adaptiveStream: true,
          stopLocalTrackOnUnpublish: true,
          dynacast: true,
          defaultCameraCaptureOptions: lk.CameraCaptureOptions(
            cameraPosition: front
                ? lk.CameraPosition.front
                : lk.CameraPosition.back,
            params: lk.VideoParameters(
              dimensions: lk.VideoDimensions(1280, 720),
              encoding: lk.VideoEncoding(maxBitrate: 2500000, maxFramerate: 30),
            ),
          ),
        ),
      );
      media = r;
      listener = r.createListener()
        ..on<lk.RoomEvent>((e) {
          if (mounted) setState(() {});
        });
      await r.connect(c['url'] as String, c['token'] as String);
      if (disposed) {
        await r.dispose();
        return;
      }
      roomName = c['room'] as String;
      if (c['publish'] == true) {
        await r.localParticipant?.setMicrophoneEnabled(microphoneOn);
        if (disposed) return;
        await r.localParticipant?.setCameraEnabled(cameraOn);
        everPublished = true;
      }
      error = null;
    } on AccountFailure catch (e) {
      error = e.message;
    } catch (_) {
      error = 'تعذّر اتصال البث. راجع إذن الكاميرا والمايك واتصال الشبكة.';
    } finally {
      busy = false;
      if (mine && !everPublished && error != null) {
        await media?.disconnect();
        try {
          await widget.accounts.chatRequest(
            'POST',
            '/v1/lives/$id/end',
            body: {},
          );
        } catch (_) {}
      }
      if (mounted) setState(() {});
    }
  }

  Future<void> refresh() async {
    if (disposed || refreshing) return;
    refreshing = true;
    try {
      if (mine &&
          (media?.connectionState != lk.ConnectionState.connected ||
              !everPublished)) {
        await join();
        if (!everPublished ||
            media?.connectionState != lk.ConnectionState.connected)
          return;
      }
      Map<String, dynamic>? next;
      final d = await widget.accounts.chatRequest(
        'POST',
        '/v1/lives/$id/heartbeat',
        body: {},
      );
      next = Map<String, dynamic>.from(d['live'] as Map);
      serverOffset =
          (d['serverNow'] as num).toInt() -
          DateTime.now().millisecondsSinceEpoch;
      if (disposed) return;
      {
        final old = battle?['state'], oldId = battle?['id'];
        live = next;
        if (old != battle?['state'] ||
            oldId != battle?['id'] ||
            media?.connectionState == lk.ConnectionState.disconnected)
          await join();
      }
      if (mounted) setState(() {});
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
      if (e.code == 'LIVE_ENDED') await media?.disconnect();
    } finally {
      refreshing = false;
    }
  }

  Future<void> control(String kind) async {
    final p = media?.localParticipant;
    if (p == null || !mine || busy) return;
    try {
      if (kind == 'mic') {
        microphoneOn = !microphoneOn;
        await p.setMicrophoneEnabled(microphoneOn);
      } else if (kind == 'camera') {
        cameraOn = !cameraOn;
        await p.setCameraEnabled(cameraOn);
      } else {
        for (final t in p.videoTrackPublications) {
          final track = t.track;
          if (track is lk.LocalVideoTrack) {
            front = !front;
            await track.setCameraPosition(
              front ? lk.CameraPosition.front : lk.CameraPosition.back,
            );
          }
        }
      }
      if (mounted) setState(() {});
    } catch (_) {
      if (mounted)
        setState(() => error = 'تعذّر تغيير إعداد الصوت أو الكاميرا.');
    }
  }

  Future<void> invite() async {
    try {
      final d = await widget.accounts.chatRequest('GET', '/v1/lives');
      if (!mounted) return;
      final choices = (d['lives'] as List)
          .where((x) => (x as Map)['id'] != id)
          .toList();
      const mode = 'combined';
      final target = await showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        backgroundColor: TomiColors.surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        builder: (d) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const ListTile(
                  contentPadding: EdgeInsets.symmetric(horizontal: 6),
                  leading: Icon(
                    Icons.flash_on_rounded,
                    color: TomiColors.gold,
                    size: 28,
                  ),
                  title: Text(
                    'دعوة لجولة PK • 3 دقائق',
                    style: TextStyle(fontWeight: FontWeight.w900),
                  ),
                  subtitle: Text(
                    'سكور مشترك يجمع التكبيس والهدايا؛ الأعلى نقاطًا يفوز بعد 3 دقائق.',
                    style: TextStyle(color: TomiColors.muted),
                  ),
                ),
                const SizedBox(height: 8),
                if (choices.isEmpty)
                  const TomiCard(
                    child: Text(
                      'لا يوجد بث آخر حاليًا لتحدّيه.',
                      style: TextStyle(color: TomiColors.muted),
                    ),
                  ),
                for (final x in choices)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: TomiCard(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFFFB3C7C),
                          child: Icon(Icons.sensors, color: Colors.white),
                        ),
                        title: Text(
                          x['title'] as String,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        subtitle: Text(
                          ((x['host'] as Map?)?['displayName'] as String?) ??
                              '',
                          style: const TextStyle(color: TomiColors.muted),
                        ),
                        trailing: const Text(
                          'تحدّي',
                          style: TextStyle(
                            color: TomiColors.gold,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        onTap: () => Navigator.pop(d, x['id'] as String),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
      if (target != null) {
        await widget.accounts.chatRequest(
          'POST',
          '/v1/lives/$id/invite',
          body: {'targetId': target, 'mode': mode},
        );
        await refresh();
      }
    } on AccountFailure catch (e) {
      if (mounted) showNote(context, e.message);
    }
  }

  Future<void> answer(bool accept) async {
    try {
      await widget.accounts.chatRequest(
        'POST',
        '/v1/lives/battles/${battle!['id']}/${accept ? 'accept' : 'decline'}',
        body: {},
      );
      await refresh();
    } on AccountFailure catch (e) {
      if (mounted) showNote(context, e.message);
    }
  }

  Future<void> sendDirectGift(int amount) async {
    if (gifting || mine || disposed) return;
    gifting = true;
    if (mounted) setState(() {});
    try {
      final res = await widget.accounts.chatRequest(
        'POST',
        '/v1/lives/$id/gift',
        body: {'gift': amount, 'requestId': newRequestId()},
      );
      if (mounted && res['live'] is Map) {
        live = Map<String, dynamic>.from(res['live'] as Map);
      }
      if (mounted) {
        showNote(
          context,
          'تم إرسال هدية $amount كوينز (+${res['charismaAdded'] ?? (amount * 20 ~/ 100)} كارزما للمذيع)',
        );
      }
    } on AccountFailure catch (e) {
      if (mounted) showNote(context, e.message);
    } finally {
      gifting = false;
      if (mounted) setState(() {});
    }
  }

  void queueTap(String target) {
    if (disposed || battle?['state'] != 'playing') return;
    queuedTaps[target] = ((queuedTaps[target] ?? 0) + 1).clamp(0, 30);
    tapFlush ??= Timer(const Duration(milliseconds: 300), () {
      tapFlush = null;
      unawaited(flushTaps());
    });
  }

  Future<void> flushTaps() async {
    if (disposed ||
        supporting ||
        pendingSupport != null ||
        queuedTaps.isEmpty ||
        battle?['state'] != 'playing')
      return;
    final target = queuedTaps.keys.first,
        count = queuedTaps.values.first.clamp(1, 10);
    queuedTaps[target] = queuedTaps[target]! - count;
    if (queuedTaps[target] == 0) queuedTaps.remove(target);
    await support(target, count: count);
  }

  Future<void> support(
    String target, {
    bool sendGift = false,
    int? count,
  }) async {
    if (supporting || battle?['state'] != 'playing') return;
    if (pendingSupport != null && pendingSupport!['targetId'] != target) {
      showNote(context, 'عندك دعم سابق غير مؤكد؛ استعد نفس المحاولة أولًا.');
      return;
    }
    int? gift;
    if (sendGift && pendingSupport == null) {
      gift = await showModalBottomSheet<int>(
        context: context,
        showDragHandle: true,
        backgroundColor: TomiPalette.of(context).surface,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
        ),
        builder: (d) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'هدية من رصيدك التجريبي',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    for (final n in [100, 300, 500, 1000])
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.pop(d, n),
                        icon: const Icon(
                          Icons.card_giftcard_rounded,
                          color: TomiColors.gold,
                        ),
                        label: Text('$n كوينز'),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      );
      if (gift == null) return;
    }
    pendingSupport ??= {
      'targetId': target,
      'requestId': newRequestId(),
      if (count != null) 'count': count,
      if (gift != null) 'gift': gift,
    };
    supporting = true;
    try {
      await widget.accounts.chatRequest(
        'POST',
        '/v1/lives/battles/${battle!['id']}/support',
        body: pendingSupport,
      );
      pendingSupport = null;
      await refresh();
    } on AccountFailure catch (e) {
      if (!['NETWORK'].contains(e.code)) pendingSupport = null;
      if (mounted) showNote(context, e.message);
    } finally {
      supporting = false;
      if (pendingSupport == null && !disposed && queuedTaps.isNotEmpty) {
        tapFlush ??= Timer(const Duration(milliseconds: 300), () {
          tapFlush = null;
          unawaited(flushTaps());
        });
      }
    }
  }

  Future<void> leave() async {
    if (disposed) return;
    disposed = true;
    if (identical(widget.accounts.liveMediaLease, lease))
      widget.accounts.liveMediaLease = null;
    poll?.cancel();
    clock?.cancel();
    update?.cancel();
    tapFlush?.cancel();
    unawaited(realtime?.cancel());
    await media?.disconnect();
    if (mine)
      try {
        await widget.accounts.chatRequest(
          'POST',
          '/v1/lives/$id/end',
          body: {},
        );
      } catch (_) {}
    if (mounted) Navigator.pop(context);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) unawaited(leave());
  }

  @override
  void dispose() {
    disposed = true;
    if (identical(widget.accounts.liveMediaLease, lease))
      widget.accounts.liveMediaLease = null;
    WidgetsBinding.instance.removeObserver(this);
    poll?.cancel();
    clock?.cancel();
    update?.cancel();
    tapFlush?.cancel();
    unawaited(realtime?.cancel());
    unawaited(listener?.dispose());
    unawaited(media?.dispose());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tracks = <(String, lk.VideoTrack)>[];
    final r = media;
    if (r != null) {
      for (final p in <lk.Participant>[
        if (r.localParticipant != null) r.localParticipant!,
        ...r.remoteParticipants.values,
      ]) {
        for (final publication in p.videoTrackPublications) {
          final t = publication.track;
          if (t is lk.VideoTrack) tracks.add((p.identity, t));
        }
      }
    }
    if (battle != null)
      tracks.sort((a, b) {
        int rank(String identity) =>
            identity.startsWith('live-${battle!["aUserId"]}-')
            ? 0
            : identity.startsWith('live-${battle!["bUserId"]}-')
            ? 1
            : 2;
        return rank(a.$1) - rank(b.$1);
      });
    final maxSeconds = ((battle?['durationSeconds'] as num?)?.toInt() ?? 180)
        .clamp(60, 300);
    final seconds = battle == null
        ? 0
        : (((battle!['endsAt'] as num).toInt() -
                      DateTime.now().millisecondsSinceEpoch -
                      serverOffset) ~/
                  1000)
              .clamp(0, maxSeconds);
    final aScore = (battle?['aScore'] as num?)?.toInt() ?? 0;
    final bScore = (battle?['bScore'] as num?)?.toInt() ?? 0;
    final totalScore = aScore + bScore;
    final aRatio = totalScore == 0
        ? 0.5
        : (aScore / totalScore).clamp(0.08, 0.92);
    final viewers = (live['viewerCount'] as num?)?.toInt() ?? 0;
    final giftsCoins = (live['giftsCoins'] as num?)?.toInt() ?? 0;
    final isPkPlaying = battle?['state'] == 'playing';

    final p = TomiPalette.of(context);
    return PopScope(
      canPop: disposed,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) unawaited(leave());
      },
      child: Scaffold(
        backgroundColor: p.isDark ? const Color(0xFF070B14) : p.background,
        appBar: AppBar(
          backgroundColor: p.isDark ? const Color(0xFF0B111E) : p.surface,
          leading: IconButton(
            onPressed: leave,
            icon: const Icon(Icons.close_rounded),
          ),
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFFFB3C7C),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'LIVE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 10,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  live['title'] as String,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            if (mine)
              IconButton(
                tooltip: 'دعوة صديق لمشاهدة البث',
                icon: const Icon(Icons.person_add_alt_1_rounded),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => SendInvitationPage(
                      accounts: widget.accounts,
                      kind: 'live',
                      targetId: id,
                    ),
                  ),
                ),
              ),
            if (mine)
              IconButton(
                tooltip: 'دعوة لجولة PK (3 دقائق)',
                onPressed: invite,
                icon: Icon(
                  Icons.flash_on_rounded,
                  color: p.gold,
                ),
              ),
          ],
        ),
        body: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              color: p.isDark ? const Color(0xFF0F172A) : p.raised,
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ((live['host'] as Map?)?['displayName'] as String?) ??
                          'مذيع تومي',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: p.text,
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  _StatPill(
                    icon: Icons.remove_red_eye_outlined,
                    value: '$viewers',
                    color: p.accent,
                  ),
                  const SizedBox(width: 8),
                  _StatPill(
                    icon: Icons.card_giftcard_rounded,
                    value: '$giftsCoins',
                    color: p.gold,
                  ),
                ],
              ),
            ),
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  tracks.isEmpty
                      ? Container(
                          decoration: BoxDecoration(
                            gradient: RadialGradient(
                              colors: p.isDark
                                  ? const [Color(0xFF1F1634), Color(0xFF070B14)]
                                  : [p.heroStart, p.background],
                            ),
                          ),
                          child: Center(
                            child: busy
                                ? const CircularProgressIndicator()
                                : Padding(
                                    padding: const EdgeInsets.all(20),
                                    child: Text(
                                      error ?? 'بانتظار صورة البث…',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: p.isDark
                                            ? Colors.white70
                                            : p.muted,
                                      ),
                                    ),
                                  ),
                          ),
                        )
                      : Row(
                          children: [
                            for (final track in tracks.take(2))
                              Expanded(
                                child: lk.VideoTrackRenderer(
                                  track.$2,
                                  fit: lk.VideoViewFit.cover,
                                ),
                              ),
                          ],
                        ),
                  if (isPkPlaying)
                    Center(
                      child: IgnorePointer(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFFB3C7C), TomiColors.gold],
                            ),
                            borderRadius: BorderRadius.circular(999),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(140),
                                blurRadius: 12,
                              ),
                            ],
                          ),
                          child: const Text(
                            'PK VS',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 13,
                              letterSpacing: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (error != null)
              Container(
                color: p.surface,
                child: ListTile(
                  dense: true,
                  title: Text(
                    error!,
                    style: const TextStyle(color: TomiColors.pink),
                  ),
                  trailing: TextButton(
                    onPressed: join,
                    child: const Text('إعادة الاتصال'),
                  ),
                ),
              ),
            if (battle != null)
              Container(
                key: const Key('live-pk-hud'),
                padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(
                    top: BorderSide(color: p.border),
                    bottom: BorderSide(color: p.border),
                  ),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Text(
                          '$aScore',
                          style: const TextStyle(
                            color: Color(0xFFFB3C7C),
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Expanded(
                          child: Center(
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: isPkPlaying && seconds <= 30
                                    ? const Color(0xFFFB3C7C)
                                    : p.raised,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: p.gold.withAlpha(130),
                                ),
                              ),
                              child: Text(
                                isPkPlaying
                                    ? '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')} • PK'
                                    : battle!['state'] == 'finished'
                                    ? 'انتهت الجولة • ${battle!['winner'] == 'tie'
                                          ? 'تعادل'
                                          : battle!['winner'] == id
                                          ? 'فزت 🏆'
                                          : 'فاز الطرف الآخر'}'
                                    : 'دعوة جولة • 3 دقائق',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: isPkPlaying && seconds <= 30
                                      ? Colors.white
                                      : p.text,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ),
                        Text(
                          '$bScore',
                          style: TextStyle(
                            color: p.accent,
                            fontSize: 18,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: SizedBox(
                        height: 10,
                        child: Row(
                          children: [
                            Expanded(
                              flex: (aRatio * 100).round().clamp(8, 92),
                              child: const ColoredBox(color: Color(0xFFFB3C7C)),
                            ),
                            Expanded(
                              flex: ((1 - aRatio) * 100).round().clamp(8, 92),
                              child: const ColoredBox(color: TomiColors.accent),
                            ),
                          ],
                        ),
                      ),
                    ),
                    if (battle!['state'] == 'invited' &&
                        battle!['bId'] == id &&
                        mine) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          FilledButton.icon(
                            onPressed: () => answer(true),
                            icon: const Icon(Icons.flash_on_rounded, size: 18),
                            label: const Text('قبول الجولة'),
                          ),
                          OutlinedButton(
                            onPressed: () => answer(false),
                            child: const Text('رفض'),
                          ),
                        ],
                      ),
                    ],
                    if (pendingSupport != null)
                      TextButton(
                        onPressed: supporting
                            ? null
                            : () => support(
                                pendingSupport!['targetId'] as String,
                              ),
                        child: const Text('استعادة الدعم السابق غير المؤكد'),
                      ),
                    if (isPkPlaying && !mine) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final side in ['aId', 'bId'])
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton.icon(
                                  style: FilledButton.styleFrom(
                                    backgroundColor: side == 'aId'
                                        ? const Color(0xFFFB3C7C)
                                        : TomiColors.accent,
                                    foregroundColor: side == 'aId'
                                        ? Colors.white
                                        : const Color(0xFF1A1204),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 8,
                                    ),
                                  ),
                                  onPressed: () =>
                                      queueTap(battle![side] as String),
                                  icon: const Icon(Icons.touch_app, size: 17),
                                  label: Text(
                                    side == 'aId'
                                        ? 'كبّس للأول'
                                        : 'كبّس للثاني',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 12.5,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                IconButton.filledTonal(
                                  tooltip: 'هدية',
                                  onPressed: supporting
                                      ? null
                                      : () => support(
                                          battle![side] as String,
                                          sendGift: true,
                                        ),
                                  icon: Icon(
                                    Icons.card_giftcard_rounded,
                                    color: p.gold,
                                    size: 19,
                                  ),
                                ),
                              ],
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 4),
                    Text(
                      'التكبيسة = نقطة • الهدية = قيمتها بالكوينز التجريبية • مدة الجولة 3 دقائق',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: p.muted, fontSize: 11),
                    ),
                  ],
                ),
              ),
            if (!mine && !isPkPlaying)
              Container(
                key: const Key('live-direct-gift'),
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                color: p.surface,
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Icon(
                        Icons.card_giftcard_rounded,
                        color: p.gold,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'ادعم المذيع:',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(width: 8),
                      for (final amount in [100, 300, 500, 1000]) ...[
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            side: BorderSide(
                              color: p.gold.withAlpha(110),
                            ),
                          ),
                          onPressed: gifting
                              ? null
                              : () => sendDirectGift(amount),
                          child: Text(
                            '🎁 $amount',
                            style: TextStyle(
                              color: p.gold,
                              fontWeight: FontWeight.w800,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                    ],
                  ),
                ),
              ),
            if (mine)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 6),
                color: p.surface,
                child: Wrap(
                  spacing: 10,
                  alignment: WrapAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      onPressed: () => control('mic'),
                      tooltip: microphoneOn ? 'كتم المايك' : 'فتح المايك',
                      icon: Icon(
                        microphoneOn
                            ? Icons.mic_rounded
                            : Icons.mic_off_rounded,
                        color: microphoneOn ? p.accent : TomiColors.pink,
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => control('camera'),
                      tooltip: cameraOn ? 'إيقاف الكاميرا' : 'فتح الكاميرا',
                      icon: Icon(
                        cameraOn
                            ? Icons.videocam_rounded
                            : Icons.videocam_off_rounded,
                        color: cameraOn ? p.accent : TomiColors.pink,
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () => control('flip'),
                      tooltip: 'تبديل الكاميرا',
                      icon: Icon(
                        Icons.cameraswitch_rounded,
                        color: p.text,
                      ),
                    ),
                    FilledButton.tonalIcon(
                      onPressed: invite,
                      icon: Icon(
                        Icons.flash_on_rounded,
                        color: p.gold,
                        size: 18,
                      ),
                      label: const Text('جولة PK'),
                    ),
                  ],
                ),
              ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: Text(
                  'HD • جودة متكيفة مع الشبكة',
                  style: TextStyle(color: p.muted, fontSize: 11),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatPill extends StatelessWidget {
  const _StatPill({
    required this.icon,
    required this.value,
    required this.color,
  });
  final IconData icon;
  final String value;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withAlpha(24),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withAlpha(80)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 13, color: color),
        const SizedBox(width: 4),
        Text(
          value,
          style: TextStyle(
            color: color,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    ),
  );
}
