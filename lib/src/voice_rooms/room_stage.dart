part of 'room_screens.dart';

const _roomGold = TomiColors.gold,
    _roomPink = TomiColors.pink,
    _roomCyan = TomiColors.accent;
List<Color> _roomSky(VoiceRoom r) => roomBackgroundSpec(r.background).colors;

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
    backgroundColor: TomiColors.surface,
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
    backgroundColor: TomiColors.surface,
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
        backgroundColor: TomiColors.surface,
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
      _SeatTier.royal => frameSize * 0.72,
      _SeatTier.vipGold => frameSize * 0.80,
      _SeatTier.silverGold => frameSize * 0.82,
    };
    final compact = tier == _SeatTier.silverGold && frameSize <= 48;
    final roleColor = m?.role == 'deputy'
        ? TomiColors.violet
        : m?.role == 'moderator'
        ? _roomCyan
        : null;
    final micIconColor = switch (tier) {
      _SeatTier.royal => const Color(0xFFF6D98E),
      _SeatTier.vipGold => const Color(0xFFF3D48B),
      _SeatTier.silverGold => const Color(0xFFD6CEC0),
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
            vertical: compact ? 2 : 3,
            horizontal: compact ? 1 : 2,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: frameSize + 10,
                height: frameSize + (special ? 12 : 6),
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
                      const Positioned(
                        top: -3,
                        child: Icon(
                          Icons.workspace_premium_rounded,
                          size: 16,
                          color: Color(0xFFFDE047),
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
                                alpha: .52,
                              ),
                              blurRadius: 16,
                              spreadRadius: 1.5,
                            )
                          else if (tier == _SeatTier.royal)
                            BoxShadow(
                              color: const Color(0xFFE5B35C).withValues(
                                alpha: .38,
                              ),
                              blurRadius: 18,
                              spreadRadius: 1,
                            )
                          else if (tier == _SeatTier.vipGold)
                            BoxShadow(
                              color: const Color(0xFFE5B35C).withValues(
                                alpha: .24,
                              ),
                              blurRadius: 10,
                              spreadRadius: .5,
                            ),
                        ],
                      ),
                      child: CustomPaint(
                        painter: _RoyalSeatFramePainter(
                          tier: tier,
                          speaking: active,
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
                                    _SeatTier.vipGold => frameSize * 0.40,
                                    _SeatTier.silverGold => frameSize * 0.42,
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
                        top: special ? -10 : -8,
                        right: -4,
                        child: _SeatReactionBubble(badge: activeReaction),
                      ),
                    if (!owner && roleColor != null)
                      Positioned(
                        top: special ? 8 : 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2.2),
                          decoration: BoxDecoration(
                            color: TomiColors.background,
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
                        top: special ? 8 : 0,
                        left: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: const Color(0xFF141822),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _roomPink.withValues(alpha: .7),
                              width: .8,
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
                          decoration: const BoxDecoration(
                            color: Color(0xff08182e),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            c.audio?.openMics.contains(m.identity) == true
                                ? Icons.mic
                                : Icons.mic_off,
                            size: compact ? 9 : 11,
                            color: m.micAllowed ? _roomCyan : _roomPink,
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
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: compact ? 5 : 7,
                      vertical: 1.5,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF0E121B).withValues(alpha: .88),
                      borderRadius: BorderRadius.circular(9),
                      border: Border.all(
                        color: active
                            ? _roomCyan.withValues(alpha: .72)
                            : special
                            ? const Color(0xFFD9A74A).withValues(alpha: .52)
                            : Colors.white.withValues(alpha: .16),
                        width: .8,
                      ),
                    ),
                    child: Text(
                      person.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: special ? 10.5 : (compact ? 8.5 : 9.5),
                        fontWeight: FontWeight.w700,
                        color: special
                            ? const Color(0xFFFDE6A2)
                            : Colors.white.withValues(alpha: .96),
                        height: 1.15,
                      ),
                    ),
                  ),
                )
              else
                Text(
                  emptyLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: special ? 10.5 : (compact ? 8.5 : 9.5),
                    fontWeight: FontWeight.w600,
                    color: special
                        ? const Color(0xFFF3D48B).withValues(alpha: .88)
                        : Colors.white.withValues(alpha: .60),
                  ),
                ),
              if (locked || muted)
                Text(
                  locked ? 'مغلق' : 'مكتوم',
                  style: const TextStyle(fontSize: 8.5, color: _roomPink),
                ),
              if (special)
                Text(
                  owner
                      ? (r.advanced
                            ? 'المالك • محجوز دائمًا'
                            : 'المضيف 1')
                      : 'المضيف 2',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: owner && r.advanced ? 8.5 : 9.5,
                    color: const Color(0xFFF3D48B).withValues(alpha: .9),
                    fontWeight: FontWeight.w600,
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
  }) {
    final left = indices.take(2).toList();
    final right = indices.skip(2).take(2).toList();
    return Padding(
      padding: const EdgeInsets.only(top: 8),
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

  /// Builds a lower silver-champagne seat row grouped into pairs (2 + 2 + 2
  /// for 6 seats, 2 + 2 for 4 seats, or 2 symmetrically spaced seats).
  Widget _lowerClusteredRow(
    VoiceRoom r,
    List<int> indices, {
    required double seatSize,
    required bool compact,
  }) {
    if (indices.length == 2) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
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
            SizedBox(width: compact ? 28 : 64),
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
      padding: const EdgeInsets.only(top: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          for (var p = 0; p < pairs.length; p++) ...[
            if (p > 0)
              SizedBox(
                width: pairs.length == 2
                    ? (compact ? 24 : 44)
                    : (compact ? 10 : 18),
              ),
            for (var j = 0; j < pairs[p].length; j++) ...[
              if (j > 0) SizedBox(width: compact ? 4 : 7),
              Flexible(
                child: seat(
                  r,
                  pairs[p][j],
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

  Widget stage(VoiceRoom r, {double? maxGridHeight}) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 10),
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        LayoutBuilder(
          builder: (context, box) {
            final enlarged = MediaQuery.textScalerOf(context).scale(14) > 20;
            final compact = box.maxWidth < 340;
            final royalSize = enlarged
                ? 68.0
                : compact
                ? 72.0
                : 84.0;
            final vipSize = enlarged
                ? 52.0
                : compact
                ? 54.0
                : 62.0;
            final lowerSize = enlarged
                ? 42.0
                : compact
                ? 38.0
                : 44.0;
            final count = r.seatCount;
            final upperCount = math.min(count, 8);
            final lowerCount = math.max(0, count - 8);

            // Partition lower seats into 6-seat rows (3 pairs) and a balanced
            // final row (2 or 4 seats), matching the reference design.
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
            for (var start = 0; start < upperCount; start += enlarged ? 2 : 4) {
              final end = math.min(start + (enlarged ? 2 : 4), upperCount);
              upperRows.add([for (var i = start; i < end; i++) i]);
            }

            final stageContent = Stack(
              alignment: Alignment.topCenter,
              children: [
                Container(
                  margin: EdgeInsets.only(top: royalSize * 0.56),
                  padding: EdgeInsets.fromLTRB(
                    compact ? 6 : 10,
                    royalSize * 0.56 + 18,
                    compact ? 6 : 10,
                    12,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF10131D).withValues(alpha: .72),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: const Color(0xFFD9A74A).withValues(alpha: .34),
                      width: 1,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .35),
                        blurRadius: 16,
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tier 2: Upper VIP Gold Seats (up to 8 seats in 2+2 split rows)
                      for (final rowIndices in upperRows)
                        _vipSplitRow(
                          r,
                          rowIndices,
                          seatSize: vipSize,
                          compact: compact,
                        ),
                      // Tier 3: Lower Silver-Champagne Seats (6 per row in 3 pairs)
                      if (lowerCount > 0) const SizedBox(height: 6),
                      for (final rowIndices in lowerRows)
                        _lowerClusteredRow(
                          r,
                          rowIndices,
                          seatSize: lowerSize,
                          compact: compact,
                        ),
                    ],
                  ),
                ),
                // Tier 1: Dual Ornate Royal Crowned Host Seats straddling the top edge
                Padding(
                  padding: const EdgeInsets.only(top: 2),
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

            if (maxGridHeight != null && count > 8) {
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
            padding: const EdgeInsets.only(top: 8),
            child: InkWell(
              onTap: info,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      const Color(0xFF1A1E2A).withValues(alpha: .90),
                      const Color(0xFF111520).withValues(alpha: .94),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFFD9A74A).withValues(alpha: .55),
                    width: 1,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFE5B35C).withValues(alpha: .12),
                      blurRadius: 10,
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.campaign_rounded,
                      size: 18,
                      color: Color(0xFFF3D48B),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text.rich(
                        TextSpan(
                          children: [
                            const TextSpan(
                              text: 'إشعار عام: ',
                              style: TextStyle(
                                color: Color(0xFFF3D48B),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            TextSpan(text: r.announcement),
                          ],
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: Color(0xFFF8FAFC),
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.chevron_left_rounded,
                      size: 18,
                      color: Color(0xFFF3D48B),
                    ),
                  ],
                ),
              ),
            ),
          ),
        const SizedBox(height: 6),
      ],
    ),
  );

  Widget header(VoiceRoom r) {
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
                    icon: const Icon(
                      Icons.chevron_right_rounded,
                      textDirection: TextDirection.ltr,
                      size: 24,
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
                                        style: const TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w800,
                                          color: TomiColors.text,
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
                                                : const Color(0xFF23183A),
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
                                                          ? .62
                                                          : .38,
                                                    ),
                                                blurRadius: 10,
                                                spreadRadius: .5,
                                              ),
                                            ],
                                          ),
                                          child: Icon(
                                            r.following
                                                ? Icons.favorite_rounded
                                                : Icons.favorite_rounded,
                                            size: 15,
                                            color: r.following
                                                ? const Color(0xFFE9D5FF)
                                                : const Color(0xFFA855F7),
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
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: TomiColors.muted,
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
                                          color: const Color(0xFF141824)
                                              .withValues(alpha: .82),
                                          borderRadius:
                                              BorderRadius.circular(10),
                                          border: Border.all(
                                            color: Colors.white24,
                                            width: .7,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.people_alt_rounded,
                                              size: 11,
                                              color: Color(0xFFD6CEC0),
                                            ),
                                            const SizedBox(width: 3),
                                            Text(
                                              formatCompactCount(r.memberCount),
                                              style: const TextStyle(
                                                fontSize: 10,
                                                fontWeight: FontWeight.w700,
                                                color: Colors.white,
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
                        const Text(
                          'جارٍ استعادة الاتصال…',
                          style: TextStyle(fontSize: 10, color: _roomCyan),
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
          border: Border.all(color: const Color(0xFFF3D48B).withValues(alpha: .65)),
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
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: c.busy
                    ? null
                    : () async {
                        final won = await c.claimRedPacket(packet['id'] as String);
                        if (won != null && mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text('مبروك! حصلت على $won كوينز من المغلف الأحمر 🧧'),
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
                        const TextSpan(
                          text: 'نظام: ',
                          style: TextStyle(
                            color: Color(0xFFF3D48B),
                            fontWeight: FontWeight.w800,
                          ),
                        )
                      else
                        TextSpan(
                          text: '${e.actor.displayName}: ',
                          style: TextStyle(
                            color: gifted
                                ? const Color(0xFFF9A8D4)
                                : const Color(0xFFF8FAFC),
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
                              ? const Color(0xFFE5B35C)
                              : gifted
                              ? const Color(0xFFFDE68A)
                              : e.isReaction
                              ? const Color(0xFFE9D5FF)
                              : Colors.white.withValues(alpha: .92),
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
    final all = c.events;
    if (all.isEmpty)
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: Text(
            'هلا بيكم! ابدأوا السالفة أو أرسلوا أول هدية.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Color(0xffb3cdec)),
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
    final request = c.me?.seat == null, requested = c.me?.requestedAt != null;
    return Container(
      decoration: BoxDecoration(
        color: TomiColors.surface.withValues(alpha: .94),
        border: Border(
          top: BorderSide(color: TomiColors.border.withValues(alpha: .6)),
        ),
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
                const Padding(
                  padding: EdgeInsets.only(bottom: 4),
                  child: Text(
                    'جارٍ تطبيق صلاحيات الصوت…',
                    style: TextStyle(fontSize: 11, color: _roomGold),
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
                    style: const TextStyle(
                      color: Color(0xffffa9c9),
                      fontSize: 12,
                    ),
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
                    const Text(
                      'دعوة إلى المايك',
                      style: TextStyle(fontSize: 12),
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
                    style: const TextStyle(color: _roomCyan, fontSize: 12),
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
                          color: gradient == null
                              ? const Color(0xFF1A1E2A).withValues(alpha: .92)
                              : null,
                          border: Border.all(
                            color: borderColor ??
                                Colors.white.withValues(alpha: .16),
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
                      // 1. Speaker
                      circleBtn(
                        key: const Key('room-speaker-button'),
                        tooltip: 'مخرج الصوت',
                        onTap: c.toggleSpeaker,
                        child: Icon(
                          c.speakerOn
                              ? Icons.volume_up_rounded
                              : Icons.hearing_outlined,
                          size: tight ? 17 : 19,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(width: gap),
                      // 2. Mic / Request Mic
                      circleBtn(
                        key: request
                            ? const Key('room-request-mic')
                            : const Key('room-microphone'),
                        tooltip: request
                            ? (requested ? 'إلغاء طلب المايك' : 'طلب المايك')
                            : (c.microphoneOn ? 'كتم المايك' : 'فتح المايك'),
                        onTap: c.busy || c.micBusy ? null : microphone,
                        borderColor: c.microphoneOn
                            ? _roomCyan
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
                              ? _roomCyan
                              : (requested ? _roomGold : Colors.white),
                        ),
                      ),
                      SizedBox(width: gap),
                      // 3. Message Pill Input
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
                          style: const TextStyle(fontSize: 12),
                          maxLength: 500,
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: r.chatDisabled && !c.manage
                                ? 'مقفلة'
                                : 'اكتب رسالة…',
                            isDense: true,
                            contentPadding: EdgeInsets.symmetric(
                              horizontal: tight ? 8 : 11,
                              vertical: tight ? 7 : 9,
                            ),
                            filled: true,
                            fillColor: const Color(0xFF161A25).withValues(
                              alpha: .92,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide.none,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: BorderSide(
                                color: Colors.white.withValues(alpha: .16),
                              ),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(22),
                              borderSide: const BorderSide(
                                color: Color(0xFFF3D48B),
                              ),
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
                                color: const Color(0xFFF3D48B),
                              ),
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: gap),
                      // 4. Emoji & Mini-Games
                      circleBtn(
                        key: const Key('room-emoji-button'),
                        tooltip: 'التفاعلات والإيموجي',
                        onTap: () => _showRoomEmojiSheet(context, c),
                        child: Icon(
                          Icons.sentiment_satisfied_alt_rounded,
                          size: tight ? 18 : 20,
                          color: const Color(0xFFE2E8F0),
                        ),
                      ),
                      SizedBox(width: gap),
                      // 5. Glowing Golden Gift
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
                      // 6. Glowing Bronze-Gold Treasure Chest (Daily Tasks)
                      circleBtn(
                        key: const Key('room-chest-button'),
                        tooltip: 'المهام اليومية',
                        onTap: () => _showRoomDailyTasksSheet(
                          context,
                          c,
                          onOpenGifts: () => gifts(),
                          onFocusChat: () => FocusScope.of(context).requestFocus(),
                        ),
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [Color(0xFF3E2914), Color(0xFF1A1410)],
                        ),
                        borderColor: const Color(0xFFD99A4E),
                        shadows: [
                          BoxShadow(
                            color: const Color(0xFFD99A4E).withValues(
                              alpha: .35,
                            ),
                            blurRadius: 8,
                          ),
                        ],
                        child: Icon(
                          Icons.inventory_2_rounded,
                          size: tight ? 17 : 19,
                          color: const Color(0xFFF5B864),
                        ),
                      ),
                      SizedBox(width: gap),
                      // 7. 4-Squares Grid Tools
                      circleBtn(
                        key: const Key('room-grid-tools-button'),
                        tooltip: 'وظائف الغرفة',
                        onTap: tools,
                        child: Icon(
                          Icons.grid_view_rounded,
                          size: tight ? 17 : 19,
                          color: const Color(0xFFE2E8F0),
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
      final r = c.active;
      final String? customBgUrl = r != null && r.background == 'custom'
          ? (r.customBackground?['url'] as String?)
          : null;
      return Theme(
        data: TomiTheme.dark(),
        child: PopScope(
          canPop: r == null || leaving,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop) minimize();
          },
          child: Scaffold(
            resizeToAvoidBottomInset: true,
            backgroundColor: TomiColors.background,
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
                        colors: _roomSky(r),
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
                                    color: TomiColors.background.withValues(
                                      alpha: .54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: CustomPaint(painter: _RoomStars()),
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
                                    if (box.maxHeight < 440 ||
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
                                        stage(
                                          r,
                                          maxGridHeight: box.maxHeight * .58,
                                        ),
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
        ),
      );
    },
  );
}

class _RoomTierBadge extends StatelessWidget {
  const _RoomTierBadge(this.advanced);
  final bool advanced;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
    decoration: BoxDecoration(
      color: (advanced ? _roomGold : _roomCyan).withValues(alpha: .16),
      borderRadius: BorderRadius.circular(8),
      border: Border.all(
        color: (advanced ? _roomGold : _roomCyan).withValues(alpha: .32),
      ),
    ),
    child: Text(
      advanced ? 'متقدمة' : 'مجانية',
      style: TextStyle(
        fontSize: 10,
        fontWeight: FontWeight.bold,
        color: advanced ? _roomGold : _roomCyan,
      ),
    ),
  );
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
          errorBuilder: (_, _, _) => fallback(),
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
    return fallback();
  }

  Widget fallback() => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(size * .26),
      gradient: const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF1D202A), Color(0xFF0E1118)],
      ),
      border: Border.all(
        color: const Color(0xFFD9A74A).withValues(alpha: .55),
        width: 1.1,
      ),
    ),
    child: switch (r.picture) {
      'moon' => Icon(Icons.nightlight_round, size: size * .52, color: const Color(0xFFF3D48B)),
      'crown' => Icon(Icons.workspace_premium_rounded, size: size * .54, color: const Color(0xFFF3D48B)),
      'game' => Icon(Icons.sports_esports_rounded, size: size * .52, color: const Color(0xFFF3D48B)),
      'music' => Icon(Icons.music_note_rounded, size: size * .52, color: const Color(0xFFF3D48B)),
      _ => CustomPaint(painter: _GeometricRoomEmblemPainter()),
    },
  );
}

class _GeometricRoomEmblemPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) * .33;
    final p = Paint()
      ..color = const Color(0xFFF3D48B)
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
    canvas.drawCircle(c, r * .18, Paint()..color = const Color(0xFFF6D379));
  }

  @override
  bool shouldRepaint(covariant _GeometricRoomEmblemPainter old) => false;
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
        color: const Color(0xFFF6F2EB),
        borderRadius: const BorderRadius.only(
          topLeft: Radius.circular(11),
          topRight: Radius.circular(11),
          bottomRight: Radius.circular(11),
          bottomLeft: Radius.circular(3),
        ),
        border: Border.all(color: const Color(0xFFE5B35C), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: .35),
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
    final frameRadius = (size.width - 10) / 2;
    final center = Offset(size.width / 2, size.height - frameRadius);

    // 1. Two pulsing concentric ripple rings expanding outward from the mic rim.
    for (var i = 0; i < 2; i++) {
      final t = (progress + i * 0.5) % 1.0;
      final r = frameRadius + 1.5 + t * 14.5;
      final alpha = (1.0 - t) * (i == 0 ? 0.68 : 0.52);
      final ringColor = i == 0
          ? const Color(0xFFF6D98E)
          : const Color(0xFF38BDF8);
      final p = Paint()
        ..color = ringColor.withValues(alpha: alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0 - t * 0.9;
      canvas.drawCircle(center, r, p);
    }

    // 2. Eight floating luminous audio micro-bubbles orbiting & rising around the mic.
    const bubbleCount = 8;
    for (var i = 0; i < bubbleCount; i++) {
      final phase = (progress + i / bubbleCount) % 1.0;
      final baseAngle = (i * 2 * math.pi / bubbleCount) - math.pi / 2;
      final driftAngle = baseAngle + math.sin(phase * 2 * math.pi + i) * 0.14;
      final dist = frameRadius + 2.5 + phase * (royal ? 19.0 : 15.5);
      final rise = math.pow(phase, 1.35).toDouble() * 4.5;
      final pos = Offset(
        center.dx + math.cos(driftAngle) * dist,
        center.dy + math.sin(driftAngle) * dist - rise,
      );
      final bubbleRadius = (1.6 + (i % 3) * 0.75) * (1.0 - phase * 0.42);
      final alpha = math.sin(phase * math.pi).clamp(0.0, 1.0) * 0.92;
      final isGold = i.isEven;
      final color = isGold
          ? const Color(0xFFF6D98E)
          : const Color(0xFF38BDF8);

      // Soft outer halo
      canvas.drawCircle(
        pos,
        bubbleRadius * 1.9,
        Paint()..color = color.withValues(alpha: alpha * 0.24),
      );
      // Translucent bubble shell
      canvas.drawCircle(
        pos,
        bubbleRadius,
        Paint()..color = color.withValues(alpha: alpha * 0.68),
      );
      // Tiny specular highlight dot
      canvas.drawCircle(
        Offset(pos.dx - bubbleRadius * 0.3, pos.dy - bubbleRadius * 0.3),
        math.max(0.55, bubbleRadius * 0.36),
        Paint()..color = Colors.white.withValues(alpha: alpha * 0.9),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SpeakingBubblesPainter old) =>
      old.progress != progress || old.royal != royal;
}

class _RoomStars extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rng = math.Random(84),
        p = Paint()..color = const Color(0xFFF6D98E).withValues(alpha: .14);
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
          const Color(0xFFE5B35C).withValues(alpha: .12),
          Colors.transparent,
        ],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, glow);
  }

  @override
  bool shouldRepaint(covariant _RoomStars oldDelegate) => false;
}

enum _SeatTier { royal, vipGold, silverGold }

/// Paints the three luxury obsidian-and-metallic circular seat medallions:
/// - [royal]: large ornate filigree gold ring with a 12-o'clock royal crown
///   and 6-o'clock diamond flourish (Owner & Companion seats).
/// - [vipGold]: luminous double-bevel warm gold medallion (upper 8 VIP seats).
/// - [silverGold]: sleek metallic platinum-champagne medallion (lower seats).
class _RoyalSeatFramePainter extends CustomPainter {
  const _RoyalSeatFramePainter({
    required this.tier,
    required this.speaking,
    this.roleColor,
  });

  final _SeatTier tier;
  final bool speaking;
  final Color? roleColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2;
    final rect = Rect.fromCircle(center: center, radius: r);

    // 1. Dark glossy obsidian base fill.
    final basePaint = Paint()
      ..shader = RadialGradient(
        center: const Alignment(-.25, -.35),
        radius: 1.05,
        colors: switch (tier) {
          _SeatTier.royal => const [
            Color(0xFF2E2A22),
            Color(0xFF151720),
            Color(0xFF0A0C13),
          ],
          _SeatTier.vipGold => const [
            Color(0xFF292620),
            Color(0xFF141720),
            Color(0xFF0B0E16),
          ],
          _SeatTier.silverGold => const [
            Color(0xFF252831),
            Color(0xFF141822),
            Color(0xFF0B0E16),
          ],
        },
      ).createShader(rect);
    canvas.drawCircle(center, r * .97, basePaint);

    // 2. Diagonal glass sheen highlight inside the inner circle.
    final innerR = tier == _SeatTier.royal ? r * .72 : r * .82;
    canvas.save();
    canvas.clipPath(
      Path()..addOval(Rect.fromCircle(center: center, radius: innerR)),
    );
    final sheen = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Colors.white.withValues(alpha: .16),
          Colors.white.withValues(alpha: .03),
          Colors.transparent,
        ],
      ).createShader(Rect.fromCircle(center: center, radius: innerR));
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(center.dx - innerR * .18, center.dy - innerR * .34),
        width: innerR * 1.7,
        height: innerR * 1.15,
      ),
      sheen,
    );
    canvas.restore();

    final goldSweep = const SweepGradient(
      colors: [
        Color(0xFFFFF1BC),
        Color(0xFFD4A24A),
        Color(0xFF8C6324),
        Color(0xFFFFE596),
        Color(0xFFC6913B),
        Color(0xFFFFF1BC),
      ],
    ).createShader(rect);

    final silverSweep = const SweepGradient(
      colors: [
        Color(0xFFEDE6DA),
        Color(0xFFA79D8E),
        Color(0xFF5D564D),
        Color(0xFFDFD5C5),
        Color(0xFF8B8275),
        Color(0xFFEDE6DA),
      ],
    ).createShader(rect);

    final activeStroke = speaking
        ? (Paint()
            ..color = _roomCyan
            ..style = PaintingStyle.stroke
            ..strokeWidth = r * .07)
        : null;

    if (tier == _SeatTier.royal) {
      // Outer metallic gold ring.
      canvas.drawCircle(
        center,
        r * .96,
        Paint()
          ..shader = goldSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .055,
      );

      // Filigree ornamental lattice band between outer & inner rings.
      final bandR = r * .85;
      final filigreePaint = Paint()
        ..color = const Color(0xFFE7BD6C).withValues(alpha: .72)
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, r * .026);
      const segments = 20;
      for (var i = 0; i < segments; i++) {
        final a1 = (i * 2 * math.pi) / segments;
        final aMid = ((i + .5) * 2 * math.pi) / segments;
        final a2 = ((i + 1) * 2 * math.pi) / segments;
        // Skip tiny top crown & bottom diamond notches so they stand out cleanly.
        if ((aMid - 1.5 * math.pi).abs() < .24 ||
            (aMid - 0.5 * math.pi).abs() < .20) {
          continue;
        }
        final p1 = Offset(
          center.dx + math.cos(a1) * (bandR - r * .055),
          center.dy + math.sin(a1) * (bandR - r * .055),
        );
        final pm = Offset(
          center.dx + math.cos(aMid) * (bandR + r * .055),
          center.dy + math.sin(aMid) * (bandR + r * .055),
        );
        final p2 = Offset(
          center.dx + math.cos(a2) * (bandR - r * .055),
          center.dy + math.sin(a2) * (bandR - r * .055),
        );
        final wave = Path()
          ..moveTo(p1.dx, p1.dy)
          ..quadraticBezierTo(pm.dx, pm.dy, p2.dx, p2.dy);
        canvas.drawPath(wave, filigreePaint);
      }

      // Inner thick metallic gold bevel ring.
      canvas.drawCircle(
        center,
        r * .74,
        Paint()
          ..shader = goldSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .06,
      );

      // Tiny 3-point royal crown engraved at 12 o'clock.
      final crownY = center.dy - r * .83;
      final cw = r * .24;
      final ch = r * .13;
      final crown = Path()
        ..moveTo(center.dx - cw / 2, crownY + ch * .4)
        ..lineTo(center.dx - cw * .42, crownY - ch * .5)
        ..lineTo(center.dx - cw * .16, crownY + ch * .05)
        ..lineTo(center.dx, crownY - ch * .7)
        ..lineTo(center.dx + cw * .16, crownY + ch * .05)
        ..lineTo(center.dx + cw * .42, crownY - ch * .5)
        ..lineTo(center.dx + cw / 2, crownY + ch * .4)
        ..close();
      canvas.drawPath(
        crown,
        Paint()..color = const Color(0xFFFFEBA8),
      );

      // Tiny golden diamond ornament at 6 o'clock.
      final dy = center.dy + r * .85;
      final dr = r * .07;
      final diamond = Path()
        ..moveTo(center.dx, dy - dr)
        ..lineTo(center.dx + dr * .85, dy)
        ..lineTo(center.dx, dy + dr)
        ..lineTo(center.dx - dr * .85, dy)
        ..close();
      canvas.drawPath(diamond, Paint()..color = const Color(0xFFFFEBA8));
    } else if (tier == _SeatTier.vipGold) {
      // Outer bright gold ring.
      canvas.drawCircle(
        center,
        r * .95,
        Paint()
          ..shader = goldSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .065,
      );
      // Inner gleaming metallic gold bevel ring.
      canvas.drawCircle(
        center,
        r * .81,
        Paint()
          ..shader = goldSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .045,
      );
    } else {
      // Sleek silver-champagne outer ring.
      canvas.drawCircle(
        center,
        r * .94,
        Paint()
          ..shader = silverSweep
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .075,
      );
      // Subtle inner silver rim.
      canvas.drawCircle(
        center,
        r * .80,
        Paint()
          ..color = const Color(0xFFD6CEC0).withValues(alpha: .42)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .035,
      );
    }

    if (roleColor != null && !speaking) {
      canvas.drawCircle(
        center,
        r * .96,
        Paint()
          ..color = roleColor!.withValues(alpha: .72)
          ..style = PaintingStyle.stroke
          ..strokeWidth = r * .04,
      );
    }
    if (activeStroke != null) {
      canvas.drawCircle(center, r * .97, activeStroke);
    }
  }

  @override
  bool shouldRepaint(covariant _RoyalSeatFramePainter old) =>
      old.tier != tier ||
      old.speaking != speaking ||
      old.roleColor != roleColor;
}
