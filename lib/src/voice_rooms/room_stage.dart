part of 'room_screens.dart';

const _roomGold = TomiColors.gold,
    _roomPink = TomiColors.pink,
    _roomCyan = TomiColors.accent;

List<Color> _roomSkyFor(BuildContext context, VoiceRoom r) {
  final p = TomiPalette.of(context);
  if (p.isDark) return roomBackgroundSpec(r.background).colors;
  return switch (r.background) {
    'ocean' => const [Color(0xFFC5E1FA), Color(0xFFE0F0FE), Color(0xFFF4F9FF)],
    'dusk' => const [Color(0xFFE3C8FA), Color(0xFFF1D9EC), Color(0xFFFAF3FF)],
    'forest' => const [Color(0xFFBEEBD8), Color(0xFFD9F5E8), Color(0xFFF2FBF7)],
    'midnight' => const [Color(0xFFCAD5F7), Color(0xFFE0E7FA), Color(0xFFF3F6FF)],
    'company_aurora' => const [
      Color(0xFFB3ECEE),
      Color(0xFFD2F5F1),
      Color(0xFFECF4FF),
    ],
    'company_diamond' => const [
      Color(0xFFC0D9FD),
      Color(0xFFD8E6FE),
      Color(0xFFEDE6FF),
    ],
    'company_royal' => const [
      Color(0xFFF9E1A8),
      Color(0xFFF4D38B),
      Color(0xFFFFF7E3),
    ],
    'company_phoenix' => const [
      Color(0xFFFBCAB6),
      Color(0xFFF9DEC9),
      Color(0xFFFFF2E8),
    ],
    'custom' => const [Color(0xFFEDE0F8), Color(0xFFF7ECF8), Color(0xFFFFFBF2)],
    _ => const [Color(0xFFC5E1FA), Color(0xFFE0F0FE), Color(0xFFF4F9FF)],
  };
}

class VoiceRoomPage extends StatefulWidget {
  const VoiceRoomPage({super.key, required this.controller});
  final VoiceRoomsController controller;
  @override
  State<VoiceRoomPage> createState() => _VoiceRoomPageState();
}

class _VoiceRoomPageState extends State<VoiceRoomPage>
    with WidgetsBindingObserver {
  VoiceRoomsController get c => widget.controller;
  final message = TextEditingController(), chat = ScrollController();
  bool leaving = false, sendingImage = false;
  late final effects = RoomEffectsController(
    (c.active?.events ?? [])
        .where(
          (e) =>
              e.effect?['kind'] != 'entrance' ||
              e.actor.id != c.accounts.user?.id,
        )
        .toList(),
  );
  @override
  void initState() {
    super.initState();
    message.text = c.pendingMessage?['text'] as String? ?? c.roomDraft;
    if (c.minimized)
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) c.expand();
      });
    c.addListener(changed);
    effects.addListener(effectChanged);
    effects.ingest(
      (c.active?.events ?? [])
          .where(
            (e) =>
                e.effect?['kind'] == 'entrance' &&
                e.actor.id == c.accounts.user?.id,
          )
          .toList(),
    );
    WidgetsBinding.instance.addObserver(this);
  }

  void effectChanged() {
    if (mounted) setState(() {});
  }

  void changed() {
    effects.ingest(c.active?.events ?? []);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    effects.visibility(state == AppLifecycleState.resumed);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    c.removeListener(changed);
    effects.removeListener(effectChanged);
    effects.dispose();
    message.dispose();
    chat.dispose();
    super.dispose();
  }

  void minimize() {
    c.minimize();
    Navigator.pop(context);
  }

  Future<void> leave() async {
    if (leaving) return;
    setState(() => leaving = true);
    await c.leave();
    if (mounted) Navigator.pop(context);
  }

  Future<void> gifts([String? recipient]) =>
      _showRoomGifts(context, c, recipient);
  Future<void> info() => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: TomiPalette.of(context).surface,
    showDragHandle: true,
    builder: (_) => _RoomInfo(c: c),
  );
  Future<void> supporters(VoiceRoom r) =>
      showRoomSupportersSheet(context, c.accounts, r);
  Future<void> members({bool requests = false}) => showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: TomiPalette.of(context).surface,
    builder: (_) => _RoomMembers(c: c, requests: requests),
  );
  Future<void> settings() async {
    if (!c.canEditRoomBasic) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute(builder: (_) => RoomSettingsPage(controller: c)),
    );
  }

  Future<void> tools() {
    FocusScope.of(context).unfocus();
    final room = c.active;
    if (room == null) return Future.value();
    return _showRoomGridToolsSheet(
      context,
      c,
      onGifts: () => gifts(),
      onInfo: info,
      onMembers: ({bool requests = false}) => members(requests: requests),
      onSupporters: () => supporters(room),
      onSettings: settings,
      onLeave: leave,
      onPicture: picture,
    );
  }

  Future<void> seatAction(VoiceRoom r, int index) async {
    final m = r.seated(index);
    if (m != null) {
      if (m.user.id == c.accounts.user?.id) {
        final choice = await _roomChoice(context, 'مقعدك', [
          c.microphoneOn ? 'كتم المايك' : 'فتح المايك',
          'دعم نفسي',
          if (c.manage && index != -1 && r.seatMuted(index)) 'إلغاء كتم المقعد',
          if (index != -1) 'النزول من المقعد',
        ]);
        if (choice == 'دعم نفسي') {
          await gifts(m.user.id);
          return;
        }
        if (choice == null) return;
        if (choice == 'إلغاء كتم المقعد') {
          await c.action(
            'seat-control',
            body: {'seat': index, 'operation': 'allow'},
          );
        } else if (choice == 'النزول من المقعد') {
          await c.action('leave-seat');
        } else {
          await microphone();
        }
        return;
      }
      await _memberActions(context, c, m, onGift: () => gifts(m.user.id));
      return;
    }
    if (index == -1) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('هذا مكان المالك؛ يبقى محجوزًا حتى وهو خارج الغرفة.'),
        ),
      );
      return;
    }
    final actions = <String>[
      if (c.manage) r.seatLocked(index) ? 'فتح المايك' : 'قفل المايك',
      if (c.manage) r.seatMuted(index) ? 'إلغاء كتم المقعد' : 'كتم الصوت',
      if (c.manage) 'الدعوة',
      if (c.manage && !c.isOwner && !r.seatLocked(index))
        'الانتقال إلى مقعد المايك هذا',
      if (!c.manage && !r.seatLocked(index) && c.me?.seat == null) 'طلب المايك',
    ];
    if (actions.isEmpty) return;
    final choice = await _roomChoice(
      context,
      index == -2 ? 'مقعد جنب المالك' : 'مقعد ${index + 1}',
      actions,
    );
    if (choice == null || !mounted) return;
    if (choice == 'طلب المايك') {
      await c.action('request-mic');
      return;
    }
    if (choice == 'الانتقال إلى مقعد المايك هذا') {
      await c.action('take-seat', body: {'seat': index});
      return;
    }
    if (choice == 'الدعوة') {
      final listeners =
          c.active?.members.where((m) => m.seat == null).toList() ?? [];
      if (listeners.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('ماكو مستمع متاح للدعوة.')),
        );
        return;
      }
      final target = await showModalBottomSheet<VoiceMember>(
        context: context,
        showDragHandle: true,
        backgroundColor: TomiPalette.of(context).surface,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const ListTile(title: Text('دعوة إلى المايك — ينتظر قبول العضو')),
              for (final member in listeners)
                ListTile(
                  leading: MediaQuery.withNoTextScaling(
                    child: AccountAvatar(member.user, size: 38),
                  ),
                  title: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(member.user.displayName),
                      CharismaBadge(member.user.identity),
                    ],
                  ),
                  onTap: () => Navigator.pop(sheet, member),
                ),
            ],
          ),
        ),
      );
      if (target != null)
        await c.action(
          'invite',
          body: {'seat': index, 'targetId': target.user.id},
        );
      return;
    }
    final op = switch (choice) {
      'فتح المايك' => 'unlock',
      'قفل المايك' => 'lock',
      'كتم الصوت' => 'mute',
      _ => 'allow',
    };
    await c.action('seat-control', body: {'seat': index, 'operation': op});
  }

  Future<void> microphone() async {
    if (c.me?.seat == null) {
      await c.action(
        c.me?.requestedAt == null ? 'request-mic' : 'cancel-request',
      );
      return;
    }
    if (c.isOwner && c.me?.micAllowed != true) await c.action('take-seat');
    await c.toggleMicrophone();
  }

  Future<void> send() async {
    if (c.busy) return;
    final text = message.text.trim();
    if (text.isEmpty && c.pendingMessage == null) return;
    if (await c.sendMessage(text) && mounted) message.clear();
  }

  Future<void> picture() async {
    if (sendingImage || c.busy) return;
    setState(() => sendingImage = true);
    try {
      final f = await c.mediaPicker(
        () => ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 1600,
          imageQuality: 88,
        ),
      );
      if (f == null || c.active == null) return;
      final image = await readPickedImage(f);
      await c.sendMessage(message.text.trim(), image: image);
      if (mounted && c.pendingMessage == null) message.clear();
    } on AccountFailure catch (e) {
      c.error = e.message;
      c.notify();
    } catch (_) {
      c.error = 'تعذّر اختيار الصورة.';
      c.notify();
    } finally {
      if (mounted) setState(() => sendingImage = false);
    }
  }

  Widget seat(
    VoiceRoom r,
    int index, {
    bool special = false,
    _SeatTier? tierOverride,
    double? avatarSize,
  }) {
    final p = TomiPalette.of(context);
    final m = r.seated(index),
        owner = index == -1,
        person = m?.user ?? (owner ? r.owner : null),
        active = m != null && c.audio?.speakers.contains(m.identity) == true,
        locked = owner && m == null || r.seatLocked(index),
        muted = r.seatMuted(index) || m != null && !m.micAllowed;
    final tier =
        tierOverride ??
        (special
            ? _SeatTier.royal
            : index < 8
            ? _SeatTier.vipGold
            : _SeatTier.silverGold);
    final activeReaction = person == null ? null : c.activeReactionFor(person.id);
    final frameSize =
        avatarSize ??
        switch (tier) {
          _SeatTier.royal => 72.0,
          _SeatTier.vipGold => 56.0,
          _SeatTier.silverGold => 42.0,
        };
    final innerDiameter = switch (tier) {
      _SeatTier.royal => frameSize * 0.84,
      _SeatTier.vipGold => frameSize * 0.85,
      _SeatTier.silverGold => frameSize * 0.84,
    };
    final compact = tier == _SeatTier.silverGold && frameSize <= 48;
    final roleColor = m?.role == 'deputy'
        ? TomiColors.violet
        : m?.role == 'moderator'
        ? _roomCyan
        : null;
    final micIconColor = p.isDark
        ? switch (tier) {
            _SeatTier.royal => const Color(0xFFF6D98E),
            _SeatTier.vipGold => const Color(0xFFD5B36A),
            _SeatTier.silverGold => const Color(0xFFC5A866),
          }
        : switch (tier) {
            _SeatTier.royal => const Color(0xFFB58425),
            _SeatTier.vipGold => const Color(0xFF9F7420),
            _SeatTier.silverGold => const Color(0xFF8C6620),
          };
    final emptyLabel = special
        ? (owner ? 'المضيف 1' : 'المضيف 2')
        : (index < 8 ? '${index + 1}' : 'ميك ${index + 1}');
    return Semantics(
      label: owner
          ? 'مقعد المالك المحجوز'
          : 'مقعد ${index == -2 ? 'جنب المالك' : index + 1}',
      child: InkWell(
        key: Key('room-seat-$index'),
        onTap: c.busy ? null : () => seatAction(r, index),
        borderRadius: BorderRadius.circular(frameSize / 2),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: compact ? 1 : 2,
            horizontal: compact ? 1 : 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: frameSize + (compact ? 10 : 14),
                height: frameSize + (special ? 13 : (compact ? 2 : 4)),
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  clipBehavior: Clip.none,
                  children: [
                    if (active)
                      Positioned.fill(
                        child: IgnorePointer(
                          child: _SpeakingMicBubbles(
                            key: Key('seat-speaking-bubbles-$index'),
                            tier: tier,
                          ),
                        ),
                      ),
                    if (special)
                      Positioned(
                        top: -2,
                        child: CustomPaint(
                          size: const Size(24, 15),
                          painter: _RoyalCrownPainter(),
                        ),
                      ),
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: frameSize,
                      height: frameSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          if (active)
                            BoxShadow(
                              color: const Color(0xFFF5C96B).withValues(
                                alpha: p.isDark ? .55 : .42,
                              ),
                              blurRadius: 16,
                              spreadRadius: 1.5,
                            )
                          else if (tier == _SeatTier.royal)
                            BoxShadow(
                              color: const Color(0xFFE5B35C).withValues(
                                alpha: p.isDark ? .42 : .32,
                              ),
                              blurRadius: 16,
                              spreadRadius: 1,
                            )
                          else if (person != null && tier == _SeatTier.vipGold)
                            BoxShadow(
                              color: (p.isDark
                                      ? const Color(0xFFE5B35C)
                                      : const Color(0xFFB58425))
                                  .withValues(alpha: .18),
                              blurRadius: 8,
                            ),
                        ],
                      ),
                      child: CustomPaint(
                        painter: _RoyalSeatFramePainter(
                          tier: tier,
                          speaking: active,
                          occupied: person != null,
                          isDark: p.isDark,
                          roleColor: roleColor,
                        ),
                        child: Center(
                          child: person == null
                              ? Icon(
                                  locked
                                      ? Icons.lock_outline_rounded
                                      : Icons.mic_rounded,
                                  color: locked
                                      ? _roomPink.withValues(alpha: .88)
                                      : micIconColor,
                                  size: switch (tier) {
                                    _SeatTier.royal => frameSize * 0.36,
                                    _SeatTier.vipGold => frameSize * 0.42,
                                    _SeatTier.silverGold => frameSize * 0.44,
                                  },
                                )
                              : Opacity(
                                  opacity: m == null ? 0.56 : 1,
                                  child: ClipOval(
                                    child: MediaQuery.withNoTextScaling(
                                      child: AccountAvatar(
                                        person,
                                        size: innerDiameter,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                      ),
                    ),
                    if (activeReaction != null)
                      Positioned(
                        top: special ? -8 : -8,
                        right: -4,
                        child: _SeatReactionBubble(badge: activeReaction),
                      ),
                    if (!owner && roleColor != null)
                      Positioned(
                        top: special ? 10 : 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2.2),
                          decoration: BoxDecoration(
                            color: p.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: roleColor, width: 1),
                          ),
                          child: Icon(
                            m!.role == 'deputy'
                                ? Icons.star_rounded
                                : Icons.shield_rounded,
                            size: 9.5,
                            color: roleColor,
                          ),
                        ),
                      ),
                    if (locked || muted)
                      Positioned(
                        top: special ? 10 : 0,
                        left: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: p.surface,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _roomPink.withValues(alpha: .75),
                              width: .9,
                            ),
                          ),
                          child: Icon(
                            locked ? Icons.lock : Icons.mic_off,
                            color: _roomPink,
                            size: compact ? 10 : 12,
                          ),
                        ),
                      ),
                    if (m != null)
                      Positioned(
                        bottom: 0,
                        left: 2,
                        child: Container(
                          padding: const EdgeInsets.all(2.2),
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? const Color(0xff08182e)
                                : p.surface,
                            shape: BoxShape.circle,
                            border: p.isDark
                                ? null
                                : Border.all(
                                    color: p.border.withValues(alpha: .8),
                                  ),
                          ),
                          child: Icon(
                            c.audio?.openMics.contains(m.identity) == true
                                ? Icons.mic
                                : Icons.mic_off,
                            size: compact ? 9 : 11,
                            color: m.micAllowed ? p.accent : _roomPink,
                          ),
                        ),
                      ),
                    if (owner && m == null)
                      const Positioned(
                        bottom: 0,
                        left: 2,
                        child: Icon(Icons.lock, size: 12, color: _roomGold),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 3),
              if (person != null)
                ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: frameSize + (special ? 24 : 16),
                  ),
                  child: Text(
                    person.displayName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: special ? 11 : (compact ? 9 : 10.5),
                      fontWeight: FontWeight.w800,
                      color: special
                          ? (p.isDark ? const Color(0xFFF3D48B) : p.accent)
                          : p.text,
                      height: 1.15,
                    ),
                  ),
                )
              else
                Text(
                  emptyLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: special ? 11 : (compact ? 8.5 : 10),
                    fontWeight: FontWeight.w700,
                    color: special
                        ? (p.isDark ? const Color(0xFFF3D48B) : p.accent)
                        : p.muted,
                  ),
                ),
              if (locked || muted)
                Text(
                  locked ? 'مغلق' : 'مكتوم',
                  style: const TextStyle(fontSize: 8.5, color: _roomPink),
                ),
              if (special && person != null)
                Text(
                  owner
                      ? (r.advanced ? 'المالك • محجوز دائمًا' : 'المضيف 1')
                      : 'المضيف 2',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: owner && r.advanced ? 8.5 : 9.5,
                    color: p.isDark
                        ? const Color(0xFFF3D48B).withValues(alpha: .9)
                        : p.accent,
                    fontWeight: FontWeight.w700,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

  /// Builds a split 2 + aisle + 2 row of upper VIP gold seats matching the
  /// reference royal layout.
  Widget _vipSplitRow(
    VoiceRoom r,
    List<int> indices, {
    required double seatSize,
    required bool compact,
    bool dense = false,
  }) {
    final left = indices.take(2).toList();
    final right = indices.skip(2).take(2).toList();
    return Padding(
      padding: EdgeInsets.only(top: dense ? 3 : 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var i = 0; i < left.length; i++) ...[
            if (i > 0) SizedBox(width: compact ? 8 : 12),
            Flexible(
              child: seat(
                r,
                left[i],
                tierOverride: _SeatTier.vipGold,
                avatarSize: seatSize,
              ),
            ),
          ],
          if (right.isNotEmpty) SizedBox(width: compact ? 18 : 34),
          for (var i = 0; i < right.length; i++) ...[
            if (i > 0) SizedBox(width: compact ? 8 : 12),
            Flexible(
              child: seat(
                r,
                right[i],
                tierOverride: _SeatTier.vipGold,
                avatarSize: seatSize,
              ),
            ),
          ],
        ],
      ),
    );
  }

  /// Builds a lower compact seat row grouped into pairs (2 + 2 + 2 for 6 seats,
  /// 2 + 2 for 4 seats, or 2 centered seats).
  Widget _lowerClusteredRow(
    VoiceRoom r,
    List<int> indices, {
    required double seatSize,
    required bool compact,
    bool dense = false,
  }) {
    if (indices.length == 2) {
      return Padding(
        padding: EdgeInsets.only(top: dense ? 3 : 6),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Flexible(
              child: seat(
                r,
                indices[0],
                tierOverride: _SeatTier.silverGold,
                avatarSize: seatSize,
              ),
            ),
            SizedBox(width: compact ? 14 : 24),
            Flexible(
              child: seat(
                r,
                indices[1],
                tierOverride: _SeatTier.silverGold,
                avatarSize: seatSize,
              ),
            ),
          ],
        ),
      );
    }
    final pairs = <List<int>>[];
    for (var i = 0; i < indices.length; i += 2) {
      pairs.add(indices.sublist(i, math.min(i + 2, indices.length)));
    }
    return Padding(
      padding: EdgeInsets.only(top: dense ? 3 : 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var pIdx = 0; pIdx < pairs.length; pIdx++) ...[
            if (pIdx > 0)
              SizedBox(
                width: pairs.length == 2
                    ? (compact ? 24 : 44)
                    : (compact ? 10 : 18),
              ),
            for (var j = 0; j < pairs[pIdx].length; j++) ...[
              if (j > 0) SizedBox(width: compact ? 4 : 7),
              Flexible(
                child: seat(
                  r,
                  pairs[pIdx][j],
                  tierOverride: _SeatTier.silverGold,
                  avatarSize: seatSize,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget stage(VoiceRoom r, {double? maxGridHeight}) {
    final p = TomiPalette.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          LayoutBuilder(
            builder: (context, box) {
              final enlarged = MediaQuery.textScalerOf(context).scale(14) > 20;
              final compact = box.maxWidth < 340;
              final count = r.seatCount;
              final dense = !enlarged && count > 12;
              final royalSize = enlarged
                  ? 60.0
                  : dense
                  ? (compact ? 48.0 : 54.0)
                  : (compact ? 62.0 : 68.0);
              final vipSize = enlarged
                  ? 48.0
                  : dense
                  ? (compact ? 38.0 : 43.0)
                  : (compact ? 48.0 : 54.0);
              final lowerSize = enlarged
                  ? 38.0
                  : dense
                  ? (compact ? 28.0 : 32.0)
                  : (compact ? 34.0 : 38.0);
              final upperCount = math.min(count, 8);
              final lowerCount = math.max(0, count - 8);

              final lowerRows = <List<int>>[];
              var cursor = 8;
              while (cursor < count) {
                final remaining = count - cursor;
                final take = enlarged
                    ? math.min(2, remaining)
                    : remaining >= 6
                    ? 6
                    : remaining;
                lowerRows.add([for (var i = 0; i < take; i++) cursor + i]);
                cursor += take;
              }

              final upperRows = <List<int>>[];
              for (
                var start = 0;
                start < upperCount;
                start += enlarged ? 2 : 4
              ) {
                final end = math.min(start + (enlarged ? 2 : 4), upperCount);
                upperRows.add([for (var i = start; i < end; i++) i]);
              }

              final stageContent = Stack(
                alignment: Alignment.topCenter,
                children: [
                  Container(
                    margin: EdgeInsets.only(top: royalSize * (dense ? 0.44 : 0.5)),
                    padding: EdgeInsets.fromLTRB(
                      compact ? 5 : 8,
                      royalSize * (dense ? 0.58 : 0.6) + (dense ? 18 : 16),
                      compact ? 5 : 8,
                      dense ? 7 : 10,
                    ),
                    decoration: BoxDecoration(
                      color: p.isDark
                          ? const Color(0xFF101521).withValues(alpha: .54)
                          : p.surface.withValues(alpha: .66),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: p.isDark
                            ? Colors.white.withValues(alpha: .18)
                            : p.accent.withValues(alpha: .40),
                        width: 1,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: p.isDark ? .28 : .08,
                          ),
                          blurRadius: 14,
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        for (final rowIndices in upperRows)
                          _vipSplitRow(
                            r,
                            rowIndices,
                            seatSize: vipSize,
                            compact: compact,
                            dense: dense,
                          ),
                        if (lowerCount > 0) SizedBox(height: dense ? 2 : 5),
                        for (final rowIndices in lowerRows)
                          _lowerClusteredRow(
                            r,
                            rowIndices,
                            seatSize: lowerSize,
                            compact: compact,
                            dense: dense,
                          ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.only(top: 0),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Flexible(
                          child: ConstrainedBox(
                            constraints: BoxConstraints(
                              maxWidth: r.companionEnabled ? 128 : 164,
                            ),
                            child: seat(
                              r,
                              -1,
                              special: true,
                              tierOverride: _SeatTier.royal,
                              avatarSize: royalSize,
                            ),
                          ),
                        ),
                        if (r.companionEnabled) ...[
                          SizedBox(width: compact ? 14 : 26),
                          Flexible(
                            child: ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 128),
                              child: seat(
                                r,
                                -2,
                                special: true,
                                tierOverride: _SeatTier.royal,
                                avatarSize: royalSize,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              );

              if (maxGridHeight != null) {
                return ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: maxGridHeight),
                  child: SingleChildScrollView(child: stageContent),
                );
              }
              return stageContent;
            },
          ),
          if (r.announcement.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 5),
              child: InkWell(
                onTap: info,
                borderRadius: BorderRadius.circular(13),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: p.isDark
                          ? [
                              const Color(0xFF1A1E2A).withValues(alpha: .86),
                              const Color(0xFF111520).withValues(alpha: .90),
                            ]
                          : [
                              p.heroStart.withValues(alpha: .88),
                              p.surface.withValues(alpha: .90),
                            ],
                    ),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: p.accent.withValues(alpha: .52),
                      width: 1,
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.campaign_rounded,
                        size: 16,
                        color: p.accentSoft,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text.rich(
                          TextSpan(
                            children: [
                              TextSpan(
                                text: 'إشعار عام: ',
                                style: TextStyle(
                                  color: p.accentSoft,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              TextSpan(text: r.announcement),
                            ],
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 11, color: p.text),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.chevron_left_rounded,
                        size: 16,
                        color: p.accentSoft,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          const SizedBox(height: 4),
        ],
      ),
    );
  }

  Widget header(VoiceRoom r) {
    final p = TomiPalette.of(context);
    final pendingRequests = r.members.where((m) => m.requestedAt != null).length;
    return LayoutBuilder(
      builder: (context, box) {
        final compactHeader =
            box.maxWidth < 360 || MediaQuery.textScalerOf(context).scale(14) > 20;
        final followBusy = c.preferenceBusy.contains(r.id);
        return Padding(
          padding: const EdgeInsets.fromLTRB(8, 6, 8, 4),
          child: Column(
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  IconButton(
                    key: const Key('leave-voice-room'),
                    tooltip: 'تصغير الغرفة',
                    visualDensity: VisualDensity.compact,
                    onPressed: minimize,
                    icon: Icon(
                      Icons.chevron_right_rounded,
                      textDirection: TextDirection.ltr,
                      size: 24,
                      color: p.text,
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: info,
                      borderRadius: BorderRadius.circular(16),
                      child: Row(
                        children: [
                          _RoomPicture(r: r, size: compactHeader ? 40 : 46),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: Text(
                                        r.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: p.text,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    Tooltip(
                                      message: r.following
                                          ? 'إلغاء متابعة الغرفة'
                                          : 'متابعة الغرفة',
                                      child: InkWell(
                                        key: const Key('room-follow-heart'),
                                        onTap: followBusy
                                            ? null
                                            : () => c.setPreference(
                                                r,
                                                following: !r.following,
                                              ),
                                        customBorder: const CircleBorder(),
                                        child: AnimatedContainer(
                                          duration: const Duration(
                                            milliseconds: 200,
                                          ),
                                          width: 26,
                                          height: 26,
                                          decoration: BoxDecoration(
                                            shape: BoxShape.circle,
                                            color: r.following
                                                ? const Color(0xFF4C1D95)
                                                : (p.isDark
                                                      ? const Color(0xFF23183A)
                                                      : const Color(0xFFF3E8FF)),
                                            border: Border.all(
                                              color: const Color(0xFFA855F7)
                                                  .withValues(
                                                    alpha: r.following
                                                        ? .95
                                                        : .72,
                                                  ),
                                              width: 1.3,
                                            ),
                                            boxShadow: [
                                              BoxShadow(
                                                color: const Color(0xFFA855F7)
                                                    .withValues(
                                                      alpha: r.following
                                                          ? .55
                                                          : .28,
                                                    ),
                                                blurRadius: 10,
                                                spreadRadius: .5,
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            Icons.favorite_rounded,
                                            size: 15,
                                            color: r.following
                                                ? const Color(0xFFE9D5FF)
                                                : const Color(0xFF9333EA),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  'ID: ${r.publicId ?? r.id.substring(0, 6)}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10,
                                    color: p.muted,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Wrap(
                                  spacing: 5,
                                  runSpacing: 3,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    if (r.advanced)
                                      RoomLevelBadge(
                                        r.level ?? 1,
                                        compact: true,
                                        arabicTitle: true,
                                        onTap: () => showRoomLevelsRoadmapSheet(
                                          context,
                                          r,
                                        ),
                                      )
                                    else
                                      const _RoomTierBadge(false),
                                    InkWell(
                                      onTap: () => members(),
                                      borderRadius: BorderRadius.circular(10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 6,
                                          vertical: 2.5,
                                        ),
                                        decoration: BoxDecoration(
                                          color: p.surface.withValues(
                                            alpha: p.isDark ? .82 : .95,
                                          ),
                                          borderRadius: BorderRadius.circular(
                                            10,
                                          ),
                                          border: Border.all(
                                            color: p.border,
                                            width: .8,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.people_alt_rounded,
                                              size: 11,
                                              color: p.muted,
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              formatCompactCount(r.memberCount),
                                              style: TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: p.text,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (!compactHeader) ...[
                    const SizedBox(width: 6),
                    RoomSupporterOrbs(
                      supporters: r.topSupporters,
                      onTap: () => supporters(r),
                    ),
                  ],
                ],
              ),
              if (compactHeader ||
                  c.reconnecting ||
                  (c.manage && pendingRequests > 0))
                Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      if (compactHeader)
                        RoomSupporterOrbs(
                          supporters: r.topSupporters,
                          onTap: () => supporters(r),
                        ),
                      if (c.reconnecting)
                        Text(
                          'جارٍ استعادة الاتصال…',
                          style: TextStyle(fontSize: 10, color: p.accent),
                        ),
                      if (c.manage && pendingRequests > 0)
                        InkWell(
                          onTap: () => members(requests: true),
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: _roomPink.withValues(alpha: .22),
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(
                                color: _roomPink.withValues(alpha: .5),
                              ),
                            ),
                            child: Text(
                              'طلبات $pendingRequests',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: _roomPink,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget chatEvent(RoomEvent e) {
    final p = TomiPalette.of(context);
    final gifted = e.kind == 'gift';
    final isSys = e.kind == 'system';
    final isPacket = e.isRedPacket;
    final packet = c.active?.activeRedPacket;
    if (isPacket) {
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF5A161F), Color(0xFF331018)],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFF3D48B).withValues(alpha: .65),
          ),
        ),
        child: Row(
          children: [
            const Text('🧧', style: TextStyle(fontSize: 22)),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${e.actor.displayName}: ${e.displayBody}',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFFFFFBEB),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            if (packet != null && packet['claimedByMe'] != true)
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFF3D48B),
                  foregroundColor: const Color(0xFF2B1C06),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: c.busy
                    ? null
                    : () async {
                        final won = await c.claimRedPacket(
                          packet['id'] as String,
                        );
                        if (won != null && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'مبروك! حصلت على $won كوينز من المغلف الأحمر 🧧',
                              ),
                            ),
                          );
                        }
                      },
                child: const Text(
                  'افتح',
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900),
                ),
              ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2.5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (isSys)
                        TextSpan(
                          text: 'نظام: ',
                          style: TextStyle(
                            color: p.accentSoft,
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else
                        TextSpan(
                          text: '${e.actor.displayName}: ',
                          style: TextStyle(
                            color: gifted
                                ? (p.isDark
                                      ? const Color(0xFFF9A8D4)
                                      : const Color(0xFFBE185D))
                                : p.text,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      TextSpan(
                        text: gifted
                            ? 'أرسل ${e.text} ×${e.gift!['quantity']} إلى ${e.recipient?.displayName ?? 'عضو'}'
                            : e.isReaction
                            ? '${e.reactionBadge} ${e.displayBody}'
                            : e.text,
                        style: TextStyle(
                          color: isSys
                              ? p.accent
                              : gifted
                              ? (p.isDark
                                    ? const Color(0xFFFDE68A)
                                    : const Color(0xFF9A6B16))
                              : e.isReaction
                              ? (p.isDark
                                    ? const Color(0xFFE9D5FF)
                                    : const Color(0xFF6D28D9))
                              : p.text.withValues(alpha: .92),
                          fontWeight: gifted || e.isReaction
                              ? FontWeight.w700
                              : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                  style: const TextStyle(fontSize: 12.5, height: 1.45),
                ),
              ),
              if (gifted)
                Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: _GiftArt(icon: e.gift!['giftId'] as String, size: 28),
                ),
            ],
          ),
          if (e.image?['url'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: InkWell(
                onTap: () => showDialog<void>(
                  context: context,
                  builder: (context) => Dialog(
                    child: InteractiveViewer(
                      child: NetworkMediaImage(
                        e.image!['url'] as String,
                        errorBuilder: (_, _, _) => const Padding(
                          padding: EdgeInsets.all(20),
                          child: Text('تعذّر عرض الصورة.'),
                        ),
                      ),
                    ),
                  ),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: NetworkMediaImage(
                    e.image!['url'] as String,
                    width: 150,
                    height: 110,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => const Text('تعذّر عرض الصورة.'),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget events(VoiceRoom r, {bool expanded = true}) {
    final p = TomiPalette.of(context);
    final all = c.events;
    if (all.isEmpty)
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'هلا بيكم! ابدأوا السالفة أو أرسلوا أول هدية.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: p.muted),
          ),
        ),
      );
    final older = TextButton(
      onPressed: c.historyLoading ? null : c.olderEvents,
      child: Text(c.historyLoading ? 'جارٍ التحميل…' : 'رسائل أقدم'),
    );
    if (!expanded)
      return Column(
        children: [if (c.eventsBefore != null) older, ...all.map(chatEvent)],
      );
    return ListView.builder(
      controller: chat,
      reverse: true,
      padding: const EdgeInsets.only(bottom: 8),
      itemCount: all.length + (c.eventsBefore == null ? 0 : 1),
      itemBuilder: (_, i) =>
          i == all.length ? older : chatEvent(all[all.length - 1 - i]),
    );
  }

  Widget composer(VoiceRoom r) {
    final p = TomiPalette.of(context);
    final request = c.me?.seat == null, requested = c.me?.requestedAt != null;
    return Container(
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: .96),
        border: Border(top: BorderSide(color: p.border.withValues(alpha: .7))),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(5, 6, 5, 6),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (c.historyWindow)
                TextButton(
                  onPressed: c.latestEvents,
                  child: const Text('الرجوع لأحدث الرسائل'),
                ),
              if (c.pendingMessage != null)
                Wrap(
                  children: [
                    TextButton(
                      onPressed: c.busy ? null : () => c.retrySend('message'),
                      child: const Text('التحقق وإعادة إرسال الرسالة المعلّقة'),
                    ),
                    TextButton(
                      onPressed: c.busy
                          ? null
                          : () => c.cancelPending('message'),
                      child: const Text('إلغاء إعادة المحاولة'),
                    ),
                  ],
                ),
              if (r.pending)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    'جارٍ تطبيق صلاحيات الصوت…',
                    style: TextStyle(fontSize: 11, color: p.accent),
                  ),
                ),
              if (c.error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    c.error!,
                    style: const TextStyle(color: _roomPink, fontSize: 12),
                  ),
                ),
              if (c.pendingGift != null)
                TextButton(
                  onPressed: c.busy ? null : () => c.cancelPending('gift'),
                  child: const Text('إلغاء إعادة محاولة الهدية'),
                ),
              if (c.pendingGift != null)
                TextButton(
                  onPressed: c.busy ? null : () => c.retrySend('gift'),
                  child: const Text(
                    'نتيجة الهدية غير مؤكدة — إعادة المحاولة لنفس الإرسال',
                  ),
                ),
              if (r.invitation != null)
                Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'دعوة إلى المايك',
                      style: TextStyle(fontSize: 12, color: p.text),
                    ),
                    TextButton(
                      onPressed: c.busy
                          ? null
                          : () => c.action(
                              'answer-invite',
                              body: {'accept': true},
                            ),
                      child: const Text('قبول'),
                    ),
                    TextButton(
                      onPressed: c.busy
                          ? null
                          : () => c.action(
                              'answer-invite',
                              body: {'accept': false},
                            ),
                      child: const Text('رفض'),
                    ),
                  ],
                ),
              if (c.microphoneOn)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text(
                    'مدة فتح المايك • ${c.microphoneSeconds ~/ 60}:${(c.microphoneSeconds % 60).toString().padLeft(2, '0')}',
                    style: TextStyle(color: p.accent, fontSize: 12),
                  ),
                ),
              LayoutBuilder(
                builder: (context, rowBox) {
                  final tight =
                      rowBox.maxWidth < 350 ||
                      MediaQuery.textScalerOf(context).scale(14) > 20;
                  final btnSize = tight ? 32.0 : 37.0;
                  final gap = tight ? 3.0 : 5.0;
                  Widget circleBtn({
                    required Key? key,
                    required String tooltip,
                    required VoidCallback? onTap,
                    required Widget child,
                    Gradient? gradient,
                    Color? borderColor,
                    List<BoxShadow>? shadows,
                  }) => Tooltip(
                    message: tooltip,
                    child: InkWell(
                      key: key,
                      onTap: onTap,
                      customBorder: const CircleBorder(),
                      child: Container(
                        width: btnSize,
                        height: btnSize,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: gradient,
                          color: gradient == null ? p.raised : null,
                          border: Border.all(
                            color: borderColor ?? p.border,
                            width: borderColor != null ? 1.3 : .9,
                          ),
                          boxShadow: shadows,
                        ),
                        child: Center(child: child),
                      ),
                    ),
                  );
                  return Row(
                    children: [
                      circleBtn(
                        key: const Key('room-speaker-button'),
                        tooltip: 'مخرج الصوت',
                        onTap: c.toggleSpeaker,
                        child: Icon(
                          c.speakerOn
                              ? Icons.volume_up_rounded
                              : Icons.hearing_outlined,
                          size: tight ? 17 : 19,
                          color: p.text,
                        ),
                      ),
                      SizedBox(width: gap),
                      circleBtn(
                        key: request
                            ? const Key('room-request-mic')
                            : const Key('room-microphone'),
                        tooltip: request
                            ? (requested ? 'إلغاء طلب المايك' : 'طلب المايك')
                            : (c.microphoneOn ? 'كتم المايك' : 'فتح المايك'),
                        onTap: c.busy || c.micBusy ? null : microphone,
                        borderColor: c.microphoneOn
                            ? p.accent
                            : (requested ? _roomGold : null),
                        child: Icon(
                          request
                              ? (requested
                                    ? Icons.pan_tool_rounded
                                    : Icons.mic_rounded)
                              : (c.microphoneOn
                                    ? Icons.mic_rounded
                                    : Icons.mic_off_rounded),
                          size: tight ? 17 : 19,
                          color: c.microphoneOn
                              ? p.accent
                              : (requested ? _roomGold : p.text),
                        ),
                      ),
                      SizedBox(width: gap),
                      Expanded(
                        child: TextField(
                          key: const Key('room-chat-input'),
                          controller: message,
                          onChanged: c.setRoomDraft,
                          enabled:
                              c.pendingMessage == null &&
                              !c.busy &&
                              (!r.chatDisabled || c.manage),
                          textInputAction: TextInputAction.send,
                          onSubmitted: (_) => send(),
                          style: TextStyle(fontSize: 12, color: p.text),
                          maxLength: 500,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: r.chatDisabled && !c.manage
                                ? 'مقفلة'
                                : 'اكتب رسالة…',
                            hintStyle: TextStyle(color: p.muted),
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: tight ? 8 : 11,
                              vertical: tight ? 7 : 9,
                            ),
                            filled: true,
                            fillColor: p.raised,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(color: p.border),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(color: p.accent),
                            ),
                            suffixIconConstraints: BoxConstraints(
                              minWidth: tight ? 28 : 34,
                              minHeight: tight ? 28 : 34,
                            ),
                            suffixIcon: IconButton(
                              tooltip: c.pendingMessage != null
                                  ? 'إعادة إرسال الرسالة'
                                  : 'إرسال',
                              onPressed: c.busy ? null : send,
                              padding: EdgeInsets.zero,
                              visualDensity: VisualDensity.compact,
                              icon: Icon(
                                c.pendingMessage != null
                                    ? Icons.refresh_rounded
                                    : Icons.send_rounded,
                                size: tight ? 15 : 17,
                                color: p.accent,
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: gap),
                      circleBtn(
                        key: const Key('room-emoji-button'),
                        tooltip: 'التفاعلات والإيموجي',
                        onTap: () => _showRoomEmojiSheet(context, c),
                        child: Icon(
                          Icons.sentiment_satisfied_alt_rounded,
                          size: tight ? 18 : 20,
                          color: p.text,
                        ),
                      ),
                      SizedBox(width: gap),
                      circleBtn(
                        key: const Key('room-gift-button'),
                        tooltip: 'الهدايا',
                        onTap: () => gifts(),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFFF8D67C), Color(0xFFC58C2C)],
                        ),
                        borderColor: const Color(0xFFFFF3BE),
                        shadows: [
                          BoxShadow(
                            color: const Color(0xFFE5B35C).withValues(
                              alpha: .46,
                            ),
                            blurRadius: 10,
                          ),
                        ],
                        child: Icon(
                          Icons.card_giftcard_rounded,
                          size: tight ? 18 : 20,
                          color: const Color(0xFF281A04),
                        ),
                      ),
                      SizedBox(width: gap),
                      circleBtn(
                        key: const Key('room-chest-button'),
                        tooltip: 'المهام اليومية',
                        onTap: () => _showRoomDailyTasksSheet(
                          context,
                          c,
                          onOpenGifts: () => gifts(),
                          onFocusChat: () => FocusScope.of(context).requestFocus(),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: p.isDark
                              ? const [Color(0xFF3E2914), Color(0xFF1A1410)]
                              : const [Color(0xFFFFF1D0), Color(0xFFEAD19E)],
                        ),
                        borderColor: const Color(0xFFD99A4E),
                        shadows: [
                          BoxShadow(
                            color: const Color(0xFFD99A4E).withValues(
                              alpha: .32,
                            ),
                            blurRadius: 8,
                          ),
                        ],
                        child: Icon(
                          Icons.inventory_2_rounded,
                          size: tight ? 17 : 19,
                          color: p.isDark
                              ? const Color(0xFFF5B864)
                              : const Color(0xFF7A4F10),
                        ),
                      ),
                      SizedBox(width: gap),
                      circleBtn(
                        key: const Key('room-grid-tools-button'),
                        tooltip: 'وظائف الغرفة',
                        onTap: tools,
                        child: Icon(
                          Icons.grid_view_rounded,
                          size: tight ? 17 : 19,
                          color: p.text,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final p = TomiPalette.of(context);
      final r = c.active;
      final String? customBgUrl = r != null && r.background == 'custom'
          ? (r.customBackground?['url'] as String?)
          : null;
      return PopScope(
        canPop: r == null || leaving,
        onPopInvokedWithResult: (didPop, _) {
          if (!didPop) minimize();
        },
        child: Scaffold(
          resizeToAvoidBottomInset: true,
          backgroundColor: p.background,
            body: r == null
                ? SafeArea(
                    child: Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.headset_off_rounded, size: 52),
                            const SizedBox(height: 16),
                            Text(c.notice ?? 'غادرت الغرفة.'),
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: const Text('الرجوع للغرف'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  )
                : Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _roomSkyFor(context, r),
                      ),
                    ),
                    child: Stack(
                      children: [
                        if (customBgUrl != null)
                          Positioned.fill(
                            child: IgnorePointer(
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  NetworkMediaImage(
                                    customBgUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) =>
                                        const SizedBox.shrink(),
                                  ),
                                  Container(
                                    color: p.background.withValues(
                                      alpha: p.isDark ? .34 : .26,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(
                              painter: _RoomStars(isDark: p.isDark),
                            ),
                          ),
                        ),
                        SafeArea(
                          bottom: false,
                          child: Column(
                            children: [
                              header(r),
                              Expanded(
                                child: LayoutBuilder(
                                  builder: (context, box) {
                                    if (box.maxHeight < 460 ||
                                        MediaQuery.textScalerOf(
                                              context,
                                            ).scale(14) >
                                            20)
                                      return SingleChildScrollView(
                                        child: Column(
                                          children: [
                                            stage(r),
                                            events(r, expanded: false),
                                          ],
                                        ),
                                      );
                                    return Column(
                                      children: [
                                        stage(r),
                                        Expanded(child: events(r)),
                                      ],
                                    );
                                  },
                                ),
                              ),
                              composer(r),
                            ],
                          ),
                        ),
                        if (effects.active != null)
                          Positioned.fill(
                            child: RoomEffectOverlay(
                              key: ValueKey(
                                'room-effect-${effects.active!.sequence}',
                              ),
                              event: effects.active!,
                            ),
                          ),
                      ],
                    ),
                  ),
        ),
      );
    },
  );
}

class _RoomTierBadge extends StatelessWidget {
  const _RoomTierBadge(this.advanced);
  final bool advanced;
  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final c = advanced ? p.gold : p.accent;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: c.withValues(alpha: .16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: c.withValues(alpha: .36)),
      ),
      child: Text(
        advanced ? 'متقدمة' : 'مجانية',
        style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: c),
      ),
    );
  }
}

class _RoomPicture extends StatelessWidget {
  const _RoomPicture({required this.r, this.size = 52});
  final VoiceRoom r;
  final double size;
  @override
  Widget build(BuildContext context) {
    if (r.image?['url'] != null)
      return ClipRRect(
        borderRadius: BorderRadius.circular(size * .28),
        child: NetworkMediaImage(
          r.image!['url'] as String,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => fallback(context),
        ),
      );
    if (r.picture == 'owner' && r.owner != null)
      return MediaQuery.withNoTextScaling(
        child: AccountAvatar(
          r.owner!.withIdentity(
            UserIdentity({
              ...r.owner!.identity.data,
              'frameId': 'none',
              'roomFrameId': 'none',
              'portraitId': 'none',
            }),
          ),
          size: size,
        ),
      );
    return fallback(context);
  }

  Widget fallback(BuildContext context) {
    final p = TomiPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * .26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: p.isDark
              ? const [Color(0xFF1D202A), Color(0xFF0E1118)]
              : const [Color(0xFFFFF8E8), Color(0xFFF3E4C2)],
        ),
        border: Border.all(
          color: p.accent.withValues(alpha: .6),
          width: 1.1,
        ),
      ),
      child: switch (r.picture) {
        'moon' => Icon(Icons.nightlight_round, size: size * .52, color: p.accentSoft),
        'crown' => Icon(Icons.workspace_premium_rounded, size: size * .54, color: p.accentSoft),
        'game' => Icon(Icons.sports_esports_rounded, size: size * .52, color: p.accentSoft),
        'music' => Icon(Icons.music_note_rounded, size: size * .52, color: p.accentSoft),
        _ => CustomPaint(painter: _GeometricRoomEmblemPainter(color: p.accent)),
      },
    );
  }
}

class _GeometricRoomEmblemPainter extends CustomPainter {
  const _GeometricRoomEmblemPainter({this.color = const Color(0xFFF3D48B)});
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * .33;
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.5, size.width * .055)
      ..strokeJoin = StrokeJoin.round;
    void diamond(double scale) {
      final s = r * scale;
      final path = Path()
        ..moveTo(c.dx, c.dy - s)
        ..lineTo(c.dx + s, c.dy)
        ..lineTo(c.dx, c.dy + s)
        ..lineTo(c.dx - s, c.dy)
        ..close();
      canvas.drawPath(path, p);
    }
    diamond(1.0);
    diamond(0.62);
    canvas.drawCircle(c, r * .18, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _GeometricRoomEmblemPainter old) =>
      old.color != color;
}

class _RoyalCrownPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * .14, h * .88)
      ..lineTo(w * .06, h * .34)
      ..lineTo(w * .33, h * .58)
      ..lineTo(w * .50, h * .14)
      ..lineTo(w * .67, h * .58)
      ..lineTo(w * .94, h * .34)
      ..lineTo(w * .86, h * .88)
      ..close();
    final fill = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF4B8), Color(0xFFF3C653), Color(0xFFC88F24)],
      ).createShader(Offset.zero & size);
    canvas.drawPath(path, fill);
    final dot = Paint()..color = const Color(0xFFFFF7D1);
    canvas.drawCircle(Offset(w * .06, h * .28), 1.7, dot);
    canvas.drawCircle(Offset(w * .50, h * .10), 2.0, dot);
    canvas.drawCircle(Offset(w * .94, h * .28), 1.7, dot);
  }

  @override
  bool shouldRepaint(covariant _RoyalCrownPainter oldDelegate) => false;
}

class _SeatReactionBubble extends StatelessWidget {
  const _SeatReactionBubble({required this.badge});
  final String badge;
  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: Container(
      key: const Key('seat-reaction-bubble'),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFFDFBF7),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(11),
          topRight: Radius.circular(11),
          bottomRight: Radius.circular(11),
          bottomLeft: Radius.circular(3),
        ),
        border: Border.all(color: const Color(0xFFE5B35C), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .28),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Text(
        badge,
        style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: Color(0xFF1A1E2A),
          height: 1.0,
        ),
      ),
    ),
  );
}

class _SpeakingMicBubbles extends StatefulWidget {
  const _SpeakingMicBubbles({super.key, required this.tier});
  final _SeatTier tier;

  @override
  State<_SpeakingMicBubbles> createState() => _SpeakingMicBubblesState();
}

class _SpeakingMicBubblesState extends State<_SpeakingMicBubbles>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1600),
  )..repeat();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: _controller,
    builder: (context, _) => CustomPaint(
      painter: _SpeakingBubblesPainter(
        progress: _controller.value,
        royal: widget.tier == _SeatTier.royal,
      ),
    ),
  );
}

class _SpeakingBubblesPainter extends CustomPainter {
  const _SpeakingBubblesPainter({
    required this.progress,
    required this.royal,
  });

  final double progress;
  final bool royal;

  @override
  void paint(Canvas canvas, Size size) {
    final frameRadius = (size.width - 14) / 2;
    final center = Offset(size.width / 2, size.height - frameRadius);

    // 1. Three concentric golden soundwave arcs radiating from left & right sides (matching reference image).
    for (var i = 0; i < 3; i++) {
      final pulse = (progress + i * 0.22) % 1.0;
      final r = frameRadius + 4.5 + i * 4.5 + pulse * 2.5;
      final alpha = ((1.0 - i * 0.26) * (0.45 + 0.55 * math.sin(pulse * math.pi)))
          .clamp(0.12, 0.92);
      final arcPaint = Paint()
        ..color = const Color(0xFFF3C653).withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = 2.1 - i * 0.4;
      final arcRect = Rect.fromCircle(center: center, radius: r);
      const span = 0.92;
      // Right soundwave arc
      canvas.drawArc(arcRect, -span / 2, span, false, arcPaint);
      // Left soundwave arc
      canvas.drawArc(arcRect, math.pi - span / 2, span, false, arcPaint);
    }

    // 2. Subtle expanding golden halo ring + luminous micro-bubbles.
    final t = progress % 1.0;
    final haloPaint = Paint()
      ..color = const Color(0xFFF6D98E).withValues(alpha: (1.0 - t) * 0.48)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawCircle(center, frameRadius + 2.0 + t * 10.0, haloPaint);

    const bubbleCount = 6;
    for (var i = 0; i < bubbleCount; i++) {
      final phase = (progress + i / bubbleCount) % 1.0;
      final baseAngle = (i * 2 * math.pi / bubbleCount) - math.pi / 2;
      final dist = frameRadius + 3.0 + phase * (royal ? 16.0 : 13.0);
      final pos = Offset(
        center.dx + math.cos(baseAngle) * dist,
        center.dy + math.sin(baseAngle) * dist,
      );
      final bubbleRadius = (1.5 + (i % 2) * 0.65) * (1.0 - phase * 0.4);
      final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0) * 0.85;
      canvas.drawCircle(
        pos,
        bubbleRadius,
        Paint()..color = const Color(0xFFF6D98E).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeakingBubblesPainter old) =>
      old.progress != progress || old.royal != royal;
}

class _RoomStars extends CustomPainter {
  const _RoomStars({this.isDark = true});
  final bool isDark;
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(84),
        p = Paint()
          ..color = (isDark ? const Color(0xFFF6D98E) : const Color(0xFFC8983E))
              .withValues(alpha: isDark ? .14 : .16);
    for (var i = 0; i < 42; i++)
      canvas.drawCircle(
        Offset(rng.nextDouble() * size.width, rng.nextDouble() * size.height),
        rng.nextDouble() * 1.3 + .4,
        p,
      );
    final glow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -.75),
        radius: .9,
        colors: [
          const Color(0xFFE5B35C).withValues(alpha: isDark ? .12 : .10),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant _RoomStars oldDelegate) =>
      oldDelegate.isDark != isDark;
}

enum _SeatTier { royal, vipGold, silverGold }

/// Paints the sleek crowned-gold & olive-gold circular seat medallions matching
/// the reference design in both Obsidian Dark and Warm Ivory Light modes.
class _RoyalSeatFramePainter extends CustomPainter {
  const _RoyalSeatFramePainter({
    required this.tier,
    required this.speaking,
    this.occupied = false,
    this.isDark = true,
    this.roleColor,
  });

  final _SeatTier tier;
  final bool speaking;
  final bool occupied;
  final bool isDark;
  final Color? roleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: r);

    // 1. Clean tinted medallion base fill.
    final baseColors = isDark
        ? (occupied
              ? const [Color(0xFF282B36), Color(0xFF141822)]
              : const [Color(0xFF3A321F), Color(0xFF221E15), Color(0xFF13151D)])
        : (occupied
              ? const [Color(0xFFFFFDF8), Color(0xFFF3E9D4)]
              : const [Color(0xFFFAF3E3), Color(0xFFEFE2C4), Color(0xFFE5D2AA)]);

    canvas.drawCircle(
      center,
      r * .95,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-.2, -.3),
          radius: 1.05,
          colors: baseColors,
        ).createShader(rect),
    );

    final goldSweep = const SweepGradient(
      colors: [
        Color(0xFFFFF3BE),
        Color(0xFFE5BA63),
        Color(0xFFC59333),
        Color(0xFFFFE596),
        Color(0xFFD1A040),
        Color(0xFFFFF3BE),
      ],
    ).createShader(rect);

    if (tier == _SeatTier.royal) {
      // Sleek luminous golden host ring matching المضيف 1 / المضيف 2.
      canvas.drawCircle(
        center,
        r * .94,
        Paint()
          ..shader = goldSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.6, r * .085),
      );
      canvas.drawCircle(
        center,
        r * .84,
        Paint()
          ..color = (isDark ? const Color(0xFF0E1118) : const Color(0xFFFFFCF6))
              .withValues(alpha: .85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.2, r * .035),
      );
    } else if (speaking) {
      // Active golden speaking ring.
      canvas.drawCircle(
        center,
        r * .95,
        Paint()
          ..shader = goldSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.4, r * .09),
      );
    } else if (occupied) {
      // Crisp bright white-gold occupied ring matching أحمد / ياسر / نور.
      canvas.drawCircle(
        center,
        r * .95,
        Paint()
          ..color = isDark
              ? const Color(0xFFF3EFE6).withValues(alpha: .88)
              : const Color(0xFFB58425).withValues(alpha: .82)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.8, r * .065),
      );
    } else {
      // Empty seat: metallic olive-gold outer ring + soft inner rim.
      canvas.drawCircle(
        center,
        r * .95,
        Paint()
          ..color = isDark
              ? const Color(0xFFB69B5E).withValues(alpha: .58)
              : const Color(0xFFB58425).withValues(alpha: .52)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.3, r * .055),
      );
      canvas.drawCircle(
        center,
        r * .84,
        Paint()
          ..color = isDark
              ? const Color(0xFFE5BA63).withValues(alpha: .22)
              : const Color(0xFFB58425).withValues(alpha: .22)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.9,
      );
    }

    if (roleColor != null && !speaking) {
      canvas.drawCircle(
        center,
        r * .96,
        Paint()
          ..color = roleColor!.withValues(alpha: .78)
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(1.4, r * .045),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _RoyalSeatFramePainter old) =>
      old.tier != tier ||
      old.speaking != speaking ||
      old.occupied != occupied ||
      old.isDark != isDark ||
      old.roleColor != roleColor;
}
