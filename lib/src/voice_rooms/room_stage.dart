part of 'room_screens.dart';

const _roomGold = TomiColors.gold,
    _roomPink = TomiColors.pink,
    _roomCyan = TomiColors.accent;
Color _roomAccent(VoiceRoom r) => switch (r.theme) {
  'rose' => _roomPink,
  'ice' => _roomCyan,
  _ => _roomGold,
};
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
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: TomiColors.surface,
      constraints: const BoxConstraints(maxWidth: 560),
      builder: (sheet) => RoomToolsSheet(
        accent: _roomCyan,
        actions: <(IconData, String, VoidCallback)>[
          if (c.isOwner)
            (
              Icons.person_add_alt_1,
              'دعوة صديق',
              () {
                Navigator.pop(sheet);
                if (room != null)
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
          (
            Icons.qr_code_2,
            'مشاركة الغرفة',
            () {
              Navigator.pop(sheet);
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => ShareCodePage(
                    url: 'tomi://room/${c.active!.id}',
                    title: 'مشاركة الغرفة',
                  ),
                ),
              );
            },
          ),
          if (room?.advanced == true)
            (
              Icons.military_tech_rounded,
              'مستويات الغرفة',
              () {
                Navigator.pop(sheet);
                showRoomLevelsRoadmapSheet(context, room!);
              },
            ),
          (
            Icons.emoji_events_outlined,
            'داعمو الغرفة',
            () {
              Navigator.pop(sheet);
              if (room != null) supporters(room);
            },
          ),
          (
            Icons.poll_outlined,
            'تصويت الغرفة',
            () {
              Navigator.pop(sheet);
              Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CommunityPage(
                    accounts: c.accounts,
                    kind: 'polls',
                    title: 'تصويت الغرفة',
                    roomId: c.active!.id,
                    canCreate: c.isOwner,
                  ),
                ),
              );
            },
          ),
          (
            Icons.casino_outlined,
            'مدار الحظ',
            () {
              Navigator.pop(sheet);
              showLiveRoulette(context, c.accounts, c.active!.id);
            },
          ),
          (
            Icons.info_outline,
            'معلومات الغرفة',
            () {
              Navigator.pop(sheet);
              info();
            },
          ),
          (
            Icons.people_outline,
            'الأعضاء',
            () {
              Navigator.pop(sheet);
              members();
            },
          ),
          (
            Icons.redeem_rounded,
            'الهدايا',
            () {
              Navigator.pop(sheet);
              gifts();
            },
          ),
          (
            Icons.auto_awesome,
            'متجر الغرفة',
            () {
              Navigator.pop(sheet);
              _showRoomShop(context, c);
            },
          ),
          if (c.manage)
            (
              Icons.pan_tool_outlined,
              'طلبات المايك',
              () {
                Navigator.pop(sheet);
                members(requests: true);
              },
            ),
          if (c.canEditRoomBasic)
            (
              Icons.settings_outlined,
              'إعدادات الغرفة',
              () {
                Navigator.pop(sheet);
                settings();
              },
            ),
          (
            Icons.logout_rounded,
            'خروج',
            () {
              Navigator.pop(sheet);
              leave();
            },
          ),
        ],
      ),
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
    final frameSize =
        avatarSize ??
        switch (tier) {
          _SeatTier.royal => 82.0,
          _SeatTier.vipGold => 62.0,
          _SeatTier.silverGold => 46.0,
        };
    final innerDiameter = switch (tier) {
      _SeatTier.royal => frameSize * 0.68,
      _SeatTier.vipGold => frameSize * 0.78,
      _SeatTier.silverGold => frameSize * 0.80,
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
                width: frameSize + 6,
                height: frameSize + 6,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      width: frameSize,
                      height: frameSize,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        boxShadow: [
                          if (active)
                            BoxShadow(
                              color: _roomCyan.withValues(alpha: .48),
                              blurRadius: 16,
                              spreadRadius: 2,
                            )
                          else if (tier == _SeatTier.royal)
                            BoxShadow(
                              color: const Color(0xFFE5B35C).withValues(
                                alpha: .36,
                              ),
                              blurRadius: 18,
                              spreadRadius: 1,
                            )
                          else if (tier == _SeatTier.vipGold)
                            BoxShadow(
                              color: const Color(0xFFE5B35C).withValues(
                                alpha: .26,
                              ),
                              blurRadius: 12,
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
                                  opacity: m == null ? 0.52 : 1,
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
                    if (!owner && roleColor != null)
                      Positioned(
                        top: 0,
                        right: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: TomiColors.background,
                            shape: BoxShape.circle,
                            border: Border.all(color: roleColor, width: 1),
                          ),
                          child: Icon(
                            m!.role == 'deputy'
                                ? Icons.star_rounded
                                : Icons.shield_rounded,
                            size: 10,
                            color: roleColor,
                          ),
                        ),
                      ),
                    if (locked || muted)
                      Positioned(
                        top: 0,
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
                        left: 0,
                        child: Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: const BoxDecoration(
                            color: Color(0xff08182e),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            c.audio?.openMics.contains(m.identity) == true
                                ? Icons.mic
                                : Icons.mic_off,
                            size: compact ? 9.5 : 11.5,
                            color: m.micAllowed ? _roomCyan : _roomPink,
                          ),
                        ),
                      ),
                    if (owner && m == null)
                      const Positioned(
                        bottom: 0,
                        left: 0,
                        child: Icon(Icons.lock, size: 13, color: _roomGold),
                      ),
                  ],
                ),
              ),
              if (person != null || special || locked || muted) ...[
                const SizedBox(height: 2),
                Text(
                  person?.displayName ??
                      (index == -2 ? 'مقعد المرافق' : '${index + 1}'),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: special ? 11.5 : (compact ? 9 : 10),
                    fontWeight: person == null
                        ? FontWeight.w500
                        : FontWeight.w700,
                    color: Colors.white.withValues(
                      alpha: person == null ? 0.68 : 0.96,
                    ),
                  ),
                ),
              ],
              if (person != null && !compact) CharismaBadge(person.identity),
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
                            : 'مدير الغرفة الحالي')
                      : 'مقعد جنب المالك',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 9.5,
                    color: Color(0xFFF3D48B),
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

            final stageContent = Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Tier 1: Dual Ornate Royal Crowned VIP Seats (Owner & Companion)
                Padding(
                  padding: const EdgeInsets.only(top: 4, bottom: 4),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Flexible(
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxWidth: r.companionEnabled ? 132 : 160,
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
                        SizedBox(width: compact ? 14 : 24),
                        Flexible(
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 132),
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
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    const Color(0xFF1A1E2A).withValues(alpha: .88),
                    const Color(0xFF111520).withValues(alpha: .92),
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
                ],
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
        return Padding(
          padding: const EdgeInsets.fromLTRB(6, 4, 10, 4),
          child: Column(
            children: [
              Row(
                children: [
                  IconButton(
                    key: const Key('leave-voice-room'),
                    tooltip: 'تصغير الغرفة',
                    visualDensity: VisualDensity.compact,
                    onPressed: minimize,
                    icon: const Icon(
                      Icons.chevron_right_rounded,
                      textDirection: TextDirection.ltr,
                    ),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: info,
                      borderRadius: BorderRadius.circular(22),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              const Color(0xFF1A1D29).withValues(alpha: .9),
                              const Color(0xFF10131C).withValues(alpha: .92),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: const Color(0xFFD9A74A).withValues(alpha: .55),
                          ),
                        ),
                        child: Row(
                          children: [
                            _RoomPicture(r: r, size: 34),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    r.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: TomiColors.text,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Wrap(
                                    spacing: 5,
                                    runSpacing: 2,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if (r.advanced)
                                        RoomLevelBadge(
                                          r.level ?? 1,
                                          compact: true,
                                          onTap: () =>
                                              showRoomLevelsRoadmapSheet(
                                                context,
                                                r,
                                              ),
                                        )
                                      else
                                        const _RoomTierBadge(false),
                                      Text(
                                        '${r.memberCount} حاضر${r.passwordRequired ? ' 🔒' : ''}',
                                        style: const TextStyle(
                                          fontSize: 10,
                                          color: Color(0xFFF3D48B),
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
                  ),
                  if (!compactHeader) ...[
                    const SizedBox(width: 6),
                    RoomSupporterOrbs(
                      supporters: r.topSupporters,
                      onTap: () => supporters(r),
                    ),
                  ],
                  IconButton(
                    tooltip: 'وظائف الغرفة',
                    visualDensity: VisualDensity.compact,
                    onPressed: tools,
                    icon: const Icon(Icons.more_horiz),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Wrap(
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
                  if (r.advanced)
                    InkWell(
                      onTap: () => showRoomLevelsRoadmapSheet(context, r),
                      borderRadius: BorderRadius.circular(10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .22),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          'ID: ${r.publicId ?? '-'} • ${formatCompactCount(r.levelXp)}${r.levelNext == null ? '' : '/${formatCompactCount(r.levelNext!)}'} كارزما',
                          style: const TextStyle(
                            fontSize: 10,
                            color: _roomGold,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    )
                  else
                    const Text(
                      'غرفة مجانية • دخول مفتوح للجميع',
                      style: TextStyle(fontSize: 10, color: _roomGold),
                    ),
                  InkWell(
                    onTap: () => members(),
                    borderRadius: BorderRadius.circular(10),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      child: Text.rich(
                        TextSpan(
                          children: [
                            WidgetSpan(
                              alignment: PlaceholderAlignment.middle,
                              child: Padding(
                                padding: const EdgeInsetsDirectional.only(
                                  end: 4,
                                ),
                                child: Icon(
                                  c.reconnecting
                                      ? Icons.sync
                                      : Icons.people_outline_rounded,
                                  size: 14,
                                  color: _roomCyan,
                                ),
                              ),
                            ),
                            TextSpan(
                              text: c.reconnecting
                                  ? 'جارٍ استعادة الاتصال…'
                                  : '${r.members.where((m) => m.seat == null).length} مشاهد • ${r.mode}',
                              style: const TextStyle(
                                fontSize: 10,
                                color: Color(0xffbad1ef),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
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
            ],
          ),
        );
      },
    );
  }

  Widget chatEvent(RoomEvent e) {
    final gifted = e.kind == 'gift';
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 3.5),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: (gifted ? _roomPink : Colors.black).withValues(
          alpha: gifted ? 0.14 : 0.22,
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: (gifted ? _roomPink : Colors.white).withValues(
            alpha: gifted ? 0.28 : 0.06,
          ),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (e.kind != 'system')
                MediaQuery.withNoTextScaling(
                  child: AccountAvatar(e.actor, size: 23),
                ),
              const SizedBox(width: 7),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    children: [
                      if (e.kind != 'system')
                        TextSpan(
                          text: '${e.actor.displayName}  ',
                          style: const TextStyle(
                            color: _roomGold,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      TextSpan(
                        text: gifted
                            ? 'أرسل ${e.text} ×${e.gift!['quantity']} إلى ${e.recipient?.displayName ?? 'عضو'}'
                            : e.text,
                      ),
                    ],
                  ),
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: e.kind == 'system' ? _roomGold : Colors.white,
                  ),
                ),
              ),
              if (gifted)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: _GiftArt(icon: e.gift!['giftId'] as String, size: 35),
                ),
            ],
          ),
          if (e.image?['url'] != null)
            Padding(
              padding: const EdgeInsets.only(top: 8),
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
                    width: 160,
                    height: 120,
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
              Row(
                children: [
                  _roomTool(Icons.grid_view_rounded, 'وظائف الغرفة', tools),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 2),
                    child: Tooltip(
                      message: 'الهدايا',
                      child: InkWell(
                        onTap: () => gifts(),
                        customBorder: const CircleBorder(),
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: const LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: [Color(0xFF2B2216), Color(0xFF141720)],
                            ),
                            border: Border.all(
                              color: const Color(0xFFF3D48B),
                              width: 1.4,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFE5B35C).withValues(
                                  alpha: .36,
                                ),
                                blurRadius: 10,
                              ),
                            ],
                          ),
                          child: const Icon(
                            Icons.card_giftcard_rounded,
                            size: 20,
                            color: Color(0xFFF6D98E),
                          ),
                        ),
                      ),
                    ),
                  ),
                  if (!r.imagesDisabled)
                    _roomTool(
                      Icons.add_photo_alternate_outlined,
                      'إرسال صورة',
                      sendingImage || c.busy ? null : picture,
                    ),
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
                      style: const TextStyle(fontSize: 12.5),
                      maxLength: 500,
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: r.chatDisabled && !c.manage
                            ? 'الدردشة مقفلة'
                            : 'اكتب رسالة…',
                        isDense: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 10,
                        ),
                        filled: true,
                        fillColor: const Color(0xFF161A25).withValues(alpha: .92),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide.none,
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: BorderSide(
                            color: const Color(0xFFD9A74A).withValues(alpha: .42),
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(22),
                          borderSide: const BorderSide(
                            color: Color(0xFFF3D48B),
                          ),
                        ),
                        suffixIcon: IconButton(
                          tooltip: c.pendingMessage != null
                              ? 'إعادة إرسال الرسالة'
                              : 'إرسال',
                          onPressed: c.busy ? null : send,
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            c.pendingMessage != null
                                ? Icons.refresh_rounded
                                : Icons.send_rounded,
                            size: 17,
                            color: const Color(0xFFF3D48B),
                          ),
                        ),
                      ),
                    ),
                  ),
                  _roomTool(
                    request
                        ? (requested ? Icons.pan_tool : Icons.pan_tool_outlined)
                        : (c.microphoneOn ? Icons.mic : Icons.mic_off),
                    request
                        ? (requested ? 'إلغاء طلب المايك' : 'طلب المايك')
                        : (c.microphoneOn ? 'كتم المايك' : 'فتح المايك'),
                    c.busy || c.micBusy ? null : microphone,
                    color: c.microphoneOn ? _roomCyan : Colors.white,
                    buttonKey: request
                        ? const Key('room-request-mic')
                        : const Key('room-microphone'),
                  ),
                  _roomTool(
                    c.speakerOn
                        ? Icons.volume_up_outlined
                        : Icons.hearing_outlined,
                    'مخرج الصوت',
                    c.toggleSpeaker,
                  ),
                ],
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

Widget _roomTool(
  IconData icon,
  String label,
  VoidCallback? tap, {
  Color color = Colors.white,
  Key? buttonKey,
}) => SizedBox(
  width: 39,
  child: IconButton(
    key: buttonKey,
    tooltip: label,
    onPressed: tap,
    padding: EdgeInsets.zero,
    icon: Icon(icon, size: 22, color: tap == null ? Colors.white30 : color),
  ),
);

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
      borderRadius: BorderRadius.circular(size * .28),
      gradient: LinearGradient(
        colors: [_roomAccent(r), const Color(0xff5772c6)],
      ),
    ),
    child: Icon(
      switch (r.picture) {
        'moon' => Icons.nightlight_round,
        'crown' => Icons.workspace_premium_rounded,
        'game' => Icons.sports_esports_rounded,
        'music' => Icons.music_note_rounded,
        _ => Icons.headphones_rounded,
      },
      size: size * .55,
      color: Colors.white,
    ),
  );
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
