import 'dart:async';

import 'package:flutter/material.dart';

import '../accounts/account_controller.dart';
import '../activities/activity_center_page.dart';
import '../notifications/notification_settings.dart';
import '../widgets.dart';

class TomiBotMessage {
  const TomiBotMessage({
    required this.icon,
    required this.title,
    required this.body,
    required this.time,
    this.ctaLabel,
  });

  final String icon, title, body, time;
  final String? ctaLabel;
}

const _defaultBotMessages = <TomiBotMessage>[
  TomiBotMessage(
    icon: '🎁',
    title: 'هدية جديدة',
    body: 'أرسل لك أحمد هدية «صياد الأسطوري» داخل روم سهرة بغداد (+60 كارزما).',
    time: '10:15 م',
  ),
  TomiBotMessage(
    icon: '🪙',
    title: 'تم الشحن بنجاح',
    body: 'تمت إضافة 3,500 عملة + 1,000 مجانية إلى محفظتك بنجاح.',
    time: '11:02 م',
  ),
  TomiBotMessage(
    icon: '✨',
    title: 'نشاط جديد متاح الآن',
    body:
        'بطولة جاكارو الأسبوعية بدأت! شارك مجاناً الآن ونافس على 5,000 عملة ووسام حصري.',
    time: 'الآن',
    ctaLabel: 'عرض النشاط',
  ),
];

/// Pinned official «إشعارات tomi» bot row rendered at the top of the Chats inbox.
class TomiBotPinnedRow extends StatelessWidget {
  const TomiBotPinnedRow({
    super.key,
    required this.unreadCount,
    required this.onTap,
    this.previewText = '🎁 أرسل لك أحمد هدية صياد الأسطوري (+60 كاريزما)',
  });

  final int unreadCount;
  final VoidCallback onTap;
  final String previewText;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final compact =
        MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(14) > 20;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: const Key('tomi-notifications-bot-row'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          margin: const EdgeInsets.symmetric(vertical: 4),
          padding: EdgeInsets.symmetric(
            horizontal: compact ? 10 : 12,
            vertical: compact ? 8 : 11,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.centerRight,
              end: Alignment.centerLeft,
              colors: p.isDark
                  ? [
                      const Color(0xFF282012).withValues(alpha: .92),
                      const Color(0xFF17140E).withValues(alpha: .88),
                    ]
                  : [
                      const Color(0xFFFFF7E4),
                      const Color(0xFFF6EBD2),
                    ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: p.accent.withValues(alpha: p.isDark ? .42 : .55),
            ),
          ),
          child: Row(
            children: [
              TomiEmblemLogo(size: compact ? 38 : 50),
              SizedBox(width: compact ? 8 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.push_pin_rounded,
                          size: 13,
                          color: p.accent,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            'إشعارات tomi',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: compact ? 13 : 14.5,
                              fontWeight: FontWeight.w900,
                              color: p.text,
                            ),
                          ),
                        ),
                        const SizedBox(width: 4),
                        const Icon(
                          Icons.verified_rounded,
                          size: 15,
                          color: TomiColors.gold,
                        ),
                        if (!compact) ...[
                          const SizedBox(width: 5),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 6,
                              vertical: 1.5,
                            ),
                            decoration: BoxDecoration(
                              color: p.accent.withValues(alpha: .18),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: p.accent.withValues(alpha: .48),
                              ),
                            ),
                            child: Text(
                              'رسمي',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w800,
                                color: p.accentSoft,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      previewText,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: compact ? 11.5 : 12,
                        fontWeight: FontWeight.w600,
                        color: p.accentSoft,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: compact ? 6 : 8),
              ConstrainedBox(
                constraints: BoxConstraints(maxWidth: compact ? 62 : 84),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'الآن',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                        color: p.accentSoft,
                      ),
                    ),
                    if (unreadCount > 0) ...[
                      const SizedBox(height: 4),
                      Container(
                        constraints: const BoxConstraints(
                          minWidth: 21,
                          minHeight: 21,
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: TomiColors.accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '$unreadCount',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Color(0xFF0A0B0E),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Official read-only «إشعارات tomi» bot chat screen matching Image 3.
class TomiNotificationsBotPage extends StatefulWidget {
  const TomiNotificationsBotPage({super.key, this.accounts});
  final AccountController? accounts;

  static Future<void> open(
    BuildContext context, {
    AccountController? accounts,
  }) => Navigator.push(
    context,
    MaterialPageRoute<void>(
      builder: (_) => TomiNotificationsBotPage(accounts: accounts),
    ),
  );

  @override
  State<TomiNotificationsBotPage> createState() =>
      _TomiNotificationsBotPageState();
}

class _TomiNotificationsBotPageState extends State<TomiNotificationsBotPage> {
  @override
  void initState() {
    super.initState();
    final acc = widget.accounts;
    if (acc != null) {
      unawaited(acc.home.loadActivity());
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final acc = widget.accounts;
    return Scaffold(
      backgroundColor: p.background,
      appBar: AppBar(
        backgroundColor: p.background,
        titleSpacing: 0,
        title: Row(
          children: [
            const TomiEmblemLogo(size: 38),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          'إشعارات tomi',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w900,
                            color: p.text,
                          ),
                        ),
                      ),
                      const SizedBox(width: 5),
                      const Icon(
                        Icons.verified_rounded,
                        size: 16,
                        color: TomiColors.gold,
                      ),
                    ],
                  ),
                  Text(
                    'حساب رسمي للمنصة',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      color: p.muted,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          if (acc != null)
            IconButton(
              tooltip: 'إعدادات الإشعارات',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute<void>(
                  builder: (_) =>
                      NotificationSettingsPage(controller: acc.push),
                ),
              ),
              icon: Icon(Icons.more_vert_rounded, color: p.text),
            ),
        ],
      ),
      body: TomiAmbientBackdrop(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                children: [
                  Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: p.raised,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(
                        'اليوم',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: p.muted,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  for (final m in _defaultBotMessages)
                    _BotNotificationCard(
                      msg: m,
                      onAction: m.ctaLabel == null
                          ? null
                          : () => ActivityCenterPage.open(context),
                    ),
                  if (acc != null && acc.home.activity.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    for (final item in acc.home.activity.take(8))
                      _BotNotificationCard(
                        msg: TomiBotMessage(
                          icon: item.kind == 'follow'
                              ? '👤'
                              : item.kind == 'comment'
                              ? '💬'
                              : '❤️',
                          title: item.actor.displayName,
                          body: item.kind == 'follow'
                              ? 'بدأ بمتابعة حسابك الآن.'
                              : item.kind == 'comment'
                              ? 'علّق على منشورك.'
                              : 'أعجب بمنشورك.',
                          time: 'حديثاً',
                        ),
                      ),
                  ],
                ],
              ),
            ),
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 11,
                  ),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: p.accent.withValues(alpha: p.isDark ? .26 : .42),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.info_outline_rounded,
                        size: 16,
                        color: p.muted,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'هذا الحساب الرسمي مخصص لإشعارات المنصة فقط',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: p.muted,
                          ),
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
    );
  }
}

class _BotNotificationCard extends StatelessWidget {
  const _BotNotificationCard({required this.msg, this.onAction});
  final TomiBotMessage msg;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topRight,
          end: Alignment.bottomLeft,
          colors: p.isDark
              ? [const Color(0xFF1A1812), const Color(0xFF11131A)]
              : [const Color(0xFFFFFFFF), const Color(0xFFFDF6E7)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: p.accent.withValues(alpha: p.isDark ? .42 : .55),
          width: 1.1,
        ),
        boxShadow: [
          BoxShadow(
            color: p.isDark
                ? Colors.black.withValues(alpha: .35)
                : const Color(0xFF9C7A3C).withValues(alpha: .08),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(msg.icon, style: const TextStyle(fontSize: 17)),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  msg.title,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: p.accentSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            msg.body,
            style: TextStyle(
              fontSize: 13.5,
              color: p.text,
              height: 1.55,
            ),
          ),
          if (msg.ctaLabel != null && onAction != null) ...[
            const SizedBox(height: 12),
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: TomiGradients.brand,
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: TomiColors.accent.withValues(alpha: .32),
                    blurRadius: 10,
                  ),
                ],
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onAction,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Text(
                      msg.ctaLabel!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        color: Color(0xFF140F06),
                        fontSize: 14,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: Text(
              msg.time,
              style: TextStyle(
                fontSize: 11.5,
                color: p.muted,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
