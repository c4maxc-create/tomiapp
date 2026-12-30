part of 'room_screens.dart';

// ============================================================================
// 1. Daily Tasks & Treasure Chests Sheet (المهام اليومية) — Image 4
// ============================================================================

Future<void> _showRoomDailyTasksSheet(
  BuildContext context,
  VoiceRoomsController c, {
  required VoidCallback onOpenGifts,
  required VoidCallback onFocusChat,
}) {
  final p = TomiPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (_) => _RoomDailyTasksSheet(
      c: c,
      onOpenGifts: onOpenGifts,
      onFocusChat: onFocusChat,
    ),
  );
}

class _RoomDailyTasksSheet extends StatefulWidget {
  const _RoomDailyTasksSheet({
    required this.c,
    required this.onOpenGifts,
    required this.onFocusChat,
  });
  final VoiceRoomsController c;
  final VoidCallback onOpenGifts, onFocusChat;

  @override
  State<_RoomDailyTasksSheet> createState() => _RoomDailyTasksSheetState();
}

class _RoomDailyTasksSheetState extends State<_RoomDailyTasksSheet> {
  Map<String, dynamic>? data;
  bool loading = true, claiming = false;
  Timer? ticker;
  int elapsedTick = 0;

  @override
  void initState() {
    super.initState();
    _load();
    ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => elapsedTick++);
    });
  }

  @override
  void dispose() {
    ticker?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final res = await widget.c.fetchDailyTasks();
    if (!mounted) return;
    setState(() {
      data = res ?? _fallbackTasks();
      loading = false;
    });
  }

  Map<String, dynamic> _fallbackTasks() {
    final followed = widget.c.active?.following == true;
    return {
      'isVip': widget.c.isOwner || widget.c.isDeputy,
      'chests': [
        {'index': 0, 'requiredSeconds': 60, 'rewardCoins': 15, 'status': 'claimable', 'remainingSeconds': 0},
        {'index': 1, 'requiredSeconds': 300, 'rewardCoins': 25, 'status': 'countdown', 'remainingSeconds': 351},
        {'index': 2, 'requiredSeconds': 600, 'rewardCoins': 40, 'status': 'queued', 'remainingSeconds': 600},
        {'index': 3, 'requiredSeconds': 900, 'rewardCoins': 60, 'status': 'queued', 'remainingSeconds': 900},
        {'index': 4, 'requiredSeconds': 1500, 'rewardCoins': 90, 'status': 'queued', 'remainingSeconds': 1500},
        {'index': 5, 'requiredSeconds': 2400, 'rewardCoins': 130, 'status': 'queued', 'remainingSeconds': 2400},
      ],
      'vipChests': [
        {'index': 0, 'requiredSeconds': 300, 'rewardCoins': 100, 'status': 'locked', 'remainingSeconds': 300},
        {'index': 1, 'requiredSeconds': 1200, 'rewardCoins': 220, 'status': 'locked', 'remainingSeconds': 1200},
      ],
      'tasks': [
        {'id': 'follow', 'title': 'متابعة غرفة', 'done': followed},
        {'id': 'gift', 'title': 'إرسال هدية واحدة في الغرفة', 'done': false},
        {'id': 'message', 'title': 'إرسال رسالة واحدة في الغرفة', 'done': false},
      ],
    };
  }

  String _mmss(int seconds) {
    final s = math.max(0, seconds);
    final m = (s ~/ 60).toString().padLeft(2, '0');
    final rem = (s % 60).toString().padLeft(2, '0');
    return '$m:$rem';
  }

  Future<void> _claim(int index, bool vip) async {
    if (claiming) return;
    setState(() => claiming = true);
    final res = await widget.c.claimDailyChest(index, vip: vip);
    if (!mounted) return;
    setState(() => claiming = false);
    if (res != null && res['claimed'] == true) {
      final coins = (res['rewardCoins'] as num?)?.toInt() ?? 0;
      setState(() {
        if (res['dailyTasks'] is Map<String, dynamic>) {
          data = res['dailyTasks'] as Map<String, dynamic>;
          elapsedTick = 0;
        }
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('مبروك! استلمت $coins كوينز من الصندوق 🎁')),
      );
    } else if (widget.c.error != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(widget.c.error!)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final d = data ?? _fallbackTasks();
    final chests = (d['chests'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final vipChests = (d['vipChests'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final tasks = (d['tasks'] as List? ?? const [])
        .whereType<Map<String, dynamic>>()
        .toList();
    final isVip = d['isVip'] == true;
    final compact = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 2, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'المهام اليومية',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.w900,
                color: p.text,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'البقاء في الغرفة الصوتية لمدة معينة، لفتح الصندوق واستلام بطاقات هدايا عشوائية، ويمكن لعضوية VIP أيضًا استلام صندوق مخصص.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 11.5, color: p.muted, height: 1.5),
            ),
            if (loading)
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: LinearProgressIndicator(minHeight: 2, color: p.accent),
              ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: p.raised,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.accent.withValues(alpha: .32)),
              ),
              child: compact
                  ? Column(
                      children: [
                        _standardChestsGrid(chests),
                        const SizedBox(height: 10),
                        _vipChestsBox(vipChests, isVip, horizontal: true),
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: _standardChestsGrid(chests)),
                        const SizedBox(width: 8),
                        Expanded(flex: 1, child: _vipChestsBox(vipChests, isVip)),
                      ],
                    ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(flex: 1, child: Divider(color: p.divider)),
                Flexible(
                  flex: 6,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: Text(
                      'إكمال مهمة واحدة يقلص من مدة فتح الصندوق بمقدار دقيقة واحدة~',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 10.5, color: p.muted),
                    ),
                  ),
                ),
                Expanded(flex: 1, child: Divider(color: p.divider)),
              ],
            ),
            const SizedBox(height: 12),
            for (final task in tasks) _taskRow(task),
          ],
        ),
      ),
    );
  }

  Widget _standardChestsGrid(List<Map<String, dynamic>> chests) => Wrap(
    alignment: WrapAlignment.spaceEvenly,
    runSpacing: 10,
    spacing: 6,
    children: [for (final ch in chests) _chestTile(ch, vip: false)],
  );

  Widget _vipChestsBox(
    List<Map<String, dynamic>> vipChests,
    bool isVip, {
    bool horizontal = false,
  }) {
    final p = TomiPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: p.isDark
              ? const [Color(0xFF33261E), Color(0xFF1F1A18)]
              : [p.heroStart, p.heroEnd],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: p.accent.withValues(alpha: .52)),
      ),
      child: horizontal
          ? Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [for (final ch in vipChests) _chestTile(ch, vip: true)],
            )
          : Column(
              children: [
                for (var i = 0; i < vipChests.length; i++) ...[
                  if (i > 0) const SizedBox(height: 10),
                  _chestTile(vipChests[i], vip: true),
                ],
              ],
            ),
    );
  }

  Widget _chestTile(Map<String, dynamic> ch, {required bool vip}) {
    final p = TomiPalette.of(context);
    final idx = (ch['index'] as num?)?.toInt() ?? 0;
    final status = ch['status'] as String? ?? 'queued';
    final reward = (ch['rewardCoins'] as num?)?.toInt() ?? 0;
    final rawRem = (ch['remainingSeconds'] as num?)?.toInt() ?? 0;
    final rem = math.max(0, rawRem - elapsedTick);
    final ready = status == 'claimable' || (status == 'countdown' && rem == 0);
    final claimed = status == 'claimed';
    final locked = status == 'locked';

    return SizedBox(
      width: 78,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _TreasureChestArt(vip: vip, open: ready || claimed, size: 54),
          const SizedBox(height: 4),
          if (ready)
            InkWell(
              key: Key(vip ? 'claim-vip-chest-$idx' : 'claim-chest-$idx'),
              onTap: claiming ? null : () => _claim(idx, vip),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFFFDE68A), Color(0xFFD99A2E)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE5B35C).withValues(alpha: .48),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Text(
                  'إستلام',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF2B1C04),
                  ),
                ),
              ),
            )
          else if (claimed)
            Text(
              'تم +$reward',
              style: TextStyle(
                fontSize: 10,
                color: p.isDark
                    ? const Color(0xFF5EEAD4)
                    : const Color(0xFF0F766E),
                fontWeight: FontWeight.w700,
              ),
            )
          else if (locked)
            Text(
              'حصري لـ VIP',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 9.5,
                color: p.accentSoft,
                fontWeight: FontWeight.w700,
              ),
            )
          else if (status == 'countdown')
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: p.border),
              ),
              child: Text(
                _mmss(rem),
                style: TextStyle(
                  fontSize: 10,
                  color: p.accentSoft,
                  fontWeight: FontWeight.w800,
                ),
              ),
            )
          else
            Text(
              'يتجهز',
              style: TextStyle(fontSize: 10, color: p.muted),
            ),
        ],
      ),
    );
  }

  Widget _taskRow(Map<String, dynamic> task) {
    final p = TomiPalette.of(context);
    final id = task['id'] as String? ?? '';
    final title = task['title'] as String? ?? '';
    final done = task['done'] == true;
    final (icon, iconColor) = switch (id) {
      'follow' => (Icons.home_rounded, const Color(0xFF60A5FA)),
      'gift' => (Icons.card_giftcard_rounded, const Color(0xFFF59E0B)),
      _ => (Icons.chat_bubble_rounded, const Color(0xFFEAB308)),
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: .16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 19, color: iconColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: p.text,
              ),
            ),
          ),
          const SizedBox(width: 8),
          InkWell(
            onTap: done
                ? null
                : () async {
                    if (id == 'follow') {
                      final r = widget.c.active;
                      if (r != null) {
                        await widget.c.setPreference(r, following: true);
                        await _load();
                      }
                    } else if (id == 'gift') {
                      Navigator.pop(context);
                      widget.onOpenGifts();
                    } else {
                      Navigator.pop(context);
                      widget.onFocusChat();
                    }
                  },
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: 72,
              padding: const EdgeInsets.symmetric(vertical: 6),
              decoration: BoxDecoration(
                color: done ? p.raised : Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: done ? p.border : p.accent.withValues(alpha: .82),
                  width: 1.2,
                ),
              ),
              child: Text(
                done ? 'نجاح' : 'التالي',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: done ? p.muted : p.accentSoft,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TreasureChestArt extends StatelessWidget {
  const _TreasureChestArt({
    required this.vip,
    required this.open,
    this.size = 54,
  });
  final bool vip, open;
  final double size;

  @override
  Widget build(BuildContext context) {
    final primary = vip ? const Color(0xFFD98B6C) : const Color(0xFF3B82F6);
    final trim = vip ? const Color(0xFFF6D379) : const Color(0xFFF5C451);
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          if (open)
            Container(
              width: size * .9,
              height: size * .9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    const Color(0xFFFDE68A).withValues(alpha: .55),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          Container(
            width: size * .78,
            height: size * .64,
            margin: EdgeInsets.only(top: size * .1),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: open
                    ? const [Color(0xFFF59E0B), Color(0xFF92400E)]
                    : [primary.withValues(alpha: .95), primary.withValues(alpha: .62)],
              ),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: trim, width: 2.2),
              boxShadow: [
                BoxShadow(
                  color: trim.withValues(alpha: open ? .5 : .2),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: size * .22,
                  left: 0,
                  right: 0,
                  child: Container(height: 2.5, color: trim),
                ),
                Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: trim,
                    shape: BoxShape.circle,
                    border: Border.all(color: const Color(0xFF2B1C06), width: 1),
                  ),
                  child: Icon(
                    vip ? Icons.workspace_premium_rounded : Icons.star_rounded,
                    size: 10,
                    color: const Color(0xFF2B1C06),
                  ),
                ),
              ],
            ),
          ),
          if (vip)
            Positioned(
              bottom: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFF2B1C0E),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: const Color(0xFFF6D379), width: .8),
                ),
                child: const Text(
                  'VIP',
                  style: TextStyle(
                    fontSize: 8.5,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFDE68A),
                    height: 1.0,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ============================================================================
// 2. Emoji & Seat Mini-Games Sheet (التفاعلات والألعاب المصغرة) — Image 2
// ============================================================================

const _seatEmojiItems = <({String id, String emoji, String label})>[
  (id: 'slots', emoji: '🎰', label: 'اليانصيب'),
  (id: 'rps', emoji: '✌️', label: 'حجرة مقص'),
  (id: 'dice', emoji: '🎲', label: 'النرد'),
  (id: 'cheer', emoji: '🚨', label: 'التشجيع'),
  (id: 'coin', emoji: '🪙', label: 'عملة نقدية'),
  (id: 'welcome', emoji: '👋', label: 'أرحب'),
  (id: 'thanks', emoji: '🙏', label: 'شكراً'),
  (id: 'laugh', emoji: '😆', label: 'ضحك'),
  (id: 'party', emoji: '🥳', label: 'احتفال'),
  (id: 'love', emoji: '😘', label: 'أحبك'),
  (id: 'cupid', emoji: '💘', label: 'رمح الحب'),
  (id: 'dj', emoji: '🎧', label: 'DJ'),
  (id: 'calm', emoji: '😌', label: ''),
  (id: 'think', emoji: '🤔', label: ''),
  (id: 'wink', emoji: '😜', label: ''),
  (id: 'shock', emoji: '😱', label: ''),
  (id: 'cry', emoji: '😭', label: ''),
  (id: 'angry', emoji: '😡', label: ''),
];

Future<void> _showRoomEmojiSheet(
  BuildContext context,
  VoiceRoomsController c,
) {
  final p = TomiPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final pal = TomiPalette.of(context);
          final enlarged = MediaQuery.textScalerOf(context).scale(14) > 20;
          final cols = box.maxWidth < 330 || enlarged ? 3 : 6;
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 4, 12, 18),
            child: GridView.builder(
              key: const Key('room-emoji-grid'),
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: _seatEmojiItems.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: cols,
                crossAxisSpacing: 6,
                mainAxisSpacing: 10,
                mainAxisExtent: enlarged ? 78 : 68,
              ),
              itemBuilder: (ctx, i) {
                final item = _seatEmojiItems[i];
                return InkWell(
                  key: ValueKey('room-emoji-${item.id}'),
                  onTap: () {
                    Navigator.pop(sheet);
                    unawaited(
                      c.sendInteraction(item.id, fallbackBadge: item.emoji),
                    );
                  },
                  borderRadius: BorderRadius.circular(14),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        item.emoji,
                        style: const TextStyle(fontSize: 30, height: 1.05),
                      ),
                      if (item.label.isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          item.label,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 10,
                            color: pal.muted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    ),
  );
}

// ============================================================================
// 3. Entertainment & Room Tools Sheet (أدوات الترفيه وأدوات الغرفة) — Image 1
// ============================================================================

Future<void> _showRoomGridToolsSheet(
  BuildContext context,
  VoiceRoomsController c, {
  required VoidCallback onGifts,
  required VoidCallback onInfo,
  required void Function({bool requests}) onMembers,
  required VoidCallback onSupporters,
  required VoidCallback onSettings,
  required VoidCallback onLeave,
  required VoidCallback onPicture,
}) {
  final room = c.active;
  if (room == null) return Future.value();
  final p = TomiPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (sheet) => Builder(
      builder: (ctx) {
        final pal = TomiPalette.of(ctx);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Text(
                      'أدوات الترفيه',
                      style: TextStyle(
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        color: pal.text,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text('✨', style: TextStyle(fontSize: 16)),
                  ],
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 12,
                  alignment: WrapAlignment.spaceAround,
                  children: [
                    _entertainmentTile(
                      key: const Key('tool-red-packet'),
                      label: 'مغلف أحمر',
                      emoji: '🧧',
                      colors: const [Color(0xFF991B1B), Color(0xFF450A0A)],
                      border: const Color(0xFFF3D48B),
                      onTap: () {
                        Navigator.pop(sheet);
                        _showRedPacketSheet(context, c);
                      },
                    ),
                    _entertainmentTile(
                      key: const Key('tool-drawing'),
                      label: 'الرسم',
                      emoji: '🎨',
                      colors: const [Color(0xFF7C3AED), Color(0xFF312E81)],
                      border: const Color(0xFFC4B5FD),
                      onTap: () {
                        Navigator.pop(sheet);
                        _showDrawingBoardSheet(context, c);
                      },
                    ),
                    _entertainmentTile(
                      key: const Key('tool-big-winner'),
                      label: 'الفائز الكبير',
                      emoji: '🏆',
                      colors: const [Color(0xFFB45309), Color(0xFF451A03)],
                      border: const Color(0xFFFDE68A),
                      onTap: () {
                        Navigator.pop(sheet);
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => RoulettePage(
                              accounts: c.accounts,
                              roomId: room.id,
                            ),
                          ),
                        );
                      },
                    ),
                    _entertainmentTile(
                      key: const Key('tool-roulette'),
                      label: 'عجلة الروليت',
                      emoji: '🎡',
                      colors: const [Color(0xFF9A3412), Color(0xFF431407)],
                      border: const Color(0xFFFDBA74),
                      onTap: () {
                        Navigator.pop(sheet);
                        showLiveRoulette(context, c.accounts, room.id);
                      },
                    ),
                    _entertainmentTile(
                      key: const Key('tool-lucky-number'),
                      label: 'رقم الحظ',
                      emoji: '🍀',
                      colors: const [Color(0xFF15803D), Color(0xFF052E16)],
                      border: const Color(0xFF86EFAC),
                      onTap: () {
                        Navigator.pop(sheet);
                        unawaited(
                          c.sendInteraction(
                            'lucky_number',
                            fallbackBadge: '🍀 777',
                          ),
                        );
                      },
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  child: Divider(color: pal.divider),
                ),
                Text(
                  'أدوات الغرفة',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: pal.text,
                  ),
                ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 12,
                children: [
                  _roomGridTile(
                    key: const Key('tool-queue'),
                    icon: Icons.mic_rounded,
                    label: 'طابور',
                    highlight: true,
                    onTap: () {
                      Navigator.pop(sheet);
                      if (c.manage) {
                        onMembers(requests: true);
                      } else if (c.me?.seat == null) {
                        unawaited(
                          c.action(
                            c.me?.requestedAt == null
                                ? 'request-mic'
                                : 'cancel-request',
                          ),
                        );
                      } else {
                        onMembers(requests: false);
                      }
                    },
                  ),
                  _roomGridTile(
                    icon: Icons.people_outline_rounded,
                    label: 'الأعضاء',
                    onTap: () {
                      Navigator.pop(sheet);
                      onMembers(requests: false);
                    },
                  ),
                  if (!room.imagesDisabled)
                    _roomGridTile(
                      icon: Icons.add_photo_alternate_outlined,
                      label: 'إرسال صورة',
                      onTap: () {
                        Navigator.pop(sheet);
                        onPicture();
                      },
                    ),
                  _roomGridTile(
                    icon: Icons.info_outline_rounded,
                    label: 'معلومات الغرفة',
                    onTap: () {
                      Navigator.pop(sheet);
                      onInfo();
                    },
                  ),
                  _roomGridTile(
                    icon: Icons.emoji_events_outlined,
                    label: 'داعمو الغرفة',
                    onTap: () {
                      Navigator.pop(sheet);
                      onSupporters();
                    },
                  ),
                  if (room.advanced)
                    _roomGridTile(
                      icon: Icons.military_tech_rounded,
                      label: 'مستويات الغرفة',
                      onTap: () {
                        Navigator.pop(sheet);
                        showRoomLevelsRoadmapSheet(context, room);
                      },
                    ),
                  _roomGridTile(
                    icon: Icons.poll_outlined,
                    label: 'تصويت الغرفة',
                    onTap: () {
                      Navigator.pop(sheet);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => CommunityPage(
                            accounts: c.accounts,
                            kind: 'polls',
                            title: 'تصويت الغرفة',
                            roomId: room.id,
                            canCreate: c.isOwner,
                          ),
                        ),
                      );
                    },
                  ),
                  _roomGridTile(
                    icon: Icons.auto_awesome_outlined,
                    label: 'متجر الغرفة',
                    onTap: () {
                      Navigator.pop(sheet);
                      _showRoomShop(context, c);
                    },
                  ),
                  _roomGridTile(
                    icon: Icons.qr_code_2_rounded,
                    label: 'مشاركة الغرفة',
                    onTap: () {
                      Navigator.pop(sheet);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => ShareCodePage(
                            url: 'tomi://room/${room.id}',
                            title: 'مشاركة الغرفة',
                          ),
                        ),
                      );
                    },
                  ),
                  if (c.isOwner)
                    _roomGridTile(
                      icon: Icons.person_add_alt_1_rounded,
                      label: 'دعوة صديق',
                      onTap: () {
                        Navigator.pop(sheet);
                        Navigator.push(
                          context,
                          MaterialPageRoute<void>(
                            builder: (_) => SendInvitationPage(
                              accounts: c.accounts,
                              kind: 'room',
                              targetId: room.id,
                            ),
                          ),
                        );
                      },
                    ),
                  if (c.canEditRoomBasic)
                    _roomGridTile(
                      icon: Icons.settings_outlined,
                      label: 'إعدادات الغرفة',
                      onTap: () {
                        Navigator.pop(sheet);
                        onSettings();
                      },
                    ),
                  _roomGridTile(
                    icon: Icons.logout_rounded,
                    label: 'خروج',
                    color: _roomPink,
                    onTap: () {
                      Navigator.pop(sheet);
                      onLeave();
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      );
      },
    ),
  );
}

Widget _entertainmentTile({
  Key? key,
  required String label,
  required String emoji,
  required List<Color> colors,
  required Color border,
  required VoidCallback onTap,
}) => Builder(
  builder: (context) {
    final p = TomiPalette.of(context);
    return SizedBox(
      width: 66,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: colors,
                ),
                border: Border.all(
                  color: border.withValues(alpha: .7),
                  width: 1.2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: border.withValues(alpha: .22),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Center(
                child: Text(emoji, style: const TextStyle(fontSize: 27)),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: p.text,
              ),
            ),
          ],
        ),
      ),
    );
  },
);

Widget _roomGridTile({
  Key? key,
  required IconData icon,
  required String label,
  required VoidCallback onTap,
  bool highlight = false,
  Color? color,
}) => Builder(
  builder: (context) {
    final p = TomiPalette.of(context);
    return SizedBox(
      width: 66,
      child: InkWell(
        key: key,
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: highlight
                    ? p.accent.withValues(alpha: .16)
                    : p.raised,
                border: Border.all(
                  color: highlight ? p.accent.withValues(alpha: .75) : p.border,
                  width: highlight ? 1.3 : 1,
                ),
              ),
              child: Icon(
                icon,
                size: 22,
                color: color ?? (highlight ? p.accent : p.text),
              ),
            ),
            const SizedBox(height: 5),
            Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w600,
                color: color ?? p.muted,
              ),
            ),
          ],
        ),
      ),
    );
  },
);

// ============================================================================
// 4. Red Packet & Quick Drawing Helpers
// ============================================================================

Future<void> _showRedPacketSheet(
  BuildContext context,
  VoiceRoomsController c,
) {
  int amount = 100;
  int slots = 5;
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: const Color(0xFF2A0C12),
    builder: (sheet) => StatefulBuilder(
      builder: (ctx, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '🧧 مغلف أحمر للغرفة',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFDE68A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'وزّع عملات تجريبية عشوائيًا على أعضاء الغرفة!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12, color: Color(0xFFFECACA)),
              ),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  for (final v in [50, 100, 300, 500])
                    ChoiceChip(
                      label: Text('$v كوينز'),
                      selected: amount == v,
                      onSelected: (_) => setState(() => amount = v),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Text(
                    'عدد الأعضاء: ',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
                  ),
                  IconButton(
                    onPressed: slots > 2 ? () => setState(() => slots--) : null,
                    icon: const Icon(Icons.remove_circle_outline, color: Colors.white),
                  ),
                  Text(
                    '$slots',
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFFDE68A),
                    ),
                  ),
                  IconButton(
                    onPressed: slots < 10 ? () => setState(() => slots++) : null,
                    icon: const Icon(Icons.add_circle_outline, color: Colors.white),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFFF3C969),
                  foregroundColor: const Color(0xFF2B1C04),
                ),
                onPressed: c.busy
                    ? null
                    : () async {
                        final ok = await c.sendRedPacket(amount, slots);
                        if (sheet.mounted) Navigator.pop(sheet);
                        if (!ok && context.mounted && c.error != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text(c.error!)),
                          );
                        }
                      },
                child: Text('إرسال مغلف ($amount كوينز)'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> _showDrawingBoardSheet(
  BuildContext context,
  VoiceRoomsController c,
) {
  final p = TomiPalette.of(context);
  final strokes = <({Color color, List<Offset> points})>[];
  Color activeColor = const Color(0xFFD9A74A);
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: p.surface,
    builder: (sheet) => StatefulBuilder(
      builder: (ctx, setState) {
        final pal = TomiPalette.of(ctx);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 2, 16, 18),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  '🎨 لوحة الرسم السريع',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    color: pal.text,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  height: 220,
                  decoration: BoxDecoration(
                    color: pal.background,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: pal.accent.withValues(alpha: .48),
                    ),
                  ),
                  child: GestureDetector(
                    onPanStart: (d) => setState(
                      () => strokes.add(
                        (color: activeColor, points: [d.localPosition]),
                      ),
                    ),
                    onPanUpdate: (d) => setState(() {
                      if (strokes.isNotEmpty) {
                        strokes.last.points.add(d.localPosition);
                      }
                    }),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: CustomPaint(
                        painter: _QuickSketchPainter(strokes),
                        size: Size.infinite,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        for (final col in [
                          const Color(0xFFD9A74A),
                          const Color(0xFF0D9488),
                          const Color(0xFFFB7185),
                          pal.text,
                        ])
                          InkWell(
                            onTap: () => setState(() => activeColor = col),
                            customBorder: const CircleBorder(),
                            child: Container(
                              margin: const EdgeInsets.only(left: 8),
                              width: 26,
                              height: 26,
                              decoration: BoxDecoration(
                                color: col,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: activeColor == col
                                      ? pal.accent
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                            ),
                          ),
                      ],
                    ),
                    TextButton.icon(
                      onPressed: () => setState(() => strokes.clear()),
                      icon: const Icon(Icons.delete_outline, size: 18),
                      label: const Text('مسح'),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFFF3C969),
                    foregroundColor: const Color(0xFF2B1C04),
                  ),
                  onPressed: () {
                    Navigator.pop(sheet);
                    unawaited(
                      c.sendMessage('شارك رسمة إبداعية داخل الغرفة 🎨'),
                    );
                  },
                  child: const Text('مشاركة في شات الغرفة'),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _QuickSketchPainter extends CustomPainter {
  const _QuickSketchPainter(this.strokes);
  final List<({Color color, List<Offset> points})> strokes;
  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      final p = Paint()
        ..color = s.color
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..style = PaintingStyle.stroke;
      for (var i = 0; i < s.points.length - 1; i++) {
        canvas.drawLine(s.points[i], s.points[i + 1], p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _QuickSketchPainter old) => true;
}
