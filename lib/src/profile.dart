import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design/tomi_scene_art.dart';
import 'model.dart';
import 'widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, required this.store});
  final TomiStore store;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String contentTab = 'posts';

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return TomiAmbientBackdrop(
      child: ListView(
        key: const PageStorageKey('profile-scroll'),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 110),
        children: [
          // Top bar: @username (right) + settings & share (left)
          Row(
            children: [
              Text(
                '@${store.username}',
                textDirection: TextDirection.ltr,
                style: const TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                  color: Colors.white,
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'الإعدادات والخصوصية',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.settings_outlined, color: Colors.white),
                onPressed: () => _openMenu(context),
              ),
              IconButton(
                tooltip: 'مشاركة الحساب',
                visualDensity: VisualDensity.compact,
                icon: const Icon(Icons.reply_rounded, color: Colors.white),
                onPressed: () => showInfo(
                  context,
                  'مشاركة الملف',
                  'مشاركة الملف الشخصي متاحة بالنسخة المتصلة.',
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: Stack(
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
                        color: TomiColors.accent.withValues(alpha: .36),
                        blurRadius: 24,
                      ),
                    ],
                  ),
                  child: Container(
                    padding: const EdgeInsets.all(3),
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: TomiColors.background,
                    ),
                    child: Avatar(store.displayName, size: 96, highlight: true),
                  ),
                ),
                Positioned(
                  bottom: -8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 3.5,
                    ),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF9F7A36), Color(0xFFD6AE5B)],
                      ),
                      borderRadius: BorderRadius.circular(TomiRadius.pill),
                    ),
                    child: Text(
                      '◆ Lv ${store.level}',
                      textDirection: TextDirection.ltr,
                      style: const TextStyle(
                        color: Color(0xFF140F06),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Text(
            store.displayName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: InkWell(
              onTap: () async {
                await Clipboard.setData(const ClipboardData(text: '749321'));
                if (context.mounted) showNote(context, 'تم نسخ الآي دي: 749321');
              },
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'ID: 749321',
                    textDirection: TextDirection.ltr,
                    style: TextStyle(color: TomiColors.muted, fontSize: 12.5),
                  ),
                  SizedBox(width: 5),
                  Icon(Icons.copy_rounded, size: 13, color: TomiColors.muted),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            store.bio,
            textAlign: TextAlign.center,
            style: const TextStyle(color: Color(0xFFD5DAE5), fontSize: 13),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _stat('12.4K', 'المتابعين'),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: .10),
              ),
              _stat('${store.following.length}', 'أتابعه'),
              Container(
                width: 1,
                height: 28,
                color: Colors.white.withValues(alpha: .10),
              ),
              _stat('48.2K', 'الإعجابات'),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(TomiRadius.pill),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => EditProfilePage(store: store),
                    ),
                  ),
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: const Color(0xFF171921),
                      borderRadius: BorderRadius.circular(TomiRadius.pill),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: .14),
                      ),
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    child: const FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.edit_outlined,
                            size: 16,
                            color: Colors.white,
                          ),
                          SizedBox(width: 6),
                          Text(
                            'تعديل الملف',
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: SizedBox(
                  height: 44,
                  child: TomiCoinPill(
                    coins: store.coins,
                    showCharge: true,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => WalletPage(store: store),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 3,
            mainAxisSpacing: 8,
            crossAxisSpacing: 8,
            childAspectRatio: 2.75,
            children: const [
              _PreviewBadgePill(
                Icons.workspace_premium_rounded,
                'عضوية VIP',
                Color(0xFF3E3016),
                Color(0xFFE5BA63),
              ),
              _PreviewBadgePill(
                Icons.mic_rounded,
                'صوت ذهبي',
                Color(0xFF352815),
                Color(0xFFD6A84E),
              ),
              _PreviewBadgePill(
                Icons.style_rounded,
                'ملك الجاكارو',
                Color(0xFF421C22),
                Color(0xFFB85C68),
              ),
              _PreviewBadgePill(
                Icons.edit_rounded,
                'فارس القصيد',
                Color(0xFF1B273A),
                Color(0xFF6B85A8),
              ),
              _PreviewBadgePill(
                Icons.auto_awesome_rounded,
                'نجم الغرف',
                Color(0xFF14352C),
                Color(0xFF3EA386),
              ),
              _PreviewBadgePill(
                Icons.shield_rounded,
                'أسطورة تومي',
                Color(0xFF311D47),
                Color(0xFF9E6FD6),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TomiSubTabBar(
            activeId: contentTab,
            onSelected: (id) => setState(() => contentTab = id),
            items: const [
              TomiSubTabItem(id: 'posts', label: 'منشوراتي'),
              TomiSubTabItem(id: 'videos', label: 'فيديوهات'),
              TomiSubTabItem(id: 'saved', label: 'المحفوظات'),
            ],
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: 6,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 6,
              mainAxisSpacing: 6,
              childAspectRatio: 0.96,
            ),
            itemBuilder: (_, i) {
              const scenes = TomiRoomScene.values;
              const views = ['1.2K', '3.5K', '2.1K', '4.2K', '1.8K', '980'];
              return ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    TomiRoomSceneArt(scene: scenes[i % scenes.length]),
                    Positioned(
                      left: 6,
                      bottom: 6,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.black.withValues(alpha: .62),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          '👁 ${views[i]}',
                          textDirection: TextDirection.ltr,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  Future<void> _openMenu(BuildContext context) async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF101219),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        side: BorderSide(color: Color(0x44E5BA63)),
      ),
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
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
                    fontWeight: FontWeight.w900,
                    color: TomiColors.text,
                  ),
                ),
              ),
              _previewMenuItem(
                icon: Icons.admin_panel_settings_outlined,
                color: TomiColors.accent,
                title: 'الإعدادات والخصوصية',
                subtitle: 'كلمة المرور، اليوزر، الحماية، توفير الإنترنت والخصوصية',
                onTap: () {
                  Navigator.pop(c);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => PreviewSettingsPage(store: widget.store),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              _previewMenuItem(
                icon: Icons.account_balance_wallet_outlined,
                color: TomiColors.gold,
                title: 'المحفظة والكوينز',
                subtitle: 'الرصيد التجريبي والشحن السريع',
                onTap: () {
                  Navigator.pop(c);
                  Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                      builder: (_) => WalletPage(store: widget.store),
                    ),
                  );
                },
              ),
              const SizedBox(height: 8),
              _previewMenuItem(
                icon: Icons.info_outline_rounded,
                color: TomiColors.accentSoft,
                title: 'معلومات نسخة المعاينة',
                subtitle: 'نسخة لتجربة التصميم والتنقل',
                onTap: () {
                  Navigator.pop(c);
                  showInfo(
                    context,
                    'tomi • معاينة التصميم',
                    'نسخة لتجربة التصميم والتنقل.\nالرسائل والمنشورات والأرصدة تجريبية.',
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _previewMenuItem({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => Material(
    color: TomiColors.raised,
    borderRadius: BorderRadius.circular(18),
    child: InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: .15),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: color.withValues(alpha: .35)),
              ),
              child: Icon(icon, color: color, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      color: TomiColors.text,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 12,
                      color: TomiColors.muted,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_left_rounded, color: TomiColors.muted),
          ],
        ),
      ),
    ),
  );

  Widget _stat(String value, String label) => Expanded(
    child: Column(
      children: [
        Text(
          value,
          textDirection: TextDirection.ltr,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w900,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 12, color: TomiColors.muted),
        ),
      ],
    ),
  );
}

class PreviewSettingsPage extends StatefulWidget {
  const PreviewSettingsPage({super.key, required this.store});
  final TomiStore store;

  @override
  State<PreviewSettingsPage> createState() => _PreviewSettingsPageState();
}

class _PreviewSettingsPageState extends State<PreviewSettingsPage> {
  bool twoFactor = true;
  bool screenPrivacy = true;
  bool dataSaver = false;
  bool wifiOnly = false;
  bool smartQuality = true;
  bool notifMessages = true;
  bool notifRooms = true;
  String whoMessages = 'الجميع';
  String whoCalls = 'الأشخاص الذين أتابعهم';

  Widget _section(String title, IconData icon, List<Widget> items) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(6, 2, 6, 8),
          child: Row(
            children: [
              Icon(icon, size: 15, color: TomiColors.accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: TomiColors.accentSoft,
                  ),
                ),
              ),
            ],
          ),
        ),
        Material(
          color: const Color(0xFF11131A),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: BorderSide(
              color: TomiColors.accent.withValues(alpha: .18),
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
                    color: Colors.white.withValues(alpha: .07),
                  ),
              ],
            ],
          ),
        ),
      ],
    ),
  );

  Widget _tile({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) => ListTile(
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
      style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700),
    ),
    subtitle: Text(
      subtitle,
      style: const TextStyle(fontSize: 12, color: TomiColors.muted),
    ),
    trailing: const Icon(Icons.chevron_left_rounded, color: TomiColors.muted),
    onTap: onTap,
  );

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return Scaffold(
      backgroundColor: TomiColors.background,
      appBar: AppBar(
        backgroundColor: TomiColors.background,
        title: const Text(
          'الإعدادات والخصوصية',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: TomiAmbientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
          children: [
            _section('الحساب والملف الشخصي', Icons.person_outline_rounded, [
              _tile(
                icon: Icons.badge_outlined,
                color: TomiColors.accent,
                title: 'تغيير الاسم واليوزر والبايو',
                subtitle: '${store.displayName} • @${store.username}',
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute<void>(
                    builder: (_) => EditProfilePage(store: store),
                  ),
                ),
              ),
              _tile(
                icon: Icons.lock_outline_rounded,
                color: TomiColors.gold,
                title: 'تغيير كلمة المرور',
                subtitle: 'تحديث كلمة السر لحماية حسابك',
                onTap: () => showInfo(
                  context,
                  'تغيير كلمة المرور',
                  'تغيير كلمة المرور الفعلي يعمل مباشرة بعد الاتصال بحسابك المسجّل.',
                ),
              ),
            ]),
            _section('الحماية والأمان', Icons.shield_outlined, [
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('التحقق بخطوتين (2FA)'),
                subtitle: const Text('حماية الدخول برمز مصادقة إضافي'),
                value: twoFactor,
                onChanged: (v) => setState(() => twoFactor = v),
              ),
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('حماية المحتوى وقت مشاركة الشاشة'),
                subtitle: const Text('إخفاء المحتوى أثناء تسجيل الشاشة'),
                value: screenPrivacy,
                onChanged: (v) => setState(() => screenPrivacy = v),
              ),
            ]),
            _section('الخصوصية', Icons.privacy_tip_outlined, [
              _tile(
                icon: Icons.chat_bubble_outline_rounded,
                color: TomiColors.accentSoft,
                title: 'من يمكنه مراسلتي',
                subtitle: whoMessages,
                onTap: () => setState(
                  () => whoMessages = whoMessages == 'الجميع'
                      ? 'الأشخاص الذين أتابعهم'
                      : 'الجميع',
                ),
              ),
              _tile(
                icon: Icons.call_outlined,
                color: TomiColors.violet,
                title: 'من يمكنه الاتصال بي',
                subtitle: whoCalls,
                onTap: () => setState(
                  () => whoCalls = whoCalls == 'الجميع'
                      ? 'الأشخاص الذين أتابعهم'
                      : 'الجميع',
                ),
              ),
            ]),
            _section(
              'توفير استهلاك الإنترنت والبيانات',
              Icons.data_saver_on_rounded,
              [
                SwitchListTile(
                  activeThumbColor: TomiColors.accent,
                  title: const Text('وضع توفير البيانات'),
                  subtitle: const Text(
                    'تقليل حجم الفيديو والصور وإيقاف التشغيل التلقائي',
                  ),
                  value: dataSaver,
                  onChanged: (v) => setState(() => dataSaver = v),
                ),
                SwitchListTile(
                  activeThumbColor: TomiColors.accent,
                  title: const Text('الوسائط عبر Wi-Fi فقط'),
                  subtitle: const Text(
                    'توفير باقة الهاتف عند تصفح الصور والفيديو',
                  ),
                  value: wifiOnly,
                  onChanged: (v) => setState(() => wifiOnly = v),
                ),
                SwitchListTile(
                  activeThumbColor: TomiColors.accent,
                  title: const Text('جودة ذكية للوسائط'),
                  subtitle: const Text('ضغط ذكي أثناء الرفع والمشاهدة'),
                  value: smartQuality,
                  onChanged: (v) => setState(() => smartQuality = v),
                ),
                _tile(
                  icon: Icons.cleaning_services_outlined,
                  color: TomiColors.accent,
                  title: 'تنظيف الذاكرة المؤقتة',
                  subtitle: 'حذف الملفات المؤقتة دون المساس بالرسائل',
                  onTap: () => showInfo(
                    context,
                    'تم التنظيف',
                    'تم تنظيف المعاينات المؤقتة بنجاح.',
                  ),
                ),
              ],
            ),
            _section('الإشعارات', Icons.notifications_none_rounded, [
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('إشعارات الرسائل والمكالمات'),
                value: notifMessages,
                onChanged: (v) => setState(() => notifMessages = v),
              ),
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('تنبيهات الرومات الصوتية والهدايا'),
                value: notifRooms,
                onChanged: (v) => setState(() => notifRooms = v),
              ),
            ]),
          ],
        ),
      ),
    );
  }
}

class _PreviewBadgePill extends StatelessWidget {
  const _PreviewBadgePill(this.icon, this.label, this.bg, this.border);
  final IconData icon;
  final String label;
  final Color bg;
  final Color border;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
    decoration: BoxDecoration(
      color: bg,
      borderRadius: BorderRadius.circular(TomiRadius.pill),
      border: Border.all(color: border),
    ),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 14, color: border),
          const SizedBox(width: 4),
          Text(
            label,
            style: const TextStyle(
              color: Color(0xFFF5EBD5),
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    ),
  );
}


class WalletPage extends StatelessWidget {
  const WalletPage({super.key, required this.store});
  final TomiStore store;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: store,
    builder: (context, _) => Scaffold(
      appBar: AppBar(title: const Text('محفظة TOMI')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const Align(
            alignment: Alignment.centerRight,
            child: TinyLabel('رصيد تجريبي • بلا قيمة مالية'),
          ),
          const SizedBox(height: 20),
          TomiCard(
            child: Column(
              children: [
                const Icon(
                  Icons.toll_rounded,
                  color: TomiColors.gold,
                  size: 48,
                ),
                const SizedBox(height: 16),
                Text(
                  '${store.coins}',
                  style: const TextStyle(
                    fontSize: 42,
                    color: TomiColors.gold,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const Text(
                  'عملة TOMI',
                  style: TextStyle(color: TomiColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          FilledButton.icon(
            onPressed: () {
              store.addDemoCoins();
              showNote(context, 'أضفنا 1000 عملة تجريبية');
            },
            icon: const Icon(Icons.add_rounded),
            label: const Text('إضافة 1000 للتجربة'),
          ),
          const SizedBox(height: 10),
          FilledButton.tonalIcon(
            onPressed: () => showGifts(context, store),
            icon: const Icon(Icons.card_giftcard_rounded),
            label: const Text('تجربة الهدايا'),
          ),
          const SizedBox(height: 20),
          const FeaturePlaceholder(
            icon: Icons.payments_outlined,
            title: 'الشحن الحقيقي',
            body:
                'شراء عملة تومي بالفلوس الحقيقية غير مفعّل في نسخة التصميم.\nالإضافة أعلاه للتجربة فقط، ولا تستخدم أي وسيلة دفع.',
          ),
        ],
      ),
    ),
  );
}

Future<void> showGifts(BuildContext context, TomiStore store) {
  String recipient = 'نفسي';
  final gifts = [
    ('نجمة', '⭐', 100, 10),
    ('قلب', '💜', 500, 50),
    ('تاج', '👑', 1000, 120),
  ];
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) => StatefulBuilder(
      builder: (context, setLocalState) => AnimatedBuilder(
        animation: store,
        builder: (context, _) => SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Text(
                  'الهدايا',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 6),
                Text(
                  'رصيدك التجريبي: ${store.coins} • كاريزما: ${store.charisma}',
                  style: const TextStyle(color: TomiColors.muted),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final name in ['نفسي', 'علي', 'فاطمة'])
                      ChoiceChip(
                        label: Text(name),
                        selected: recipient == name,
                        onSelected: (_) =>
                            setLocalState(() => recipient = name),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                for (final gift in gifts)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: TomiCard(
                      padding: const EdgeInsets.all(10),
                      child: ListTile(
                        leading: Text(
                          gift.$2,
                          style: const TextStyle(fontSize: 30),
                        ),
                        title: Text(gift.$1),
                        subtitle: Text('${gift.$3} عملة • ${gift.$4} كاريزما'),
                        trailing: TextButton(
                          onPressed: () {
                            final success = store.sendGift(
                              price: gift.$3,
                              charismaPoints: gift.$4,
                              toSelf: recipient == 'نفسي',
                            );
                            if (success) {
                              Navigator.pop(sheetContext);
                              showNote(
                                context,
                                recipient == 'نفسي'
                                    ? 'تمت إضافة كاريزما تجريبية إلى حسابك'
                                    : 'تمت محاكاة إهداء $recipient • لا تُرسل إلى شخص حقيقي',
                              );
                            } else {
                              showNote(
                                context,
                                'رصيدك التجريبي ما يكفي لهذه الهدية',
                              );
                            }
                          },
                          child: const Text('إهداء'),
                        ),
                      ),
                    ),
                  ),
                const Text(
                  'الهدايا والأرصدة في هذه الشاشة تجريبية.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: TomiColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key, required this.store});
  final TomiStore store;

  @override
  State<EditProfilePage> createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final formKey = GlobalKey<FormState>();
  late final name = TextEditingController(text: widget.store.displayName);
  late final username = TextEditingController(text: widget.store.username);
  late final bio = TextEditingController(text: widget.store.bio);

  @override
  void dispose() {
    name.dispose();
    username.dispose();
    bio.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('تعديل الملف الشخصي')),
    body: Form(
      key: formKey,
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          const TinyLabel('تعديل محلي • داخل النسخة التجريبية'),
          const SizedBox(height: 20),
          TextFormField(
            controller: name,
            maxLength: 30,
            decoration: const InputDecoration(labelText: 'الاسم'),
            validator: (value) => (value ?? '').trim().length < 2
                ? 'اكتب اسمًا من حرفين على الأقل'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: username,
            maxLength: 20,
            textDirection: TextDirection.ltr,
            decoration: const InputDecoration(
              labelText: 'اليوزر',
              prefixText: '@',
            ),
            validator: (value) =>
                !RegExp(r'^[a-zA-Z0-9_]{3,20}$').hasMatch((value ?? '').trim())
                ? 'استخدم 3 إلى 20 حرفًا إنكليزيًا أو رقمًا أو _'
                : null,
          ),
          const SizedBox(height: 14),
          TextFormField(
            controller: bio,
            maxLines: 3,
            maxLength: 140,
            decoration: const InputDecoration(labelText: 'النبذة'),
          ),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: () {
              if (formKey.currentState!.validate()) {
                widget.store.updateProfile(name.text, username.text, bio.text);
                Navigator.pop(context);
              }
            },
            child: const Text('حفظ التعديلات'),
          ),
        ],
      ),
    ),
  );
}
