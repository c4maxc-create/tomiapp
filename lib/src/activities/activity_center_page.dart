import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../wallet/wallet_page.dart' as wallet;
import '../widgets.dart';

class _ActivityEventItem {
  const _ActivityEventItem({
    required this.id,
    required this.title,
    required this.badge,
    required this.category,
    required this.description,
    required this.reward,
    required this.gradient,
    required this.accent,
    required this.icon,
    this.opensWallet = false,
    this.opensWheel = false,
  });

  final String id, title, badge, category, description, reward;
  final List<Color> gradient;
  final Color accent;
  final IconData icon;
  final bool opensWallet, opensWheel;
}

const _activityEvents = <_ActivityEventItem>[
  _ActivityEventItem(
    id: 'legends-road',
    title: 'طريق الأساطير',
    badge: 'نشط الآن',
    category: 'بطولات',
    description:
        'اصعد في ترتيب الغرف الصوتية والكارزما الأسبوعية واربح التاج الملكي وأوسمة حصرية.',
    reward: 'تاج الأساطير + 10,000 عملة',
    gradient: [Color(0xFF423117), Color(0xFF1F180D), Color(0xFF0E0C0A)],
    accent: Color(0xFFF3D48B),
    icon: Icons.workspace_premium_rounded,
  ),
  _ActivityEventItem(
    id: 'annual-cup',
    title: 'البطولة السنوية',
    badge: 'بطولة كبرى',
    category: 'بطولات',
    description:
        'المنافسة الأكبر في مجتمع tomi بين أشهر الرومات والمذيعين على الكأس الذهبي.',
    reward: 'كأس البطولة + 50,000 عملة',
    gradient: [Color(0xFF4B3715), Color(0xFF241B0E), Color(0xFF100E0C)],
    accent: Color(0xFFF0C25E),
    icon: Icons.emoji_events_rounded,
  ),
  _ActivityEventItem(
    id: 'jackaroo-cup',
    title: 'بطولة جاكارو',
    badge: 'سجل الآن',
    category: 'بطولات',
    description:
        'بطولة جاكارو الأسبوعية بدأت! شارك مجانًا الآن ونافس على 5,000 عملة ووسام حصري.',
    reward: '5,000 عملة + وسام ملك الجاكارو',
    gradient: [Color(0xFF3E2918), Color(0xFF1E1510), Color(0xFF0E0B0A)],
    accent: Color(0xFFE5BA63),
    icon: Icons.casino_rounded,
  ),
  _ActivityEventItem(
    id: 'star-kingdom',
    title: 'مملكة النجوم',
    badge: 'حدث خاص',
    category: 'عروض',
    description:
        'ليالي النجوم والشهب الذهبية — هدايا خاصة تضاعف الكارزما اليومية داخل الغرف.',
    reward: 'مضاعفة الكارزما 2x + إطار النجوم',
    gradient: [Color(0xFF17223B), Color(0xFF25243A), Color(0xFF0C0F1A)],
    accent: Color(0xFFF3D48B),
    icon: Icons.nights_stay_rounded,
  ),
  _ActivityEventItem(
    id: 'season-rewards',
    title: 'مكافآت الموسم',
    badge: 'الموسم 12',
    category: 'مجاني',
    description:
        'أكمل مهام الحضور اليومية في الغرف وافتح صندوق الموسم المليء بالعملات والمفاجآت.',
    reward: 'صندوق الموسم 12 المجاني',
    gradient: [Color(0xFF3D2A13), Color(0xFF22180D), Color(0xFF100D0B)],
    accent: Color(0xFFF5C55A),
    icon: Icons.inventory_2_rounded,
  ),
  _ActivityEventItem(
    id: 'recharge-offers',
    title: 'عروض الشحن',
    badge: 'محدود • +30%',
    category: 'عروض',
    description:
        'استعرض قائمة أسعار وباقات الشحن الرسمية مع عملات مجانية إضافية تصل إلى +30%.',
    reward: 'حتى +12,000 عملة إضافية',
    gradient: [Color(0xFF3C2D12), Color(0xFF231B0E), Color(0xFF100E0A)],
    accent: Color(0xFFFDE68A),
    icon: Icons.account_balance_wallet_rounded,
    opensWallet: true,
  ),
  _ActivityEventItem(
    id: 'room-stars',
    title: 'مشاهير الرومات',
    badge: 'بث مباشر',
    category: 'بطولات',
    description:
        'أبرز مقدمي الغرف الصوتية والسهرات المباشرة — ادعم نجمك المفضل ليتصدر القائمة.',
    reward: 'وسام نجم الغرف + ظهور بالرئيسية',
    gradient: [Color(0xFF3B2814), Color(0xFF1C150F), Color(0xFF0B0A0C)],
    accent: Color(0xFFE5BA63),
    icon: Icons.mic_rounded,
  ),
  _ActivityEventItem(
    id: 'lucky-wheel',
    title: 'عجلة الحظ',
    badge: 'لف مجاني',
    category: 'مجاني',
    description:
        'لف عجلة الحظ اليومية مجانًا واربح عملات، إطارات ذهبية، أو بطاقات دخول ملكية.',
    reward: 'لفة مجانية يومية ✨',
    gradient: [Color(0xFF2E2414), Color(0xFF191510), Color(0xFF0B0B0F)],
    accent: Color(0xFFF3D48B),
    icon: Icons.track_changes_rounded,
    opensWheel: true,
  ),
];

/// Activity & Events Hub («مركز الأنشطة») matching the obsidian/gold & light ivory visual system.
class ActivityCenterPage extends StatefulWidget {
  const ActivityCenterPage({super.key, this.onOpenWallet});
  final VoidCallback? onOpenWallet;

  static void open(BuildContext context, {VoidCallback? onOpenWallet}) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => ActivityCenterPage(onOpenWallet: onOpenWallet),
      ),
    );
  }

  @override
  State<ActivityCenterPage> createState() => _ActivityCenterPageState();
}

class _ActivityCenterPageState extends State<ActivityCenterPage> {
  String filter = 'الكل';
  final joined = <String>{};

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final items = _activityEvents
        .where((e) => filter == 'الكل' || e.category == filter)
        .toList();

    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        centerTitle: true,
        title: Text(
          'مركز الأنشطة',
          style: TextStyle(
            fontWeight: FontWeight.w900,
            color: p.text,
            fontSize: 19,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1.5),
          child: Container(
            height: 1.5,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.transparent,
                  p.accent.withValues(alpha: .72),
                  Colors.transparent,
                ],
              ),
            ),
          ),
        ),
      ),
      body: TomiAmbientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 28),
          children: [
            Row(
              children: [
                Container(
                  width: 3.5,
                  height: 18,
                  decoration: BoxDecoration(
                    gradient: TomiGradients.brand,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  'توصية',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: p.text,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (final cat in const ['الكل', 'بطولات', 'عروض', 'مجاني'])
                    Padding(
                      padding: const EdgeInsetsDirectional.only(end: 8),
                      child: _ActivityFilterChip(
                        label: cat,
                        selected: filter == cat,
                        onTap: () => setState(() => filter = cat),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, constraints) {
                final textScale = MediaQuery.textScalerOf(context).scale(14);
                final cols = (constraints.maxWidth / textScale) < 16 ? 1 : 2;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: items.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: cols,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 14,
                    childAspectRatio: cols == 1 ? 1.85 : 1.14,
                  ),
                  itemBuilder: (ctx, i) {
                    final ev = items[i];
                    return _ActivityEventCard(
                      item: ev,
                      joined: joined.contains(ev.id),
                      onTap: () => _handleTap(ev),
                    );
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  void _handleTap(_ActivityEventItem ev) {
    if (ev.opensWallet) {
      if (widget.onOpenWallet != null) {
        widget.onOpenWallet!();
      } else {
        wallet.WalletPage.open(context);
      }
      return;
    }
    if (ev.opensWheel) {
      _showWheelSheet();
      return;
    }
    final p = TomiPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
        side: BorderSide(color: p.accent.withValues(alpha: .4)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: ev.gradient),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: ev.accent.withValues(alpha: .65),
                      ),
                    ),
                    child: Icon(ev.icon, color: ev.accent, size: 26),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          ev.title,
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w900,
                            color: p.text,
                          ),
                        ),
                        Text(
                          ev.badge,
                          style: TextStyle(
                            fontSize: 12,
                            color: p.accent,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                ev.description,
                style: TextStyle(color: p.muted, height: 1.5),
              ),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.accent.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.accent.withValues(alpha: .35)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.card_giftcard_rounded, color: p.accent),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'الجائزة: ${ev.reward}',
                        style: TextStyle(
                          color: p.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  setState(() => joined.add(ev.id));
                  Navigator.pop(ctx);
                  showNote(context, 'تم تسجيلك في «${ev.title}» بنجاح ✨');
                },
                child: Text(
                  joined.contains(ev.id)
                      ? 'أنت مشارك بالفعل ✓'
                      : 'شارك في النشاط الآن',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showWheelSheet() {
    const prizes = [
      '100 عملة ذهبية 🪙',
      '250 عملة ذهبية 🪙',
      'وسام الحظ السعيد 🍀',
      '500 عملة + إطار ملكي 👑',
      '50 كارزما إضافية ⚡',
    ];
    final p = TomiPalette.of(context);
    final won = prizes[math.Random().nextInt(prizes.length)];
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: p.surface,
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.track_changes_rounded,
                size: 54,
                color: TomiColors.gold,
              ),
              const SizedBox(height: 10),
              Text(
                'عجلة الحظ اليومية',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: p.text,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'مبروك! جائزتك من اللفة المجانية اليوم: $won',
                textAlign: TextAlign.center,
                style: TextStyle(color: p.accent, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () {
                  Navigator.pop(ctx);
                  showNote(context, 'تمت إضافة جائزتك: $won');
                },
                child: const Text('استلام الجائزة ✨'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ActivityFilterChip extends StatelessWidget {
  const _ActivityFilterChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(TomiRadius.pill),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            gradient: selected ? TomiGradients.brand : null,
            color: selected ? null : p.raised,
            borderRadius: BorderRadius.circular(TomiRadius.pill),
            border: Border.all(
              color: selected
                  ? TomiColors.accentSoft
                  : p.accent.withValues(alpha: p.isDark ? .28 : .35),
            ),
            boxShadow: selected
                ? [
                    BoxShadow(
                      color: TomiColors.accent.withValues(alpha: .34),
                      blurRadius: 12,
                    ),
                  ]
                : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              color: selected ? const Color(0xFF141008) : p.text,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ),
    );
  }
}

class _ActivityEventCard extends StatelessWidget {
  const _ActivityEventCard({
    required this.item,
    required this.joined,
    required this.onTap,
  });
  final _ActivityEventItem item;
  final bool joined;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return InkWell(
      key: ValueKey('activity-event-${item.id}'),
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: item.gradient,
                ),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: item.accent.withValues(alpha: p.isDark ? .42 : .65),
                  width: 1.1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: item.accent.withValues(alpha: p.isDark ? .12 : .16),
                    blurRadius: 14,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: RadialGradient(
                          center: const Alignment(0, -.15),
                          radius: .85,
                          colors: [
                            item.accent.withValues(alpha: .32),
                            Colors.transparent,
                          ],
                        ),
                      ),
                    ),
                  ),
                  Center(
                    child: Container(
                      width: 56,
                      height: 56,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.black.withValues(alpha: .34),
                        border: Border.all(
                          color: item.accent.withValues(alpha: .72),
                          width: 1.4,
                        ),
                      ),
                      child: Icon(item.icon, color: item.accent, size: 30),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: .58),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: item.accent.withValues(alpha: .42),
                        ),
                      ),
                      child: Text(
                        joined ? 'مشارك ✓' : item.badge,
                        style: const TextStyle(
                          color: Color(0xFFFDF6E4),
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            item.title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
