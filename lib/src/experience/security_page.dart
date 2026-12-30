import '../accounts/external_auth_ui.dart';
import 'package:flutter/material.dart';
import '../accounts/account_controller.dart';
import '../accounts/account_api.dart';
import '../widgets.dart';

class SecurityProtectionPage extends StatefulWidget {
  const SecurityProtectionPage({super.key, required this.accounts});
  final AccountController accounts;
  @override
  State<SecurityProtectionPage> createState() => _SecurityProtectionPageState();
}

class _SecurityProtectionPageState extends State<SecurityProtectionPage> {
  final password = TextEditingController(), code = TextEditingController();
  Map<String, dynamic>? status;
  String? secret, error;
  List<String> recovery = [];
  bool busy = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  @override
  void dispose() {
    password.dispose();
    code.dispose();
    super.dispose();
  }

  Future<void> load() async {
    try {
      final d = await widget.accounts.chatRequest('GET', '/v1/me/security');
      if (mounted) setState(() => status = d);
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    }
  }

  Future<void> action(String name) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final credential = (name == 'setup' || name == 'disable')
          ? await sensitiveCredential(context, widget.accounts, password.text)
          : <String, dynamic>{};
      final d = await widget.accounts.chatRequest(
        'POST',
        '/v1/me/security/$name',
        body: {...credential, if (name != 'setup') 'code': code.text.trim()},
      );
      if (!mounted) return;
      setState(() {
        secret = d['secret'] as String?;
        recovery = (d['recoveryCodes'] as List? ?? []).cast<String>();
      });
      password.clear();
      code.clear();
      await load();
      if (mounted && name == 'verify')
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم التأكيد؛ يمكنك العودة للإدارة لمدة 15 دقيقة.'),
          ),
        );
    } on AccountFailure catch (e) {
      if (mounted) setState(() => error = e.message);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final enabled = status?['enabled'] == true;
    return Scaffold(
      backgroundColor: TomiColors.background,
      appBar: AppBar(
        backgroundColor: TomiColors.background,
        title: const Text(
          'حماية الحساب',
          style: TextStyle(fontWeight: FontWeight.w900),
        ),
      ),
      body: TomiAmbientBackdrop(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topRight,
                  end: Alignment.bottomLeft,
                  colors: [Color(0xFF231D12), Color(0xFF11131A)],
                ),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: TomiColors.accent.withValues(alpha: .42),
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: TomiColors.accent.withValues(alpha: .16),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: TomiColors.accent.withValues(alpha: .48),
                      ),
                    ),
                    child: const Icon(
                      Icons.verified_user_outlined,
                      size: 30,
                      color: TomiColors.accentSoft,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    enabled ? 'التحقق بخطوتين مفعّل' : 'التحقق بخطوتين',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'استخدم تطبيق مصادقة على جهازك. احتفظ برموز الاحتياط بمكان آمن خارج التطبيق. كل رمز احتياط يعمل مرة واحدة.',
                    style: TextStyle(color: TomiColors.muted, height: 1.45),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            if (status?['available'] == false)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'تحتاج الميزة إعداد مفتاح المصادقة لدى إدارة الخادم أولاً.',
                ),
              ),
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
            if (recovery.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF11131A),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: TomiColors.accent.withValues(alpha: .45),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'احفظ هذه الرموز الآن؛ لن تظهر مرة ثانية:',
                      style: TextStyle(
                        color: TomiColors.accentSoft,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SelectableText(
                      recovery.join('\n'),
                      textDirection: TextDirection.ltr,
                    ),
                  ],
                ),
              ),
            ],
            if (secret != null) ...[
              Container(
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 14),
                decoration: BoxDecoration(
                  color: const Color(0xFF11131A),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: TomiColors.accent.withValues(alpha: .35),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'أضف حساب TOMI في تطبيق المصادقة واختر إدخال مفتاح الإعداد يدوياً:',
                    ),
                    const SizedBox(height: 6),
                    SelectableText(secret!, textDirection: TextDirection.ltr),
                    const SizedBox(height: 6),
                    const Text(
                      'بعد إضافة المفتاح أدخل الرمز لتأكيد التفعيل. ينتهي الإعداد بعد 10 دقائق.',
                      style: TextStyle(color: TomiColors.muted),
                    ),
                  ],
                ),
              ),
            ],
            if (status?['available'] == true || enabled)
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFF11131A),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: .10),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (secret == null)
                      TextField(
                        key: const Key('security-password'),
                        controller: password,
                        obscureText: true,
                        enableSuggestions: false,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'كلمة مرور TOMI إن كانت موجودة',
                        ),
                      ),
                    if (enabled || secret != null) ...[
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('security-code'),
                        controller: code,
                        enableSuggestions: false,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          labelText: 'رمز المصادقة أو رمز احتياط',
                        ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    FilledButton(
                      onPressed: busy
                          ? null
                          : () => action(
                              enabled
                                  ? 'verify'
                                  : secret == null
                                  ? 'setup'
                                  : 'enable',
                            ),
                      child: Text(
                        enabled
                            ? 'تأكيد إجراء حساس'
                            : secret == null
                            ? 'بدء إعداد المصادقة'
                            : 'تفعيل المصادقة',
                      ),
                    ),
                    if (enabled)
                      TextButton(
                        onPressed: busy
                            ? null
                            : () async {
                                final yes = await showDialog<bool>(
                                  context: context,
                                  builder: (c) => AlertDialog(
                                    title: const Text(
                                      'إيقاف التحقق بخطوتين؟',
                                    ),
                                    content: const Text(
                                      'تقل حماية حسابك. يتطلب الإيقاف كلمة المرور ورمز المصادقة.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(c, false),
                                        child: const Text('رجوع'),
                                      ),
                                      TextButton(
                                        onPressed: () => Navigator.pop(c, true),
                                        child: const Text('إيقاف'),
                                      ),
                                    ],
                                  ),
                                );
                                if (yes == true) action('disable');
                              },
                        child: const Text('إيقاف التحقق بخطوتين'),
                      ),
                  ],
                ),
              ),
            if (busy) ...[
              const SizedBox(height: 10),
              const LinearProgressIndicator(color: TomiColors.accent),
            ],
            const SizedBox(height: 18),
            const Padding(
              padding: EdgeInsets.fromLTRB(6, 0, 6, 8),
              child: Text(
                'سجل أمان حسابك',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: TomiColors.accentSoft,
                ),
              ),
            ),
            Material(
              color: const Color(0xFF11131A),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(
                  color: Colors.white.withValues(alpha: .08),
                ),
              ),
              child: Column(
                children: [
                  for (final e in status?['events'] as List? ?? [])
                    ListTile(
                      leading: const Icon(
                        Icons.shield_outlined,
                        color: TomiColors.accentSoft,
                      ),
                      title: Text(switch (e['kind']) {
                        'login' => 'تسجيل دخول',
                        'mfa_enabled' => 'تفعيل المصادقة',
                        'mfa_disabled' => 'إيقاف المصادقة',
                        'mfa_verified' => 'تأكيد إجراء حساس',
                        _ => 'تحديث أمان الحساب',
                      }),
                      subtitle: Text('${e['created_at']}'),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
