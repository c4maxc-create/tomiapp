import 'package:flutter/material.dart';
import '../widgets.dart';

class WalletOffer {
  const WalletOffer(this.base, this.bonus, this.price);
  final int base, bonus;
  final String price;
  int get total => base + bonus;
}

const walletOffers = [
  WalletOffer(350, 80, '0.49'),
  WalletOffer(650, 160, '0.99'),
  WalletOffer(1850, 350, '2.99'),
  WalletOffer(3100, 600, '4.99'),
  WalletOffer(12000, 2000, '12.99'),
  WalletOffer(59000, 12000, '59.99'),
];

class WalletPage extends StatelessWidget {
  const WalletPage({super.key});
  static void open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute<void>(builder: (_) => const WalletPage()),
  );
  String amount(int n) => n >= 10000 ? '${n ~/ 1000}K' : '$n';
  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        title: Text(
          'المحفظة وعروض الشحن',
          style: TextStyle(fontWeight: FontWeight.w900, color: p.text),
        ),
      ),
      body: TomiAmbientBackdrop(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [p.heroStart, p.heroEnd],
                    ),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: p.accent.withValues(alpha: p.isDark ? .52 : .65),
                      width: 1.2,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: p.accent.withValues(alpha: .16),
                        blurRadius: 22,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 46,
                            height: 46,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: TomiGradients.brand,
                              boxShadow: TomiShadows.accentGlow,
                            ),
                            child: const Icon(
                              Icons.account_balance_wallet_rounded,
                              size: 24,
                              color: Color(0xFF140F06),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'عروض الشحن',
                                  style: TextStyle(
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                    color: p.text,
                                  ),
                                ),
                                Text(
                                  'قائمة الباقات والأسعار الرسمية',
                                  style: TextStyle(
                                    fontSize: 12,
                                    color: p.accentSoft,
                                    fontWeight: FontWeight.w700,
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
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  gradient: TomiGradients.brand,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                                child: const Text(
                                  '+30% مجاناً',
                                  style: TextStyle(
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
                      const SizedBox(height: 10),
                      Text(
                        'هذه العروض للعرض فقط حاليًا. الشراء راح يتوفر مستقبلًا.',
                        style: TextStyle(
                          color: p.muted,
                          height: 1.5,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                LayoutBuilder(
                  builder: (context, c) => GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: walletOffers.length,
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 10,
                          mainAxisSpacing: 10,
                          childAspectRatio: 1,
                        ),
                    itemBuilder: (context, i) {
                      final o = walletOffers[i];
                      return Semantics(
                        button: true,
                        label:
                            '${o.base} كوينز مع ${o.bonus} إضافة مقابل ${o.price} دولار، عرض فقط',
                        child: Material(
                          key: ValueKey('wallet-offer-$i'),
                          color: p.surface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(18),
                            side: BorderSide(
                              color: p.accent.withValues(
                                alpha: i >= 4 ? .65 : .32,
                              ),
                              width: i >= 4 ? 1.3 : 1,
                            ),
                          ),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(18),
                            onTap: () => showDialog<void>(
                              context: context,
                              builder: (d) => AlertDialog(
                                title: const Text('الشراء قريبًا'),
                                content: const Text(
                                  'بالمستقبل تگدر تشتري؛ حاليًا هذه الباقات للعرض فقط، وما راح ينخصم منك أي مبلغ.',
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(d),
                                    child: const Text('تمام'),
                                  ),
                                ],
                              ),
                            ),
                            child: Padding(
                              padding: const EdgeInsets.all(8),
                              child: Column(
                                children: [
                                  const Expanded(
                                    flex: 2,
                                    child: Center(child: TomiCoinIcon(size: 24)),
                                  ),
                                  Expanded(
                                    child: FittedBox(
                                      child: Text(
                                        amount(o.base),
                                        style: TextStyle(
                                          fontSize: 18,
                                          fontWeight: FontWeight.w900,
                                          color: p.text,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: FittedBox(
                                      child: Text(
                                        '+ ${amount(o.bonus)} إضافة',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: p.accentSoft,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ),
                                  Expanded(
                                    child: FittedBox(
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 10,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          gradient: TomiGradients.brand,
                                          borderRadius: BorderRadius.circular(
                                            999,
                                          ),
                                        ),
                                        child: Text(
                                          '\$${o.price}',
                                          textDirection: TextDirection.ltr,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w900,
                                            color: Color(0xFF140F06),
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'الأسعار بالدولار الأمريكي • لا توجد عملية شراء أو إضافة رصيد في هذه النسخة.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: p.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
