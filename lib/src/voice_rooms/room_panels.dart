part of 'room_screens.dart';

Future<String?> _roomText(
  BuildContext context,
  String title,
  String value, {
  bool secret = false,
  int max = 64,
}) async {
  final text = TextEditingController(text: value);
  var obscure = secret;
  final result = await showDialog<String>(
    context: context,
    builder: (dialog) => Theme(
      data: TomiTheme.dark(),
      child: StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          backgroundColor: const Color(0xFF121622),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: const Color(0xFFD9A74A).withValues(alpha: .42),
              width: 1.1,
            ),
          ),
          titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          contentPadding: const EdgeInsets.fromLTRB(20, 6, 20, 12),
          actionsPadding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          title: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(11),
                  color: const Color(0xFFD9A74A).withValues(alpha: .15),
                  border: Border.all(
                    color: const Color(0xFFD9A74A).withValues(alpha: .42),
                  ),
                ),
                child: Icon(
                  secret
                      ? Icons.lock_outline_rounded
                      : Icons.edit_note_rounded,
                  color: const Color(0xFFF6D379),
                  size: 20,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          content: TextField(
            controller: text,
            autofocus: true,
            obscureText: secret && obscure,
            maxLength: max,
            minLines: secret ? 1 : (max > 100 ? 2 : 1),
            maxLines: secret ? 1 : (max > 100 ? 4 : 1),
            style: const TextStyle(color: Colors.white, fontSize: 14.5),
            decoration: InputDecoration(
              filled: true,
              fillColor: const Color(0xFF0B0E15),
              hintText: secret ? '4 إلى 64 حرفًا' : null,
              hintStyle: const TextStyle(color: Color(0xFF7B8499)),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide(
                  color: Colors.white.withValues(alpha: .14),
                ),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(
                  color: Color(0xFFD9A74A),
                  width: 1.4,
                ),
              ),
              suffixIcon: secret
                  ? IconButton(
                      tooltip: obscure ? 'إظهار كلمة المرور' : 'إخفاء كلمة المرور',
                      onPressed: () =>
                          setDialogState(() => obscure = !obscure),
                      icon: Icon(
                        obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: const Color(0xFFF3D48B),
                        size: 20,
                      ),
                    )
                  : null,
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFFB5AEA0),
              ),
              child: const Text('إلغاء'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFD9A74A),
                foregroundColor: const Color(0xFF211504),
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                textStyle: const TextStyle(fontWeight: FontWeight.w900),
              ),
              onPressed: () => Navigator.pop(dialog, text.text),
              child: const Text('حفظ'),
            ),
          ],
        ),
      ),
    ),
  );
  // A dialog's reverse transition still reads its controller for one frame.
  WidgetsBinding.instance.addPostFrameCallback((_) => text.dispose());
  return result;
}

Future<String?> _roomChoice(
  BuildContext context,
  String title,
  List<String> options,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0xFF0E1119),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  showDragHandle: true,
  builder: (sheet) => Theme(
    data: TomiTheme.dark(),
    child: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16.5,
                  color: Color(0xFFF6D379),
                ),
              ),
            ),
            const Divider(color: Colors.white12, height: 14),
            for (final option in options)
              Padding(
                padding: const EdgeInsets.only(bottom: 7),
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: () => Navigator.pop(sheet, option),
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF151924),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              option.contains('إزالة') ||
                                  option.contains('إلغاء')
                              ? TomiColors.pink.withValues(alpha: .35)
                              : Colors.white.withValues(alpha: .08),
                        ),
                      ),
                      child: Text(
                        option,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                          color:
                              option.contains('إزالة') ||
                                  option.contains('إلغاء')
                              ? TomiColors.pink
                              : Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 6),
            OutlinedButton(
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFD6CEC0),
                side: BorderSide(
                  color: const Color(0xFFD9A74A).withValues(alpha: .34),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                padding: const EdgeInsets.symmetric(vertical: 11),
              ),
              onPressed: () => Navigator.pop(sheet),
              child: const SizedBox(
                width: double.infinity,
                child: Text(
                  'رجوع',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  ),
);

Future<void> _memberActions(
  BuildContext context,
  VoiceRoomsController c,
  VoiceMember m, {
  VoidCallback? onGift,
}) async {
  final me = c.me, room = c.active;
  if (me == null || room == null) return;
  final canMod = c.canModerate(m);
  final choices = <String>[
    if (m.user.id != me.user.id) 'عرض الحساب',
    'إرسال هدية',
    if (canMod && m.requestedAt != null) ...['قبول طلب المايك', 'رفض الطلب'],
    if (canMod && m.seat != null) ...[
      if (room.seatMuted(m.seat!) == true) 'إلغاء كتم المقعد',
      if (room.seatLocked(m.seat!) == true) 'فتح قفل المقعد',
      m.micAllowed ? 'كتم المايك بالإدارة' : 'السماح بفتح المايك',
      'إنزال إلى المستمعين',
    ],
    if (canMod && c.isOwner && room.advanced)
      m.role == 'deputy' ? 'إلغاء نائب الروم' : 'تعيين نائب روم',
    if (canMod && c.canManageModerators && room.advanced && m.role != 'deputy')
      m.role == 'moderator' ? 'إلغاء الإشراف' : 'تعيين مشرف',
    if (canMod) 'إزالة من الغرفة',
  ];
  final choice = await _roomChoice(
    context,
    '${m.user.displayName} • ${m.roleLabel}',
    choices,
  );
  if (choice == null || !context.mounted) return;
  if (choice == 'عرض الحساب') {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            UserAccountPage(accounts: c.accounts, initialUser: m.user),
      ),
    );
    return;
  }
  if (choice == 'إرسال هدية') {
    if (onGift != null)
      onGift();
    else
      await _showRoomGifts(context, c, m.user.id);
    return;
  }
  if (choice == 'إلغاء كتم المقعد' || choice == 'فتح قفل المقعد') {
    await c.action(
      'seat-control',
      body: {
        'seat': m.seat,
        'operation': choice == 'إلغاء كتم المقعد' ? 'allow' : 'unlock',
      },
    );
    return;
  }
  final operation = switch (choice) {
    'قبول طلب المايك' => 'approve',
    'رفض الطلب' => 'reject',
    'كتم المايك بالإدارة' => 'mute',
    'السماح بفتح المايك' => 'allow-mic',
    'إنزال إلى المستمعين' => 'lower',
    'تعيين نائب روم' => 'promote-deputy',
    'إلغاء نائب الروم' => 'demote-deputy',
    'تعيين مشرف' => 'promote',
    'إلغاء الإشراف' => 'demote',
    _ => 'kick',
  };
  if (operation == 'kick') {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: Text('إزالة ${m.user.displayName}؟'),
        content: const Text(
          'يبقى بالقائمة السوداء إلى أن تسمح الإدارة له بالرجوع.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('إزالة'),
          ),
        ],
      ),
    );
    if (yes != true) return;
  }
  await c.moderate(m, operation);
}

Widget _rolePill(VoiceMember m) {
  final (label, color) = switch (m.role) {
    'owner' => ('المالك', TomiColors.gold),
    'deputy' => ('نائب الروم', TomiColors.violet),
    'moderator' => ('مشرف', TomiColors.accent),
    _ => (
      m.seat == null ? 'مشاهد' : 'متحدث',
      m.seat == null ? TomiColors.muted : TomiColors.accentSoft,
    ),
  };
  return Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .15),
      borderRadius: BorderRadius.circular(TomiRadius.pill),
      border: Border.all(color: color.withValues(alpha: .35)),
    ),
    child: Text(
      label,
      style: TextStyle(
        color: color,
        fontSize: 10.5,
        fontWeight: FontWeight.w800,
      ),
    ),
  );
}

class _RoomMembers extends StatelessWidget {
  const _RoomMembers({required this.c, this.requests = false});
  final VoiceRoomsController c;
  final bool requests;
  @override
  Widget build(BuildContext context) => Theme(
    data: TomiTheme.dark(),
    child: AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final members =
            c.active?.members
                .where((m) => !requests || m.requestedAt != null)
                .toList() ??
            [];
        if (requests) {
          members.sort(
            (a, b) => (a.requestedAt ?? '').compareTo(b.requestedAt ?? ''),
          );
        } else {
          members.sort((a, b) => b.roleRank.compareTo(a.roleRank));
        }
        final speakers = members.where((m) => m.seat != null).length;
        final viewers = members.length - speakers;
        return SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .72,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          requests
                              ? 'انتظار المايك • ${members.length}'
                              : 'الحاضرون • ${members.length}',
                          style: const TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w800,
                            color: TomiColors.text,
                          ),
                        ),
                      ),
                      if (!requests)
                        TinyLabel('$speakers مايك • $viewers مشاهد'),
                    ],
                  ),
                ),
                if (members.isEmpty)
                  const Padding(
                    padding: EdgeInsets.all(24),
                    child: Text(
                      'ماكو طلبات مايك حاليًا.',
                      style: TextStyle(color: TomiColors.muted),
                    ),
                  ),
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    children: [
                      for (final m in members)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: TomiCard(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            child: ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: MediaQuery.withNoTextScaling(
                                child: AccountAvatar(m.user, size: 40),
                              ),
                              title: Text(
                                requests
                                    ? '${members.indexOf(m) + 1}. ${m.user.displayName}'
                                    : m.user.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Padding(
                                padding: const EdgeInsets.only(top: 4),
                                child: Wrap(
                                  spacing: 6,
                                  runSpacing: 4,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    _rolePill(m),
                                    CharismaBadge(m.user.identity),
                                  ],
                                ),
                              ),
                              trailing: requests
                                  ? IconButton(
                                      tooltip: 'قبول طلب المايك',
                                      onPressed: c.busy
                                          ? null
                                          : () => c.moderate(m, 'approve'),
                                      icon: const Icon(
                                        Icons.check_circle_outline,
                                        color: _roomCyan,
                                      ),
                                    )
                                  : const Icon(
                                      Icons.more_vert_rounded,
                                      size: 18,
                                      color: TomiColors.muted,
                                    ),
                              onTap: () => _memberActions(context, c, m),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                if (c.error != null)
                  Padding(
                    padding: const EdgeInsets.all(12),
                    child: Text(
                      c.error!,
                      style: const TextStyle(color: _roomPink),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );
}

class _GiftArt extends StatelessWidget {
  const _GiftArt({required this.icon, this.size = 56});
  final String icon;
  final double size;
  @override
  Widget build(BuildContext context) {
    final (glyph, color) = switch (icon) {
      'rose' => (Icons.local_florist_rounded, const Color(0xffff81b1)),
      'blue_rose' => (Icons.local_florist_rounded, const Color(0xff7dd3fc)),
      'heart' => (Icons.favorite_rounded, const Color(0xffff6199)),
      'applause' => (Icons.celebration_rounded, const Color(0xfff6cd75)),
      'cake' => (Icons.cake_rounded, const Color(0xffffa6cb)),
      'diamond' => (Icons.diamond_rounded, const Color(0xff79e6ff)),
      'crown' => (Icons.workspace_premium_rounded, const Color(0xffffd777)),
      'car' => (Icons.directions_car_filled_rounded, const Color(0xffff8eab)),
      'bow' => (Icons.gps_fixed_rounded, const Color(0xfff6d379)),
      'cat' => (Icons.pets_rounded, const Color(0xfffbbf24)),
      'hourglass' => (Icons.hourglass_bottom_rounded, const Color(0xffc084fc)),
      'phoenix' => (Icons.local_fire_department_rounded, const Color(0xff38bdf8)),
      'throne' => (Icons.chair_rounded, const Color(0xfff87171)),
      'grimoire' => (Icons.menu_book_rounded, const Color(0xffa78bfa)),
      'king_throne' => (Icons.king_bed_rounded, const Color(0xfffde047)),
      _ => (Icons.rocket_launch_rounded, const Color(0xffb7a0ff)),
    };
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: size * .8,
            height: size * .8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  color.withValues(alpha: .25),
                  color.withValues(alpha: 0),
                ],
              ),
            ),
          ),
          Transform.rotate(
            angle: icon == 'rocket' ? -.2 : 0,
            child: Icon(
              glyph,
              size: size * .7,
              color: color,
              shadows: [
                Shadow(
                  color: color.withValues(alpha: .4),
                  blurRadius: 14,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
          ),
          Positioned(
            top: size * .03,
            right: size * .08,
            child: Icon(
              Icons.auto_awesome,
              size: size * .17,
              color: Colors.white70,
            ),
          ),
        ],
      ),
    );
  }
}

Future<void> _showRoomGifts(
  BuildContext context,
  VoiceRoomsController c, [
  String? recipient,
]) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  backgroundColor: const Color(0xFF12151E),
  showDragHandle: true,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder: (_) => Theme(
    data: TomiTheme.dark(),
    child: Material(
      color: const Color(0xFF12151E),
      child: _RoomGiftSheet(c: c, recipient: recipient),
    ),
  ),
);

class _RoomGiftSheet extends StatefulWidget {
  const _RoomGiftSheet({required this.c, this.recipient});
  final VoiceRoomsController c;
  final String? recipient;
  @override
  State<_RoomGiftSheet> createState() => _RoomGiftSheetState();
}

class _RoomGiftSheetState extends State<_RoomGiftSheet> {
  VoiceRoomsController get c => widget.c;
  String? recipient, gift;
  int quantity = 1;
  String audience = 'person';
  bool anonymous = false;

  @override
  void initState() {
    super.initState();
    recipient = widget.recipient;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(c.loadGifts());
    });
  }

  String _formatCharismaBonus(double v) =>
      v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1);

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final members = c.active?.members.toList() ?? [];
      final pending = c.pendingGift;
      final selectedAudience = pending?['audience'] as String? ?? audience;
      final targetCount = selectedAudience == 'person'
          ? 1
          : members
                .where(
                  (m) =>
                      selectedAudience == 'all' ||
                      (selectedAudience == 'mics'
                          ? m.seat != null
                          : m.seat == null),
                )
                .length;
      final selectedRecipient =
          pending?['recipientId'] as String? ??
          recipient ??
          members.firstOrNull?.user.id;
      final selectedGift =
          pending?['giftId'] as String? ?? gift ?? c.gifts.firstOrNull?.id;
      final selected = c.gifts.where((g) => g.id == selectedGift).firstOrNull;
      final count = (pending?['quantity'] as int?) ?? quantity;
      final large =
          MediaQuery.textScalerOf(context).scale(14) > 20 ||
          MediaQuery.sizeOf(context).height < 500;
      final charismaTotal = selected == null
          ? 0.0
          : selected.charisma * count * targetCount;

      final children = <Widget>[
        // Royal Header Banner with recipient avatars & audience icons (Image 5)
        Container(
          margin: const EdgeInsets.fromLTRB(12, 0, 12, 6),
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF3A1A14), Color(0xFF1A161A), Color(0xFF141822)],
            ),
            border: Border.all(
              color: const Color(0xFFD9A74A).withValues(alpha: .35),
            ),
          ),
          child: Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: large ? 76 : 62,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      for (final m in members)
                        Padding(
                          padding: const EdgeInsetsDirectional.only(end: 8),
                          child: InkWell(
                            key: Key('gift-recipient-${m.user.id}'),
                            onTap: pending != null
                                ? null
                                : () => setState(() {
                                    audience = 'person';
                                    recipient = m.user.id;
                                  }),
                            borderRadius: BorderRadius.circular(24),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Stack(
                                  alignment: Alignment.topCenter,
                                  clipBehavior: Clip.none,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(2.5),
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        border: Border.all(
                                          color: selectedAudience == 'person' &&
                                                  selectedRecipient == m.user.id
                                              ? const Color(0xFFF6D379)
                                              : Colors.white24,
                                          width: 1.8,
                                        ),
                                      ),
                                      child: MediaQuery.withNoTextScaling(
                                        child: AccountAvatar(m.user, size: 36),
                                      ),
                                    ),
                                    if (selectedAudience == 'person' &&
                                        selectedRecipient == m.user.id)
                                      const Positioned(
                                        top: -7,
                                        child: Icon(
                                          Icons.workspace_premium_rounded,
                                          size: 13,
                                          color: Color(0xFFFDE047),
                                        ),
                                      ),
                                  ],
                                ),
                                const SizedBox(height: 2),
                                SizedBox(
                                  width: 48,
                                  child: Text(
                                    m.user.id == c.accounts.user?.id
                                        ? 'نفسي'
                                        : m.user.displayName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      fontSize: 9.5,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 6),
              // Quick audience toggle icons: Mics (sofa) & All Room (home)
              _audienceIconBtn(
                icon: Icons.chair_rounded,
                tooltip: 'كل المايكات',
                selected: selectedAudience == 'mics',
                onTap: pending != null
                    ? null
                    : () => setState(
                        () => audience =
                            selectedAudience == 'mics' ? 'person' : 'mics',
                      ),
              ),
              const SizedBox(width: 6),
              _audienceIconBtn(
                icon: Icons.home_rounded,
                tooltip: 'كل الغرفة',
                selected: selectedAudience == 'all',
                onTap: pending != null
                    ? null
                    : () => setState(
                        () => audience =
                            selectedAudience == 'all' ? 'person' : 'all',
                      ),
              ),
            ],
          ),
        ),
        // Tab bar: هدية + عملات تجريبية
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
          child: Row(
            children: [
              Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'هدية',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFFF6D379),
                    ),
                  ),
                  const SizedBox(height: 3),
                  Container(
                    width: 28,
                    height: 2.5,
                    decoration: BoxDecoration(
                      color: const Color(0xFFF6D379),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ],
              ),
              const SizedBox(width: 12),
              const Expanded(
                child: Text(
                  'عملات تجريبية',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
                ),
              ),
              IconButton(
                tooltip: 'تحديث الهدايا والرصيد',
                visualDensity: VisualDensity.compact,
                onPressed: c.extrasLoading ? null : c.loadGifts,
                icon: const Icon(Icons.refresh_rounded, size: 18),
              ),
            ],
          ),
        ),
        if (c.extrasLoading)
          const LinearProgressIndicator(minHeight: 2, color: Color(0xFFF6D379)),
        // Charisma conversion hint strip
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  selected != null
                      ? 'سيحصل المستلم على كاريزما +${_formatCharismaBonus(charismaTotal)}، والغرفة تترقى بالكاريزما (20%)'
                      : 'كل هدية تمنح 20% كاريزما للمستلم والغرفة',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFFD6CEC0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              const Icon(
                Icons.help_outline_rounded,
                size: 16,
                color: Color(0xFFF3D48B),
              ),
            ],
          ),
        ),
        Expanded(
          child: c.gifts.isEmpty
              ? Center(child: Text(c.error ?? 'جارٍ تحميل الهدايا…'))
              : LayoutBuilder(
                  builder: (context, box) {
                    final columns =
                        box.maxWidth < 330 ||
                            MediaQuery.textScalerOf(context).scale(14) > 20
                        ? 2
                        : 4;
                    return GridView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: columns,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        mainAxisExtent:
                            MediaQuery.textScalerOf(context).scale(14) > 20
                            ? 156
                            : 122,
                      ),
                      itemCount: c.gifts.length,
                      itemBuilder: (context, i) {
                        final g = c.gifts[i], isSelected = selectedGift == g.id;
                        return InkWell(
                          key: Key('gift-${g.id}'),
                          onTap: pending != null
                              ? null
                              : () => setState(() => gift = g.id),
                          borderRadius: BorderRadius.circular(14),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 4,
                              vertical: 6,
                            ),
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? const Color(0xFF282114)
                                  : const Color(0xFF1A1E2A),
                              borderRadius: BorderRadius.circular(14),
                              border: Border.all(
                                color: isSelected
                                    ? const Color(0xFFF3C969)
                                    : Colors.white.withValues(alpha: .08),
                                width: isSelected ? 1.5 : 1,
                              ),
                              boxShadow: isSelected
                                  ? [
                                      BoxShadow(
                                        color: const Color(0xFFE5B35C)
                                            .withValues(alpha: .28),
                                        blurRadius: 10,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                _GiftArt(icon: g.icon, size: 50),
                                const SizedBox(height: 3),
                                Text(
                                  g.name,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                    height: 1.15,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Text(
                                      '${g.price}',
                                      style: const TextStyle(
                                        fontSize: 11,
                                        color: Color(0xFFF3D48B),
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                    const SizedBox(width: 3),
                                    const Icon(
                                      Icons.monetization_on_rounded,
                                      size: 12,
                                      color: Color(0xFFF6D379),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
        ),
        if (c.error != null && c.gifts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
            child: Text(
              c.error!,
              style: const TextStyle(fontSize: 11.5, color: _roomPink),
            ),
          ),
        if (pending != null)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
            child: Text(
              c.pendingGiftRoom != c.active?.id
                  ? 'ارجع للغرفة السابقة لتأكيد الهدية العالقة.'
                  : 'إرسال سابق ينتظر التأكيد؛ المحاولة تعيد نفس الطلب.',
              style: const TextStyle(fontSize: 11, color: _roomGold),
            ),
          ),
        // Bottom Dock: Balance (+coins), Mask toggle, Quantity dropdown, Golden Send pill
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
          decoration: BoxDecoration(
            color: const Color(0xFF0E1118),
            border: Border(
              top: BorderSide(color: Colors.white.withValues(alpha: .08)),
            ),
          ),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              InkWell(
                onTap: () => _roomWallet(context, c),
                borderRadius: BorderRadius.circular(20),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1A1E2A),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: const Color(0xFFD9A74A).withValues(alpha: .42),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.add,
                        size: 15,
                        color: Color(0xFFF6D379),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        '${c.coins}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.monetization_on_rounded,
                        size: 15,
                        color: Color(0xFFF6D379),
                      ),
                    ],
                  ),
                ),
              ),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  IconButton(
                    tooltip: 'إخفاء الهوية',
                    visualDensity: VisualDensity.compact,
                    onPressed: () => setState(() => anonymous = !anonymous),
                    icon: Icon(
                      Icons.masks_rounded,
                      size: 20,
                      color: anonymous
                          ? const Color(0xFFF6D379)
                          : const Color(0xFF64748B),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    decoration: BoxDecoration(
                      color: const Color(0xFF1A1E2A),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: Colors.white12),
                    ),
                    child: DropdownButton<int>(
                      value: count,
                      isDense: true,
                      dropdownColor: const Color(0xFF1A1E2A),
                      underline: const SizedBox(),
                      items: [1, 10, 99]
                          .map(
                            (v) => DropdownMenuItem(
                              value: v,
                              child: Text(
                                '$v',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          )
                          .toList(),
                      onChanged: pending != null
                          ? null
                          : (v) {
                              if (v != null) setState(() => quantity = v);
                            },
                    ),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFFDE68A), Color(0xFFD99A2E)],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFE5B35C).withValues(alpha: .4),
                          blurRadius: 10,
                        ),
                      ],
                    ),
                    child: FilledButton(
                      key: const Key('send-room-gift'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: const Color(0xFF281A04),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 9,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(22),
                        ),
                      ),
                      onPressed:
                          c.busy ||
                              (pending != null &&
                                  c.pendingGiftRoom != c.active?.id) ||
                              selected == null ||
                              selectedRecipient == null ||
                              (selectedAudience == 'person' &&
                                  !members.any(
                                    (m) => m.user.id == selectedRecipient,
                                  )) ||
                              targetCount == 0
                          ? null
                          : () async {
                              final ok = await c.sendGift(
                                pending?['recipientId'] as String? ??
                                    recipient ??
                                    selectedRecipient,
                                pending?['giftId'] as String? ??
                                    gift ??
                                    selected.id,
                                pending?['quantity'] as int? ?? quantity,
                                audience: selectedAudience,
                              );
                              if (ok && context.mounted) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'وصل الدعم وانضافت الكارزما للغرفة والمستلمين.',
                                    ),
                                  ),
                                );
                              }
                            },
                      child: Text(
                        c.busy
                            ? 'إرسال…'
                            : pending != null
                            ? 'إعادة'
                            : 'إرسال',
                        style: const TextStyle(
                          fontWeight: FontWeight.w900,
                          fontSize: 13.5,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ];
      final column = Column(
        mainAxisSize: large ? MainAxisSize.min : MainAxisSize.max,
        children: [
          for (final child in children)
            if (large && child is Expanded)
              SizedBox(height: 310, child: child.child)
            else
              child,
        ],
      );
      return SafeArea(
        child: SizedBox(
          height: MediaQuery.sizeOf(context).height * (large ? 0.9 : 0.72),
          child: large ? SingleChildScrollView(child: column) : column,
        ),
      );
    },
  );

  Widget _audienceIconBtn({
    required IconData icon,
    required String tooltip,
    required bool selected,
    required VoidCallback? onTap,
  }) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 34,
        height: 34,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: selected
              ? const Color(0xFFF3C969).withValues(alpha: .22)
              : Colors.white.withValues(alpha: .08),
          border: Border.all(
            color: selected ? const Color(0xFFF6D379) : Colors.white24,
            width: 1.2,
          ),
        ),
        child: Icon(
          icon,
          size: 17,
          color: selected ? const Color(0xFFF6D379) : Colors.white70,
        ),
      ),
    ),
  );
}

Future<void> _roomWallet(
  BuildContext context,
  VoiceRoomsController c,
) => showModalBottomSheet<void>(
  context: context,
  showDragHandle: true,
  isScrollControlled: true,
  backgroundColor: TomiColors.surface,
  builder: (_) => Theme(
    data: TomiTheme.dark(),
    child: AnimatedBuilder(
      animation: c,
      builder: (context, _) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(
                Icons.account_balance_wallet_outlined,
                size: 40,
                color: _roomGold,
              ),
              const SizedBox(height: 12),
              Text(
                '${c.coins} عملة',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 27,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'رصيد تجريبي للهدايا، بدون شراء أو تحويل لأموال. تحصل على 1000 عملة مرة واحدة و500 كل 24 ساعة.',
                textAlign: TextAlign.center,
                style: TextStyle(height: 1.7, color: TomiColors.muted),
              ),
              if (c.nextClaim != null)
                Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                    'المكافأة القادمة: ${_roomDate(c.nextClaim!)}',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: TomiColors.muted),
                  ),
                ),
              FilledButton(
                onPressed: c.busy ? null : c.claimCoins,
                child: const Text('استلام المكافأة اليومية'),
              ),
              if (c.notice != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(c.notice!, textAlign: TextAlign.center),
                ),
              if (c.error != null) AccountErrorMessage(c.error!),
            ],
          ),
        ),
      ),
    ),
  ),
);

String _roomDate(String raw) {
  final d = DateTime.tryParse(raw)?.toLocal();
  return d == null
      ? raw
      : '${d.year}/${d.month}/${d.day}  ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
}

class _RoomInfo extends StatelessWidget {
  const _RoomInfo({required this.c});
  final VoiceRoomsController c;

  @override
  Widget build(BuildContext context) => Theme(
    data: TomiTheme.dark(),
    child: AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final r = c.active;
        if (r == null) return const SizedBox.shrink();
        final staff = <VoiceMember>[
          if (r.members.any((m) => m.role == 'owner'))
            ...r.members.where((m) => m.role == 'owner'),
          ...r.members.where((m) => m.role == 'deputy'),
          ...r.members.where((m) => m.role == 'moderator'),
        ];
        final onlineCount = r.memberCount;
        final totalCount = math.max(r.totalMembers, onlineCount);
        final levelNum = r.advanced ? (r.level ?? 1) : 1;
        final todayXp = r.todayXp;
        final xpProgress = (todayXp / 100).clamp(0.0, 1.0);
        final compact =
            MediaQuery.sizeOf(context).width < 340 ||
            MediaQuery.textScalerOf(context).scale(14) > 20;

        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(18, 2, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Top Row: Square Room Logo (Right) + Purple Heart, Settings & Share Circles (Left)
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _RoomPicture(r: r, size: 68),
                    const Spacer(),
                    InkWell(
                      onTap: c.preferenceBusy.contains(r.id)
                          ? null
                          : () => c.setPreference(
                              r,
                              following: !r.following,
                              favorite: !r.following ? true : r.favorite,
                            ),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: r.following
                              ? const LinearGradient(
                                  colors: [
                                    Color(0xFFA855F7),
                                    Color(0xFF7E22CE),
                                  ],
                                )
                              : null,
                          color: r.following
                              ? null
                              : const Color(0xFF281D38),
                          border: Border.all(
                            color: const Color(
                              0xFFC084FC,
                            ).withValues(alpha: .72),
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(
                                0xFFA855F7,
                              ).withValues(alpha: .35),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                        child: Icon(
                          r.following
                              ? Icons.favorite_rounded
                              : Icons.favorite_border_rounded,
                          size: 19,
                          color: const Color(0xFFE9D5FF),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (c.canEditRoomBasic) ...[
                      _infoCircleBtn(
                        tooltip: 'إعدادات الغرفة',
                        icon: Icons.settings_outlined,
                        onTap: () {
                          Navigator.pop(context);
                          Navigator.push<void>(
                            context,
                            MaterialPageRoute(
                              builder: (_) => RoomSettingsPage(controller: c),
                            ),
                          );
                        },
                      ),
                      const SizedBox(width: 8),
                    ],
                    _infoCircleBtn(
                      tooltip: 'مشاركة الغرفة',
                      icon: Icons.ios_share_rounded,
                      onTap: () {
                        Navigator.pop(context);
                        Navigator.push<void>(
                          context,
                          MaterialPageRoute(
                            builder: (_) => ShareCodePage(
                              url: 'tomi://room/${r.id}',
                              title: 'مشاركة الغرفة',
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                // Room Title + ID Copy + Badges (Right) | Golden Level Shield & خبرة اليوم (Left)
                compact
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _infoTitleBlock(context, r),
                          const SizedBox(height: 10),
                          _infoXpShield(context, r, levelNum, todayXp, xpProgress),
                        ],
                      )
                    : Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Expanded(child: _infoTitleBlock(context, r)),
                          const SizedBox(width: 12),
                          _infoXpShield(context, r, levelNum, todayXp, xpProgress),
                        ],
                      ),
                if (staff.isNotEmpty) ...[
                  const SizedBox(height: 18),
                  SizedBox(
                    height: compact ? 136 : 102,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: staff.length,
                      separatorBuilder: (_, _) => const SizedBox(width: 12),
                      itemBuilder: (ctx, i) {
                        final m = staff[i];
                        final (label, color) = switch (m.role) {
                          'owner' => ('مالك الغرفة', const Color(0xFFF3C969)),
                          'deputy' => ('نائب الغرفة', const Color(0xFFA78BFA)),
                          _ => ('مشرف', const Color(0xFF38BDF8)),
                        };
                        return SizedBox(
                          width: 68,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.all(2.2),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: color.withValues(alpha: .85),
                                    width: 1.8,
                                  ),
                                ),
                                child: MediaQuery.withNoTextScaling(
                                  child: AccountAvatar(m.user, size: 46),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                m.user.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1.5,
                                ),
                                decoration: BoxDecoration(
                                  color: color.withValues(alpha: .16),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                    color: color.withValues(alpha: .55),
                                    width: .8,
                                  ),
                                ),
                                child: Text(
                                  label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w800,
                                    color: color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 16),
                // Dual Highlight Cards: اونلاين (Emerald) & الأعضاء (Bronze-Gold)
                Row(
                  children: [
                    Expanded(
                      child: _dualMetricCard(
                        title: 'اونلاين',
                        value: '$onlineCount',
                        bg: const [Color(0xFF0E2C29), Color(0xFF0D1D1E)],
                        border: const Color(0xFF2DD4BF).withValues(alpha: .42),
                        onTap: () {
                          Navigator.pop(context);
                          showModalBottomSheet<void>(
                            context: context,
                            showDragHandle: true,
                            isScrollControlled: true,
                            useSafeArea: true,
                            backgroundColor: TomiColors.surface,
                            builder: (_) => _RoomMembers(c: c),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _dualMetricCard(
                        title: 'الأعضاء',
                        value: '$totalCount',
                        bg: const [Color(0xFF2D2518), Color(0xFF1A1713)],
                        border: const Color(0xFFD9A74A).withValues(alpha: .45),
                        onTap: () {
                          Navigator.pop(context);
                          showModalBottomSheet<void>(
                            context: context,
                            showDragHandle: true,
                            isScrollControlled: true,
                            useSafeArea: true,
                            backgroundColor: TomiColors.surface,
                            builder: (_) => _RoomMembers(c: c),
                          );
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _infoDividerRow('المتابعين', '${r.followers}'),
                const Divider(color: Colors.white12, height: 1),
                _infoDividerRow('منطقة', r.region),
                if (r.announcement.isNotEmpty) ...[
                  const Divider(color: Colors.white12, height: 1),
                  _infoDividerRow('الإشعار', r.announcement),
                ],
                const SizedBox(height: 12),
                // Supporters leaderboard shortcut (preserves test label)
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFF3D48B),
                    side: BorderSide(
                      color: const Color(0xFFD9A74A).withValues(alpha: .45),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(context);
                    showRoomSupportersSheet(context, c.accounts, r);
                  },
                  icon: const Icon(Icons.emoji_events_outlined, size: 18),
                  label: const Text('ترتيب الدعم • أعلى 100'),
                ),
                if (r.ownerId != c.accounts.user?.id)
                  Center(
                    child: TextButton.icon(
                      icon: const Icon(Icons.flag_outlined, size: 16),
                      label: const Text(
                        'إبلاغ إدارة التطبيق',
                        style: TextStyle(fontSize: 12),
                      ),
                      onPressed: () => showReportDialog(
                        context,
                        c.accounts,
                        targetType: 'room',
                        targetId: r.id,
                        title: 'الإبلاغ عن غرفة ${r.title}',
                      ),
                    ),
                  ),
                const SizedBox(height: 10),
                // Full-width Golden انضمام / متابعة CTA button (Image 7)
                DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFFDE68A), Color(0xFFD99A2E)],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFFE5B35C).withValues(alpha: .38),
                        blurRadius: 12,
                      ),
                    ],
                  ),
                  child: FilledButton(
                    key: const Key('room-info-join-follow'),
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.transparent,
                      shadowColor: Colors.transparent,
                      foregroundColor: const Color(0xFF281A04),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(24),
                      ),
                    ),
                    onPressed: c.preferenceBusy.contains(r.id)
                        ? null
                        : () => c.setPreference(
                            r,
                            following: !r.following,
                            favorite: !r.following ? true : r.favorite,
                          ),
                    child: Text(
                      r.following ? 'منضم ومتابع للغرفة ✓' : 'انضمام',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );

  Widget _infoCircleBtn({
    required String tooltip,
    required IconData icon,
    required VoidCallback onTap,
  }) => Tooltip(
    message: tooltip,
    child: InkWell(
      onTap: onTap,
      customBorder: const CircleBorder(),
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: Colors.white.withValues(alpha: .08),
          border: Border.all(color: Colors.white12),
        ),
        child: Icon(icon, size: 18, color: const Color(0xFFD6CEC0)),
      ),
    ),
  );

  Widget _infoTitleBlock(BuildContext context, VoiceRoom r) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        r.title,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(
          fontSize: 21,
          fontWeight: FontWeight.w900,
          color: Colors.white,
        ),
      ),
      const SizedBox(height: 4),
      Wrap(
        spacing: 6,
        runSpacing: 4,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          InkWell(
            onTap: () async {
              final idText = r.publicId ?? r.id;
              await Clipboard.setData(ClipboardData(text: idText));
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('تم نسخ رقم الغرفة.')),
                );
              }
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'ID: ${r.publicId ?? r.id.substring(0, 6)}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF94A3B8),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(width: 4),
                const Icon(
                  Icons.copy_rounded,
                  size: 13,
                  color: Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
          _infoTagPill(r.advanced ? 'الغرف المتقدمة' : 'مجانية'),
          _infoTagPill(r.category),
        ],
      ),
    ],
  );

  Widget _infoTagPill(String text) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: .08),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: Colors.white12),
    ),
    child: Text(
      text,
      style: const TextStyle(
        fontSize: 10,
        color: Color(0xFFD6CEC0),
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _infoXpShield(
    BuildContext context,
    VoiceRoom r,
    int levelNum,
    int todayXp,
    double progress,
  ) {
    final barValue = todayXp > 0 ? math.max(0.14, progress) : 0.08;
    return InkWell(
      key: const Key('room-info-daily-xp'),
      onTap: r.advanced ? () => showRoomLevelsRoadmapSheet(context, r) : null,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topRight,
            end: Alignment.bottomLeft,
            colors: [Color(0xFF28221A), Color(0xFF171513)],
          ),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(
            color: const Color(0xFFD9A74A).withValues(alpha: .38),
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFE5B35C).withValues(alpha: .14),
              blurRadius: 12,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'خبرة اليوم',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFFD6CEC0),
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  Text(
                    formatNumberWithCommas(todayXp),
                    textDirection: TextDirection.ltr,
                    style: const TextStyle(
                      fontSize: 17,
                      color: Color(0xFFF5C451),
                      fontWeight: FontWeight.w900,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    width: 74,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: barValue,
                        minHeight: 4.5,
                        color: const Color(0xFFF3C969),
                        backgroundColor: Colors.white12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            RoomLevelMedallion(levelNum, size: 46),
          ],
        ),
      ),
    );
  }

  Widget _dualMetricCard({
    required String title,
    required String value,
    required List<Color> bg,
    required Color border,
    required VoidCallback onTap,
  }) => InkWell(
    onTap: onTap,
    borderRadius: BorderRadius.circular(16),
    child: Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: bg),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFD6CEC0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_left_rounded,
            size: 20,
            color: Color(0xFFD6CEC0),
          ),
        ],
      ),
    ),
  );

  Widget _infoDividerRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 2),
    child: Row(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13.5,
            color: Color(0xFF94A3B8),
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );
}

class RoomSettingsPage extends StatefulWidget {
  const RoomSettingsPage({super.key, required this.controller});
  final VoiceRoomsController controller;
  @override
  State<RoomSettingsPage> createState() => _RoomSettingsPageState();
}

class _RoomSettingsPageState extends State<RoomSettingsPage> {
  static const _bg = Color(0xFF0B0E15);
  static const _cardBg = Color(0xFF131722);
  static const _gold = Color(0xFFD9A74A);
  static const _goldBright = Color(0xFFF6D379);

  VoiceRoomsController get c => widget.controller;
  bool uploading = false;

  Future<void> edit(
    String title,
    String key,
    String value, {
    int max = 64,
  }) async {
    final result = await _roomText(context, title, value, max: max);
    if (result != null) await c.action('settings', body: {key: result});
  }

  Future<void> choose(String title, String key, List<String> values) async {
    final result = await _roomChoice(context, title, values);
    if (result != null) await c.action('settings', body: {key: result});
  }

  Future<void> chooseMapped(
    String title,
    String key,
    Map<String, String> values,
  ) async {
    final result = await _roomChoice(context, title, values.values.toList());
    if (result != null) {
      await c.action(
        'settings',
        body: {key: values.entries.firstWhere((e) => e.value == result).key},
      );
    }
  }

  Future<void> pickCustomBackground() async {
    setState(() => uploading = true);
    try {
      final f = await c.mediaPicker(
        () => ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1600,
          maxHeight: 2400,
          imageQuality: 88,
        ),
      );
      if (f == null || c.active == null) return;
      final id = await c.uploadRoomImage(await readPickedImage(f));
      if (id != null) {
        await c.action(
          'settings',
          body: {'customBackgroundUploadId': id, 'background': 'custom'},
        );
      }
    } on AccountFailure catch (e) {
      c.error = e.message;
      c.notify();
    } catch (_) {
      c.error = 'تعذّر اختيار خلفية الغرفة المخصصة.';
      c.notify();
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> chooseBackground(VoiceRoom r) async {
    final roomLvl = r.advanced ? (r.level ?? 1) : 1;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFF0E1119),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheet) => Theme(
        data: TomiTheme.dark(),
        child: SafeArea(
          child: SizedBox(
            height: MediaQuery.sizeOf(context).height * .76,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
              children: [
                const Text(
                  'خلفيات الغرفة',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: _goldBright,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'الخلفيات الرسمية من الشركة تفتح في المستويات 2 و4 و6 و7، وخلفية المالك المخصصة تفتح في المستوى 9.',
                  style: TextStyle(
                    color: Color(0xFFB5AEA0),
                    fontSize: 12,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 14),
                for (final bg in roomBackgroundSpecs)
                  Builder(
                    builder: (ctx) {
                      final unlocked =
                          bg.minLevel <= 1 ||
                          (r.advanced && roomLvl >= bg.minLevel);
                      final selected = r.background == bg.id;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            onTap: !unlocked || c.busy || uploading
                                ? null
                                : () async {
                                    Navigator.pop(sheet);
                                    if (bg.custom) {
                                      await pickCustomBackground();
                                    } else {
                                      await c.action(
                                        'settings',
                                        body: {'background': bg.id},
                                      );
                                    }
                                  },
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: _cardBg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(
                                  color: selected
                                      ? _goldBright
                                      : unlocked
                                      ? _gold.withValues(alpha: .22)
                                      : Colors.white10,
                                  width: selected ? 1.4 : 1,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 56,
                                    height: 44,
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.circular(12),
                                      gradient: LinearGradient(
                                        colors: bg.colors,
                                      ),
                                      border: Border.all(
                                        color: Colors.white24,
                                      ),
                                    ),
                                    child: Icon(
                                      bg.custom
                                          ? Icons.add_photo_alternate_rounded
                                          : bg.company
                                          ? Icons.auto_awesome_rounded
                                          : Icons.palette_outlined,
                                      color: Colors.white,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          bg.name,
                                          style: TextStyle(
                                            color: unlocked
                                                ? Colors.white
                                                : const Color(0xFF94A3B8),
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          bg.custom
                                              ? (unlocked
                                                    ? 'مفتوحة • اضغط لرفع صورة من جهازك'
                                                    : 'تفتح لمالك الروم عند المستوى 9')
                                              : bg.company
                                              ? (unlocked
                                                    ? 'خلفية حصرية من الشركة • مفتوحة'
                                                    : 'خلفية شركة • تفتح عند المستوى ${bg.minLevel}')
                                              : 'خلفية أساسية',
                                          style: TextStyle(
                                            fontSize: 11.5,
                                            color: unlocked
                                                ? _goldBright
                                                : const Color(0xFF94A3B8),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (!unlocked)
                                    RoomLevelBadge(bg.minLevel, compact: true)
                                  else if (selected)
                                    const Icon(
                                      Icons.check_circle_rounded,
                                      color: _goldBright,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                if (r.customBackground != null)
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: TomiColors.pink,
                      side: BorderSide(
                        color: TomiColors.pink.withValues(alpha: .42),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    onPressed: c.busy
                        ? null
                        : () async {
                            Navigator.pop(sheet);
                            await c.action(
                              'settings',
                              body: {
                                'customBackgroundUploadId': null,
                                'background': 'ocean',
                              },
                            );
                          },
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('إزالة الخلفية المخصصة'),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> roomImage() async {
    final r = c.active;
    if (r == null) return;
    final choice = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      backgroundColor: const Color(0xFF0E1119),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheet) {
        const presets = [
          ('owner', 'صورة المالك', Icons.person_pin_rounded),
          ('headphones', 'سماعات', Icons.headphones_rounded),
          ('moon', 'قمر', Icons.nightlight_round),
          ('crown', 'تاج', Icons.workspace_premium_rounded),
          ('game', 'ألعاب', Icons.sports_esports_rounded),
          ('music', 'موسيقى', Icons.music_note_rounded),
        ];
        return Theme(
          data: TomiTheme.dark(),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(2.2),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _gold.withValues(alpha: .65),
                            width: 1.2,
                          ),
                        ),
                        child: _RoomPicture(r: r, size: 60),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'صورة الغرفة',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                                color: _goldBright,
                              ),
                            ),
                            SizedBox(height: 2),
                            Text(
                              'اختر صورة من جهازك أو أحد الرموز الملكية الجاهزة.',
                              style: TextStyle(
                                fontSize: 12,
                                color: Color(0xFFB5AEA0),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFF6D379), Color(0xFFC88B2E)],
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: FilledButton.icon(
                      key: const Key('room-photo-upload-btn'),
                      style: FilledButton.styleFrom(
                        backgroundColor: Colors.transparent,
                        shadowColor: Colors.transparent,
                        foregroundColor: const Color(0xFF231604),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                      onPressed: () =>
                          Navigator.pop(sheet, 'اختيار صورة من الهاتف'),
                      icon: const Icon(Icons.add_photo_alternate_rounded),
                      label: const Text(
                        'اختيار صورة من الهاتف',
                        style: TextStyle(fontWeight: FontWeight.w900),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final (id, label, icon) in presets)
                        Builder(
                          builder: (ctx) {
                            final selected =
                                r.image == null && r.picture == id;
                            return InkWell(
                              key: Key('room-photo-preset-$id'),
                              onTap: () => Navigator.pop(sheet, label),
                              borderRadius: BorderRadius.circular(14),
                              child: Container(
                                width:
                                    (MediaQuery.sizeOf(ctx).width - 56) / 2,
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 10,
                                ),
                                decoration: BoxDecoration(
                                  color: selected
                                      ? const Color(0xFF2A2112)
                                      : _cardBg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(
                                    color: selected
                                        ? _goldBright
                                        : Colors.white.withValues(alpha: .10),
                                    width: selected ? 1.3 : 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        borderRadius:
                                            BorderRadius.circular(10),
                                        color: _gold.withValues(
                                          alpha: selected ? .25 : .12,
                                        ),
                                      ),
                                      child: Icon(
                                        icon,
                                        size: 18,
                                        color: _goldBright,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(
                                        label,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w800,
                                          color: selected
                                              ? _goldBright
                                              : Colors.white,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
    if (choice == null || !mounted) return;
    if (choice != 'اختيار صورة من الهاتف') {
      final preset = switch (choice) {
        'صورة المالك' => 'owner',
        'قمر' => 'moon',
        'تاج' => 'crown',
        'ألعاب' => 'game',
        'موسيقى' => 'music',
        _ => 'headphones',
      };
      await c.action(
        'settings',
        body: {'picture': preset, 'imageUploadId': null},
      );
      return;
    }
    setState(() => uploading = true);
    try {
      final f = await c.mediaPicker(
        () => ImagePicker().pickImage(
          source: ImageSource.gallery,
          maxWidth: 1200,
          maxHeight: 1200,
          imageQuality: 88,
        ),
      );
      if (f == null || c.active == null) return;
      final id = await c.uploadRoomImage(await readPickedImage(f));
      if (id != null) await c.action('settings', body: {'imageUploadId': id});
    } on AccountFailure catch (e) {
      c.error = e.message;
      c.notify();
    } catch (_) {
      c.error = 'تعذّر اختيار صورة الغرفة.';
      c.notify();
    } finally {
      if (mounted) setState(() => uploading = false);
    }
  }

  Future<void> password(bool enable) async {
    if (!enable) {
      await c.action('settings', body: {'password': ''});
      return;
    }
    final result = await _roomText(
      context,
      'كلمة مرور الغرفة',
      '',
      secret: true,
    );
    if (result != null) await c.action('settings', body: {'password': result});
  }

  Future<void> administration(String kind) => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => _RoomAdminPage(c: c, kind: kind),
    ),
  );

  Future<void> protectedSeats() => Navigator.push<void>(
    context,
    MaterialPageRoute(
      builder: (_) => Theme(
        data: TomiTheme.dark(),
        child: AnimatedBuilder(
          animation: c,
          builder: (context, _) {
            final r = c.active;
            return Scaffold(
              backgroundColor: _bg,
              appBar: AppBar(
                backgroundColor: _bg,
                title: const Text(
                  'المقاعد المحمية',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: _goldBright,
                  ),
                ),
              ),
              body: r == null
                  ? const Center(child: Text('غادرت الغرفة.'))
                  : ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        _settingsCard([
                          ListTile(
                            leading: _leadingBadge(Icons.workspace_premium_rounded),
                            title: const Text(
                              'مقعد إدارة الغرفة',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            subtitle: Text(
                              r.advanced
                                  ? 'محجوز دائمًا للمالك حتى وهو خارج الغرفة.'
                                  : 'ينتقل تلقائيًا للمدير الجديد عند مغادرة المدير الحالي.',
                              style: const TextStyle(color: Color(0xFFB5AEA0)),
                            ),
                            trailing: const Icon(
                              Icons.lock_rounded,
                              color: _goldBright,
                            ),
                          ),
                          const Divider(color: Colors.white10, height: 1),
                          SwitchListTile(
                            activeThumbColor: _goldBright,
                            activeTrackColor: _gold.withValues(alpha: .42),
                            title: const Text(
                              'مقعد جنب المالك',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                color: Colors.white,
                              ),
                            ),
                            subtitle: Text(
                              r.advanced && !r.companionUnlocked
                                  ? 'يفتح تلقائيًا في الغرف المتقدمة عند الوصول للمستوى 2.'
                                  : 'مقعد مميز بجانب المالك، الدخول إليه بدعوة وموافقة.',
                              style: const TextStyle(color: Color(0xFFB5AEA0)),
                            ),
                            value: r.companionOptionEnabled,
                            onChanged:
                                c.busy || (r.advanced && !r.companionUnlocked)
                                ? null
                                : (v) => c.action(
                                    'settings',
                                    body: {'companionEnabled': v},
                                  ),
                          ),
                        ]),
                      ],
                    ),
            );
          },
        ),
      ),
    ),
  );

  Future<void> closeRoom() async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (dialog) => Theme(
        data: TomiTheme.dark(),
        child: AlertDialog(
          backgroundColor: const Color(0xFF141824),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: BorderSide(
              color: TomiColors.pink.withValues(alpha: .45),
              width: 1.1,
            ),
          ),
          title: const Row(
            children: [
              Icon(Icons.power_settings_new_rounded, color: TomiColors.pink),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                  'إغلاق الغرفة نهائيًا؟',
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          content: const Text(
            'يغادر الجميع وتُحذف الغرفة من القائمة. سجلات الدعم تبقى محفوظة.',
            style: TextStyle(color: Color(0xFFB5AEA0), height: 1.5),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialog, false),
              child: const Text('رجوع'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: TomiColors.pink,
                foregroundColor: Colors.white,
              ),
              onPressed: () => Navigator.pop(dialog, true),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
    if (yes == true) {
      await c.action('close');
      if (c.active == null && mounted) Navigator.pop(context);
    }
  }

  Widget _leadingBadge(IconData icon, {Color color = _goldBright}) => Container(
    width: 34,
    height: 34,
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(10),
      color: color.withValues(alpha: .13),
      border: Border.all(color: color.withValues(alpha: .32), width: .9),
    ),
    child: Icon(icon, size: 18, color: color),
  );

  Widget _settingsCard(List<Widget> children) => Container(
    decoration: BoxDecoration(
      color: _cardBg,
      borderRadius: BorderRadius.circular(18),
      border: Border.all(color: _gold.withValues(alpha: .26), width: 1),
      boxShadow: [
        BoxShadow(
          color: Colors.black.withValues(alpha: .24),
          blurRadius: 12,
          offset: const Offset(0, 4),
        ),
      ],
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      color: Colors.transparent,
      child: Column(children: children),
    ),
  );

  Widget _switchRow({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) => SwitchListTile(
    secondary: _leadingBadge(icon, color: value ? _goldBright : const Color(0xFF94A3B8)),
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    activeThumbColor: _goldBright,
    activeTrackColor: _gold.withValues(alpha: .42),
    inactiveTrackColor: const Color(0xFF23293A),
    title: Text(
      title,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Colors.white,
      ),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(fontSize: 11.2, color: Color(0xFF94A3B8)),
    ),
    value: value,
    onChanged: onChanged,
  );

  Widget row(
    String title,
    String value,
    VoidCallback? tap, {
    Widget? icon,
    IconData? leading,
  }) {
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      leading: leading == null ? null : _leadingBadge(leading),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: Colors.white,
        ),
      ),
      subtitle: compact && icon == null && value.isNotEmpty
          ? Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 11.5, color: Color(0xFFB5AEA0)),
            )
          : null,
      trailing: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: compact ? 84 : 148),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null)
              Flexible(child: icon)
            else if (!compact && value.isNotEmpty)
              Flexible(
                child: Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFB5AEA0),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            const SizedBox(width: 5),
            const Icon(
              Icons.chevron_left_rounded,
              textDirection: TextDirection.ltr,
              size: 19,
              color: Color(0xFFD9A74A),
            ),
          ],
        ),
      ),
      onTap: c.busy || uploading ? null : tap,
    );
  }

  Widget groupTitle(String text, IconData icon) => Padding(
    padding: const EdgeInsets.fromLTRB(6, 16, 6, 8),
    child: Row(
      children: [
        Icon(icon, size: 15, color: _goldBright),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              color: _goldBright,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _statusPill({
    required IconData icon,
    required String label,
    required Color color,
  }) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
    decoration: BoxDecoration(
      color: color.withValues(alpha: .14),
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: color.withValues(alpha: .42), width: .8),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
              color: color,
            ),
          ),
        ),
      ],
    ),
  );

  Widget _heroCard(VoiceRoom r, bool owner) {
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    final photo = InkWell(
      onTap: owner && !c.busy && !uploading ? roomImage : null,
      borderRadius: BorderRadius.circular(20),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: _gold.withValues(alpha: .72),
                width: 1.4,
              ),
              boxShadow: [
                BoxShadow(
                  color: _gold.withValues(alpha: .22),
                  blurRadius: 12,
                ),
              ],
            ),
            child: _RoomPicture(r: r, size: 64),
          ),
          if (owner)
            Positioned(
              bottom: -4,
              left: -4,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [Color(0xFFF6D379), Color(0xFFC88B2E)],
                  ),
                  border: Border.all(color: _bg, width: 1.8),
                ),
                child: const Icon(
                  Icons.camera_alt_rounded,
                  size: 13,
                  color: Color(0xFF231604),
                ),
              ),
            ),
        ],
      ),
    );
    final info = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          r.title,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 5),
        Wrap(
          spacing: 6,
          runSpacing: 5,
          children: [
            InkWell(
              onTap: () async {
                final idText = r.publicId ?? r.id;
                await Clipboard.setData(ClipboardData(text: idText));
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('تم نسخ رقم الغرفة.')),
                  );
                }
              },
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: .07),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.white12),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'ID: ${r.publicId ?? r.id.substring(0, 6)}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        color: Color(0xFFD6CEC0),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    const Icon(
                      Icons.copy_rounded,
                      size: 11,
                      color: _goldBright,
                    ),
                  ],
                ),
              ),
            ),
            _statusPill(
              icon: r.passwordRequired ? Icons.lock_rounded : Icons.public_rounded,
              label: r.passwordRequired ? 'كلمة سر مفعلة' : 'دخول مفتوح',
              color: r.passwordRequired
                  ? const Color(0xFFFBBF24)
                  : const Color(0xFF34D399),
            ),
            _statusPill(
              icon: r.chatDisabled
                  ? Icons.comments_disabled_rounded
                  : Icons.chat_bubble_outline_rounded,
              label: r.chatDisabled ? 'الدردشة معطلة' : 'الدردشة مفعلة',
              color: r.chatDisabled
                  ? TomiColors.pink
                  : const Color(0xFF38BDF8),
            ),
          ],
        ),
      ],
    );
    return Container(
      key: const Key('room-settings-hero'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [Color(0xFF221C14), Color(0xFF131722), Color(0xFF0E121B)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _gold.withValues(alpha: .44), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: _gold.withValues(alpha: .12),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (compact)
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [photo, const SizedBox(height: 10), info],
            )
          else
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [photo, const SizedBox(width: 14), Expanded(child: info)],
            ),
          if (r.advanced) ...[
            const SizedBox(height: 12),
            const Divider(color: Colors.white12, height: 1),
            const SizedBox(height: 10),
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              runSpacing: 6,
              children: [
                RoomLevelBadge(r.level ?? 1, showLabel: true),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: _goldBright,
                    backgroundColor: _gold.withValues(alpha: .12),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                      side: BorderSide(color: _gold.withValues(alpha: .36)),
                    ),
                  ),
                  onPressed: () => showRoomLevelsRoadmapSheet(context, r),
                  icon: const Icon(Icons.auto_awesome_rounded, size: 15),
                  label: const Text(
                    'جدول المزايا',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: TomiTheme.dark(),
    child: AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final r = c.active, owner = c.isOwner, deputy = c.isDeputy;
        return Scaffold(
          backgroundColor: _bg,
          appBar: AppBar(
            backgroundColor: _bg,
            surfaceTintColor: Colors.transparent,
            title: Text(
              deputy ? 'إعدادات نائب الروم' : 'إعدادات الغرفة',
              style: const TextStyle(
                fontSize: 18.5,
                fontWeight: FontWeight.w900,
                color: _goldBright,
              ),
            ),
          ),
          body: r == null
              ? const Center(child: Text('غادرت الغرفة.'))
              : !owner && !deputy
              ? const Center(child: Text('إعدادات الغرفة للمالك أو النائب فقط.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 6, 16, 30),
                  children: [
                    if (c.busy || uploading)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          color: _goldBright,
                          backgroundColor: Color(0xFF1E2332),
                        ),
                      ),
                    if (c.error != null) AccountErrorMessage(c.error!),
                    _heroCard(r, owner),
                    groupTitle('الهوية والمعلومات', Icons.badge_outlined),
                    _settingsCard([
                      row(
                        'اسم الغرفة',
                        r.title,
                        () => edit('اسم الغرفة', 'title', r.title, max: 60),
                        leading: Icons.title_rounded,
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      row(
                        'وصف وإشعار الغرفة',
                        r.announcement.isEmpty
                            ? 'اكتب وصفًا أو ترحيبًا للزوار'
                            : r.announcement,
                        () => edit(
                          'وصف وإشعار الغرفة',
                          'announcement',
                          r.announcement,
                          max: 300,
                        ),
                        leading: Icons.campaign_outlined,
                      ),
                      if (owner) ...[
                        const Divider(color: Colors.white10, height: 1),
                        row(
                          'صورة الغرفة',
                          '',
                          roomImage,
                          icon: _RoomPicture(r: r, size: 34),
                          leading: Icons.image_outlined,
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        row(
                          'وضع الغرفة',
                          r.mode,
                          () => choose('وضع الغرفة', 'mode', [
                            'عادي',
                            'تعارف',
                            'احتفال',
                          ]),
                          leading: Icons.mood_rounded,
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        row(
                          'علامة الغرفة',
                          r.category,
                          () => choose('علامة الغرفة', 'category', [
                            'الأصدقاء',
                            'الموسيقى',
                            'الألعاب',
                            'عيد ميلاد',
                            'المكالمات',
                          ]),
                          leading: Icons.category_outlined,
                        ),
                      ],
                    ]),
                    if (owner) ...[
                      groupTitle('المظهر والخلفيات', Icons.auto_awesome_outlined),
                      _settingsCard([
                        row(
                          'خلفية الغرفة',
                          roomBackgroundSpec(r.background).name,
                          () => chooseBackground(r),
                          leading: Icons.wallpaper_rounded,
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        row(
                          'ثيم المقاعد',
                          _themes[r.theme] ?? 'ذهبي',
                          () => chooseMapped('ثيم المقاعد', 'theme', _themes),
                          leading: Icons.palette_outlined,
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        row(
                          'المقاعد المحمية',
                          r.companionEnabled
                              ? 'المالك + مقعد جانبي'
                              : 'مقعد المالك',
                          protectedSeats,
                          leading: Icons.event_seat_rounded,
                        ),
                      ]),
                      groupTitle('الصوت والدردشة والخصوصية', Icons.shield_outlined),
                      _settingsCard([
                        _switchRow(
                          icon: Icons.graphic_eq_rounded,
                          title: 'صوت عالي الجودة',
                          subtitle: 'جودة المايك فقط، يسري بعد إعادة الدخول.',
                          value: r.highQuality,
                          onChanged: c.busy
                              ? null
                              : (v) => c.action(
                                  'settings',
                                  body: {'highQuality': v},
                                ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _switchRow(
                          icon: Icons.comments_disabled_outlined,
                          title: 'تعطيل الدردشة العامة',
                          subtitle: 'إيقاف كتابة الرسائل النصية (TEXT) أسفل الغرفة.',
                          value: r.chatDisabled,
                          onChanged: c.busy
                              ? null
                              : (v) => c.action(
                                  'settings',
                                  body: {'chatDisabled': v},
                                ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _switchRow(
                          icon: Icons.hide_image_outlined,
                          title: 'تعطيل إرسال الصور',
                          subtitle: 'منع إرسال الصور داخل الدردشة العامة للغرفة.',
                          value: r.imagesDisabled,
                          onChanged: c.busy
                              ? null
                              : (v) => c.action(
                                  'settings',
                                  body: {'imagesDisabled': v},
                                ),
                        ),
                        const Divider(color: Colors.white10, height: 1),
                        _switchRow(
                          icon: Icons.lock_outline_rounded,
                          title: 'كلمة مرور الغرفة',
                          subtitle: r.passwordRequired
                              ? 'الغرفة محمية بكلمة سر عند دخول الأعضاء الجدد.'
                              : 'مفتوحة للجميع بدون كلمة سر.',
                          value: r.passwordRequired,
                          onChanged: c.busy ? null : password,
                        ),
                        if (r.passwordRequired) ...[
                          const Divider(color: Colors.white10, height: 1),
                          row(
                            'تغيير كلمة المرور',
                            'تعيين رمز جديد',
                            () => password(true),
                            leading: Icons.key_rounded,
                          ),
                        ],
                      ]),
                    ],
                    groupTitle('الإدارة والصلاحيات', Icons.admin_panel_settings_outlined),
                    _settingsCard([
                      if (r.advanced && owner) ...[
                        row(
                          'نواب الروم',
                          r.maxDeputies > 0
                              ? 'حتى ${r.maxDeputies}'
                              : 'يفتح لفل 5',
                          () => administration('deputies'),
                          leading: Icons.star_rounded,
                        ),
                        const Divider(color: Colors.white10, height: 1),
                      ],
                      if (r.advanced) ...[
                        row(
                          'مشرفو الغرفة',
                          'حتى ${r.maxModerators}',
                          () => administration('moderators'),
                          leading: Icons.shield_outlined,
                        ),
                        const Divider(color: Colors.white10, height: 1),
                      ],
                      row(
                        'القائمة السوداء',
                        'الأعضاء الممنوعون',
                        () => administration('blacklist'),
                        leading: Icons.block_rounded,
                      ),
                      const Divider(color: Colors.white10, height: 1),
                      row(
                        'سجل العمليات',
                        'تاريخ الإدارة',
                        () => administration('audit'),
                        leading: Icons.history_rounded,
                      ),
                    ]),
                    if (r.publicId != null) ...[
                      const SizedBox(height: 14),
                      _settingsCard([
                        row(
                          'رقم الغرفة (ID)',
                          r.publicId!,
                          () async {
                            await Clipboard.setData(
                              ClipboardData(text: r.publicId!),
                            );
                            if (context.mounted) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text('تم نسخ رقم الغرفة الكامل.'),
                                ),
                              );
                            }
                          },
                          leading: Icons.tag_rounded,
                        ),
                      ]),
                    ],
                    if (owner)
                      Padding(
                        padding: const EdgeInsets.only(top: 18),
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: TomiColors.pink,
                            backgroundColor:
                                TomiColors.pink.withValues(alpha: .08),
                            padding: const EdgeInsets.symmetric(vertical: 13),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            side: BorderSide(
                              color: TomiColors.pink.withValues(alpha: .48),
                            ),
                          ),
                          onPressed: c.busy ? null : closeRoom,
                          icon: const Icon(Icons.power_settings_new_rounded),
                          label: const Text(
                            'إغلاق الغرفة نهائيًا',
                            style: TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ),
                      ),
                  ],
                ),
        );
      },
    ),
  );
}

const _themes = {'gold': 'ذهبي', 'rose': 'وردي', 'ice': 'ثلجي'};

class _RoomAdminPage extends StatefulWidget {
  const _RoomAdminPage({required this.c, required this.kind});
  final VoiceRoomsController c;
  final String kind;
  @override
  State<_RoomAdminPage> createState() => _RoomAdminPageState();
}

class _RoomAdminPageState extends State<_RoomAdminPage> {
  Map<String, dynamic>? data;
  bool loading = false;
  VoiceRoomsController get c => widget.c;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(load());
    });
  }

  Future<void> load() async {
    setState(() => loading = true);
    final d = await c.roomData('administration');
    if (mounted)
      setState(() {
        data = d;
        loading = false;
      });
  }

  Future<void> action(String target, String operation) async {
    if (await c.action(
      'administration',
      body: {'targetId': target, 'operation': operation},
    ))
      await load();
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: TomiTheme.dark(),
    child: AnimatedBuilder(
      animation: c,
      builder: (context, _) {
        final r = c.active,
            kind = widget.kind,
            title = switch (kind) {
              'deputies' => 'نواب الروم',
              'moderators' => 'مشرفو الغرفة',
              'blacklist' => 'القائمة السوداء',
              _ => 'سجل العمليات',
            },
            items = (data?['members'] as List? ?? [])
                .where(
                  (v) => kind == 'blacklist'
                      ? v['state'] == 'kicked'
                      : kind == 'deputies'
                      ? v['role'] == 'deputy' && v['state'] != 'kicked'
                      : v['role'] == 'moderator' && v['state'] != 'kicked',
                )
                .toList(),
            audit = data?['audit'] as List? ?? [];
        final cap = kind == 'deputies'
            ? (r?.maxDeputies ?? 0)
            : (r?.maxModerators ?? 2);
        Widget adminCard(Widget child, {Color? border}) => Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFF131722),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: (border ?? const Color(0xFFD9A74A)).withValues(alpha: .28),
            ),
          ),
          child: Material(color: Colors.transparent, child: child),
        );
        return Scaffold(
          backgroundColor: const Color(0xFF0B0E15),
          appBar: AppBar(
            backgroundColor: const Color(0xFF0B0E15),
            surfaceTintColor: Colors.transparent,
            title: Text(
              kind == 'deputies' || kind == 'moderators'
                  ? '$title (${items.length}/$cap)'
                  : title,
              style: const TextStyle(
                fontWeight: FontWeight.w900,
                color: Color(0xFFF6D379),
              ),
            ),
            actions: [
              IconButton(
                tooltip: 'تحديث',
                onPressed: loading ? null : load,
                icon: const Icon(Icons.refresh, color: Color(0xFFF6D379)),
              ),
            ],
          ),
          body: r == null
              ? const Center(child: Text('غادرت الغرفة.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 24),
                  children: [
                    if (loading)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 8),
                        child: LinearProgressIndicator(
                          minHeight: 2.5,
                          color: Color(0xFFF6D379),
                          backgroundColor: Color(0xFF1E2332),
                        ),
                      ),
                    if (c.error != null) AccountErrorMessage(c.error!),
                    if (kind == 'deputies' && r.maxDeputies == 0)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: adminCard(
                          const Padding(
                            padding: EdgeInsets.all(6),
                            child: Text(
                              'رتبة نائب الروم تفتح في الغرف المتقدمة عند الوصول إلى المستوى 5 (نائب واحد)، وتصل حتى 5 نواب في المستوى 10.',
                              style: TextStyle(
                                color: Color(0xFFB5AEA0),
                                height: 1.6,
                              ),
                            ),
                          ),
                        ),
                      ),
                    if (kind == 'audit') ...[
                      for (final entry in audit)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: adminCard(
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                _auditLabel(entry['action'] as String),
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              subtitle: Text(
                                '${entry['actor']['displayName']} • ${_roomDate(entry['createdAt'] as String)}\n${_auditDetail(entry['detail'] as String)}',
                                style: const TextStyle(
                                  color: Color(0xFFB5AEA0),
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ),
                        ),
                      if (audit.isEmpty && !loading)
                        const Padding(
                          padding: EdgeInsets.all(24),
                          child: Text(
                            'بعد ماكو عمليات مسجلة.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Color(0xFF94A3B8)),
                          ),
                        ),
                    ] else ...[
                      for (final item in items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: adminCard(
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: MediaQuery.withNoTextScaling(
                                child: AccountAvatar(
                                  AccountUser.fromJson(
                                    item['user'] as Map<String, dynamic>,
                                  ),
                                  size: 40,
                                ),
                              ),
                              title: Text(
                                item['user']['displayName'] as String,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                              subtitle: Text(
                                kind == 'blacklist'
                                    ? 'ممنوع من دخول الغرفة'
                                    : kind == 'deputies'
                                    ? 'نائب الروم'
                                    : 'مشرف',
                                style: const TextStyle(
                                  color: Color(0xFFB5AEA0),
                                ),
                              ),
                              trailing: TextButton(
                                style: TextButton.styleFrom(
                                  foregroundColor: kind == 'blacklist'
                                      ? const Color(0xFF34D399)
                                      : TomiColors.pink,
                                ),
                                onPressed: c.busy
                                    ? null
                                    : () => action(
                                        item['user']['id'] as String,
                                        kind == 'blacklist'
                                            ? 'unban'
                                            : kind == 'deputies'
                                            ? 'revoke-deputy'
                                            : 'revoke-mod',
                                      ),
                                child: Text(
                                  kind == 'blacklist'
                                      ? 'السماح بالرجوع'
                                      : kind == 'deputies'
                                      ? 'إلغاء النيابة'
                                      : 'إلغاء الإشراف',
                                ),
                              ),
                            ),
                            border: kind == 'blacklist'
                                ? TomiColors.pink
                                : kind == 'deputies'
                                ? TomiColors.violet
                                : const Color(0xFF38BDF8),
                          ),
                        ),
                      if (items.isEmpty && !loading)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          child: Text(
                            kind == 'blacklist'
                                ? 'القائمة السوداء فارغة.'
                                : kind == 'deputies'
                                ? 'ماكو نواب للروم حاليًا.'
                                : 'ماكو مشرفين حاليًا.',
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Color(0xFF94A3B8)),
                          ),
                        ),
                      if ((kind == 'moderators' && c.canManageModerators) ||
                          (kind == 'deputies' &&
                              c.isOwner &&
                              r.maxDeputies > 0)) ...[
                        const SizedBox(height: 12),
                        Text(
                          kind == 'deputies'
                              ? 'تعيين نائب روم من الحاضرين'
                              : 'تعيين مشرف من الحاضرين',
                          style: const TextStyle(
                            color: Color(0xFFF6D379),
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        const SizedBox(height: 8),
                        for (final member in r.members.where(
                          (m) => kind == 'deputies'
                              ? (m.role == 'member' || m.role == 'moderator')
                              : m.role == 'member',
                        ))
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: adminCard(
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: MediaQuery.withNoTextScaling(
                                  child: AccountAvatar(member.user, size: 38),
                                ),
                                title: Text(
                                  member.user.displayName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: Colors.white,
                                  ),
                                ),
                                subtitle: Text(
                                  member.roleLabel,
                                  style: const TextStyle(
                                    color: Color(0xFFB5AEA0),
                                  ),
                                ),
                                trailing: IconButton(
                                  tooltip: kind == 'deputies'
                                      ? 'تعيين نائب روم'
                                      : 'تعيين مشرف',
                                  onPressed: c.busy
                                      ? null
                                      : () async {
                                          if (await c.moderate(
                                            member,
                                            kind == 'deputies'
                                                ? 'promote-deputy'
                                                : 'promote',
                                          )) {
                                            await load();
                                          }
                                        },
                                  icon: Icon(
                                    kind == 'deputies'
                                        ? Icons.star_border_rounded
                                        : Icons.add_moderator_outlined,
                                    color: kind == 'deputies'
                                        ? TomiColors.violet
                                        : const Color(0xFFF6D379),
                                  ),
                                ),
                              ),
                            ),
                          ),
                      ],
                    ],
                  ],
                ),
        );
      },
    ),
  );
}

String _auditLabel(String action) => switch (action) {
  'settings' => 'تحديث إعدادات الغرفة',
  'lock' => 'قفل مقعد',
  'unlock' => 'فتح مقعد',
  'mute' => 'كتم المايك',
  'allow' => 'إلغاء كتم المقعد',
  'allow-mic' => 'السماح بالمايك',
  'approve' => 'قبول طلب المايك',
  'reject' => 'رفض طلب المايك',
  'lower' => 'إنزال من المايك',
  'promote-deputy' => 'تعيين نائب روم',
  'demote-deputy' => 'إلغاء نائب روم',
  'revoke-deputy' => 'إلغاء نيابة عضو',
  'promote' => 'تعيين مشرف',
  'demote' => 'إلغاء الإشراف',
  'revoke-mod' => 'إلغاء إشراف عضو',
  'kick' => 'إزالة عضو',
  'unban' => 'السماح بالرجوع',
  'invite' => 'دعوة للمايك',
  _ => 'تحديث الغرفة',
};
String _auditDetail(String detail) {
  const labels = {
    'title': 'اسم الغرفة',
    'announcement': 'الوصف والإشعار',
    'background': 'الخلفية',
    'customBackgroundUploadId': 'خلفية المالك المخصصة',
    'theme': 'الثيم',
    'picture': 'الصورة',
    'imageUploadId': 'الصورة',
    'mode': 'الوضع',
    'category': 'العلامة',
    'password': 'كلمة المرور',
    'highQuality': 'جودة الصوت',
    'companionEnabled': 'مقعد جنب المالك',
    'chatDisabled': 'الدردشة',
    'imagesDisabled': 'الصور',
  };
  if (RegExp(r'^[a-f0-9-]{36}$').hasMatch(detail)) return '';
  return detail.split('، ').map((k) => labels[k] ?? k).join('، ');
}
