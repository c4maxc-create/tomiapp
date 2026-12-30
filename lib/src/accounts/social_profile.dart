import '../preferences/network_media_image.dart';
import '../experience/share_code_page.dart';
import '../experience/community_pages.dart';
import '../experience/experience_pages.dart';
import '../design/tomi_theme.dart';
import '../experience/security_page.dart';
import '../preferences/preferences_page.dart';
import '../identity/progress_cards.dart';
import '../wallet/wallet_page.dart' as wallet;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../social/feed_controller.dart';
import '../social/social_screens.dart';
import '../social/social_models.dart';
import '../social/social_media.dart';
import '../social/story_screens.dart';
import '../identity/identity_screens.dart';
import '../identity/ranking_screen.dart';
import '../moderation/reports_page.dart';
import '../moderation/report_dialog.dart';
import '../privacy/privacy_screens.dart';
import '../calling/call_screens.dart';
import '../notifications/notification_settings.dart';
import '../messaging/chat_screens.dart';
import '../widgets.dart';
import 'account_controller.dart';
import 'account_models.dart';
import 'account_profile.dart';
import 'account_api.dart';
import 'account_widgets.dart';
import 'avatar_editor.dart';

class SocialProfileView extends StatefulWidget {
  const SocialProfileView({
    super.key,
    required this.accounts,
    required this.initialUser,
    this.own = false,
    this.visible = true,
  });
  final AccountController accounts;
  final AccountUser initialUser;
  final bool own, visible;
  @override
  State<SocialProfileView> createState() => _SocialProfileViewState();
}

class _SocialProfileViewState extends State<SocialProfileView> {
  late AccountUser user = widget.initialUser;
  late final feed = FeedController(
    accounts: widget.accounts,
    userId: user.id,
    scope: widget.own ? 'mine' : 'all',
  );
  bool busy = false;
  String? error;
  String contentTab = 'posts';

  @override
  void initState() {
    super.initState();
    widget.accounts.addListener(changed);
    unawaited(refresh());
  }

  @override
  void didUpdateWidget(covariant SocialProfileView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.visible && !oldWidget.visible) unawaited(refresh());
  }

  void changed() {
    if (!mounted) return;
    if (widget.own && widget.accounts.user != null) {
      user = widget.accounts.user!;
    }
    setState(() {});
  }

  Future<void> refresh() async {
    try {
      final fresh = await widget.accounts.userById(user.id);
      if (mounted) {
        setState(() {
          user = fresh;
          error = null;
        });
      }
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    }
    await feed.refresh();
  }

  Future<void> follow() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final next = await widget.accounts.follow(user.id, !user.isFollowing);
      if (mounted) setState(() => user = next);
      await widget.accounts.home.loadStories();
    } on AccountFailure catch (e) {
      if (mounted) showNote(context, e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> menu() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: TomiPalette.of(context).surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(
          color: TomiPalette.of(context).accent.withValues(alpha: .35),
        ),
      ),
      builder: (c) => ValueListenableBuilder<ThemeMode>(
        valueListenable: TomiThemeController.instance,
        builder: (ctx, mode, _) {
          final p = TomiPalette.of(ctx);
          final isDark = mode == ThemeMode.dark;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(8, 2, 8, 12),
                    child: Text(
                      'قائمة حسابي',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: p.text,
                      ),
                    ),
                  ),
                  Material(
                    color: p.raised,
                    clipBehavior: Clip.antiAlias,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(color: p.accent.withValues(alpha: .35)),
                    ),
                    child: SwitchListTile(
                      key: const Key('profile-menu-theme-toggle'),
                      secondary: Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(
                          color: p.accent.withValues(alpha: .16),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          isDark
                              ? Icons.dark_mode_rounded
                              : Icons.light_mode_rounded,
                          color: p.accent,
                          size: 22,
                        ),
                      ),
                      title: Text(
                        isDark ? 'الوضع الداكن (الليلي)' : 'الوضع الفاتح العادي',
                        style: TextStyle(
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                      subtitle: Text(
                        isDark
                            ? 'تبديل إلى المظهر الفاتح الأنيق'
                            : 'الرجوع إلى المظهر الداكن الذهبي',
                        style: TextStyle(fontSize: 12, color: p.muted),
                      ),
                      value: isDark,
                      onChanged: TomiThemeController.instance.setDark,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _ProfileMenuTile(
                    key: const Key('profile-menu-settings'),
                    icon: Icons.admin_panel_settings_outlined,
                    color: p.accent,
                    title: 'الإعدادات والخصوصية',
                    subtitle:
                        'كلمة المرور، اليوزر، الحماية، توفير الإنترنت والخصوصية',
                    onTap: () {
                      Navigator.pop(c);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              AccountSettingsPage(accounts: widget.accounts),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _ProfileMenuTile(
                    key: const Key('profile-menu-subscriptions'),
                    icon: Icons.workspace_premium_outlined,
                    color: p.gold,
                    title: 'الاشتراكات',
                    subtitle: 'VIP • الباقة الشهرية • تومبل • يوزر مميز',
                    onTap: () {
                      Navigator.pop(c);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              SubscriptionsPage(accounts: widget.accounts),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _ProfileMenuTile(
                    icon: Icons.auto_awesome_outlined,
                    color: TomiColors.pink,
                    title: 'الهوية والمظهر',
                    subtitle: 'الإطارات، الشارات وتخصيص مظهرك في tomi',
                    onTap: () {
                      Navigator.pop(c);
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              IdentityStudioPage(accounts: widget.accounts),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: 8),
                  _ProfileMenuTile(
                    icon: Icons.account_balance_wallet_outlined,
                    color: p.accentSoft,
                    title: 'المحفظة والكوينز',
                    subtitle: 'رصيدك الحالي وقائمة أسعار الشحن',
                    onTap: () {
                      Navigator.pop(c);
                      wallet.WalletPage.open(context);
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (mounted) await refresh();
  }

  Future<void> openPost(SocialPost p) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            SocialPostPage(accounts: widget.accounts, initialPost: p),
      ),
    );
    if (mounted) await refresh();
  }

  Future<void> followers(String kind) async {
    await Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) =>
            FollowersPage(accounts: widget.accounts, user: user, kind: kind),
      ),
    );
    if (mounted) await refresh();
  }

  @override
  void dispose() {
    widget.accounts.removeListener(changed);
    feed.dispose();
    super.dispose();
  }

  String get _shortId {
    final numeric = user.id.replaceAll(RegExp(r'[^0-9]'), '');
    if (numeric.length >= 6) return numeric.substring(0, 6);
    return user.id.length <= 8 ? user.id : user.id.substring(0, 8);
  }

  int get _likesTotal =>
      feed.posts.fold<int>(0, (sum, p) => sum + p.likesCount);

  List<SocialPost> _displayPosts() {
    if (contentTab == 'videos') {
      return feed.posts.where((p) => p.video != null).toList();
    }
    if (contentTab == 'saved') {
      return feed.posts.where((p) => p.saved).toList();
    }
    return feed.posts;
  }

  Widget _statCol(
    TomiPalette p,
    int value,
    String label, {
    VoidCallback? onTap,
  }) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                formatTomiCompact(value),
                textDirection: TextDirection.ltr,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  color: p.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget _badgePill({
    required IconData icon,
    required String label,
    required List<Color> bgColors,
    required Color borderColor,
    required Color iconColor,
    required VoidCallback onTap,
  }) => Material(
    color: Colors.transparent,
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(TomiRadius.pill),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: bgColors,
          ),
          borderRadius: BorderRadius.circular(TomiRadius.pill),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: .20),
              blurRadius: 10,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 14, color: iconColor),
              const SizedBox(width: 5),
              Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  color: Color(0xFFF5EBD5),
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => TomiAmbientBackdrop(
    child: AnimatedBuilder(
      animation: Listenable.merge([feed, widget.accounts.home]),
      builder: (c, _) {
        final p = TomiPalette.of(c);
        final shownPosts = _displayPosts();
        return RefreshIndicator(
          onRefresh: refresh,
          child: CustomScrollView(
            key: PageStorageKey('profile-${user.id}'),
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              // Top bar: @username (right) + settings & share (left)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: Row(
                    children: [
                      if (!widget.own) ...[
                        IconButton(
                          tooltip: 'رجوع',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.pop(context),
                          icon: Icon(
                            Icons.arrow_forward_rounded,
                            color: p.text,
                          ),
                        ),
                        const SizedBox(width: 4),
                      ],
                      Flexible(
                        child: Text(
                          '@${user.username}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textDirection: TextDirection.ltr,
                          style: TextStyle(
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                            color: p.text,
                          ),
                        ),
                      ),
                      const Spacer(),
                      if (widget.own) ...[
                        IconButton(
                          key: const Key('profile-menu'),
                          tooltip: 'قائمة حسابي',
                          visualDensity: VisualDensity.compact,
                          onPressed: menu,
                          icon: Icon(
                            Icons.settings_outlined,
                            color: p.text,
                            size: 24,
                          ),
                        ),
                        IconButton(
                          tooltip: 'مشاركة الملف',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(
                              builder: (_) => ShareCodePage(
                                url: 'tomi://profile/${user.id}',
                                title: 'مشاركة ملف ${user.displayName}',
                              ),
                            ),
                          ),
                          icon: Icon(
                            Icons.reply_rounded,
                            color: p.text,
                            size: 24,
                          ),
                        ),
                      ] else
                        IconButton(
                          tooltip: 'الإبلاغ عن الحساب',
                          visualDensity: VisualDensity.compact,
                          onPressed: () => showReportDialog(
                            context,
                            widget.accounts,
                            targetType: 'account',
                            targetId: user.id,
                            title: 'الإبلاغ عن ${user.displayName}',
                          ),
                          icon: Icon(
                            Icons.more_vert_rounded,
                            color: p.text,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              // Centered golden ringed avatar + Lv pill + Name + ID + Bio + Stats + Actions + Badges
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                  child: Column(
                    children: [
                      Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 112,
                            height: 112,
                            padding: const EdgeInsets.all(3),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: TomiGradients.brand,
                              boxShadow: [
                                BoxShadow(
                                  color: p.accent.withValues(alpha: .38),
                                  blurRadius: 26,
                                  spreadRadius: 1,
                                ),
                              ],
                            ),
                            child: Container(
                              padding: const EdgeInsets.all(3),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.background,
                              ),
                              child: StoryAvatar(
                                user: user,
                                size: 98,
                                hasStory:
                                    widget.accounts.home.hasStory(user.id) ||
                                    user.hasStory,
                                unseen: widget.accounts.home.hasStory(user.id)
                                    ? widget.accounts.home.unseen(user.id)
                                    : true,
                                onTap: () => openStoryAvatar(
                                  context,
                                  widget.accounts,
                                  user,
                                ),
                              ),
                            ),
                          ),
                          Positioned(
                            bottom: -8,
                            child: GestureDetector(
                              onTap: () =>
                                  showGameProgress(context, user.gameProgress),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 3.5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [
                                      Color(0xFF9F7A36),
                                      Color(0xFFD6AE5B),
                                      Color(0xFF7B5D27),
                                    ],
                                  ),
                                  borderRadius: BorderRadius.circular(
                                    TomiRadius.pill,
                                  ),
                                  border: Border.all(
                                    color: TomiColors.accentSoft.withValues(
                                      alpha: .75,
                                    ),
                                  ),
                                ),
                                child: Text(
                                  '◆ Lv ${user.gameProgress.level}',
                                  textDirection: TextDirection.ltr,
                                  style: const TextStyle(
                                    color: Color(0xFF140F06),
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Text(
                        user.displayName,
                        key: widget.own
                            ? const Key('saved-profile-name')
                            : null,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(10),
                        onTap: () async {
                          await Clipboard.setData(
                            ClipboardData(text: _shortId),
                          );
                          if (context.mounted) {
                            showNote(context, 'تم نسخ الآي دي: $_shortId');
                          }
                        },
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 2,
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                'ID: $_shortId',
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  color: p.muted,
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Icon(
                                Icons.copy_rounded,
                                size: 13,
                                color: p.muted,
                              ),
                            ],
                          ),
                        ),
                      ),
                      if (user.bio.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        Text(
                          user.bio,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: p.isDark
                                ? const Color(0xFFD5DAE5)
                                : p.muted,
                            fontSize: 13,
                            height: 1.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      // 3-column stats row
                      Row(
                        children: [
                          _statCol(
                            p,
                            user.followersCount,
                            'متابعون',
                            onTap: () => followers('followers'),
                          ),
                          Container(width: 1, height: 30, color: p.divider),
                          _statCol(
                            p,
                            user.followingCount,
                            'أتابعه',
                            onTap: () => followers('following'),
                          ),
                          Container(width: 1, height: 30, color: p.divider),
                          _statCol(p, _likesTotal, 'الإعجابات'),
                        ],
                      ),
                      const SizedBox(height: 14),
                      // Dual pill buttons
                      Row(
                        children: [
                          Expanded(
                            child: Material(
                              color: Colors.transparent,
                              child: InkWell(
                                key: widget.own
                                    ? const Key('edit-account')
                                    : const Key('follow-account'),
                                borderRadius: BorderRadius.circular(
                                  TomiRadius.pill,
                                ),
                                onTap: busy
                                    ? null
                                    : widget.own
                                    ? () async {
                                        await Navigator.push(
                                          context,
                                          MaterialPageRoute<void>(
                                            builder: (_) => EditAccountPage(
                                              accounts: widget.accounts,
                                            ),
                                          ),
                                        );
                                        if (mounted) await refresh();
                                      }
                                    : follow,
                                child: Container(
                                  height: 44,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    color: widget.own || user.isFollowing
                                        ? p.raised
                                        : TomiColors.accent,
                                    borderRadius: BorderRadius.circular(
                                      TomiRadius.pill,
                                    ),
                                    border: Border.all(color: p.border),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                      ),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            widget.own
                                                ? Icons.edit_outlined
                                                : user.isFollowing
                                                ? Icons.check_rounded
                                                : Icons
                                                      .person_add_alt_1_rounded,
                                            size: 16,
                                            color:
                                                widget.own || user.isFollowing
                                                ? p.text
                                                : const Color(0xFF13100A),
                                          ),
                                          const SizedBox(width: 6),
                                          Text(
                                            widget.own
                                                ? 'تعديل الملف'
                                                : busy
                                                ? 'جارٍ الحفظ…'
                                                : user.isFollowing
                                                ? 'يتابع'
                                                : 'متابعة',
                                            style: TextStyle(
                                              fontSize: 13.5,
                                              fontWeight: FontWeight.w800,
                                              color:
                                                  widget.own || user.isFollowing
                                                  ? p.text
                                                  : const Color(0xFF13100A),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: widget.own
                                ? SizedBox(
                                    height: 44,
                                    child: TomiCoinPill(
                                      coins: widget.accounts.voiceRooms.coins,
                                      showCharge: true,
                                      onTap: () =>
                                          wallet.WalletPage.open(context),
                                    ),
                                  )
                                : Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(
                                        TomiRadius.pill,
                                      ),
                                      onTap: () => openPrivateChat(
                                        context,
                                        widget.accounts,
                                        user.id,
                                      ),
                                      child: Container(
                                        height: 44,
                                        alignment: Alignment.center,
                                        decoration: BoxDecoration(
                                          color: p.raised,
                                          borderRadius: BorderRadius.circular(
                                            TomiRadius.pill,
                                          ),
                                          border: Border.all(
                                            color: p.accent.withValues(
                                              alpha: .42,
                                            ),
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Icon(
                                              Icons.chat_bubble_outline_rounded,
                                              size: 16,
                                              color: p.accentSoft,
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              'مراسلة',
                                              style: TextStyle(
                                                fontSize: 13.5,
                                                fontWeight: FontWeight.w800,
                                                color: p.text,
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
                      const SizedBox(height: 16),
                      // 6 Metallic Achievement Pills (3x2 grid)
                      GridView.count(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        crossAxisCount: 3,
                        mainAxisSpacing: 8,
                        crossAxisSpacing: 8,
                        childAspectRatio: 2.75,
                        children: [
                          _badgePill(
                            icon: Icons.workspace_premium_rounded,
                            label: 'عضوية VIP',
                            bgColors: const [
                              Color(0xFF3E3016),
                              Color(0xFF1B150D),
                            ],
                            borderColor: const Color(0xFFE5BA63),
                            iconColor: const Color(0xFFF3D48B),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => SubscriptionsPage(
                                  accounts: widget.accounts,
                                ),
                              ),
                            ),
                          ),
                          _badgePill(
                            icon: Icons.mic_rounded,
                            label: 'صوت ذهبي',
                            bgColors: const [
                              Color(0xFF352815),
                              Color(0xFF18140E),
                            ],
                            borderColor: const Color(0xFFD6A84E),
                            iconColor: const Color(0xFFFFD87A),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => IdentityStudioPage(
                                  accounts: widget.accounts,
                                ),
                              ),
                            ),
                          ),
                          _badgePill(
                            icon: Icons.style_rounded,
                            label: 'ملك الجاكارو',
                            bgColors: const [
                              Color(0xFF421C22),
                              Color(0xFF1B1012),
                            ],
                            borderColor: const Color(0xFFB85C68),
                            iconColor: const Color(0xFFF0C997),
                            onTap: () =>
                                showGameProgress(context, user.gameProgress),
                          ),
                          _badgePill(
                            icon: Icons.edit_rounded,
                            label: 'فارس القصيد',
                            bgColors: const [
                              Color(0xFF1B273A),
                              Color(0xFF0E131D),
                            ],
                            borderColor: const Color(0xFF6B85A8),
                            iconColor: const Color(0xFFB9D2F2),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => IdentityStudioPage(
                                  accounts: widget.accounts,
                                ),
                              ),
                            ),
                          ),
                          _badgePill(
                            icon: Icons.auto_awesome_rounded,
                            label: 'نجم الغرف',
                            bgColors: const [
                              Color(0xFF14352C),
                              Color(0xFF0C1A16),
                            ],
                            borderColor: const Color(0xFF3EA386),
                            iconColor: const Color(0xFFF3D48B),
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => ContributionRankingPage(
                                  accounts: widget.accounts,
                                ),
                              ),
                            ),
                          ),
                          _badgePill(
                            icon: Icons.shield_rounded,
                            label: 'أسطورة تومي',
                            bgColors: const [
                              Color(0xFF311D47),
                              Color(0xFF170F22),
                            ],
                            borderColor: const Color(0xFF9E6FD6),
                            iconColor: const Color(0xFFD5B3FF),
                            onTap: () =>
                                showCharismaProgress(context, user.identity),
                          ),
                        ],
                      ),
                      if (error != null) AccountErrorMessage(error!),
                      if (widget.accounts.storageWarning != null && widget.own)
                        AccountErrorMessage(widget.accounts.storageWarning!),
                    ],
                  ),
                ),
              ),
              // 3-tab gold underline switcher
              SliverToBoxAdapter(
                child: TomiSubTabBar(
                  activeId: contentTab,
                  onSelected: (id) {
                    setState(() => contentTab = id);
                    if (id == 'saved' && widget.own) {
                      Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                          builder: (_) => SocialFeedScreen(
                            accounts: widget.accounts,
                            initialScope: 'saved',
                            title: 'المحفوظات',
                          ),
                        ),
                      );
                    }
                  },
                  items: const [
                    TomiSubTabItem(id: 'posts', label: 'منشوراتي'),
                    TomiSubTabItem(id: 'videos', label: 'فيديوهات'),
                    TomiSubTabItem(id: 'saved', label: 'المحفوظات'),
                  ],
                ),
              ),
              if (feed.loading && shownPosts.isEmpty)
                const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(16),
                    child: LinearProgressIndicator(minHeight: 2),
                  ),
                ),
              if (feed.error != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        AccountErrorMessage(feed.error!),
                        TextButton(
                          onPressed: feed.refresh,
                          child: const Text('إعادة المحاولة'),
                        ),
                      ],
                    ),
                  ),
                ),
              if (shownPosts.isEmpty && !feed.loading && feed.error == null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 18, 16, 16),
                    child: TomiCard(
                      child: Column(
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(
                              color: p.accent.withValues(alpha: .12),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.photo_camera_outlined,
                              size: 26,
                              color: p.accent,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            'بعد ماكو منشورات',
                            style: TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.w800,
                              color: p.text,
                            ),
                          ),
                          if (widget.own) ...[
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () async {
                                await showCreateMenu(context, widget.accounts);
                                if (mounted) await refresh();
                              },
                              icon: const Icon(Icons.add_rounded, size: 18),
                              label: const Text('إنشاء منشور جديد'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                sliver: SliverGrid(
                  delegate: SliverChildBuilderDelegate((c, i) {
                    final post = shownPosts[i];
                    return ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Material(
                        color: p.surface,
                        child: InkWell(
                          key: ValueKey('profile-post-${post.id}'),
                          onTap: () => openPost(post),
                          child: Container(
                            decoration: BoxDecoration(
                              border: Border.all(color: p.border),
                              borderRadius: BorderRadius.circular(14),
                              gradient: post.image == null && post.video == null
                                  ? LinearGradient(
                                      begin: Alignment.topRight,
                                      end: Alignment.bottomLeft,
                                      colors: [p.heroStart, p.surface],
                                    )
                                  : null,
                            ),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                if (post.image?.url != null)
                                  NetworkMediaImage(
                                    post.image!.url!,
                                    fit: BoxFit.cover,
                                    cacheWidth: 450,
                                    errorBuilder: (_, _, _) => Icon(
                                      Icons.broken_image_outlined,
                                      color: p.muted,
                                    ),
                                  )
                                else if (post.video != null)
                                  IgnorePointer(
                                    child: InlineSocialVideo(
                                      video: post.video!,
                                      active: widget.visible,
                                      preview: true,
                                      source: () async =>
                                          post.video?.url == null
                                          ? null
                                          : Uri.parse(post.video!.url!),
                                    ),
                                  )
                                else
                                  Padding(
                                    padding: const EdgeInsets.all(10),
                                    child: Center(
                                      child: Text(
                                        post.text,
                                        maxLines: 5,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.text,
                                          height: 1.4,
                                        ),
                                      ),
                                    ),
                                  ),
                                // Subtle bottom-left view count pill
                                Positioned(
                                  left: 6,
                                  bottom: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(
                                        alpha: .62,
                                      ),
                                      borderRadius: BorderRadius.circular(999),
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
                                          formatTomiCompact(
                                            (post.likesCount * 12) + 80,
                                          ),
                                          textDirection: TextDirection.ltr,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.5,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                if (post.video != null)
                                  Positioned(
                                    top: 6,
                                    right: 6,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(
                                          alpha: .58,
                                        ),
                                        shape: BoxShape.circle,
                                      ),
                                      child: const Icon(
                                        Icons.play_arrow_rounded,
                                        size: 14,
                                        color: Colors.white,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    );
                  }, childCount: shownPosts.length),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 6,
                    mainAxisSpacing: 6,
                    childAspectRatio: 0.96,
                  ),
                ),
              ),
              if (feed.nextCursor != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: TextButton(
                      onPressed: feed.loading ? null : feed.loadMore,
                      child: const Text('عرض المزيد'),
                    ),
                  ),
                ),
              const SliverToBoxAdapter(child: SizedBox(height: 112)),
            ],
          ),
        );
      },
    ),
  );
}

class _ProfileMenuTile extends StatelessWidget {
  const _ProfileMenuTile({
    super.key,
    required this.icon,
    required this.color,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });
  final IconData icon;
  final Color color;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Material(
      color: p.raised,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: p.border),
      ),
      child: ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: color.withAlpha(32),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 22),
        ),
        title: Text(
          title,
          style: TextStyle(fontWeight: FontWeight.w800, color: p.text),
        ),
        subtitle: Text(
          subtitle,
          style: TextStyle(fontSize: 12, color: p.muted),
        ),
        trailing: Icon(Icons.chevron_left_rounded, color: p.muted),
      ),
    );
  }
}

String compactCount(int n) => n >= 1000000
    ? '${(n / 1000000).toStringAsFixed(n % 1000000 == 0 ? 0 : 1)}M'
    : n >= 10000
    ? '${(n / 1000).toStringAsFixed(n % 1000 == 0 ? 0 : 1)}K'
    : n.toString();

class FollowersPage extends StatefulWidget {
  const FollowersPage({
    super.key,
    required this.accounts,
    required this.user,
    required this.kind,
  });
  final AccountController accounts;
  final AccountUser user;
  final String kind;
  @override
  State<FollowersPage> createState() => _FollowersPageState();
}

class _FollowersPageState extends State<FollowersPage> {
  List<AccountUser> users = [];
  String? next, error;
  bool loading = false;
  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  Future<void> load({bool more = false}) async {
    if (loading) return;
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await widget.accounts.chatRequest(
        'GET',
        '/v1/users/${widget.user.id}/${widget.kind}',
        query: {if (more && next != null) 'cursor': next!},
      );
      if (mounted)
        setState(() {
          final seen = users.map((x) => x.id).toSet();
          final fresh = (d['users'] as List).map(
            (x) => AccountUser.fromJson(x as Map<String, dynamic>),
          );
          users = more
              ? [...users, ...fresh.where((x) => !seen.contains(x.id))]
              : fresh.toList();
          next = d['nextCursor'] as String?;
        });
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: Text(widget.kind == 'followers' ? 'المتابعون' : 'يتابع'),
      ),
      body: RefreshIndicator(
        onRefresh: load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 24),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            for (final u in users)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: TomiCard(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: ListTile(
                    leading: StoryAvatar(
                      user: u,
                      size: 46,
                      hasStory: u.hasStory,
                      onTap: () => openStoryAvatar(context, widget.accounts, u),
                    ),
                    title: Text(
                      u.username,
                      textDirection: TextDirection.ltr,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                    subtitle: Text(
                      u.displayName,
                      style: TextStyle(color: p.muted),
                    ),
                    trailing: Icon(
                      Icons.chevron_left_rounded,
                      color: p.muted,
                    ),
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => UserAccountPage(
                          accounts: widget.accounts,
                          initialUser: u,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            if (error != null) AccountErrorMessage(error!),
            if (loading)
              const LinearProgressIndicator()
            else if (error != null)
              TextButton(onPressed: load, child: const Text('إعادة المحاولة')),
            if (!loading && error == null && users.isEmpty)
              TomiCard(
                child: ListTile(
                  leading: Icon(Icons.people_outline, color: p.muted),
                  title: Text(
                    'القائمة فارغة حاليًا',
                    style: TextStyle(color: p.text),
                  ),
                ),
              ),
            if (next != null)
              TextButton(
                onPressed: loading ? null : () => load(more: true),
                child: const Text('عرض المزيد'),
              ),
          ],
        ),
      ),
    );
  }
}

class AccountSettingsPage extends StatelessWidget {
  const AccountSettingsPage({super.key, required this.accounts});
  final AccountController accounts;
  void page(BuildContext c, Widget child) =>
      Navigator.push(c, MaterialPageRoute<void>(builder: (_) => child));

  Widget _section(
    TomiPalette p,
    String title,
    IconData headerIcon,
    List<Widget> items,
  ) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
          child: Row(
            children: [
              Icon(headerIcon, size: 15, color: p.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: p.accentSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
        Material(
          color: p.card,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: p.accent.withValues(alpha: p.isDark ? .18 : .32),
            ),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                items[i],
                if (i < items.length - 1)
                  Divider(
                    height: 1,
                    indent: 62,
                    endIndent: 14,
                    color: p.divider,
                  ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row({
    required TomiPalette p,
    Key? key,
    required IconData icon,
    required Color color,
    required String title,
    String? subtitle,
    required VoidCallback onTap,
  }) => ListTile(
    key: key,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
    leading: Container(
      width: 38,
      height: 38,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .14),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: .32)),
      ),
      child: Icon(icon, color: color, size: 20),
    ),
    title: Text(
      title,
      style: TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w700,
        color: p.text,
      ),
    ),
    subtitle: subtitle == null
        ? null
        : Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12, color: p.muted, height: 1.35),
          ),
    trailing: Icon(Icons.chevron_left_rounded, color: p.muted, size: 20),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final me = accounts.user;
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: Text(
          'الإعدادات والخصوصية',
          style: TextStyle(fontWeight: FontWeight.w900, color: p.text),
        ),
      ),
      body: TomiAmbientBackdrop(
        child: ValueListenableBuilder<ThemeMode>(
          valueListenable: TomiThemeController.instance,
          builder: (context, mode, _) {
            final isDark = mode == ThemeMode.dark;
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 32),
              children: [
                if (me != null)
                  Container(
                    margin: const EdgeInsets.only(bottom: 18),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topRight,
                        end: Alignment.bottomLeft,
                        colors: [p.heroStart, p.heroEnd],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(
                        color: p.accent.withValues(alpha: .42),
                      ),
                    ),
                    child: Row(
                      children: [
                        AccountAvatar(me, size: 52),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                me.displayName,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w900,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '@${me.username}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textDirection: TextDirection.ltr,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  color: p.accentSoft,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: p.accent.withValues(alpha: .16),
                                borderRadius: BorderRadius.circular(
                                  TomiRadius.pill,
                                ),
                                border: Border.all(
                                  color: p.accent.withValues(alpha: .48),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_user_rounded,
                                    size: 14,
                                    color: p.accentSoft,
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    'حساب محمي',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w800,
                                      color: p.accentSoft,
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
                _section(p, 'المظهر والعرض', Icons.palette_outlined, [
                  SwitchListTile(
                    key: const Key('theme-mode-toggle'),
                    activeThumbColor: p.accent,
                    secondary: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: .14),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: p.accent.withValues(alpha: .32),
                        ),
                      ),
                      child: Icon(
                        isDark
                            ? Icons.dark_mode_rounded
                            : Icons.light_mode_rounded,
                        color: p.accent,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      'المظهر (الوضع الداكن / الفاتح)',
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: p.text,
                      ),
                    ),
                    subtitle: Text(
                      isDark
                          ? 'الوضع الداكن الذهبي مفعّل • أوقف للوضع الفاتح العادي'
                          : 'الوضع الفاتح العادي الأنيق مفعّل • فعّل للوضع الداكن',
                      style: TextStyle(fontSize: 12, color: p.muted),
                    ),
                    value: isDark,
                    onChanged: TomiThemeController.instance.setDark,
                  ),
                ]),
                _section(
                  p,
                  'الحساب والملف الشخصي',
                  Icons.person_outline_rounded,
                  [
                    _row(
                      p: p,
                      icon: Icons.badge_outlined,
                      color: p.accent,
                      title: 'تغيير الاسم واليوزر والبايو',
                      subtitle: 'تعديل الاسم المعروض، اسم المستخدم والنبذة',
                      onTap: () =>
                          page(context, EditAccountPage(accounts: accounts)),
                    ),
                    _row(
                      p: p,
                      key: const Key('edit-avatar'),
                      icon: Icons.account_circle_outlined,
                      color: TomiColors.pink,
                      title: 'تغيير الصورة الشخصية',
                      subtitle: 'تحديث صورة حسابك في المنشورات والغرف',
                      onTap: () =>
                          page(context, AvatarEditorPage(accounts: accounts)),
                    ),
                    _row(
                      p: p,
                      icon: Icons.lock_outline_rounded,
                      color: p.gold,
                      title: 'تغيير كلمة المرور',
                      subtitle: 'تحديث كلمة السر الحالية لحماية أقوى',
                      onTap: () =>
                          page(context, ChangePasswordPage(accounts: accounts)),
                    ),
                  ],
                ),
                _section(p, 'الحماية والأمان', Icons.shield_outlined, [
                  _row(
                    p: p,
                    key: const Key('security-protection'),
                    icon: Icons.verified_user_outlined,
                    color: p.accentSoft,
                    title: 'حماية الحساب والتحقق بخطوتين',
                    subtitle: 'المصادقة الثنائية، رموز الاحتياط وسجل الأمان',
                    onTap: () => page(
                      context,
                      SecurityProtectionPage(accounts: accounts),
                    ),
                  ),
                  _row(
                    p: p,
                    key: const Key('session-security'),
                    icon: Icons.devices_rounded,
                    color: p.accent,
                    title: 'الأجهزة والجلسات النشطة',
                    subtitle: 'مراجعة الأجهزة المتصلة وإنهاء الجلسات الأخرى',
                    onTap: () =>
                        page(context, SessionSecurityPage(accounts: accounts)),
                  ),
                ]),
                _section(
                  p,
                  'الخصوصية وتوفير استهلاك الإنترنت',
                  Icons.data_saver_on_rounded,
                  [
                    _row(
                      p: p,
                      key: const Key('contact-media-settings'),
                      icon: Icons.network_check_rounded,
                      color: p.gold,
                      title: 'توفير البيانات وخصوصية التواصل',
                      subtitle:
                          'توفير الإنترنت، Wi-Fi فقط، الجودة الذكية ومن يتواصل معك',
                      onTap: () =>
                          page(context, PreferencesPage(accounts: accounts)),
                    ),
                    _row(
                      p: p,
                      key: const Key('privacy-center'),
                      icon: Icons.privacy_tip_outlined,
                      color: TomiColors.violet,
                      title: 'مركز الخصوصية وحذف الحساب',
                      subtitle: 'المحظورون، بياناتك، السياسة وحذف الحساب نهائياً',
                      onTap: () =>
                          page(context, PrivacyCenterPage(accounts: accounts)),
                    ),
                    ModerationSettingsEntry(accounts: accounts),
                  ],
                ),
                _section(
                  p,
                  'الإشعارات والتواصل',
                  Icons.notifications_none_rounded,
                  [
                    _row(
                      p: p,
                      key: const Key('notification-settings'),
                      icon: Icons.notifications_active_outlined,
                      color: p.accent,
                      title: 'الإشعارات والأصوات',
                      subtitle: 'تنبيهات الرسائل، المكالمات، الرومات والهدايا',
                      onTap: () => page(
                        context,
                        NotificationSettingsPage(controller: accounts.push),
                      ),
                    ),
                    _row(
                      p: p,
                      key: const Key('call-history'),
                      icon: Icons.history_rounded,
                      color: p.accentSoft,
                      title: 'سجل المكالمات',
                      subtitle: 'سجل المكالمات الصوتية ومكالمات الفيديو',
                      onTap: () => page(
                        context,
                        CallHistoryPage(calls: accounts.calls),
                      ),
                    ),
                  ],
                ),
                _section(p, 'الهوية والمحتوى', Icons.auto_awesome_outlined, [
                  _row(
                    p: p,
                    icon: Icons.auto_awesome_outlined,
                    color: TomiColors.pink,
                    title: 'الهوية والمظهر',
                    subtitle: 'الإطارات، الشارات وتخصيص طابع حسابك',
                    onTap: () =>
                        page(context, IdentityStudioPage(accounts: accounts)),
                  ),
                  _row(
                    p: p,
                    key: const Key('open-community-ranking'),
                    icon: Icons.leaderboard_outlined,
                    color: p.gold,
                    title: 'نجوم تومي',
                    subtitle: 'تصنيف المتصدرين ومساهمات المجتمع',
                    onTap: () => page(
                      context,
                      ContributionRankingPage(accounts: accounts),
                    ),
                  ),
                  _row(
                    p: p,
                    key: const Key('saved-posts-settings'),
                    icon: Icons.bookmarks_outlined,
                    color: p.accent,
                    title: 'المنشورات المحفوظة',
                    subtitle: 'تصفح كل المنشورات التي قمت بحفظها',
                    onTap: () => page(
                      context,
                      SocialFeedScreen(
                        accounts: accounts,
                        initialScope: 'saved',
                        title: 'المحفوظات',
                      ),
                    ),
                  ),
                  _row(
                    p: p,
                    key: const Key('saved-collections'),
                    icon: Icons.folder_outlined,
                    color: TomiColors.violet,
                    title: 'مجموعات المحفوظات',
                    subtitle: 'تنظيم المحفوظات في مجلدات خاصة',
                    onTap: () => page(
                      context,
                      SavedCollectionsPage(accounts: accounts),
                    ),
                  ),
                ]),
                _section(p, 'الدعم والمساعدة', Icons.support_agent_rounded, [
                  _row(
                    p: p,
                    key: const Key('community-tools'),
                    icon: Icons.dashboard_customize_outlined,
                    color: p.accentSoft,
                    title: 'أدوات TOMI والدعم الفني',
                    subtitle: 'المساعدة، الإبلاغ عن مشكلة ومعلومات التطبيق',
                    onTap: () => page(
                      context,
                      CommunityToolsPage(accounts: accounts),
                    ),
                  ),
                ]),
                Material(
                  color: TomiColors.pink.withValues(alpha: .10),
                  clipBehavior: Clip.antiAlias,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(
                      color: TomiColors.pink.withValues(alpha: .42),
                    ),
                  ),
                  child: ListTile(
                    key: const Key('logout-account'),
                    leading: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: TomiColors.pink.withValues(alpha: .18),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(
                        Icons.logout_rounded,
                        color: TomiColors.pink,
                        size: 20,
                      ),
                    ),
                    title: const Text(
                      'تسجيل الخروج',
                      style: TextStyle(
                        color: TomiColors.pink,
                        fontWeight: FontWeight.w800,
                        fontSize: 14.5,
                      ),
                    ),
                    subtitle: Text(
                      'الخروج من هذا الجهاز مع حفظ بيانات حسابك',
                      style: TextStyle(color: p.muted, fontSize: 11.5),
                    ),
                    onTap: () async {
                      final ok = await showDialog<bool>(
                        context: context,
                        builder: (c) => AlertDialog(
                          title: const Text('تسجيل الخروج؟'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(c, false),
                              child: const Text('إلغاء'),
                            ),
                            FilledButton(
                              onPressed: () => Navigator.pop(c, true),
                              child: const Text('خروج'),
                            ),
                          ],
                        ),
                      );
                      if (ok != true) return;
                      try {
                        await accounts.logout();
                        if (context.mounted)
                          Navigator.popUntil(context, (r) => r.isFirst);
                      } on AccountFailure catch (e) {
                        if (context.mounted) showNote(context, e.message);
                      }
                    },
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class SubscriptionsPage extends StatefulWidget {
  const SubscriptionsPage({super.key, required this.accounts});
  final AccountController accounts;
  @override
  State<SubscriptionsPage> createState() => _SubscriptionsPageState();
}

class _SubscriptionsPageState extends State<SubscriptionsPage> {
  List<Map<String, dynamic>> services = [];
  String? error;
  bool loading = true;
  @override
  void initState() {
    super.initState();
    unawaited(load());
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final d = await widget.accounts.chatRequest(
        'GET',
        '/v1/subscriptions/catalog',
      );
      if (mounted)
        setState(
          () => services = (d['services'] as List).cast<Map<String, dynamic>>(),
        );
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: const Text('الاشتراكات'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
                colors: p.isDark
                    ? const [Color(0xFF332613), TomiColors.surface]
                    : [p.heroStart, p.surface],
              ),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: p.gold.withAlpha(110)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.workspace_premium_rounded,
                      color: p.gold,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'خدمات TOMI',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w900,
                          color: p.text,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'راح تتوفر التفاصيل والمزايا والأسعار عند إطلاق كل خدمة.',
                  style: TextStyle(color: p.muted, height: 1.5),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (loading) const LinearProgressIndicator(minHeight: 2),
          if (error != null) ...[
            AccountErrorMessage(error!),
            TextButton(onPressed: load, child: const Text('إعادة المحاولة')),
          ],
          for (final service in services)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: TomiCard(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  leading: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.gold.withAlpha(30),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      service['id'] == 'username'
                          ? Icons.alternate_email_rounded
                          : Icons.workspace_premium_outlined,
                      color: p.gold,
                    ),
                  ),
                  title: Text(
                    service['name'] as String,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                  subtitle: Text(
                    service['description'] as String,
                    style: TextStyle(color: p.muted),
                  ),
                  trailing: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: p.gold.withAlpha(24),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.gold.withAlpha(90)),
                    ),
                    child: Text(
                      'قريبًا',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.gold,
                      ),
                    ),
                  ),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => SubscriptionDetailsPage(
                        accounts: widget.accounts,
                        service: service,
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class SubscriptionDetailsPage extends StatefulWidget {
  const SubscriptionDetailsPage({
    super.key,
    required this.accounts,
    required this.service,
  });
  final AccountController accounts;
  final Map<String, dynamic> service;
  @override
  State<SubscriptionDetailsPage> createState() =>
      _SubscriptionDetailsPageState();
}

class _SubscriptionDetailsPageState extends State<SubscriptionDetailsPage> {
  final name = TextEditingController();
  bool busy = false;
  String? message;
  Future<void> check() async {
    if (busy) return;
    final validation = usernameError(name.text);
    if (validation != null) {
      setState(() => message = validation);
      return;
    }
    setState(() => busy = true);
    try {
      final d = await widget.accounts.chatRequest(
        'GET',
        '/v1/subscriptions/usernames',
        query: {'username': name.text.trim()},
      );
      if (mounted) setState(() => message = d['message'] as String);
    } on AccountFailure catch (e) {
      if (mounted) setState(() => message = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: Text(widget.service['name'] as String),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TomiCard(
            child: Column(
              children: [
                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: p.gold.withAlpha(28),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.workspace_premium_outlined,
                    size: 42,
                    color: p.gold,
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  widget.service['name'] as String,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'الخدمة قيد التجهيز. راح تنضاف التفاصيل والأسعار وطريقة الاشتراك عند الإطلاق.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.muted, height: 1.6),
                ),
              ],
            ),
          ),
          if (widget.service['id'] == 'username') ...[
            const SizedBox(height: 16),
            TomiCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: name,
                    textDirection: TextDirection.ltr,
                    decoration: const InputDecoration(
                      labelText: 'اليوزر المطلوب',
                      prefixText: '@',
                    ),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    onPressed: busy ? null : check,
                    child: Text(busy ? 'جارٍ التحقق…' : 'فحص توفر اليوزر'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'فحص التوفر لا يحجز اليوزر ولا ينفّذ عملية شراء.',
                    style: TextStyle(fontSize: 12, color: p.muted),
                  ),
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 12),
                      child: Text(
                        message!,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
