import 'package:flutter/material.dart';
import '../accounts/account_controller.dart';
import '../widgets.dart';
import 'media_preferences.dart';

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key, required this.accounts});
  final AccountController accounts;
  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  final media = MediaPreferences.instance;
  Map<String, dynamic>? policy;
  bool busy = false;
  String? error, note;
  @override
  void initState() {
    super.initState();
    media.addListener(changed);
    load();
  }

  void changed() {
    if (mounted) setState(() {});
  }

  Future<void> load() async {
    setState(() => busy = true);
    try {
      await media.restore();
      final d = await widget.accounts.chatRequest(
        'GET',
        '/v1/me/contact-preferences',
      );
      if (mounted)
        setState(() {
          policy = (d['preferences'] as Map).cast<String, dynamic>();
          error = null;
        });
    } catch (_) {
      if (mounted)
        setState(
          () => error = 'تعذّر جلب إعدادات التواصل؛ حدّث الخادم وأعد المحاولة.',
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> savePolicy(String key, String value) async {
    if (busy || policy == null) return;
    setState(() => busy = true);
    try {
      final d = await widget.accounts.chatRequest(
        'PUT',
        '/v1/me/contact-preferences',
        body: {...policy!, key: value},
      );
      if (mounted)
        setState(() {
          policy = (d['preferences'] as Map).cast<String, dynamic>();
          error = null;
        });
    } catch (_) {
      if (mounted) setState(() => error = 'لم يُحفظ التغيير؛ أعد المحاولة.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> operation(Future<void> Function() action) async {
    setState(() => busy = true);
    try {
      await action();
      if (mounted) setState(() => note = 'تم الحفظ.');
    } catch (_) {
      if (mounted)
        setState(() => error = 'تعذّر الحفظ أو التنظيف؛ حاول مجددًا.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    media.removeListener(changed);
    super.dispose();
  }

  Widget _cardSection(String title, IconData icon, List<Widget> children) =>
      Padding(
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
                  color: TomiColors.accent.withValues(alpha: .20),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(children: children),
              ),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: TomiColors.background,
    appBar: AppBar(
      backgroundColor: TomiColors.background,
      title: const Text(
        'التواصل وتوفير البيانات',
        style: TextStyle(fontWeight: FontWeight.w900),
      ),
    ),
    body: TomiAmbientBackdrop(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 10, 16, 28),
        children: [
          if (busy) const LinearProgressIndicator(color: TomiColors.accent),
          if (error != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Text(
                error!,
                style: const TextStyle(
                  color: TomiColors.pink,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          if (policy == null && !busy)
            TextButton(onPressed: load, child: const Text('إعادة المحاولة')),
          _cardSection('خصوصية التواصل والحماية', Icons.privacy_tip_outlined, [
            const ListTile(
              leading: Icon(
                Icons.privacy_tip_outlined,
                color: TomiColors.accentSoft,
              ),
              title: Text(
                'من يگدر يتواصل وياك؟',
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              subtitle: Text(
                'تطبق هذه الخيارات على الخادم وعلى جميع أجهزتك.',
                style: TextStyle(color: TomiColors.muted),
              ),
            ),
            for (final e in {
              'messages': 'يراسلني',
              'calls': 'يتصل بي',
              'roomInvites': 'يدعوني لمايك الغرفة',
            }.entries)
              Padding(
                padding: const EdgeInsets.fromLTRB(14, 4, 14, 10),
                child: DropdownButtonFormField<String>(
                  key: ValueKey('${e.key}-${policy?[e.key]}'),
                  initialValue: policy?[e.key] as String?,
                  isExpanded: true,
                  dropdownColor: const Color(0xFF171A24),
                  decoration: InputDecoration(
                    labelText: e.value,
                    filled: true,
                    fillColor: const Color(0xFF171A24),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(
                        color: Colors.white.withValues(alpha: .12),
                      ),
                    ),
                  ),
                  items: const [
                    DropdownMenuItem(value: 'everyone', child: Text('الجميع')),
                    DropdownMenuItem(
                      value: 'following',
                      child: Text('الأشخاص الذين أتابعهم'),
                    ),
                    DropdownMenuItem(value: 'nobody', child: Text('لا أحد')),
                  ],
                  onChanged: busy || policy == null
                      ? null
                      : (v) {
                          if (v != null) savePolicy(e.key, v);
                        },
                ),
              ),
            Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
            SwitchListTile(
              activeThumbColor: TomiColors.accent,
              title: const Text('حماية المحتوى وقت مشاركة الشاشة'),
              subtitle: const Text(
                'Android يمنع الالتقاط؛ iPhone يخفي المحتوى أثناء تسجيل الشاشة وفي معاينة التطبيقات، ولا يمنع لقطة الشاشة اليدوية.',
              ),
              value: media.screenPrivacy,
              onChanged: busy
                  ? null
                  : (v) => operation(() => media.update(privacy: v)),
            ),
          ]),
          _cardSection(
            'توفير استهلاك الإنترنت والبيانات',
            Icons.data_saver_on_rounded,
            [
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('توفير البيانات'),
                subtitle: const Text(
                  'فيديو أصغر عند الإرسال وذاكرة صور أقل؛ التشغيل التلقائي متوقف.',
                ),
                value: media.dataSaver,
                onChanged: busy
                    ? null
                    : (v) => operation(() => media.update(saver: v)),
              ),
              Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('الصور والصوت والفيديو عبر Wi-Fi فقط'),
                subtitle: const Text(
                  'يمنع فتح الصور والتسجيلات الصوتية والفيديو من الشبكة على بيانات الهاتف؛ الملفات المحلية تبقى متاحة.',
                ),
                value: media.wifiOnly,
                onChanged: busy
                    ? null
                    : (v) => operation(() => media.update(wifi: v)),
              ),
              Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('جودة ذكية للوسائط'),
                subtitle: const Text(
                  'تخفيف الرفع واختيار نسخة مشاهدة أخف على بيانات الهاتف؛ تعطيله يختار الأصل عند المشاهدة.',
                ),
                value: media.smartQuality,
                onChanged: busy
                    ? null
                    : (v) => operation(() => media.update(smart: v)),
              ),
              Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
              SwitchListTile(
                activeThumbColor: TomiColors.accent,
                title: const Text('تشغيل فيديو المنشورات والمحادثات عند فتحه'),
                subtitle: const Text('الفيديوهات داخل القائمة لا تشتغل تلقائيًا.'),
                value: media.autoplay && !media.dataSaver,
                onChanged: busy || media.dataSaver
                    ? null
                    : (v) => operation(() => media.update(auto: v)),
              ),
            ],
          ),
          _cardSection('التخزين والأداء', Icons.cleaning_services_outlined, [
            SwitchListTile(
              activeThumbColor: TomiColors.accent,
              title: const Text('تقارير أداء اختيارية'),
              subtitle: const Text(
                'عدادات أخطاء وأوقات تحميل عامة فقط؛ بدون رسائل أو تسجيلات أو صور أو مواقع.',
              ),
              value: media.performanceReports,
              onChanged: busy
                  ? null
                  : (v) => operation(() => media.update(reports: v)),
            ),
            Divider(height: 1, color: Colors.white.withValues(alpha: .07)),
            ListTile(
              leading: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: TomiColors.accent.withValues(alpha: .14),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.cleaning_services_outlined,
                  color: TomiColors.accentSoft,
                  size: 19,
                ),
              ),
              title: const Text('تنظيف المعاينات المؤقتة'),
              subtitle: const Text(
                'لا يحذف الرسائل أو المسودات أو صور الاستوديو.',
              ),
              onTap: busy ? null : () => operation(media.clearPreviews),
            ),
          ]),
          if (note != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: TomiColors.accent.withValues(alpha: .14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: TomiColors.accent.withValues(alpha: .4),
                ),
              ),
              child: Text(
                note!,
                style: const TextStyle(
                  color: TomiColors.accentSoft,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    ),
  );
}
