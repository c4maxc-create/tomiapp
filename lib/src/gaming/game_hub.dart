import 'dart:async';
import 'package:flutter/material.dart';
import '../accounts/account_controller.dart';
import '../accounts/account_widgets.dart';
import '../identity/identity_models.dart';
import '../identity/progress_cards.dart';
import '../roulette/live_sheet.dart';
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
  }) => Material(
    color: TomiColors.raised.withAlpha(220),
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: color.withAlpha(70)),
    ),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    ),
  );

  Widget gameCard({
    required String kind,
    required bool enabled,
    String? lockedReason,
    required VoidCallback? onTap,
  }) {
    final spec = gameTemplateFor(kind);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: ValueKey('game-tile-$kind'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(26),
        child: Ink(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: spec.gradient,
            ),
            borderRadius: BorderRadius.circular(26),
            border: Border.all(
              color: enabled
                  ? spec.primary.withAlpha(115)
                  : TomiColors.border,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withAlpha(70),
                blurRadius: 16,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 14, 16),
            child: LayoutBuilder(
              builder: (context, box) {
                final narrow = box.maxWidth < 290;
                final details = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 6,
                      runSpacing: 4,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: spec.primary.withAlpha(34),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(
                              color: spec.primary.withAlpha(110),
                            ),
                          ),
                          child: Text(
                            spec.eyebrow,
                            style: TextStyle(
                              color: spec.primary,
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(80),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            spec.playersLabel,
                            style: const TextStyle(
                              color: TomiColors.muted,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(
                      spec.title,
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: TomiColors.text,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      lockedReason ?? spec.tagline,
                      style: const TextStyle(
                        color: TomiColors.muted,
                        fontSize: 12,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 11,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: enabled ? spec.primary : TomiColors.raised,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  Icons.play_arrow_rounded,
                                  color: enabled
                                      ? Colors.white
                                      : TomiColors.muted,
                                  size: 17,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  'افتح واجهة اللعبة',
                                  style: TextStyle(
                                    color: enabled
                                        ? Colors.white
                                        : TomiColors.muted,
                                    fontWeight: FontWeight.w800,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (!spec.isRoulette && enabled)
                          const Text(
                            'عشوائي • أصدقاء',
                            style: TextStyle(
                              color: TomiColors.muted,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                      ],
                    ),
                  ],
                );
                if (narrow) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Center(child: spec.art(size: 92)),
                      const SizedBox(height: 12),
                      details,
                    ],
                  );
                }
                return Row(
                  children: [
                    Expanded(child: details),
                    const SizedBox(width: 10),
                    SizedBox(
                      width: 116,
                      height: 126,
                      child: Center(child: spec.art(size: 106)),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: c,
    builder: (context, _) {
      final user = widget.accounts.user;
      if (user == null) return const SizedBox.shrink();
      final charisma =
          (c.summary?['charisma'] as Map?)?['points'] ?? user.identity.charisma;
      final identity = UserIdentity({
        ...user.identity.data,
        'charisma': charisma,
        if (c.summary?['charisma'] is Map) 'charismaTier': c.summary!['charisma'],
      });
      final displayUser = user
          .withIdentity(identity)
          .withGameProgress(c.progress);
      final available = (c.summary?['availableGames'] as List?) ?? const [];
      final hasJackaroo = available.contains('jackaroo');
      final hasCamel = available.contains('camel');
      final search = c.summary?['search'] as Map?;
      final searching = search?['status'] == 'searching';

      return RefreshIndicator(
        onRefresh: () => c.load(forceSummary: true),
        child: ListView(
          key: const PageStorageKey('games-scroll'),
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [
                    Color(0xFF1D294D),
                    Color(0xFF151E34),
                    Color(0xFF281B3E),
                  ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: TomiColors.accent.withAlpha(90)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withAlpha(80),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: TomiColors.accent.withAlpha(28),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: TomiColors.accent.withAlpha(110),
                          ),
                        ),
                        child: const Icon(
                          Icons.sports_esports_rounded,
                          color: TomiColors.accent,
                          size: 26,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TOMI PLAY',
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 21,
                                letterSpacing: 1.8,
                                fontWeight: FontWeight.w900,
                                color: TomiColors.text,
                              ),
                            ),
                            Text(
                              'أونلاين عشوائي • أصدقاء • تحدّي مباشر',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: TomiColors.muted,
                              ),
                            ),
                          ],
                        ),
                      ),
                      AccountAvatar(user, size: 42),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Wrap(
                    key: const Key('games-metrics'),
                    spacing: 8,
                    runSpacing: 8,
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
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      key: const Key('game-join'),
                      style: OutlinedButton.styleFrom(
                        backgroundColor: TomiColors.background.withAlpha(120),
                        side: BorderSide(
                          color: TomiColors.accent.withAlpha(120),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 11),
                      ),
                      onPressed: c.canAct ? join : null,
                      icon: const Icon(
                        Icons.vpn_key_outlined,
                        color: TomiColors.accent,
                        size: 18,
                      ),
                      label: const Text(
                        'انضم لطاولة صديق بكود الغرفة',
                        style: TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'اختر لعبتك وابدأ التحدّي',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w900,
                color: TomiColors.text,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'كل لعبة لها واجهة دخول خاصة: بحث عشوائي مع أي لاعب بالتطبيق، أو طاولة أصدقاء، أو تدريب.',
              style: TextStyle(
                color: TomiColors.muted,
                fontSize: 12,
                height: 1.6,
              ),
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
                onPressed: () =>
                    c.storageReady ? c.load(forceSummary: true) : c.restore(),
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
                        child: CircularProgressIndicator(strokeWidth: 2.2),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'جارٍ البحث العشوائي في ${gameName(search!['kind'] as String)}…',
                          style: const TextStyle(fontWeight: FontWeight.w700),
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
                                if (await c.retryPending()) await table();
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
                                if (await c.open(active['id'] as String)) {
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
            gameCard(
              kind: 'uno',
              enabled: c.canAct,
              onTap: c.canAct ? () => openLobby('uno') : null,
            ),
            const SizedBox(height: 14),
            gameCard(
              kind: 'snakes',
              enabled: c.canAct,
              onTap: c.canAct ? () => openLobby('snakes') : null,
            ),
            const SizedBox(height: 14),
            gameCard(
              kind: 'jackaroo',
              enabled: c.canAct && hasJackaroo,
              lockedReason: hasJackaroo
                  ? null
                  : 'تحتاج تحديث الخادم لتفعيل جاكارو.',
              onTap: c.canAct && hasJackaroo
                  ? () => openLobby('jackaroo')
                  : null,
            ),
            const SizedBox(height: 14),
            gameCard(
              kind: 'camel',
              enabled: c.canAct && hasCamel,
              lockedReason: hasCamel
                  ? null
                  : 'تحتاج تحديث الخادم لتفعيل الجمل.',
              onTap: c.canAct && hasCamel ? () => openLobby('camel') : null,
            ),
            const SizedBox(height: 14),
            gameCard(
              kind: 'roulette',
              enabled: c.current && !c.busy,
              onTap: c.current && !c.busy ? () => openLobby('roulette') : null,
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
      );
    },
  );
}
