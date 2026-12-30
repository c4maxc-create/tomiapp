import 'external_identity.dart';
import 'external_auth_ui.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../widgets.dart';
import 'account_api.dart';
import 'account_controller.dart';
import 'account_widgets.dart';
import '../privacy/privacy_screens.dart';

enum AuthMode { login, register, recover }

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.accounts});
  final AccountController accounts;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final username = TextEditingController();
  final name = TextEditingController();
  final password = TextEditingController();
  final mfaCode = TextEditingController();
  bool needsMfa = false;
  List<String> identityProviders = [];
  String? identityProject;
  final confirmation = TextEditingController();
  final recovery = TextEditingController();
  AuthMode mode = AuthMode.login;
  bool busy = false;
  String? error;

  @override
  void initState() {
    super.initState();
    unawaited(widget.accounts.api.warmUp());
    unawaited(loadProviders());
  }

  Future<void> loadProviders() async {
    try {
      final d = await widget.accounts.api.publicRequest(
        'GET',
        '/v1/auth/providers',
      );
      if (mounted)
        setState(() {
          identityProject = d['projectId'] as String?;
          identityProviders = (d['providers'] as List? ?? []).cast<String>();
        });
    } catch (_) {}
  }

  Future<void> externalLogin(String provider) async {
    if (busy) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      await ExternalIdentity.ensure(identityProject);
      if (!mounted) return;
      String? token;
      if (provider == 'phone') {
        token = await Navigator.push<String>(
          context,
          MaterialPageRoute(builder: (_) => const PhoneIdentityPage()),
        );
      } else
        token = await ExternalIdentity.authenticate(provider);
      if (token == null) return;
      try {
        await widget.accounts.federatedLogin(token);
      } on AccountFailure catch (e) {
        if (e.code != 'MFA_REQUIRED' || !mounted) rethrow;
        final code = TextEditingController();
        final value = await showDialog<String>(
          context: context,
          builder: (c) => AlertDialog(
            title: const Text('التحقق بخطوتين'),
            content: TextField(
              controller: code,
              autocorrect: false,
              enableSuggestions: false,
              decoration: const InputDecoration(
                labelText: 'رمز المصادقة أو رمز احتياط',
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: const Text('رجوع'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(c, code.text.trim()),
                child: const Text('تأكيد'),
              ),
            ],
          ),
        );
        if (value == null) return;
        await widget.accounts.federatedLogin(token, mfaCode: value);
      }
    } catch (e) {
      if (mounted) setState(() => error = ExternalIdentity.message(e));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    for (final controller in [
      username,
      name,
      password,
      mfaCode,
      confirmation,
      recovery,
    ]) {
      controller.dispose();
    }
    super.dispose();
  }

  void switchMode(AuthMode value) {
    setState(() {
      mode = value;
      needsMfa = false;
      mfaCode.clear();
      error = null;
      password.clear();
      confirmation.clear();
      recovery.clear();
    });
    form.currentState?.reset();
  }

  Future<void> submit() async {
    if (busy || !form.currentState!.validate()) return;
    setState(() {
      busy = true;
      error = null;
    });
    try {
      switch (mode) {
        case AuthMode.login:
          await widget.accounts.login(
            username.text,
            password.text,
            mfaCode: needsMfa ? mfaCode.text.trim() : null,
          );
          break;
        case AuthMode.register:
          await widget.accounts.register(
            username.text,
            name.text,
            password.text,
          );
          break;
        case AuthMode.recover:
          await widget.accounts.recover(
            username.text,
            recovery.text,
            password.text,
            mfaCode: needsMfa ? mfaCode.text.trim() : null,
          );
          break;
      }
    } on AccountFailure catch (failure) {
      if (mounted)
        setState(() {
          error = failure.message;
          if (failure.code == 'MFA_REQUIRED') needsMfa = true;
        });
    } catch (_) {
      if (mounted)
        setState(() => error = 'تعذّر إكمال العملية؛ جرّب مرة ثانية.');
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Widget _modeTab({
    Key? key,
    required String label,
    required bool selected,
    required VoidCallback? onTap,
  }) {
    final p = TomiPalette.of(context);
    return Expanded(
      child: Material(
        color: selected ? p.accent : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: InkWell(
          key: key,
          borderRadius: BorderRadius.circular(13),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 8),
            child: Text(
              label,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13.5,
                color: selected
                    ? (p.isDark ? p.background : Colors.white)
                    : p.muted,
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = TomiPalette.of(context);
    final title = mode == AuthMode.login
        ? 'أهلًا برجعتك'
        : mode == AuthMode.register
        ? 'مكانك يبدأ هنا'
        : 'نرجّع حسابك';
    final subtitle = mode == AuthMode.recover
        ? 'استخدم رمز الاسترجاع اللي حفظته عند إنشاء الحساب.'
        : mode == AuthMode.register
        ? 'سجّل بثوانٍ بيوزر وكلمة مرور، بدون إيميل أو رقم هاتف.'
        : 'يوزر وباسوورد، بدون إيميل أو رقم هاتف.';
    final action = mode == AuthMode.login
        ? 'تسجيل الدخول'
        : mode == AuthMode.register
        ? 'إنشاء حساب'
        : 'استرجاع الحساب';
    return Scaffold(
      backgroundColor: p.background,
      body: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: p.isDark
                ? const [
                    Color(0xFF132038),
                    TomiColors.background,
                    TomiColors.background,
                  ]
                : [p.heroStart, p.background, p.background],
            stops: const [0, .38, 1],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 460),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 28),
                children: [
                  const Center(
                    child: TomiBrandMark(
                      fontSize: 38,
                      subtitle: 'لحظاتك، أصدقاءك، وعالمك',
                    ),
                  ),
                  const SizedBox(height: 24),
                  TomiCard(
                    padding: const EdgeInsets.all(20),
                    gradient: LinearGradient(
                      begin: Alignment.topRight,
                      end: Alignment.bottomLeft,
                      colors: [p.surface, p.card],
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: p.isDark
                                ? p.background.withValues(alpha: .7)
                                : p.raised,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: p.border.withValues(alpha: .75),
                            ),
                          ),
                          child: Row(
                            children: [
                              _modeTab(
                                key: mode != AuthMode.login
                                    ? const Key('auth-switch-login')
                                    : null,
                                label: 'تسجيل الدخول',
                                selected: mode == AuthMode.login,
                                onTap: busy || mode == AuthMode.login
                                    ? null
                                    : () => switchMode(AuthMode.login),
                              ),
                              const SizedBox(width: 4),
                              _modeTab(
                                key: mode != AuthMode.register
                                    ? const Key('auth-switch-register')
                                    : null,
                                label: 'إنشاء حساب جديد',
                                selected: mode == AuthMode.register,
                                onTap: busy || mode == AuthMode.register
                                    ? null
                                    : () => switchMode(AuthMode.register),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 23,
                            fontWeight: FontWeight.w800,
                            color: p.text,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          subtitle,
                          style: TextStyle(
                            color: p.muted,
                            height: 1.55,
                            fontSize: 13.5,
                          ),
                        ),
                        const SizedBox(height: 18),
                        AutofillGroup(
                          child: Form(
                            key: form,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (mode == AuthMode.register) ...[
                                  TextFormField(
                                    key: const Key('account-name'),
                                    controller: name,
                                    enabled: !busy,
                                    maxLength: 30,
                                    validator: nameError,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(
                                      labelText: 'اسمك',
                                      prefixIcon: Icon(
                                        Icons.badge_outlined,
                                        size: 20,
                                      ),
                                      errorMaxLines: 3,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                ],
                                TextFormField(
                                  key: const Key('account-username'),
                                  controller: username,
                                  enabled: !busy,
                                  autocorrect: false,
                                  enableSuggestions: false,
                                  textDirection: TextDirection.ltr,
                                  autofillHints: const [AutofillHints.username],
                                  validator: usernameError,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'اليوزر',
                                    prefixIcon: Icon(
                                      Icons.alternate_email_rounded,
                                      size: 20,
                                    ),
                                    prefixText: '@',
                                    errorMaxLines: 3,
                                  ),
                                ),
                                if (mode == AuthMode.recover) ...[
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    key: const Key('account-recovery'),
                                    controller: recovery,
                                    enabled: !busy,
                                    autocorrect: false,
                                    textDirection: TextDirection.ltr,
                                    validator: (value) =>
                                        RegExp(r'^[A-Fa-f0-9]{40}$').hasMatch(
                                          (value ?? '').replaceAll(
                                            RegExp(r'[\s-]'),
                                            '',
                                          ),
                                        )
                                        ? null
                                        : 'الصق رمز الاسترجاع كاملًا',
                                    decoration: const InputDecoration(
                                      labelText: 'رمز الاسترجاع',
                                      prefixIcon: Icon(
                                        Icons.key_rounded,
                                        size: 20,
                                      ),
                                      errorMaxLines: 3,
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 14),
                                if (needsMfa && mode != AuthMode.register) ...[
                                  TextFormField(
                                    key: const Key('account-mfa'),
                                    controller: mfaCode,
                                    autocorrect: false,
                                    enableSuggestions: false,
                                    decoration: const InputDecoration(
                                      labelText: 'رمز المصادقة أو رمز احتياط',
                                      prefixIcon: Icon(
                                        Icons.verified_user_outlined,
                                        size: 20,
                                      ),
                                    ),
                                    validator: (v) =>
                                        v == null || v.trim().isEmpty
                                        ? 'أدخل رمز المصادقة'
                                        : null,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                PasswordField(
                                  key: const Key('account-password'),
                                  controller: password,
                                  label: mode == AuthMode.recover
                                      ? 'كلمة المرور الجديدة'
                                      : 'كلمة المرور',
                                  isNew: mode != AuthMode.login,
                                  enabled: !busy,
                                  validator: mode != AuthMode.login
                                      ? passwordError
                                      : (value) => (value ?? '').isEmpty
                                            ? 'اكتب كلمة المرور'
                                            : null,
                                ),
                                if (mode != AuthMode.login) ...[
                                  const SizedBox(height: 14),
                                  PasswordField(
                                    key: const Key('account-confirmation'),
                                    controller: confirmation,
                                    label: 'تأكيد كلمة المرور',
                                    isNew: true,
                                    enabled: !busy,
                                    validator: (value) => value == password.text
                                        ? null
                                        : 'كلمتا المرور مختلفتان',
                                  ),
                                ],
                                if (error != null) AccountErrorMessage(error!),
                                if (busy)
                                  const Padding(
                                    padding: EdgeInsets.only(top: 12),
                                    child: Text(
                                      'جارٍ الاتصال بالخدمة… قد يحتاج الاتصال الأول بعض الوقت.',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(
                                        color: TomiColors.muted,
                                        fontSize: 12.5,
                                        height: 1.55,
                                      ),
                                    ),
                                  ),
                                const SizedBox(height: 18),
                                if (mode == AuthMode.register)
                                  const Padding(
                                    padding: EdgeInsets.only(bottom: 12),
                                    child: Text(
                                      'بإنشاء حساب، تقر بقراءة شروط الاستخدام وقواعد المجتمع وسياسة الخصوصية. يمكنك فتحها أدناه قبل المتابعة.',
                                      style: TextStyle(
                                        color: TomiColors.muted,
                                        fontSize: 12.5,
                                        height: 1.55,
                                      ),
                                    ),
                                  ),
                                FilledButton(
                                  key: const Key('account-submit'),
                                  onPressed: busy ? null : submit,
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(
                                      vertical: 2,
                                    ),
                                    child: busy
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2.2,
                                              color: TomiColors.background,
                                            ),
                                          )
                                        : Text(action),
                                  ),
                                ),
                                if (mode != AuthMode.recover)
                                  Align(
                                    alignment: AlignmentDirectional.center,
                                    child: TextButton.icon(
                                      key: const Key('auth-switch-recover'),
                                      onPressed: busy
                                          ? null
                                          : () => switchMode(AuthMode.recover),
                                      icon: const Icon(
                                        Icons.lock_reset_rounded,
                                        size: 18,
                                      ),
                                      label: const Text('نسيت كلمة المرور؟'),
                                    ),
                                  ),
                                if (mode == AuthMode.login)
                                  IdentityButtons(
                                    enabled: identityProviders,
                                    onSelected: externalLogin,
                                    busy: busy,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  Center(
                    child: TextButton.icon(
                      key: const Key('auth-privacy'),
                      onPressed: busy
                          ? null
                          : () => Navigator.push(
                              context,
                              MaterialPageRoute<void>(
                                builder: (_) => PrivacyCenterPage(
                                  accounts: widget.accounts,
                                ),
                              ),
                            ),
                      icon: const Icon(Icons.shield_outlined, size: 17),
                      label: const Text('الخصوصية والشروط وحذف الحساب'),
                      style: TextButton.styleFrom(
                        foregroundColor: TomiColors.muted,
                      ),
                    ),
                  ),
                  if (mode == AuthMode.register)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'اسمك ويوزرك ونبذتك يظهرون للمستخدمين. بعد التسجيل نحفظ لك رمز استرجاع خاص.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: TomiColors.muted,
                          fontSize: 12,
                          height: 1.6,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class RecoveryCodeScreen extends StatelessWidget {
  const RecoveryCodeScreen({
    super.key,
    required this.code,
    required this.onSaved,
  });
  final String code;
  final VoidCallback onSaved;
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('احفظ رمز الاسترجاع')),
    body: Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 460),
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            TomiCard(
              gradient: TomiGradients.subtleSurface,
              borderColor: TomiColors.gold.withValues(alpha: .35),
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: Container(
                      width: 68,
                      height: 68,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: TomiColors.gold.withValues(alpha: .14),
                        border: Border.all(
                          color: TomiColors.gold.withValues(alpha: .42),
                        ),
                      ),
                      child: const Icon(
                        Icons.key_rounded,
                        color: TomiColors.gold,
                        size: 34,
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  const Text(
                    'هذا مفتاح رجعتك للحساب',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                      color: TomiColors.text,
                    ),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'احفظه بمكان خاص وآمن. تحتاجه إذا نسيت كلمة المرور؛ كل استخدام يبدّله برمز جديد.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: TomiColors.muted,
                      height: 1.65,
                      fontSize: 13.5,
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 18,
                    ),
                    decoration: BoxDecoration(
                      color: TomiColors.background,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: TomiColors.accent.withValues(alpha: .35),
                      ),
                    ),
                    child: SelectableText(
                      code.split('-').join('\n'),
                      key: const Key('recovery-code'),
                      textDirection: TextDirection.ltr,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        height: 1.65,
                        letterSpacing: 1.4,
                        color: TomiColors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  OutlinedButton.icon(
                    onPressed: () async {
                      await Clipboard.setData(ClipboardData(text: code));
                      if (context.mounted) showNote(context, 'نسخنا الرمز');
                    },
                    icon: const Icon(Icons.copy_rounded),
                    label: const Text('نسخ الرمز'),
                  ),
                  const SizedBox(height: 12),
                  FilledButton(
                    key: const Key('recovery-saved'),
                    onPressed: onSaved,
                    child: const Text('حفظت الرمز، نكمل'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
