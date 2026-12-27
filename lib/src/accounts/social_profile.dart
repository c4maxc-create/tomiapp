import '../preferences/network_media_image.dart';
import '../experience/share_code_page.dart';
import '../experience/community_pages.dart';
import '../experience/experience_pages.dart';
import '../preferences/preferences_page.dart';
import '../identity/progress_cards.dart';

import 'dart:async';

import 'package:flutter/material.dart';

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
    if (widget.own && widget.accounts.user != null)
      user = widget.accounts.user!;
    setState(() {});
  }

  Future<void> refresh() async {
    try {
      final fresh = await widget.accounts.userById(user.id);
      if (mounted)
        setState(() {
          user = fresh;
          error = null;
        });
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
      backgroundColor: TomiColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (c) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Padding(
                padding: EdgeInsets.fromLTRB(8, 2, 8, 12),
                child: Text(
                  'قائمة حسابي',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: TomiColors.text,
                  ),
                ),
              ),
              _ProfileMenuTile(
                key: const Key('profile-menu-settings'),
                icon: Icons.settings_outlined,
                color: TomiColors.accent,
                title: 'الإعدادات',
                subtitle: 'الأمان، الخصوصية، الإشعارات وتفضيلات الحساب',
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
                color: TomiColors.gold,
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
                subtitle: 'الإطارات، الشارات وتخصيص مظهرك في TOMI',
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
            ],
          ),
        ),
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

  @override
  void dispose() {
    widget.accounts.removeListener(changed);
    feed.dispose();
    super.dispose();
  }

  Widget count(int value, String label, {VoidCallback? onTap}) => Expanded(
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                compactCount(value),
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                  color: TomiColors.text,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: TomiColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  Widget identityHeader(BuildContext context) {
    final avatar = Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: const LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: [TomiColors.accent, TomiColors.pink],
        ),
        boxShadow: [
          BoxShadow(
            color: TomiColors.accent.withAlpha(55),
            blurRadius: 18,
            spreadRadius: 1,
          ),
        ],
      ),
      child: StoryAvatar(
        user: user,
        size: 92,
        hasStory: widget.accounts.home.hasStory(user.id) || user.hasStory,
        unseen: widget.accounts.home.hasStory(user.id)
            ? widget.accounts.home.unseen(user.id)
            : true,
        add: widget.own,
        onTap: () => openStoryAvatar(context, widget.accounts, user),
        onAdd: () => composeStory(context, widget.accounts),
      ),
    );
    final nameText = Text(
      user.displayName,
      key: widget.own ? const Key('saved-profile-name') : null,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
      style: const TextStyle(
        fontWeight: FontWeight.w800,
        fontSize: 20,
        color: TomiColors.text,
        height: 1.25,
      ),
    );
    final handleChip = Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: TomiColors.raised,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: TomiColors.border),
      ),
      child: Text(
        '@${user.username}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textDirection: TextDirection.ltr,
        style: const TextStyle(
          fontSize: 11.5,
          color: TomiColors.muted,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
    final name = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        nameText,
        const SizedBox(height: 5),
        handleChip,
        const SizedBox(height: 10),
        TomiProgressTiles(user: user, compact: true),
      ],
    );
    final stats = Container(
      decoration: BoxDecoration(
        color: TomiColors.raised.withAlpha(210),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: TomiColors.border),
      ),
      child: Row(
        children: [
          count(
            user.postsCount,
            'منشورات',
            onTap: () {
              if (feed.posts.isNotEmpty) openPost(feed.posts.first);
            },
          ),
          Container(width: 1, height: 28, color: TomiColors.border),
          count(
            user.followersCount,
            'متابعون',
            onTap: () => followers('followers'),
          ),
          Container(width: 1, height: 28, color: TomiColors.border),
          count(
            user.followingCount,
            'يتابع',
            onTap: () => followers('following'),
          ),
        ],
      ),
    );
    return LayoutBuilder(
      builder: (context, box) {
        final compact =
            box.maxWidth < 360 ||
            MediaQuery.textScalerOf(context).scale(16) > 22;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                avatar,
                SizedBox(width: compact ? 12 : 16),
                Expanded(child: name),
              ],
            ),
            const SizedBox(height: 14),
            stats,
          ],
        );
      },
    );
  }

  Widget _quickShortcuts(BuildContext context) {
    Widget chip({
      required IconData icon,
      required String label,
      required Color color,
      required VoidCallback onTap,
    }) => Material(
      color: TomiColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: const BorderSide(color: TomiColors.border),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 28,
                height: 28,
                decoration: BoxDecoration(
                  color: color.withAlpha(32),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, size: 16, color: color),
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: TomiColors.text,
                ),
              ),
            ],
          ),
        ),
      ),
    );

    return Directionality(
      textDirection: TextDirection.rtl,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 2),
        child: Row(
          children: [
            chip(
              icon: Icons.workspace_premium_outlined,
              label: 'الاشتراكات',
              color: TomiColors.gold,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => SubscriptionsPage(accounts: widget.accounts),
                ),
              ),
            ),
            const SizedBox(width: 8),
            chip(
              icon: Icons.auto_awesome_outlined,
              label: 'الهوية',
              color: TomiColors.pink,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => IdentityStudioPage(accounts: widget.accounts),
                ),
              ),
            ),
            const SizedBox(width: 8),
            chip(
              icon: Icons.bookmarks_outlined,
              label: 'المحفوظات',
              color: TomiColors.accent,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => SocialFeedScreen(
                    accounts: widget.accounts,
                    initialScope: 'saved',
                    title: 'المحفوظات',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            chip(
              icon: Icons.leaderboard_outlined,
              label: 'نجوم تومي',
              color: TomiColors.gold,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      ContributionRankingPage(accounts: widget.accounts),
                ),
              ),
            ),
            const SizedBox(width: 8),
            chip(
              icon: Icons.history_rounded,
              label: 'سجل المكالمات',
              color: TomiColors.accentSoft,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => CallHistoryPage(calls: widget.accounts.calls),
                ),
              ),
            ),
          ],
        ),
      ),
    );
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
  Widget build(BuildContext context) => ColoredBox(
    color: TomiColors.background,
    child: AnimatedBuilder(
      animation: Listenable.merge([feed, widget.accounts.home]),
      builder: (c, _) => RefreshIndicator(
        onRefresh: refresh,
        child: CustomScrollView(
          key: PageStorageKey('profile-${user.id}'),
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            SliverToBoxAdapter(
              child: Directionality(
                textDirection: TextDirection.ltr,
                child: Container(
                  margin: const EdgeInsets.fromLTRB(14, 10, 14, 0),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [Color(0xFF1A223B), TomiColors.surface],
                    ),
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: TomiColors.border),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withAlpha(90),
                        blurRadius: 24,
                        offset: const Offset(0, 12),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(28),
                    child: Stack(
                      children: [
                        Positioned(
                          top: -42,
                          right: -32,
                          child: IgnorePointer(
                            child: Container(
                              width: 150,
                              height: 150,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    TomiColors.accent.withAlpha(46),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          top: -30,
                          left: -35,
                          child: IgnorePointer(
                            child: Container(
                              width: 140,
                              height: 140,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: RadialGradient(
                                  colors: [
                                    TomiColors.pink.withAlpha(38),
                                    Colors.transparent,
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 10, 16, 18),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (!widget.own)
                                    _HeaderIconButton(
                                      tooltip: 'رجوع',
                                      icon: Icons.arrow_back_rounded,
                                      onPressed: () => Navigator.pop(context),
                                    )
                                  else
                                    _HeaderIconButton(
                                      tooltip: 'إضافة',
                                      icon: Icons.add_rounded,
                                      onPressed: () async {
                                        await showCreateMenu(
                                          context,
                                          widget.accounts,
                                        );
                                        if (mounted) await refresh();
                                      },
                                    ),
                                  Expanded(
                                    child: Text(
                                      user.username,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        color: TomiColors.text,
                                        letterSpacing: 0.2,
                                      ),
                                    ),
                                  ),
                                  if (widget.own)
                                    _HeaderIconButton(
                                      key: const Key('profile-menu'),
                                      tooltip: 'قائمة حسابي',
                                      icon: Icons.menu_rounded,
                                      onPressed: menu,
                                    )
                                  else
                                    _HeaderIconButton(
                                      tooltip: 'الإبلاغ عن الحساب',
                                      icon: Icons.more_vert_rounded,
                                      onPressed: () => showReportDialog(
                                        context,
                                        widget.accounts,
                                        targetType: 'account',
                                        targetId: user.id,
                                        title: 'الإبلاغ عن ${user.displayName}',
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              identityHeader(context),
                              if (user.bio.isNotEmpty)
                                Container(
                                  width: double.infinity,
                                  margin: const EdgeInsets.only(top: 12),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 10,
                                  ),
                                  decoration: BoxDecoration(
                                    color: TomiColors.background.withAlpha(110),
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: TomiColors.border.withAlpha(160),
                                    ),
                                  ),
                                  child: Directionality(
                                    textDirection: TextDirection.rtl,
                                    child: Text(
                                      user.bio,
                                      style: const TextStyle(
                                        color: TomiColors.text,
                                        fontSize: 13.5,
                                        height: 1.55,
                                      ),
                                    ),
                                  ),
                                ),
                              const SizedBox(height: 14),
                              Directionality(
                                textDirection: TextDirection.rtl,
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: FilledButton(
                                        style: FilledButton.styleFrom(
                                          backgroundColor:
                                              widget.own || !user.isFollowing
                                              ? TomiColors.accent
                                              : TomiColors.raised,
                                          foregroundColor:
                                              widget.own || !user.isFollowing
                                              ? TomiColors.background
                                              : TomiColors.text,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 11,
                                          ),
                                        ),
                                        key: widget.own
                                            ? const Key('edit-account')
                                            : const Key('follow-account'),
                                        onPressed: busy
                                            ? null
                                            : widget.own
                                            ? () async {
                                                await Navigator.push(
                                                  context,
                                                  MaterialPageRoute<void>(
                                                    builder: (_) =>
                                                        EditAccountPage(
                                                          accounts:
                                                              widget.accounts,
                                                        ),
                                                  ),
                                                );
                                                if (mounted) await refresh();
                                              }
                                            : follow,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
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
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                widget.own
                                                    ? 'تعديل الملف الشخصي'
                                                    : busy
                                                    ? 'جارٍ الحفظ…'
                                                    : user.isFollowing
                                                    ? 'يتابع ▾'
                                                    : 'متابعة',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w800,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(
                                          backgroundColor: TomiColors.raised,
                                          foregroundColor: TomiColors.text,
                                          side: const BorderSide(
                                            color: TomiColors.border,
                                          ),
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(
                                              14,
                                            ),
                                          ),
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 11,
                                          ),
                                        ),
                                        onPressed: widget.own
                                            ? () async {
                                                await Navigator.push(
                                                  context,
                                                  MaterialPageRoute<void>(
                                                    builder: (_) => ShareCodePage(
                                                      url:
                                                          'tomi://profile/${user.id}',
                                                      title:
                                                          'مشاركة ملف ${user.displayName}',
                                                    ),
                                                  ),
                                                );
                                              }
                                            : () => openPrivateChat(
                                                context,
                                                widget.accounts,
                                                user.id,
                                              ),
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Icon(
                                                widget.own
                                                    ? Icons.qr_code_2_rounded
                                                    : Icons
                                                          .chat_bubble_outline_rounded,
                                                size: 16,
                                                color: TomiColors.accent,
                                              ),
                                              const SizedBox(width: 5),
                                              Text(
                                                widget.own
                                                    ? 'مشاركة الملف الشخصي'
                                                    : 'مراسلة',
                                                style: const TextStyle(
                                                  fontSize: 12.5,
                                                  fontWeight: FontWeight.w700,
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
                              if (error != null) AccountErrorMessage(error!),
                              if (widget.accounts.storageWarning != null &&
                                  widget.own)
                                AccountErrorMessage(
                                  widget.accounts.storageWarning!,
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            if (widget.own) SliverToBoxAdapter(child: _quickShortcuts(context)),
            SliverToBoxAdapter(
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 10),
                  child: Row(
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: TomiColors.accent.withAlpha(24),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: TomiColors.accent.withAlpha(110),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(
                                Icons.grid_view_rounded,
                                size: 16,
                                color: TomiColors.accent,
                              ),
                              const SizedBox(width: 6),
                              Flexible(
                                child: Text(
                                  'معرض المنشورات (${compactCount(user.postsCount)})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: TomiColors.text,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Divider(height: 1, color: TomiColors.border),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            if (feed.loading && feed.posts.isEmpty)
              const SliverToBoxAdapter(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 16),
                  child: LinearProgressIndicator(minHeight: 2),
                ),
              ),
            if (feed.error != null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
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
            if (feed.posts.isEmpty && !feed.loading && feed.error == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                  child: TomiCard(
                    child: Column(
                      children: [
                        Container(
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: TomiColors.accent.withAlpha(24),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.photo_camera_outlined,
                            size: 28,
                            color: TomiColors.accent,
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          'بعد ماكو منشورات',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            color: TomiColors.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.own
                              ? 'شارك لحظاتك الأولى بالصور أو الفيديو أو النص.'
                              : 'ماكو منشورات منشورة في هذا الحساب حاليًا.',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: TomiColors.muted,
                          ),
                        ),
                        if (widget.own) ...[
                          const SizedBox(height: 14),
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
              padding: const EdgeInsets.symmetric(horizontal: 14),
              sliver: SliverGrid(
                delegate: SliverChildBuilderDelegate((c, i) {
                  final p = feed.posts[i];
                  return ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: Material(
                      color: TomiColors.surface,
                      child: InkWell(
                        key: ValueKey('profile-post-${p.id}'),
                        onTap: () => openPost(p),
                        child: Container(
                          decoration: BoxDecoration(
                            border: Border.all(
                              color: TomiColors.border.withAlpha(150),
                            ),
                            borderRadius: BorderRadius.circular(14),
                            gradient: p.image == null && p.video == null
                                ? const LinearGradient(
                                    begin: Alignment.topRight,
                                    end: Alignment.bottomLeft,
                                    colors: [
                                      Color(0xFF1C2642),
                                      TomiColors.surface,
                                    ],
                                  )
                                : null,
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (p.image?.url != null)
                                NetworkMediaImage(
                                  p.image!.url!,
                                  fit: BoxFit.cover,
                                  cacheWidth: 450,
                                  errorBuilder: (_, _, _) => const Icon(
                                    Icons.broken_image_outlined,
                                    color: TomiColors.muted,
                                  ),
                                )
                              else if (p.video != null)
                                IgnorePointer(
                                  child: InlineSocialVideo(
                                    video: p.video!,
                                    active: widget.visible,
                                    preview: true,
                                    source: () async => p.video?.url == null
                                        ? null
                                        : Uri.parse(p.video!.url!),
                                  ),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.all(10),
                                  child: Center(
                                    child: Text(
                                      p.text,
                                      maxLines: 6,
                                      overflow: TextOverflow.ellipsis,
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: TomiColors.text,
                                        height: 1.4,
                                      ),
                                    ),
                                  ),
                                ),
                              if (p.video != null)
                                Positioned(
                                  top: 6,
                                  right: 6,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withAlpha(140),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.play_arrow_rounded,
                                      size: 16,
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
                }, childCount: feed.posts.length),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 6,
                  mainAxisSpacing: 6,
                  childAspectRatio: .78,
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
            const SliverToBoxAdapter(child: SizedBox(height: 28)),
          ],
        ),
      ),
    ),
  );
}

class _HeaderIconButton extends StatelessWidget {
  const _HeaderIconButton({
    super.key,
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });
  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;
  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Material(
      color: TomiColors.raised.withAlpha(190),
      shape: const CircleBorder(side: BorderSide(color: TomiColors.border)),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(icon, size: 22, color: TomiColors.text),
        ),
      ),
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
  Widget build(BuildContext context) => Material(
    color: TomiColors.raised,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(18),
      side: const BorderSide(color: TomiColors.border),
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
        style: const TextStyle(
          fontWeight: FontWeight.w800,
          color: TomiColors.text,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 12, color: TomiColors.muted),
      ),
      trailing: const Icon(Icons.chevron_left_rounded, color: TomiColors.muted),
    ),
  );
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TomiColors.background,
    appBar: AppBar(
      backgroundColor: TomiColors.background,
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
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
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
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(
                    u.displayName,
                    style: const TextStyle(color: TomiColors.muted),
                  ),
                  trailing: const Icon(
                    Icons.chevron_left_rounded,
                    color: TomiColors.muted,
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
            const TomiCard(
              child: ListTile(
                leading: Icon(Icons.people_outline, color: TomiColors.muted),
                title: Text('القائمة فارغة حاليًا'),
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

class AccountSettingsPage extends StatelessWidget {
  const AccountSettingsPage({super.key, required this.accounts});
  final AccountController accounts;
  void page(BuildContext c, Widget child) =>
      Navigator.push(c, MaterialPageRoute<void>(builder: (_) => child));

  Widget _section(String title, List<Widget> items) => Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: TomiColors.muted,
            ),
          ),
        ),
        TomiCard(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                items[i],
                if (i < items.length - 1)
                  const Divider(
                    height: 1,
                    indent: 58,
                    endIndent: 14,
                    color: TomiColors.border,
                  ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _row({
    Key? key,
    required IconData icon,
    required Color color,
    required String title,
    required VoidCallback onTap,
  }) => ListTile(
    key: key,
    dense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
    leading: Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: color.withAlpha(30),
        borderRadius: BorderRadius.circular(11),
      ),
      child: Icon(icon, color: color, size: 19),
    ),
    title: Text(
      title,
      style: const TextStyle(
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
        color: TomiColors.text,
      ),
    ),
    trailing: const Icon(
      Icons.chevron_left_rounded,
      color: TomiColors.muted,
      size: 20,
    ),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TomiColors.background,
    appBar: AppBar(
      backgroundColor: TomiColors.background,
      title: const Text('الإعدادات'),
    ),
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        _section('الحساب والأمان', [
          _row(
            icon: Icons.badge_outlined,
            color: TomiColors.accent,
            title: 'تغيير الاسم واليوزر والبايو',
            onTap: () => page(context, EditAccountPage(accounts: accounts)),
          ),
          _row(
            key: const Key('edit-avatar'),
            icon: Icons.account_circle_outlined,
            color: TomiColors.pink,
            title: 'تغيير الصورة الشخصية',
            onTap: () => page(context, AvatarEditorPage(accounts: accounts)),
          ),
          _row(
            icon: Icons.lock_outline,
            color: TomiColors.gold,
            title: 'تغيير كلمة المرور',
            onTap: () => page(context, ChangePasswordPage(accounts: accounts)),
          ),
          _row(
            key: const Key('session-security'),
            icon: Icons.devices_rounded,
            color: TomiColors.accentSoft,
            title: 'الأجهزة وأمان الحساب',
            onTap: () => page(context, SessionSecurityPage(accounts: accounts)),
          ),
        ]),
        _section('الهوية والمحتوى', [
          _row(
            icon: Icons.auto_awesome_outlined,
            color: TomiColors.pink,
            title: 'الهوية والمظهر',
            onTap: () => page(context, IdentityStudioPage(accounts: accounts)),
          ),
          _row(
            key: const Key('open-community-ranking'),
            icon: Icons.leaderboard_outlined,
            color: TomiColors.gold,
            title: 'نجوم تومي',
            onTap: () =>
                page(context, ContributionRankingPage(accounts: accounts)),
          ),
          _row(
            key: const Key('saved-posts-settings'),
            icon: Icons.bookmarks_outlined,
            color: TomiColors.accent,
            title: 'المنشورات المحفوظة',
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
            key: const Key('saved-collections'),
            icon: Icons.folder_outlined,
            color: TomiColors.violet,
            title: 'مجموعات المحفوظات',
            onTap: () =>
                page(context, SavedCollectionsPage(accounts: accounts)),
          ),
        ]),
        _section('التواصل والتطبيق', [
          _row(
            key: const Key('notification-settings'),
            icon: Icons.notifications_outlined,
            color: TomiColors.accent,
            title: 'الإشعارات',
            onTap: () => page(
              context,
              NotificationSettingsPage(controller: accounts.push),
            ),
          ),
          _row(
            key: const Key('call-history'),
            icon: Icons.history_rounded,
            color: TomiColors.accentSoft,
            title: 'سجل المكالمات',
            onTap: () => page(context, CallHistoryPage(calls: accounts.calls)),
          ),
          _row(
            key: const Key('contact-media-settings'),
            icon: Icons.tune_rounded,
            color: TomiColors.gold,
            title: 'التواصل وتوفير البيانات',
            onTap: () => page(context, PreferencesPage(accounts: accounts)),
          ),
          _row(
            key: const Key('community-tools'),
            icon: Icons.dashboard_customize_outlined,
            color: TomiColors.violet,
            title: 'أدوات TOMI والدعم',
            onTap: () => page(context, CommunityToolsPage(accounts: accounts)),
          ),
        ]),
        _section('الخصوصية والإشراف', [
          ModerationSettingsEntry(accounts: accounts),
          _row(
            key: const Key('privacy-center'),
            icon: Icons.privacy_tip_outlined,
            color: TomiColors.muted,
            title: 'الخصوصية وحذف الحساب',
            onTap: () => page(context, PrivacyCenterPage(accounts: accounts)),
          ),
        ]),
        Container(
          decoration: BoxDecoration(
            color: TomiColors.pink.withAlpha(22),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: TomiColors.pink.withAlpha(90)),
          ),
          child: ListTile(
            key: const Key('logout-account'),
            leading: const Icon(Icons.logout_rounded, color: TomiColors.pink),
            title: const Text(
              'تسجيل الخروج',
              style: TextStyle(
                color: TomiColors.pink,
                fontWeight: FontWeight.w800,
              ),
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
    ),
  );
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TomiColors.background,
    appBar: AppBar(
      backgroundColor: TomiColors.background,
      title: const Text('الاشتراكات'),
    ),
    body: ListView(
      padding: const EdgeInsets.all(18),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFF332613), TomiColors.surface],
            ),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: TomiColors.gold.withAlpha(110)),
          ),
          child: const Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.workspace_premium_rounded,
                    color: TomiColors.gold,
                    size: 28,
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'خدمات TOMI',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: TomiColors.text,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 8),
              Text(
                'راح تتوفر التفاصيل والمزايا والأسعار عند إطلاق كل خدمة.',
                style: TextStyle(color: TomiColors.muted, height: 1.5),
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
                    color: TomiColors.gold.withAlpha(30),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    service['id'] == 'username'
                        ? Icons.alternate_email_rounded
                        : Icons.workspace_premium_outlined,
                    color: TomiColors.gold,
                  ),
                ),
                title: Text(
                  service['name'] as String,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
                subtitle: Text(
                  service['description'] as String,
                  style: const TextStyle(color: TomiColors.muted),
                ),
                trailing: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: TomiColors.gold.withAlpha(24),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: TomiColors.gold.withAlpha(90)),
                  ),
                  child: const Text(
                    'قريبًا',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: TomiColors.gold,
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
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TomiColors.background,
    appBar: AppBar(
      backgroundColor: TomiColors.background,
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
                  color: TomiColors.gold.withAlpha(28),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.workspace_premium_outlined,
                  size: 42,
                  color: TomiColors.gold,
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
              const Text(
                'الخدمة قيد التجهيز. راح تنضاف التفاصيل والأسعار وطريقة الاشتراك عند الإطلاق.',
                textAlign: TextAlign.center,
                style: TextStyle(color: TomiColors.muted, height: 1.6),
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
                const Text(
                  'فحص التوفر لا يحجز اليوزر ولا ينفّذ عملية شراء.',
                  style: TextStyle(fontSize: 12, color: TomiColors.muted),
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
