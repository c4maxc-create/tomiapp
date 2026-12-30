import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../accounts/account_widgets.dart';
import '../widgets.dart';
import 'board_games.dart';
import 'game_art.dart';
import 'game_controller.dart';
import 'game_models.dart';
import 'snakes_board.dart';

class GameTemplateSpec {
  const GameTemplateSpec({
    required this.kind,
    required this.title,
    required this.eyebrow,
    required this.tagline,
    required this.playersLabel,
    required this.friendsHint,
    required this.primary,
    required this.secondary,
    required this.gradient,
    required this.icon,
    this.isRoulette = false,
  });

  final String kind;
  final String title;
  final String eyebrow;
  final String tagline;
  final String playersLabel;
  final String friendsHint;
  final Color primary;
  final Color secondary;
  final List<Color> gradient;
  final IconData icon;
  final bool isRoulette;

  Widget art({double size = 110}) {
    switch (kind) {
      case 'uno':
        return SizedBox(width: size, height: size, child: const UnoFanArt());
      case 'snakes':
        return Transform.rotate(
          angle: -.10,
          child: Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(14),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 14,
                  offset: Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: const CustomPaint(painter: SnakesBoardPainter()),
            ),
          ),
        );
      case 'jackaroo':
        return SizedBox(
          width: size,
          height: size,
          child: const CustomPaint(painter: JackarooBoardPainter()),
        );
      case 'camel':
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              begin: Alignment.topRight,
              end: Alignment.bottomLeft,
              colors: [Color(0xFFD6A868), Color(0xFF9C6D37)],
            ),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white24),
            boxShadow: const [
              BoxShadow(
                color: Colors.black45,
                blurRadius: 14,
                offset: Offset(0, 8),
              ),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '🐪\n🥕  🧀  🍀',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: size * 0.22),
              ),
            ),
          ),
        );
      case 'roulette':
      default:
        return Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: const RadialGradient(
              colors: [Color(0xFF282040), TomiColors.background],
            ),
            border: Border.all(color: TomiColors.gold, width: 4),
            boxShadow: [
              BoxShadow(
                color: TomiColors.gold.withAlpha(65),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Center(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                '🍉\n🍗  ✦  🍊',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: size * 0.22),
              ),
            ),
          ),
        );
    }
  }
}

const Map<String, GameTemplateSpec> tomiGameTemplates = {
  'uno': GameTemplateSpec(
    kind: 'uno',
    title: 'أونو',
    eyebrow: 'بطاقات سريعة',
    tagline: 'أوراق، ألوان، وقلب للطاولة في لحظة.',
    playersLabel: '2 – 4 لاعبين',
    friendsHint: 'شارك كود الطاولة مع 2 إلى 4 من أصدقائك',
    primary: Color(0xFFFB3C7C),
    secondary: Color(0xFFF59E0B),
    gradient: [Color(0xFF3E1630), Color(0xFF1A1E36)],
    icon: Icons.style_rounded,
  ),
  'snakes': GameTemplateSpec(
    kind: 'snakes',
    title: 'السلم والأفعى',
    eyebrow: 'مغامرة اللوح',
    tagline: '100 خانة ومغامرة بنرد واحد وحركة خطوة بخطوة.',
    playersLabel: '2 – 4 لاعبين',
    friendsHint: 'شارك كود الطاولة مع 2 إلى 4 من أصدقائك',
    primary: Color(0xFF2DD4BF),
    secondary: Color(0xFFFBBF24),
    gradient: [Color(0xFF10343B), Color(0xFF152038)],
    icon: Icons.casino_outlined,
  ),
  'jackaroo': GameTemplateSpec(
    kind: 'jackaroo',
    title: 'جاكارو',
    eyebrow: 'تكتيك الفريق',
    tagline: 'أحجار وأوراق وفريق يسندك حتى خط النهاية.',
    playersLabel: '4 لاعبين • فريقان',
    friendsHint: 'من 2 إلى 4 لاعبين • المقاعد الباقية يكملها الكمبيوتر',
    primary: Color(0xFF818CF8),
    secondary: Color(0xFF38BDF8),
    gradient: [Color(0xFF1E224C), Color(0xFF131D35)],
    icon: Icons.groups_2_outlined,
  ),
  'camel': GameTemplateSpec(
    kind: 'camel',
    title: 'الجمل المجنون',
    eyebrow: 'تحدّي التطابق',
    tagline: 'طابق 3 قطع ونظّف اللوح بالتعاون مع فريقك.',
    playersLabel: '2 – 3 لاعبين • تعاون',
    friendsHint: 'شارك الكود • لاعبان أو 3 بفريق واحد',
    primary: Color(0xFFF59E0B),
    secondary: Color(0xFFFB7185),
    gradient: [Color(0xFF3B2614), Color(0xFF191F33)],
    icon: Icons.grid_view_rounded,
  ),
  'roulette': GameTemplateSpec(
    kind: 'roulette',
    title: 'الروليت',
    eyebrow: 'جولة مباشرة',
    tagline: 'نفس جولات الغرف ونفس رصيدك مع كل اللاعبين.',
    playersLabel: 'جولة مفتوحة أونلاين',
    friendsHint: 'انضم مباشرة للجولة الحالية بنفس رصيدك',
    primary: Color(0xFFFBBF24),
    secondary: Color(0xFFA78BFA),
    gradient: [Color(0xFF352815), Color(0xFF1D1A38)],
    icon: Icons.autorenew_rounded,
    isRoulette: true,
  ),
};

GameTemplateSpec gameTemplateFor(String kind) =>
    tomiGameTemplates[kind] ?? tomiGameTemplates['uno']!;

Future<String?> showGameJoinCodeDialog(BuildContext context) async {
  var value = '';
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (dialogContext, setDialog) => AlertDialog(
        scrollable: true,
        title: const Text('انضم لطاولة أصدقائك'),
        content: TextFormField(
          key: const Key('game-join-code'),
          autofocus: true,
          maxLength: 8,
          textDirection: TextDirection.ltr,
          textCapitalization: TextCapitalization.characters,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp('[a-fA-F0-9]')),
          ],
          decoration: const InputDecoration(
            labelText: 'كود الطاولة',
            hintText: '8 رموز',
            prefixIcon: Icon(Icons.vpn_key_outlined),
          ),
          onChanged: (next) => setDialog(() => value = next.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('رجوع'),
          ),
          FilledButton(
            onPressed: value.length == 8
                ? () => Navigator.pop(dialogContext, value)
                : null,
            child: const Text('انضم'),
          ),
        ],
      ),
    ),
  );
}

class GameLobbyPage extends StatefulWidget {
  const GameLobbyPage({
    super.key,
    required this.kind,
    required this.controller,
    required this.onEnterTable,
    this.onOpenRoulette,
  });

  final String kind;
  final GamesController controller;
  final Future<void> Function() onEnterTable;
  final Future<void> Function()? onOpenRoulette;

  @override
  State<GameLobbyPage> createState() => _GameLobbyPageState();
}

class _GameLobbyPageState extends State<GameLobbyPage> {
  bool enteringTable = false;

  GameTemplateSpec get spec => gameTemplateFor(widget.kind);

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onControllerChanged);
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onControllerChanged);
    super.dispose();
  }

  void _onControllerChanged() {
    if (!mounted || enteringTable || spec.isRoulette) return;
    final match = widget.controller.match;
    if (match != null &&
        match['kind'] == widget.kind &&
        match['status'] != 'finished') {
      final search = widget.controller.summary?['search'];
      if (search is Map &&
          search['status'] == 'matched' &&
          search['matchId'] == match['id']) {
        _openCurrentTable();
      }
    }
  }

  Future<void> _openCurrentTable() async {
    if (enteringTable || !mounted) return;
    enteringTable = true;
    try {
      await widget.onEnterTable();
    } finally {
      enteringTable = false;
    }
  }

  Future<void> _startRandomOnline() async {
    final c = widget.controller;
    if (!c.canAct) return;
    await c.searchGame(widget.kind);
    if (!mounted) return;
    if (c.match != null && c.match!['kind'] == widget.kind) {
      await _openCurrentTable();
    }
  }

  Future<void> _createMode(String mode) async {
    final c = widget.controller;
    if (!c.canAct) return;
    if (await c.create(widget.kind, mode) && mounted) {
      await _openCurrentTable();
    }
  }

  Future<void> _joinByCode() async {
    final code = await showGameJoinCodeDialog(context);
    if (code == null || !mounted || !widget.controller.canAct) return;
    if (await widget.controller.join(code) && mounted) {
      await _openCurrentTable();
    }
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: widget.controller,
    builder: (context, _) {
      final c = widget.controller;
      final search = c.summary?['search'] as Map?;
      final searchingThis =
          search?['status'] == 'searching' && search?['kind'] == widget.kind;
      final searchingOther =
          search?['status'] == 'searching' && search?['kind'] != widget.kind;
      final activeSameKind = c.activeMatches
          .where((m) => m['kind'] == widget.kind)
          .toList();

      final p = TomiPalette.of(context);
      return Scaffold(
        backgroundColor: p.background,
        appBar: AppBar(
          backgroundColor: p.background,
          title: Text(spec.title),
        ),
        body: ListView(
          key: ValueKey('game-lobby-${widget.kind}'),
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: p.isDark
                      ? spec.gradient
                      : [
                          spec.primary.withValues(alpha: .16),
                          p.surface,
                        ],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: spec.primary.withAlpha(p.isDark ? 115 : 140),
                ),
                boxShadow: [
                  BoxShadow(
                    color: spec.primary.withAlpha(p.isDark ? 38 : 26),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      _LobbyBadge(
                        icon: spec.icon,
                        label: spec.eyebrow,
                        color: spec.primary,
                      ),
                      _LobbyBadge(
                        icon: Icons.people_outline_rounded,
                        label: spec.playersLabel,
                        color: spec.secondary,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  spec.art(size: 118),
                  const SizedBox(height: 16),
                  Text(
                    gameName(widget.kind),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w900,
                      color: p.text,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    spec.tagline,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: p.muted,
                      height: 1.5,
                    ),
                  ),
                ],
              ),
            ),
            if (c.error != null) ...[
              const SizedBox(height: 12),
              AccountErrorMessage(c.error!),
            ],
            if (searchingThis) ...[
              const SizedBox(height: 14),
              Container(
                key: const Key('game-searching-banner'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: spec.primary.withAlpha(24),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: spec.primary.withAlpha(140)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2.4,
                            color: spec.primary,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            'جارٍ البحث العشوائي عن لاعب أونلاين داخل TOMI…',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              color: p.text,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const Key('game-cancel-search'),
                      onPressed: c.canAct
                          ? () => c.searchGame(widget.kind, cancel: true)
                          : null,
                      icon: const Icon(Icons.close_rounded, size: 18),
                      label: const Text('إلغاء البحث العشوائي'),
                    ),
                  ],
                ),
              ),
            ] else if (searchingOther) ...[
              const SizedBox(height: 14),
              TomiCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'عندك بحث عشوائي مفتوح في ${gameName(search!['kind'] as String)}.',
                      style: TextStyle(
                        color: p.gold,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: c.canAct
                          ? () => c.searchGame(
                              search['kind'] as String,
                              cancel: true,
                            )
                          : null,
                      child: const Text('إلغاء البحث السابق'),
                    ),
                  ],
                ),
              ),
            ],
            for (final active in activeSameKind) ...[
              const SizedBox(height: 14),
              TomiCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'عندك طاولة مفتوحة في ${spec.title}',
                      style: TextStyle(
                        color: p.gold,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.icon(
                      onPressed: c.busy
                          ? null
                          : () async {
                              if (await c.open(active['id'] as String) &&
                                  mounted) {
                                await _openCurrentTable();
                              }
                            },
                      icon: const Icon(Icons.play_arrow_rounded),
                      label: const Text('ارجع لطاولتك'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 18),
            Text(
              'اختر طريقة اللعب',
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: p.text,
              ),
            ),
            const SizedBox(height: 12),
            if (spec.isRoulette) ...[
              _LobbyModeCard(
                key: const Key('lobby-enter-roulette'),
                icon: Icons.autorenew_rounded,
                accent: p.gold,
                title: 'دخول جولة الروليت المباشرة',
                subtitle:
                    'تنافس أونلاين مع كل المتواجدين في TOMI بنفس الرصيد والقواعد.',
                actionLabel: 'ادخل الآن',
                onTap: c.current && !c.busy && widget.onOpenRoulette != null
                    ? () async {
                        await widget.onOpenRoulette!();
                      }
                    : null,
              ),
            ] else ...[
              _LobbyModeCard(
                key: const Key('lobby-mode-online'),
                icon: Icons.public_rounded,
                accent: spec.primary,
                badge: 'أونلاين فوري',
                title: 'بحث عشوائي مع لاعبي التطبيق',
                subtitle:
                    'اضغط للبحث العشوائي واللعب أونلاين ضد أي شخص متواجد الآن في TOMI.',
                actionLabel: searchingThis ? 'جارٍ البحث…' : 'ابدأ البحث العشوائي',
                highlighted: true,
                onTap: c.canAct && !searchingThis && !searchingOther
                    ? _startRandomOnline
                    : null,
              ),
              const SizedBox(height: 12),
              Container(
                key: const Key('lobby-mode-friends'),
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: p.gold.withAlpha(110)),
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
                            color: p.gold.withAlpha(32),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Icon(
                            Icons.groups_rounded,
                            color: p.gold,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'اللعب أونلاين مع الأصدقاء',
                                style: TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w800,
                                  color: p.text,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                spec.friendsHint,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: p.muted,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        FilledButton.icon(
                          key: const Key('lobby-create-friends'),
                          style: FilledButton.styleFrom(
                            backgroundColor: TomiColors.gold,
                            foregroundColor: const Color(0xFF1A1204),
                          ),
                          onPressed: c.canAct
                              ? () => _createMode('friends')
                              : null,
                          icon: const Icon(Icons.add_circle_outline, size: 18),
                          label: const Text('إنشاء طاولة أصدقاء'),
                        ),
                        OutlinedButton.icon(
                          key: const Key('lobby-join-code'),
                          onPressed: c.canAct ? _joinByCode : null,
                          icon: const Icon(Icons.vpn_key_outlined, size: 18),
                          label: const Text('انضم بكود'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              _LobbyModeCard(
                key: const Key('lobby-mode-practice'),
                icon: Icons.smart_toy_outlined,
                accent: p.accent,
                title: 'العب ضد الكمبيوتر',
                subtitle: 'جولة فورية للتدريب وكسب خبرة اللعب XP.',
                actionLabel: 'ابدأ التدريب',
                onTap: c.canAct ? () => _createMode('practice') : null,
              ),
            ],
          ],
        ),
      );
    },
  );
}

class _LobbyBadge extends StatelessWidget {
  const _LobbyBadge({
    required this.icon,
    required this.label,
    required this.color,
  });
  final IconData icon;
  final String label;
  final Color color;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    decoration: BoxDecoration(
      color: color.withAlpha(30),
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: color.withAlpha(110)),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: 5),
        Text(
          label,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: color,
          ),
        ),
      ],
    ),
  );
}

class _LobbyModeCard extends StatelessWidget {
  const _LobbyModeCard({
    super.key,
    required this.icon,
    required this.accent,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.onTap,
    this.badge,
    this.highlighted = false,
  });

  final IconData icon;
  final Color accent;
  final String title;
  final String subtitle;
  final String actionLabel;
  final String? badge;
  final bool highlighted;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Material(
      color: highlighted ? accent.withAlpha(22) : p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(
          color: highlighted ? accent.withAlpha(155) : p.border,
          width: highlighted ? 1.4 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(22),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: accent.withAlpha(34),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(icon, color: accent),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 6,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              title,
                              style: TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w800,
                                color: p.text,
                              ),
                            ),
                            if (badge != null)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: accent,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: Text(
                                  badge!,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.muted,
                            height: 1.45,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: highlighted ? accent : p.raised,
                    foregroundColor: highlighted ? Colors.white : p.text,
                  ),
                  onPressed: onTap,
                  child: Text(
                    actionLabel,
                    style: const TextStyle(fontWeight: FontWeight.w800),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
