import 'dart:async';
import 'package:flutter/material.dart';
import '../accounts/account_controller.dart';
import '../accounts/account_search.dart';
import '../accounts/account_widgets.dart';
import '../design/tomi_scene_art.dart';
import '../identity/identity_models.dart';
import '../identity/progress_cards.dart';
import '../activities/activity_center_page.dart';
import '../roulette/live_sheet.dart';
import '../wallet/wallet_page.dart' as wallet;
import '../widgets.dart';
import 'game_controller.dart';
import 'game_lobby_template.dart';
import 'game_models.dart';
import 'game_table.dart';

class GameHub extends StatefulWidget {
  const GameHub({super.key, required this.accounts, this.visible = true});
  final AccountController accounts;
  final bool visible;
  @override
  State<GameHub> createState() => _GameHubState();
}

class _GameHubState extends State<GameHub> {
  late final c = GamesController(
    widget.accounts,
    visible: widget.visible,
    autoPoll: widget.accounts.realtimeEnabled,
  );
  String filter = 'الكل';

  @override
  void didUpdateWidget(covariant GameHub old) {
    super.didUpdateWidget(old);
    c.setVisible(widget.visible);
  }

  @override
  void dispose() {
    c.dispose();
    super.dispose();
  }

  Future<void> table() async {
    if (!mounted || c.match == null) return;
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(builder: (_) => GameTablePage(controller: c)),
    );
    if (!mounted || !c.current) return;
    await c.load(forceSummary: true);
    unawaited(widget.accounts.reloadMe().catchError((Object _) {}));
  }

  Future<void> openLobby(String kind) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (_) => GameLobbyPage(
          kind: kind,
          controller: c,
          onEnterTable: table,
          onOpenRoulette: kind == 'roulette' ? roulette : null,
        ),
      ),
    );
    if (mounted && c.current) await c.load(forceSummary: true);
  }

  Future<void> join() async {
    final code = await showGameJoinCodeDialog(context);
    if (code != null && c.canAct && await c.join(code)) await table();
  }

  Future<void> roulette() async {
    await showLiveRoulette(context, widget.accounts, null);
    if (mounted && c.current) await c.load(forceSummary: true);
  }

  Widget metric(
    IconData icon,
    String label,
    Color color, {
    VoidCallback? onTap,
  }) => Builder(
    builder: (context) {
      final p = TomiPalette.of(context);
      return Material(
        color: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(TomiRadius.pill),
          side: BorderSide(color: color.withValues(alpha: .35)),
        ),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(TomiRadius.pill),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 15, color: color),
                const SizedBox(width: 5),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: p.text,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    },
  );

  Widget _gridCard({
    Key? key,
    required String artKey,
    required String title,
    required String players,
    required bool enabled,
    required VoidCallback? onTap,
    String? badge,
    String buttonText = 'العب',
  }) => Container(
    decoration: BoxDecoration(
      color: const Color(0xFF101218),
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: enabled
            ? Colors.white.withValues(alpha: .11)
            : Colors.white.withValues(alpha: .06),
      ),
      boxShadow: TomiShadows.card,
    ),
    clipBehavior: Clip.antiAlias,
    child: Material(
      type: MaterialType.transparency,
      child: InkWell(
        key: key,
        onTap: onTap,
        child: Stack(
          fit: StackFit.expand,
          children: [
            TomiGameCardArt(gameKey: artKey),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.transparent,
                    Colors.black.withValues(alpha: .28),
                    Colors.black.withValues(alpha: .88),
                  ],
                  stops: const [0.0, 0.50, 1.0],
                ),
              ),
            ),
            if (badge != null)
              Positioned(
                top: 9,
                right: 9,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: .65),
                    borderRadius: BorderRadius.circular(TomiRadius.pill),
                    border: Border.all(
                      color: TomiColors.accent.withValues(alpha: .42),
                    ),
                  ),
                  child: Text(
                    badge,
                    style: const TextStyle(
                      color: TomiColors.accentSoft,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ),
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
                          title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        const SizedBox(height: 1),
                        Text(
                          players,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: TomiColors.muted,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 13,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          gradient: enabled ? TomiGradients.brand : null,
                          color: enabled ? null : TomiColors.raised,
                          borderRadius: BorderRadius.circular(TomiRadius.pill),
                          boxShadow: enabled
                              ? [
                                  BoxShadow(
                                    color: TomiColors.accent.withValues(
                                      alpha: .26,
                                    ),
                                    blurRadius: 10,
                                  ),
                                ]
                              : null,
                        ),
                        child: Text(
                          buttonText,
                          style: TextStyle(
                            color: enabled
                                ? const Color(0xFF13100A)
                                : TomiColors.muted,
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final user = widget.accounts.user;
      if (user == null) return const SizedBox.shrink();
      final coinsRaw = (c.summary?['coins'] as num?)?.toInt() ?? 1450;
      final charisma =
          (c.summary?['charisma'] as Map?)?['points'] ?? user.identity.charisma;
      final identity = UserIdentity({
        ...user.identity.data,
        'charisma': charisma,
        if (c.summary?['charisma'] is Map)
          'charismaTier': c.summary!['charisma'],
      });
      final displayUser = user
          .withIdentity(identity)
          .withGameProgress(c.progress);
      final available = (c.summary?['availableGames'] as List?) ?? const [];
      final hasJackaroo = available.contains('jackaroo');
      final hasCamel = available.contains('camel');
      final search = c.summary?['search'] as Map?;
      final searching = search?['status'] == 'searching';

      final items =
          <
            ({
              Key? key,
              String artKey,
              String title,
              String players,
              String category,
              bool enabled,
              String? badge,
              VoidCallback? onTap,
            })
          >[
            (
              key: const ValueKey('game-tile-uno'),
              artKey: 'uno',
              title: 'أونو',
              players: '2-4 لاعبين',
              category: 'تحديات سريعة',
              enabled: c.canAct,
              badge: null,
              onTap: c.canAct ? () => openLobby('uno') : null,
            ),
            (
              key: const ValueKey('game-tile-snakes'),
              artKey: 'snakes',
              title: 'سلّم وثعبان',
              players: 'مع أصدقاء',
              category: 'ألعاب لوحية',
              enabled: c.canAct,
              badge: null,
              onTap: c.canAct ? () => openLobby('snakes') : null,
            ),
            (
              key: const ValueKey('game-tile-camel'),
              artKey: 'camel',
              title: 'سباق الجمل',
              players: hasCamel ? 'تحدي مباشر' : 'يتطلب تحديث',
              category: 'تحديات سريعة',
              enabled: c.canAct && hasCamel,
              badge: hasCamel ? null : 'قريباً',
              onTap: c.canAct && hasCamel ? () => openLobby('camel') : null,
            ),
            (
              key: const ValueKey('game-tile-roulette'),
              artKey: 'roulette',
              title: 'روليت',
              players: 'كوينز ومنافسة',
              category: 'تحديات سريعة',
              enabled: c.current && !c.busy,
              badge: null,
              onTap: c.current && !c.busy ? () => openLobby('roulette') : null,
            ),
            (
              key: null,
              artKey: 'domino',
              title: 'دومينو',
              players: '1.8K لاعب',
              category: 'ألعاب لوحية',
              enabled: true,
              badge: 'قريباً',
              onTap: () => showInfo(
                context,
                'دومينو',
                'قالب لعبة الدومينو جاهز بالتصميم الجديد وسيتم تفعيله أونلاين قريبًا.',
              ),
            ),
            (
              key: null,
              artKey: 'ludo',
              title: 'لودو',
              players: '2.4K لاعب',
              category: 'مع أصدقاء',
              enabled: true,
              badge: 'قريباً',
              onTap: () => showInfo(
                context,
                'لودو',
                'قالب لعبة اللودو جاهز وسيتم ربط الطاولات قريبًا.',
              ),
            ),
            (
              key: null,
              artKey: 'chess',
              title: 'شطرنج',
              players: '920 لاعب',
              category: 'ألعاب لوحية',
              enabled: true,
              badge: 'قريباً',
              onTap: () => showInfo(
                context,
                'شطرنج',
                'قالب الشطرنج الفاخر جاهز للعب مع الأصدقاء قريبًا.',
              ),
            ),
            (
              key: null,
              artKey: 'draw',
              title: 'رسم وتخمين',
              players: '650 لاعب',
              category: 'مع أصدقاء',
              enabled: true,
              badge: 'قريباً',
              onTap: () => showInfo(
                context,
                'رسم وتخمين',
                'قالب رسم وتخمين الجماعي جاهز للتفعيل قريبًا.',
              ),
            ),
          ];

      final visibleItems = items
          .where((it) => filter == 'الكل' || it.category == filter)
          .toList();

      return TomiAmbientBackdrop(
        child: Column(
          children: [
            TomiTopBar(
              coins: coinsRaw,
              onWalletTap: () => wallet.WalletPage.open(context),
              onSearchTap: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) => AccountSearchPage(accounts: widget.accounts),
                ),
              ),
              onNotificationsTap: () => ActivityCenterPage.open(context),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: () => c.load(forceSummary: true),
                child: ListView(
                  key: const PageStorageKey('games-scroll'),
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
                  children: [
                    // Featured Jackaroo Online Hero Banner
                    Container(
                      constraints: const BoxConstraints(minHeight: 146),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: TomiColors.accent.withValues(alpha: .52),
                          width: 1.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: TomiColors.accent.withValues(alpha: .16),
                            blurRadius: 24,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          key: const ValueKey('game-tile-jackaroo'),
                          onTap: c.canAct && hasJackaroo
                              ? () => openLobby('jackaroo')
                              : null,
                          child: Stack(
                            children: [
                              const Positioned.fill(
                                child: TomiGameCardArt(gameKey: 'jackaroo'),
                              ),
                              Positioned.fill(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      begin: Alignment.centerRight,
                                      end: Alignment.centerLeft,
                                      colors: [
                                        const Color(
                                          0xFF0C0D12,
                                        ).withValues(alpha: .94),
                                        const Color(
                                          0xFF0C0D12,
                                        ).withValues(alpha: .72),
                                        Colors.transparent,
                                      ],
                                      stops: const [0.0, 0.56, 1.0],
                                    ),
                                  ),
                                ),
                              ),
                              Padding(
                                padding: const EdgeInsets.all(16),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 9,
                                              vertical: 3,
                                            ),
                                            decoration: BoxDecoration(
                                              color: TomiColors.accent
                                                  .withValues(alpha: .18),
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    TomiRadius.pill,
                                                  ),
                                              border: Border.all(
                                                color: TomiColors.accent
                                                    .withValues(alpha: .52),
                                              ),
                                            ),
                                            child: const Text(
                                              'الأكثر لعباً',
                                              style: TextStyle(
                                                color: TomiColors.accentSoft,
                                                fontSize: 10.5,
                                                fontWeight: FontWeight.w800,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(height: 8),
                                          const Text(
                                            'جاكارو أونلاين',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 21,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          Text(
                                            hasJackaroo
                                                ? 'العب مع أصدقائك أو تحدى لاعبين الآن • 3.2K لاعب'
                                                : 'تحتاج تحديث الخادم لتفعيل جاكارو.',
                                            maxLines: 2,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Color(0xFFCED3DF),
                                              fontSize: 11.5,
                                              height: 1.35,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Flexible(
                                      child: Align(
                                        alignment: Alignment.bottomLeft,
                                        child: FittedBox(
                                          fit: BoxFit.scaleDown,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 15,
                                              vertical: 9,
                                            ),
                                            decoration: BoxDecoration(
                                              gradient: hasJackaroo && c.canAct
                                                  ? TomiGradients.brand
                                                  : null,
                                              color: hasJackaroo && c.canAct
                                                  ? null
                                                  : TomiColors.raised,
                                              borderRadius:
                                                  BorderRadius.circular(
                                                    TomiRadius.pill,
                                                  ),
                                              boxShadow: hasJackaroo && c.canAct
                                                  ? TomiShadows.accentGlow
                                                  : null,
                                            ),
                                            child: Text(
                                              'العب الآن',
                                              style: TextStyle(
                                                color: hasJackaroo && c.canAct
                                                    ? const Color(0xFF13100A)
                                                    : TomiColors.muted,
                                                fontSize: 12.5,
                                                fontWeight: FontWeight.w900,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Filter pills
                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: Row(
                        children: [
                          for (final cat in const [
                            'الكل',
                            'ألعاب لوحية',
                            'تحديات سريعة',
                            'مع أصدقاء',
                          ]) ...[
                            TomiFilterPill(
                              label: cat,
                              selected: filter == cat,
                              onTap: () => setState(() => filter = cat),
                            ),
                            const SizedBox(width: 8),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    // Compact metrics & join code bar
                    Wrap(
                      key: const Key('games-metrics'),
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        metric(
                          Icons.monetization_on_outlined,
                          '${c.summary?['coins'] ?? '—'}',
                          TomiColors.gold,
                        ),
                        metric(
                          Icons.sports_esports_outlined,
                          'Lv ${c.progress.level}',
                          TomiColors.accent,
                          onTap: () => showGameProgress(context, c.progress),
                        ),
                        metric(
                          Icons.local_fire_department_outlined,
                          '$charisma',
                          TomiColors.pink,
                          onTap: () => showCharismaProgress(context, identity),
                        ),
                        OutlinedButton.icon(
                          key: const Key('game-join'),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(0, 34),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 6,
                            ),
                            backgroundColor: TomiColors.surface,
                            side: BorderSide(
                              color: TomiColors.accent.withValues(alpha: .42),
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(
                                TomiRadius.pill,
                              ),
                            ),
                          ),
                          onPressed: c.canAct ? join : null,
                          icon: const Icon(
                            Icons.vpn_key_outlined,
                            color: TomiColors.accent,
                            size: 15,
                          ),
                          label: const Text(
                            'انضم بكود',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    if (c.loading && c.summary == null)
                      const Padding(
                        padding: EdgeInsets.only(bottom: 12),
                        child: LinearProgressIndicator(minHeight: 2),
                      ),
                    if (c.error != null) ...[
                      AccountErrorMessage(c.error!),
                      TextButton(
                        onPressed: () => c.storageReady
                            ? c.load(forceSummary: true)
                            : c.restore(),
                        child: const Text('إعادة المحاولة'),
                      ),
                    ],
                    if (searching)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TomiCard(
                          child: Row(
                            children: [
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'جارٍ البحث العشوائي في ${gameName(search!['kind'] as String)}…',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              TextButton(
                                onPressed: c.canAct
                                    ? () => c.searchGame(
                                        search['kind'] as String,
                                        cancel: true,
                                      )
                                    : null,
                                child: const Text('إلغاء'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    if (c.pending != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TomiCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('عندك محاولة محفوظة لم يتأكد ردها.'),
                              TextButton(
                                onPressed: c.busy
                                    ? null
                                    : () async {
                                        if (await c.retryPending()) {
                                          await table();
                                        }
                                      },
                                child: const Text('استعادة نفس المحاولة'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    for (final active in c.activeMatches)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: TomiCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(
                                'طاولتك مستمرة • ${gameName(active['kind'] as String)}',
                                style: const TextStyle(
                                  color: TomiColors.gold,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              const SizedBox(height: 8),
                              FilledButton.icon(
                                onPressed: c.busy
                                    ? null
                                    : () async {
                                        if (await c.open(
                                          active['id'] as String,
                                        )) {
                                          await table();
                                        }
                                      },
                                icon: const Icon(Icons.play_arrow_rounded),
                                label: const Text('ارجع لطاولتك'),
                              ),
                            ],
                          ),
                        ),
                      ),
                    // 2-Column Obsidian Game Cards
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: visibleItems.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 2,
                            crossAxisSpacing: 12,
                            mainAxisSpacing: 12,
                            childAspectRatio: 0.92,
                          ),
                      itemBuilder: (_, i) {
                        final it = visibleItems[i];
                        return _gridCard(
                          key: it.key,
                          artKey: it.artKey,
                          title: it.title,
                          players: it.players,
                          enabled: it.enabled,
                          badge: it.badge,
                          onTap: it.onTap,
                        );
                      },
                    ),
                    const SizedBox(height: 18),
                    TomiProgressTiles(user: displayUser),
                    const SizedBox(height: 14),
                    const Text(
                      'الكارزما من دعم الهدايا، والمستوى من اللعب. أونو والسلم والأفعى وجاكارو والجمل بدون رسوم دخول أو جوائز عملات. الروليت تستخدم رصيدك وتعرض قواعدها قبل الرهان.',
                      style: TextStyle(
                        fontSize: 11,
                        color: TomiColors.muted,
                        height: 1.8,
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
  );
}
