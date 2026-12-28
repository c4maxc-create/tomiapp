import 'room_badges.dart';
import '../preferences/network_media_image.dart';
import '../experience/send_invitation_page.dart';
import '../experience/share_code_page.dart';
import '../experience/community_pages.dart';
import '../design/tomi_theme.dart';
import '../roulette/live_sheet.dart';
import '../roulette/roulette_page.dart';
import '../identity/charisma_badge.dart';
import '../identity/room_effects.dart';
import '../identity/identity_models.dart';
import '../identity/ranking_screen.dart';

import 'dart:async';

import '../moderation/report_dialog.dart';

import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../accounts/account_models.dart';
import '../accounts/account_api.dart';
import '../accounts/account_profile.dart';
import '../social/social_screens.dart' show readPickedImage;

import 'package:flutter/material.dart';

import '../accounts/account_controller.dart';
import '../accounts/account_widgets.dart';
import '../widgets.dart';
import 'room_controller.dart';
import 'room_models.dart';
part 'room_stage.dart';
part 'room_panels.dart';
part 'room_shop.dart';
part 'room_interactive_sheets.dart';

class VoiceRoomsScreen extends StatefulWidget {
  const VoiceRoomsScreen({
    super.key,
    required this.accounts,
    this.visible = true,
  });
  final AccountController accounts;
  final bool visible;
  @override
  State<VoiceRoomsScreen> createState() => _VoiceRoomsScreenState();
}

class _VoiceRoomsScreenState extends State<VoiceRoomsScreen> {
  VoiceRoomsController get controller => widget.accounts.voiceRooms;
  bool openingCreation = false;
  @override
  void initState() {
    super.initState();
    if (widget.visible) loadOnOpen();
  }

  @override
  void didUpdateWidget(covariant VoiceRoomsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) loadOnOpen();
  }

  void loadOnOpen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && widget.visible) unawaited(controller.load());
    });
  }

  Future<void> open(String id) async {
    final rooms = controller.rooms.where((r) => r.id == id);
    final room = rooms.isEmpty ? null : rooms.first;
    String? password;
    if (room?.passwordRequired == true &&
        room?.ownerId != widget.accounts.user?.id) {
      password = await _roomText(context, 'كلمة مرور الغرفة', '', secret: true);
      if (password == null || !mounted) return;
    }
    if (await controller.join(id, password: password) && mounted) {
      await Navigator.push<void>(
        context,
        MaterialPageRoute(
          builder: (_) => VoiceRoomPage(controller: controller),
        ),
      );
      if (mounted) unawaited(controller.load());
    }
  }

  Future<void> discardSaved(String rid, String kind) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: const Text('إلغاء إعادة المحاولة؟'),
        content: const Text(
          'إذا سبق أن نجح الإرسال، يبقى مسجلًا. هذا الزر يلغي المحاولة المحفوظة على الجهاز.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, true),
            child: const Text('إلغاء المحاولة'),
          ),
        ],
      ),
    );
    if (yes == true && mounted)
      await controller.resolveSavedRoom(rid, kind, discard: true);
  }

  Future<void> create() async {
    if (openingCreation || controller.busy) return;
    if (controller.inRoom) {
      controller.error = 'غادر غرفتك الحالية قبل إنشاء غرفة أخرى.';
      controller.notify();
      return;
    }
    setState(() => openingCreation = true);
    try {
      final pending = controller.pendingCreation;
      if (pending != null) {
        final id = await controller.create(
          pending['title'] as String,
          pending['capacity'] as int,
          pending['seatCount'] as int,
          tier: pending['tier'] as String,
          acceptTerms: pending['acceptTerms'] == true,
        );
        if (id != null && mounted) await open(id);
        return;
      }
      unawaited(controller.loadGifts());
      if (!mounted) return;
      final input = await showModalBottomSheet<_NewRoom>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: TomiColors.surface,
        builder: (_) => AnimatedBuilder(
          animation: controller,
          builder: (context, _) => Theme(
            data: TomiTheme.dark(),
            child: Material(
              color: TomiColors.surface,
              child: _CreateRoomSheet(
                coins: controller.coins,
                walletReady: controller.walletReady,
                walletLoading: controller.extrasLoading,
                serviceReady: controller.configured,
                refreshWallet: controller.loadGifts,
              ),
            ),
          ),
        ),
      );
      if (input == null || !mounted) return;
      final id = await controller.create(
        input.title,
        input.capacity,
        input.seats,
        tier: input.advanced ? 'advanced' : 'free',
        acceptTerms: input.advanced,
      );
      if (id != null && mounted) await open(id);
    } finally {
      if (mounted) setState(() => openingCreation = false);
    }
  }

  @override
  Widget build(BuildContext context) => Theme(
    data: TomiTheme.dark(),
    child: Material(
      color: TomiColors.background,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => RefreshIndicator(
          onRefresh: controller.load,
          child: ListView(
            key: const PageStorageKey('voice-room-list'),
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            children: [
              Row(
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'الغرف الصوتية',
                          style: TextStyle(
                            color: TomiColors.text,
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(height: 2),
                        Text(
                          'غرف مفتوحة للجميع • سوالف، أصدقاء ومستويات',
                          style: TextStyle(
                            color: TomiColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    decoration: BoxDecoration(
                      color: TomiColors.raised,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: TomiColors.gold.withValues(alpha: .32),
                      ),
                    ),
                    child: IconButton(
                      tooltip: 'متجر الإطارات والدخول',
                      onPressed: () => _showRoomShop(context, controller),
                      icon: const Icon(
                        Icons.auto_awesome_outlined,
                        color: TomiColors.gold,
                        size: 22,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    decoration: BoxDecoration(
                      gradient: TomiGradients.brand,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: TomiShadows.accentGlow,
                    ),
                    child: IconButton(
                      key: const Key('create-voice-room'),
                      tooltip: controller.pendingCreation == null
                          ? 'إنشاء غرفة صوتية'
                          : 'إكمال طلب الإنشاء',
                      onPressed: controller.busy || openingCreation
                          ? null
                          : create,
                      icon: controller.busy
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: TomiColors.background,
                              ),
                            )
                          : const Icon(
                              Icons.add_rounded,
                              color: TomiColors.background,
                              size: 26,
                            ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              TextField(
                key: const Key('room-id-search'),
                decoration: const InputDecoration(
                  hintText: 'ابحث عن غرفة متقدمة برقم الـ ID',
                  prefixIcon: Icon(Icons.search_rounded),
                ),
                onSubmitted: (value) async {
                  final id = await controller.findRoom(value);
                  if (id != null && mounted) await open(id);
                },
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  for (final e in const {
                    'all': 'كل الغرف',
                    'favorites': 'المفضلة',
                    'following': 'أتابعها',
                  }.entries)
                    ChoiceChip(
                      key: ValueKey('room-scope-${e.key}'),
                      label: Text(e.value),
                      selected: controller.scope == e.key,
                      onSelected: (_) => controller.selectScope(e.key),
                    ),
                  ActionChip(
                    avatar: const Icon(
                      Icons.leaderboard_outlined,
                      size: 17,
                      color: TomiColors.gold,
                    ),
                    label: const Text('نجوم تومي'),
                    onPressed: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) =>
                            ContributionRankingPage(accounts: widget.accounts),
                      ),
                    ),
                  ),
                ],
              ),
              if (controller.pendingCreation != null) ...[
                const SizedBox(height: 10),
                TomiCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  borderColor: TomiColors.gold.withValues(alpha: .45),
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.pending_actions,
                      color: TomiColors.gold,
                    ),
                    title: const Text('طلب إنشاء محفوظ'),
                    subtitle: const Text(
                      'أكمل الطلب للتحقق من النتيجة بدون خصم جديد',
                    ),
                    onTap: controller.busy ? null : create,
                  ),
                ),
              ],
              if (controller.loading)
                const Padding(
                  padding: EdgeInsets.only(top: 10),
                  child: LinearProgressIndicator(minHeight: 2.5),
                ),
              if (controller.error != null)
                AccountErrorMessage(controller.error!),
              if (controller.notice != null)
                AccountErrorMessage(controller.notice!),
              if (!controller.configured &&
                  !controller.loading &&
                  controller.error == null)
                const AccountErrorMessage(
                  'الغرف الصوتية تنتظر تفعيل الخدمة. باقي ميزات التطبيق متاحة.',
                ),
              for (final saved in controller.savedRoomRequests.entries.where(
                (e) => e.key != controller.active?.id,
              ))
                for (final kind in ['gift', 'message'])
                  if (saved.value[kind] != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: TomiCard(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              saved.value['title'] as String? ?? 'غرفة محفوظة',
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                color: TomiColors.text,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              kind == 'gift'
                                  ? 'هدية محفوظة تنتظر التحقق'
                                  : 'رسالة محفوظة تنتظر التحقق',
                              style: const TextStyle(
                                color: TomiColors.muted,
                                fontSize: 12.5,
                              ),
                            ),
                            Wrap(
                              spacing: 8,
                              children: [
                                TextButton(
                                  onPressed: controller.busy
                                      ? null
                                      : () => controller.resolveSavedRoom(
                                          saved.key,
                                          kind,
                                        ),
                                  child: const Text('التحقق من النتيجة'),
                                ),
                                TextButton(
                                  onPressed: controller.busy
                                      ? null
                                      : () => discardSaved(saved.key, kind),
                                  child: const Text('إلغاء إعادة المحاولة'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
              if (controller.ownedRoomId != null &&
                  !controller.rooms.any((r) => r.id == controller.ownedRoomId))
                Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: FilledButton.tonalIcon(
                    onPressed: controller.busy
                        ? null
                        : () => open(controller.ownedRoomId!),
                    icon: const Icon(Icons.meeting_room_outlined),
                    label: const Text('فتح غرفتي'),
                  ),
                ),
              const Padding(
                padding: EdgeInsets.only(top: 16, bottom: 10),
                child: Text(
                  'اكتشف الغرف',
                  style: TextStyle(
                    color: TomiColors.text,
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (controller.rooms.isEmpty &&
                  controller.configured &&
                  !controller.loading)
                TomiCard(
                  gradient: TomiGradients.subtleSurface,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 34,
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: TomiColors.accent.withValues(alpha: .14),
                        ),
                        child: const Icon(
                          Icons.spatial_audio_off_rounded,
                          size: 34,
                          color: TomiColors.accent,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        controller.scope == 'all'
                            ? 'بعد ماكو غرف. افتح أول غرفة لأصدقائك!'
                            : 'بعد ماكو غرف محفوظة بهالقائمة.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: TomiColors.muted),
                      ),
                      const SizedBox(height: 12),
                      FilledButton.icon(
                        onPressed: create,
                        icon: const Icon(Icons.add_rounded),
                        label: const Text('إنشاء غرفة صوتية'),
                      ),
                    ],
                  ),
                ),
              for (final room in controller.rooms) _roomRow(context, room),
              if (controller.nextBefore != null)
                TextButton(
                  onPressed: controller.loading
                      ? null
                      : () => controller.load(more: true),
                  child: const Text('غرف أكثر'),
                ),
              const SizedBox(height: 6),
              Center(
                child: TextButton.icon(
                  onPressed: controller.loading ? null : controller.load,
                  icon: const Icon(Icons.refresh_rounded, size: 18),
                  label: const Text('تحديث الغرف'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _roomRow(BuildContext context, VoiceRoom room) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: TomiCard(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 6),
      gradient: TomiGradients.subtleSurface,
      borderColor: room.advanced
          ? TomiColors.gold.withValues(alpha: .24)
          : TomiColors.border.withValues(alpha: .72),
      child: Column(
        children: [
          InkWell(
            key: Key('join-room-${room.id}'),
            onTap: controller.busy || !controller.configured
                ? null
                : () => open(room.id),
            borderRadius: BorderRadius.circular(16),
            child: Row(
              children: [
                _RoomPicture(r: room, size: 62),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        room.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: TomiColors.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (room.advanced)
                            RoomLevelBadge(room.level ?? 1, compact: true)
                          else
                            _RoomTierBadge(false),
                          Text(
                            '${room.category} • ${room.seatCount} مقعد${room.passwordRequired ? ' 🔒' : ''}',
                            style: const TextStyle(
                              color: TomiColors.muted,
                              fontSize: 11.5,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Wrap(
                        spacing: 8,
                        runSpacing: 2,
                        children: [
                          if (room.publicId != null)
                            Text(
                              'ID ${room.publicId}',
                              style: const TextStyle(
                                color: TomiColors.accent,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          if (room.ownerId == widget.accounts.user?.id)
                            Text(
                              room.advanced ? 'غرفتك' : 'أنت المدير الحالي',
                              style: const TextStyle(
                                color: TomiColors.gold,
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: TomiColors.background.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: room.memberCount > 0
                          ? TomiColors.accent.withValues(alpha: .35)
                          : TomiColors.border.withValues(alpha: .5),
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        Icons.graphic_eq_rounded,
                        color: room.memberCount > 0
                            ? TomiColors.accent
                            : TomiColors.muted,
                        size: 20,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${room.memberCount}',
                        style: const TextStyle(
                          color: TomiColors.text,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 6),
          Divider(color: TomiColors.border.withValues(alpha: .45)),
          Row(
            children: [
              TextButton.icon(
                key: ValueKey('favorite-room-${room.id}'),
                onPressed: controller.preferenceBusy.contains(room.id)
                    ? null
                    : () => controller.setPreference(
                        room,
                        favorite: !room.favorite,
                      ),
                icon: Icon(
                  room.favorite ? Icons.favorite : Icons.favorite_border,
                  size: 16,
                  color: room.favorite ? TomiColors.pink : TomiColors.muted,
                ),
                label: Text(
                  room.favorite ? 'بالمفضلة' : 'مفضلة',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: room.favorite ? TomiColors.pink : TomiColors.muted,
                  ),
                ),
              ),
              TextButton.icon(
                key: ValueKey('follow-room-${room.id}'),
                onPressed: controller.preferenceBusy.contains(room.id)
                    ? null
                    : () => controller.setPreference(
                        room,
                        following: !room.following,
                      ),
                icon: Icon(
                  room.following ? Icons.bookmark : Icons.bookmark_border,
                  size: 16,
                  color: room.following ? TomiColors.accent : TomiColors.muted,
                ),
                label: Text(
                  room.following ? 'أتابعها' : 'متابعة',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: room.following
                        ? TomiColors.accent
                        : TomiColors.muted,
                  ),
                ),
              ),
              Expanded(
                child: Text(
                  '${room.followers} متابع',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontSize: 11, color: TomiColors.muted),
                ),
              ),
            ],
          ),
        ],
      ),
    ),
  );
}

class _NewRoom {
  const _NewRoom(this.title, this.capacity, this.seats, this.advanced);
  final String title;
  final int capacity, seats;
  final bool advanced;
}

class _CreateRoomSheet extends StatefulWidget {
  const _CreateRoomSheet({
    required this.coins,
    required this.walletReady,
    required this.walletLoading,
    required this.serviceReady,
    required this.refreshWallet,
  });
  final int coins;
  final bool walletReady, walletLoading, serviceReady;
  final Future<void> Function() refreshWallet;
  @override
  State<_CreateRoomSheet> createState() => _CreateRoomSheetState();
}

class _CreateRoomSheetState extends State<_CreateRoomSheet> {
  final name = TextEditingController(), form = GlobalKey<FormState>();
  int seats = 8;
  bool advanced = false, accepted = false;
  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        0,
        20,
        20 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14),
                      gradient: TomiGradients.brand,
                    ),
                    child: const Icon(
                      Icons.mic_external_on_rounded,
                      color: TomiColors.background,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'غرفة جديدة',
                          style: TextStyle(
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                            color: TomiColors.text,
                          ),
                        ),
                        Text(
                          'دخول مفتوح للمستمعين بدون حد أقصى',
                          style: TextStyle(
                            color: TomiColors.muted,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: false,
                    label: Text('مجانية'),
                    icon: Icon(Icons.groups_outlined),
                  ),
                  ButtonSegment(
                    value: true,
                    label: Text('متقدمة'),
                    icon: Icon(Icons.workspace_premium_outlined),
                  ),
                ],
                selected: {advanced},
                onSelectionChanged: (v) => setState(() => advanced = v.first),
              ),
              const SizedBox(height: 12),
              if (!widget.serviceReady)
                const AccountErrorMessage(
                  'خدمة الصوت غير جاهزة حاليًا. أعد المحاولة بعد تفعيلها؛ لا يتم خصم العملات عند رفض الإنشاء.',
                ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: TomiColors.raised,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: TomiColors.gold.withValues(alpha: .28),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.monetization_on_rounded,
                      color: TomiColors.gold,
                      size: 18,
                    ),
                    const SizedBox(width: 8),
                    if (widget.walletLoading)
                      const Text(
                        'جارٍ تحديث الرصيد…',
                        style: TextStyle(color: TomiColors.muted),
                      )
                    else if (widget.walletReady)
                      Text(
                        'رصيدك: ${widget.coins} كوينز',
                        style: const TextStyle(
                          color: TomiColors.gold,
                          fontWeight: FontWeight.w800,
                        ),
                      )
                    else
                      TextButton.icon(
                        onPressed: widget.refreshWallet,
                        icon: const Icon(Icons.refresh, size: 17),
                        label: const Text('إعادة تحميل الرصيد'),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              TextFormField(
                key: const Key('voice-room-title'),
                controller: name,
                maxLength: 60,
                decoration: const InputDecoration(
                  labelText: 'اسم الغرفة',
                  hintText: 'مثال: ديوانية الأصدقاء',
                  prefixIcon: Icon(Icons.title_rounded),
                ),
                validator: (v) => ((v ?? '').trim().runes.length < 2)
                    ? 'اكتب اسمًا من حرفين على الأقل.'
                    : null,
              ),
              const SizedBox(height: 10),
              if (!advanced) ...[
                const Text(
                  'عدد مقاعد المايك',
                  style: TextStyle(
                    color: TomiColors.muted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final s in const [4, 6, 8])
                      ChoiceChip(
                        label: Text('$s مقاعد'),
                        selected: seats == s,
                        onSelected: (_) => setState(() => seats = s),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
              ] else ...[
                TomiCard(
                  padding: const EdgeInsets.all(14),
                  gradient: TomiGradients.hero,
                  borderColor: TomiColors.gold.withValues(alpha: .35),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          RoomLevelBadge(1, compact: true),
                          SizedBox(width: 8),
                          Icon(
                            Icons.arrow_forward_rounded,
                            size: 16,
                            color: TomiColors.muted,
                          ),
                          SizedBox(width: 8),
                          RoomLevelBadge(10, compact: true),
                        ],
                      ),
                      const SizedBox(height: 10),
                      const Text(
                        'تبدأ الغرفة المتقدمة بمستوى 1 (4 مقاعد مايك + 2 مشرفين)، وترتقي بالكارزما من الهدايا (20% من قيمة كل هدية) حتى المستوى 10:\n• فتح حتى 24 مقعد مايك + مقعد جنب المالك\n• حتى 5 نواب للروم و10 مشرفين\n• 4 خلفيات رسمية + خلفية مخصصة من المالك في لفل 9\n• دخول مفتوح للجميع كمستمعين ومشاهدين بدون حد.',
                        style: TextStyle(
                          color: TomiColors.text,
                          fontSize: 12.5,
                          height: 1.65,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
              Container(
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: TomiColors.accent.withValues(alpha: .08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: TomiColors.accent.withValues(alpha: .22),
                  ),
                ),
                child: Text(
                  advanced
                      ? 'السعر 5799 كوينز، خصم مرة واحدة عند الإنشاء. مالك ثابت وID خاص. تُحذف الغرفة بعد 60 يومًا متواصلًا دون دخول مالكها.'
                      : 'مجانية وبدون مستويات أو مشرفين. تنتقل الإدارة عشوائيًا لأحد الحاضرين عند خروج المدير، وتغلق بخروج آخر شخص. الجميع يقدرون يدخلون كمستمعين ويكتبون بالدردشة.',
                  style: const TextStyle(
                    color: TomiColors.muted,
                    fontSize: 12.5,
                    height: 1.6,
                  ),
                ),
              ),
              if (advanced)
                CheckboxListTile(
                  key: const Key('advanced-room-terms'),
                  contentPadding: EdgeInsets.zero,
                  value: accepted,
                  onChanged: (v) => setState(() => accepted = v == true),
                  title: const Text(
                    'أوافق على السعر (5799 كوينز) وشرط عدم الدخول لمدة 60 يومًا',
                    style: TextStyle(fontSize: 13),
                  ),
                ),
              const SizedBox(height: 14),
              FilledButton(
                key: const Key('submit-voice-room'),
                onPressed:
                    advanced &&
                        (!accepted ||
                            !widget.walletReady ||
                            widget.coins < 5799)
                    ? null
                    : () {
                        if (form.currentState!.validate())
                          Navigator.pop(
                            context,
                            _NewRoom(
                              name.text.trim(),
                              30,
                              advanced ? 4 : seats,
                              advanced,
                            ),
                          );
                      },
                child: Text(
                  advanced ? 'شراء الغرفة المتقدمة • 5799 كوينز' : 'إنشاء ودخول',
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
