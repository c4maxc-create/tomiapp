import 'package:flutter/material.dart';

import 'activities/activity_center_page.dart';
import 'design/tomi_scene_art.dart';
import 'model.dart';
import 'wallet/wallet_page.dart';
import 'widgets.dart';
import 'accounts/account_controller.dart';
import 'gaming/game_hub.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({
    super.key,
    required this.store,
    this.accounts,
    this.visible = true,
  });
  final TomiStore store;
  final AccountController? accounts;
  final bool visible;

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  String filter = 'الكل';

  @override
  Widget build(BuildContext context) => widget.accounts == null
      ? preview(context)
      : GameHub(
          key: ValueKey(widget.accounts!.user?.id),
          accounts: widget.accounts!,
          visible: widget.visible,
        );

  Widget preview(BuildContext context) {
    final cards = [
      (
        artKey: 'domino',
        title: 'دومينو',
        players: '1.8K لاعب',
        cat: 'ألعاب لوحية',
        onTap: () => _details(context, 'دومينو', 'بطاقة تصميم للعبة الدومينو.'),
      ),
      (
        artKey: 'ludo',
        title: 'لودو',
        players: '2.4K لاعب',
        cat: 'مع أصدقاء',
        onTap: () => _details(context, 'لودو', 'بطاقة تصميم للعبة اللودو.'),
      ),
      (
        artKey: 'chess',
        title: 'شطرنج',
        players: '920 لاعب',
        cat: 'ألعاب لوحية',
        onTap: () => _details(context, 'شطرنج', 'بطاقة تصميم للعبة الشطرنج.'),
      ),
      (
        artKey: 'draw',
        title: 'رسم وتخمين',
        players: '650 لاعب',
        cat: 'مع أصدقاء',
        onTap: () =>
            _details(context, 'رسم وتخمين', 'بطاقة تصميم لرسم وتخمين.'),
      ),
      (
        artKey: 'uno',
        title: 'تحدّي الأسئلة',
        players: 'تجريبي',
        cat: 'تحديات سريعة',
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (_) => QuizPage(store: widget.store),
          ),
        ),
      ),
      (
        artKey: 'snakes',
        title: 'سلّم وثعبان',
        players: 'مع أصدقاء',
        cat: 'ألعاب لوحية',
        onTap: () => _details(
          context,
          'سلّم وثعبان',
          'بطاقة تصميم للعبة السلم والثعبان.',
        ),
      ),
    ];
    final filtered = cards
        .where((it) => filter == 'الكل' || it.cat == filter)
        .toList();
    return TomiAmbientBackdrop(
      child: Column(
        children: [
          TomiTopBar(
            coins: widget.store.coins,
            onWalletTap: () => WalletPage.open(context),
            onSearchTap: () => showInfo(
              context,
              'البحث',
              'البحث عن الطاولات متاح بالنسخة المتصلة.',
            ),
            onNotificationsTap: () => ActivityCenterPage.open(context),
          ),
          Expanded(
            child: ListView(
              key: const PageStorageKey('games-scroll'),
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 110),
              children: [
                // Featured Jackaroo Online Banner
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
                  child: InkWell(
                    onTap: () => _details(
                      context,
                      'جاكارو أونلاين',
                      'لعبة الجاكارو الأونلاين متاحة بعد الاتصال بالخدمة.',
                    ),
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
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 9,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: TomiColors.accent.withValues(
                                          alpha: .18,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          TomiRadius.pill,
                                        ),
                                        border: Border.all(
                                          color: TomiColors.accent.withValues(
                                            alpha: .52,
                                          ),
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
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 21,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    const Text(
                                      'العب مع أصدقائك أو تحدى لاعبين الآن • 3.2K لاعب',
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Color(0xFFCED3DF),
                                        fontSize: 11.5,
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
                                        gradient: TomiGradients.brand,
                                        borderRadius: BorderRadius.circular(
                                          TomiRadius.pill,
                                        ),
                                        boxShadow: TomiShadows.accentGlow,
                                      ),
                                      child: const Text(
                                        'العب الآن',
                                        style: TextStyle(
                                          color: Color(0xFF13100A),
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
                const SizedBox(height: 14),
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
                const SizedBox(height: 16),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: filtered.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.92,
                  ),
                  itemBuilder: (context, i) {
                    final it = filtered[i];
                    return Container(
                      decoration: BoxDecoration(
                        color: const Color(0xFF101218),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: Colors.white.withValues(alpha: .11),
                        ),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Material(
                        type: MaterialType.transparency,
                        child: InkWell(
                          onTap: it.onTap,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              TomiGameCardArt(gameKey: it.artKey),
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
                                    stops: const [0.0, 0.5, 1.0],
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
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            it.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                              fontWeight: FontWeight.w900,
                                            ),
                                          ),
                                          Text(
                                            it.players,
                                            style: const TextStyle(
                                              color: TomiColors.muted,
                                              fontSize: 10.5,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 13,
                                            vertical: 6,
                                          ),
                                          decoration: BoxDecoration(
                                            gradient: TomiGradients.brand,
                                            borderRadius: BorderRadius.circular(
                                              TomiRadius.pill,
                                            ),
                                          ),
                                          child: const Text(
                                            'العب',
                                            style: TextStyle(
                                              color: Color(0xFF13100A),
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
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _details(BuildContext context, String name, String body) => showInfo(
    context,
    name,
    '$body\nهذه بطاقة تصميم؛ اللعب بهذه اللعبة واللعب الجماعي غير متاحين في نسخة المعاينة.',
  );
}

class QuizPage extends StatefulWidget {
  const QuizPage({super.key, required this.store});
  final TomiStore store;

  @override
  State<QuizPage> createState() => _QuizPageState();
}

class _QuizPageState extends State<QuizPage> {
  static const questions = [
    ('شنو عاصمة العراق؟', ['بغداد', 'كربلاء', 'البصرة', 'الموصل'], 0),
    ('كم يوم بالأسبوع؟', ['خمسة', 'ستة', 'سبعة', 'ثمانية'], 2),
    (
      'شنو الكوكب المعروف بالكوكب الأحمر؟',
      ['الأرض', 'المشتري', 'الزهرة', 'المريخ'],
      3,
    ),
    ('شنو أكبر محيط بالعالم؟', ['الأطلسي', 'الهادئ', 'الهندي', 'المتجمد'], 1),
  ];
  int index = 0;
  int score = 0;
  int? choice;
  bool finished = false;

  void next() {
    if (choice == null || finished) return;
    if (choice == questions[index].$3) score++;
    if (index == questions.length - 1) {
      widget.store.awardQuizXp(score * 25);
      setState(() => finished = true);
    } else {
      setState(() {
        index++;
        choice = null;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(title: const Text('تحدّي الأسئلة')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const TinyLabel('تحدّي فردي تجريبي'),
          const SizedBox(height: 20),
          if (finished) ...[
            FeaturePlaceholder(
              icon: Icons.emoji_events_outlined,
              title: 'أحسنت! $score / 4',
              body:
                  'كسبت ${score * 25} XP تجريبي\nمستوى حسابك الآن: ${widget.store.level}',
            ),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('الرجوع للألعاب'),
            ),
          ] else ...[
            Text(
              'السؤال ${index + 1} من ${questions.length}',
              style: TextStyle(color: p.muted),
            ),
            const SizedBox(height: 14),
            LinearProgressIndicator(
              value: (index + 1) / questions.length,
              color: p.accent,
              backgroundColor: p.raised,
            ),
            const SizedBox(height: 28),
            Text(
              questions[index].$1,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                height: 1.6,
                color: p.text,
              ),
            ),
            const SizedBox(height: 22),
            for (var option = 0; option < 4; option++)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: OutlinedButton(
                  onPressed: () => setState(() => choice = option),
                  style: OutlinedButton.styleFrom(
                    alignment: Alignment.centerRight,
                    backgroundColor: choice == option
                        ? p.accent.withAlpha(35)
                        : p.surface,
                    side: BorderSide(
                      color: choice == option ? p.accent : p.border,
                    ),
                    padding: const EdgeInsets.all(20),
                  ),
                  child: Text(
                    questions[index].$2[option],
                    style: TextStyle(fontSize: 17, color: p.text),
                  ),
                ),
              ),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: choice == null ? null : next,
              child: Text(
                index == questions.length - 1 ? 'عرض النتيجة' : 'التالي',
              ),
            ),
          ],
        ],
      ),
    );
  }
}
