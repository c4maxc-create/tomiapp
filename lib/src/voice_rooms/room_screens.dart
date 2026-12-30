import 'room_badges.dart';
import '../design/tomi_scene_art.dart';
import '../activities/activity_center_page.dart';
import '../live/live_pages.dart';
import '../wallet/wallet_page.dart' as wallet;
import '../preferences/network_media_image.dart';
import '../experience/send_invitation_page.dart';
import '../experience/share_code_page.dart';
import '../experience/community_pages.dart';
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
  bool showIdSearch = false;
  String subTab = 'rooms';
  String categoryFilter = 'الكل';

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
      final p = TomiPalette.of(context);
      final input = await showModalBottomSheet<_NewRoom>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        showDragHandle: true,
        backgroundColor: p.surface,
        builder: (_) => AnimatedBuilder(
          animation: controller,
          builder: (context, _) => Material(
            color: TomiPalette.of(context).surface,
            child: _CreateRoomSheet(
              coins: controller.coins,
              walletReady: controller.walletReady,
              walletLoading: controller.extrasLoading,
              serviceReady: controller.configured,
              refreshWallet: controller.loadGifts,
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

  List<VoiceRoom> _filteredRooms() {
    if (categoryFilter == 'الكل') return controller.rooms;
    return controller.rooms.where((r) {
      final text = '${r.category} ${r.title}';
      if (categoryFilter == 'سوالف') {
        return text.contains('سوالف') ||
            text.contains('دردش') ||
            text.contains('عام') ||
            text.contains('سهر');
      }
      return text.contains(categoryFilter);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Material(
      color: p.background,
      child: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final visibleRooms = _filteredRooms();
          return TomiAmbientBackdrop(
            child: Column(
              children: [
                TomiTopBar(
                  coins: controller.coins,
                  onWalletTap: () => wallet.WalletPage.open(context),
                  onSearchTap: () =>
                      setState(() => showIdSearch = !showIdSearch),
                  onNotificationsTap: () => ActivityCenterPage.open(context),
                  actions: [
                    IconButton(
                      tooltip: 'متجر الإطارات والدخول',
                      visualDensity: VisualDensity.compact,
                      constraints: const BoxConstraints(
                        minWidth: 36,
                        minHeight: 36,
                      ),
                      onPressed: () => _showRoomShop(context, controller),
                      icon: Icon(
                        Icons.auto_awesome_outlined,
                        color: p.gold,
                        size: 21,
                      ),
                    ),
                  ],
                ),
                TomiSubTabBar(
                  activeId: subTab,
                  onSelected: (id) {
                    setState(() => subTab = id);
                    if (id == 'following') {
                      controller.selectScope('following');
                    } else if (id == 'rooms') {
                      controller.selectScope('all');
                    }
                  },
                  items: const [
                    TomiSubTabItem(id: 'following', label: 'المتابعة'),
                    TomiSubTabItem(id: 'rooms', label: 'رومات صوتية'),
                    TomiSubTabItem(id: 'live', label: 'بث مباشر'),
                  ],
                ),
                Expanded(
                  child: subTab == 'live'
                      ? LiveHub(
                          accounts: widget.accounts,
                          visible: widget.visible && subTab == 'live',
                          embedded: true,
                        )
                      : RefreshIndicator(
                          onRefresh: controller.load,
                          child: ListView(
                            key: const PageStorageKey('voice-room-list'),
                            physics: const AlwaysScrollableScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 110),
                            children: [
                              if (showIdSearch) ...[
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
                              ],
                              // Glowing Create Room Banner
                              _createRoomBanner(context),
                              const SizedBox(height: 14),
                              // Horizontal Filter Pills
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    TomiFilterPill(
                                      key: const ValueKey('room-scope-all'),
                                      label: 'الكل',
                                      selected:
                                          controller.scope == 'all' &&
                                          categoryFilter == 'الكل',
                                      onTap: () {
                                        setState(() => categoryFilter = 'الكل');
                                        controller.selectScope('all');
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    for (final cat in const [
                                      'سوالف',
                                      'موسيقى',
                                      'ألعاب',
                                      'شعر',
                                    ]) ...[
                                      TomiFilterPill(
                                        label: cat,
                                        selected: categoryFilter == cat,
                                        onTap: () {
                                          setState(() => categoryFilter = cat);
                                          if (controller.scope != 'all') {
                                            controller.selectScope('all');
                                          }
                                        },
                                      ),
                                      const SizedBox(width: 8),
                                    ],
                                    TomiFilterPill(
                                      key: const ValueKey(
                                        'room-scope-favorites',
                                      ),
                                      label: 'المفضلة',
                                      icon: Icons.favorite_rounded,
                                      selected: controller.scope == 'favorites',
                                      onTap: () {
                                        setState(() => categoryFilter = 'الكل');
                                        controller.selectScope('favorites');
                                      },
                                    ),
                                    const SizedBox(width: 8),
                                    TomiFilterPill(
                                      label: 'نجوم تومي',
                                      icon: Icons.leaderboard_outlined,
                                      selected: false,
                                      onTap: () => Navigator.push(
                                        context,
                                        MaterialPageRoute<void>(
                                          builder: (_) =>
                                              ContributionRankingPage(
                                                accounts: widget.accounts,
                                              ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (controller.pendingCreation != null) ...[
                                const SizedBox(height: 12),
                                TomiCard(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 6,
                                  ),
                                  borderColor: p.gold.withValues(alpha: .45),
                                  child: ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: Icon(
                                      Icons.pending_actions,
                                      color: p.gold,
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
                                  child: LinearProgressIndicator(
                                    minHeight: 2.5,
                                  ),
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
                              for (final saved
                                  in controller.savedRoomRequests.entries.where(
                                    (e) => e.key != controller.active?.id,
                                  ))
                                for (final kind in ['gift', 'message'])
                                  if (saved.value[kind] != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 10),
                                      child: TomiCard(
                                        padding: const EdgeInsets.all(14),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              saved.value['title'] as String? ??
                                                  'غرفة محفوظة',
                                              style: TextStyle(
                                                fontWeight: FontWeight.w700,
                                                color: p.text,
                                              ),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              kind == 'gift'
                                                  ? 'هدية محفوظة تنتظر التحقق'
                                                  : 'رسالة محفوظة تنتظر التحقق',
                                              style: TextStyle(
                                                color: p.muted,
                                                fontSize: 12.5,
                                              ),
                                            ),
                                            Wrap(
                                              spacing: 8,
                                              children: [
                                                TextButton(
                                                  onPressed: controller.busy
                                                      ? null
                                                      : () => controller
                                                            .resolveSavedRoom(
                                                              saved.key,
                                                              kind,
                                                            ),
                                                  child: const Text(
                                                    'التحقق من النتيجة',
                                                  ),
                                                ),
                                                TextButton(
                                                  onPressed: controller.busy
                                                      ? null
                                                      : () => discardSaved(
                                                          saved.key,
                                                          kind,
                                                        ),
                                                  child: const Text(
                                                    'إلغاء إعادة المحاولة',
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                              if (controller.ownedRoomId != null &&
                                  !controller.rooms.any(
                                    (r) => r.id == controller.ownedRoomId,
                                  ))
                                Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: FilledButton.tonalIcon(
                                    onPressed: controller.busy
                                        ? null
                                        : () => open(controller.ownedRoomId!),
                                    icon: const Icon(
                                      Icons.meeting_room_outlined,
                                    ),
                                    label: const Text('فتح غرفتي'),
                                  ),
                                ),
                              const SizedBox(height: 16),
                              if (visibleRooms.isEmpty &&
                                  controller.configured &&
                                  !controller.loading)
                                TomiCard(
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
                                          color: p.accent.withValues(
                                            alpha: .14,
                                          ),
                                        ),
                                        child: Icon(
                                          Icons.spatial_audio_off_rounded,
                                          size: 34,
                                          color: p.accent,
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      Text(
                                        controller.scope == 'all'
                                            ? 'بعد ماكو غرف. افتح أول غرفة لأصدقائك!'
                                            : 'بعد ماكو غرف محفوظة بهالقائمة.',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(color: p.muted),
                                      ),
                                      const SizedBox(height: 12),
                                      FilledButton.icon(
                                        onPressed: create,
                                        icon: const Icon(Icons.add_rounded),
                                        label: const Text('إنشاء غرفة صوتية'),
                                      ),
                                    ],
                                  ),
                                )
                              else
                                GridView.builder(
                                  shrinkWrap: true,
                                  physics: const NeverScrollableScrollPhysics(),
                                  itemCount: visibleRooms.length,
                                  gridDelegate:
                                      const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        crossAxisSpacing: 12,
                                        mainAxisSpacing: 12,
                                        childAspectRatio: 0.90,
                                      ),
                                  itemBuilder: (context, index) => _roomCard(
                                    context,
                                    visibleRooms[index],
                                    index,
                                  ),
                                ),
                              if (controller.nextBefore != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 10),
                                  child: TextButton(
                                    onPressed: controller.loading
                                        ? null
                                        : () => controller.load(more: true),
                                    child: const Text('غرف أكثر'),
                                  ),
                                ),
                              const SizedBox(height: 6),
                              Center(
                                child: TextButton.icon(
                                  onPressed: controller.loading
                                      ? null
                                      : controller.load,
                                  icon: const Icon(
                                    Icons.refresh_rounded,
                                    size: 18,
                                  ),
                                  label: const Text('تحديث الغرف'),
                                ),
                              ),
                            ],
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

  Widget _createRoomBanner(BuildContext context) {
    final p = TomiPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [p.heroStart, p.heroEnd],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? .52 : .60),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: p.accent.withValues(alpha: .16),
            blurRadius: 22,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: p.accent.withValues(alpha: p.isDark ? .20 : .15),
              border: Border.all(
                color: p.accent.withValues(alpha: .70),
                width: 1.4,
              ),
            ),
            child: Icon(
              Icons.mic_external_on_rounded,
              color: p.accentSoft,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'إنشاء روم جديد',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'افتح غرفتك الصوتية وادعُ أصدقائك',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: p.muted, fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Material(
            color: Colors.transparent,
            child: InkWell(
              key: const Key('create-voice-room'),
              borderRadius: BorderRadius.circular(TomiRadius.pill),
              onTap: controller.busy || openingCreation ? null : create,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 15,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  gradient: TomiGradients.brand,
                  borderRadius: BorderRadius.circular(TomiRadius.pill),
                  boxShadow: TomiShadows.accentGlow,
                ),
                child: controller.busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: TomiColors.background,
                        ),
                      )
                    : const Text(
                        '+ إنشاء',
                        style: TextStyle(
                          color: Color(0xFF13100A),
                          fontSize: 13.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _roomCard(BuildContext context, VoiceRoom room, int index) {
    final scene = roomSceneFor(
      category: '${room.category} ${room.title}',
      seed: index + room.id.hashCode,
    );
    final url = room.image?['url'] as String?;
    return Container(
      decoration: BoxDecoration(
        color: TomiColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: room.advanced
              ? TomiColors.accent.withValues(alpha: .32)
              : Colors.white.withValues(alpha: .10),
        ),
        boxShadow: TomiShadows.card,
      ),
      clipBehavior: Clip.antiAlias,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          key: Key('join-room-${room.id}'),
          onTap: controller.busy || !controller.configured
              ? null
              : () => open(room.id),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (url != null && url.isNotEmpty)
                NetworkMediaImage(
                  url,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => TomiRoomSceneArt(scene: scene),
                )
              else
                TomiRoomSceneArt(scene: scene),
              // Dark vignette & bottom scrim
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: .36),
                      Colors.transparent,
                      Colors.black.withValues(alpha: .88),
                    ],
                    stops: const [0.0, 0.42, 1.0],
                  ),
                ),
              ),
              // Top row: Level capsule (right) + Equalizer count (left)
              Positioned(
                top: 9,
                right: 9,
                left: 9,
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        gradient: room.advanced
                            ? const LinearGradient(
                                colors: [Color(0xD9493818), Color(0xD9241D11)],
                              )
                            : null,
                        color: room.advanced
                            ? null
                            : Colors.black.withValues(alpha: .55),
                        borderRadius: BorderRadius.circular(TomiRadius.pill),
                        border: Border.all(
                          color: room.advanced
                              ? TomiColors.accent.withValues(alpha: .55)
                              : Colors.white.withValues(alpha: .16),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            room.advanced
                                ? Icons.diamond_rounded
                                : Icons.mic_rounded,
                            size: 11,
                            color: room.advanced
                                ? TomiColors.gold
                                : Colors.white70,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            room.advanced ? 'Lv ${room.level ?? 1}' : 'مفتوحة',
                            textDirection: TextDirection.ltr,
                            style: TextStyle(
                              color: room.advanced
                                  ? TomiColors.accentSoft
                                  : Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 7,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .58),
                        borderRadius: BorderRadius.circular(TomiRadius.pill),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.graphic_eq_rounded,
                            size: 12,
                            color: Colors.white,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            formatTomiCompact(room.memberCount),
                            textDirection: TextDirection.ltr,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Subtle favorite / follow pills
              Positioned(
                top: 40,
                left: 9,
                child: Column(
                  children: [
                    _miniOverlayAction(
                      key: ValueKey('favorite-room-${room.id}'),
                      icon: room.favorite
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: room.favorite ? TomiColors.pink : Colors.white70,
                      onTap: controller.preferenceBusy.contains(room.id)
                          ? null
                          : () => controller.setPreference(
                              room,
                              favorite: !room.favorite,
                            ),
                    ),
                    const SizedBox(height: 5),
                    _miniOverlayAction(
                      key: ValueKey('follow-room-${room.id}'),
                      icon: room.following
                          ? Icons.bookmark_rounded
                          : Icons.bookmark_border_rounded,
                      color: room.following
                          ? TomiColors.accent
                          : Colors.white70,
                      onTap: controller.preferenceBusy.contains(room.id)
                          ? null
                          : () => controller.setPreference(
                              room,
                              following: !room.following,
                            ),
                    ),
                  ],
                ),
              ),
              // Bottom title, category, and overlapping avatars
              Positioned(
                right: 10,
                left: 10,
                bottom: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            room.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'العراق • ${room.category}${room.passwordRequired ? ' 🔒' : ''}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Color(0xFFD0D5E0),
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    _OverlappingMiniAvatars(seed: room.id.hashCode),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _miniOverlayAction({
    required Key key,
    required IconData icon,
    required Color color,
    required VoidCallback? onTap,
  }) => Material(
    color: Colors.black.withValues(alpha: .46),
    shape: const CircleBorder(),
    child: InkWell(
      key: key,
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(5),
        child: Icon(icon, size: 14, color: color),
      ),
    ),
  );
}

class _OverlappingMiniAvatars extends StatelessWidget {
  const _OverlappingMiniAvatars({required this.seed});
  final int seed;

  @override
  Widget build(BuildContext context) {
    const letters = ['أ', 'ن', 'م', 'س', 'ع', 'ز'];
    const bg = [Color(0xFF4C3A28), Color(0xFF283A4C), Color(0xFF4C2837)];
    return SizedBox(
      width: 44,
      height: 20,
      child: Stack(
        children: [
          for (var i = 0; i < 3; i++)
            Positioned(
              left: i * 11.0,
              child: Container(
                width: 20,
                height: 20,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: bg[(seed.abs() + i) % bg.length],
                  border: Border.all(
                    color: const Color(0xFF0E1015),
                    width: 1.4,
                  ),
                ),
                child: Text(
                  letters[(seed.abs() + i) % letters.length],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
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
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return SafeArea(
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
                        color: Color(0xFF140F06),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'غرفة جديدة',
                            style: TextStyle(
                              fontSize: 21,
                              fontWeight: FontWeight.w800,
                              color: p.text,
                            ),
                          ),
                          Text(
                            'دخول مفتوح للمستمعين بدون حد أقصى',
                            style: TextStyle(color: p.muted, fontSize: 12),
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
                    color: p.raised,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: p.gold.withValues(alpha: .35),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.monetization_on_rounded,
                        color: p.gold,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      if (widget.walletLoading)
                        Text(
                          'جارٍ تحديث الرصيد…',
                          style: TextStyle(color: p.muted),
                        )
                      else if (widget.walletReady)
                        Text(
                          'رصيدك: ${widget.coins} كوينز',
                          style: TextStyle(
                            color: p.gold,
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
                  Text(
                    'عدد مقاعد المايك',
                    style: TextStyle(
                      color: p.muted,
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
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [p.heroStart, p.heroEnd],
                    ),
                    borderColor: p.gold.withValues(alpha: .42),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const RoomLevelBadge(1, compact: true),
                            const SizedBox(width: 8),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 16,
                              color: p.muted,
                            ),
                            const SizedBox(width: 8),
                            const RoomLevelBadge(10, compact: true),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'تبدأ الغرفة المتقدمة بمستوى 1 (4 مقاعد مايك + 2 مشرفين)، وترتقي بالكارزما من الهدايا (20% من قيمة كل هدية) حتى المستوى 10:\n• فتح حتى 24 مقعد مايك + مقعد جنب المالك\n• حتى 5 نواب للروم و10 مشرفين\n• 4 خلفيات رسمية + خلفية مخصصة من المالك في لفل 9\n• دخول مفتوح للجميع كمستمعين ومشاهدين بدون حد.',
                          style: TextStyle(
                            color: p.text,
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
                    color: p.accent.withValues(alpha: .08),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: p.accent.withValues(alpha: .28),
                    ),
                  ),
                  child: Text(
                    advanced
                        ? 'السعر 5799 كوينز، خصم مرة واحدة عند الإنشاء. مالك ثابت وID خاص. تُحذف الغرفة بعد 60 يومًا متواصلًا دون دخول مالكها.'
                        : 'مجانية وبدون مستويات أو مشرفين. تنتقل الإدارة عشوائيًا لأحد الحاضرين عند خروج المدير، وتغلق بخروج آخر شخص. الجميع يقدرون يدخلون كمستمعين ويكتبون بالدردشة.',
                    style: TextStyle(
                      color: p.muted,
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
                    title: Text(
                      'أوافق على السعر (5799 كوينز) وشرط عدم الدخول لمدة 60 يومًا',
                      style: TextStyle(fontSize: 13, color: p.text),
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
                    advanced
                        ? 'شراء الغرفة المتقدمة • 5799 كوينز'
                        : 'إنشاء ودخول',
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
