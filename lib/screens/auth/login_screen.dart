import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../config/app_theme.dart';
import '../../config/indian_mobile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../widgets/qe_ui.dart';
import '../widgets/shared.dart';
import 'widgets/otp_code_step.dart';

/// Sign In / Create Account with a WhatsApp code: QueueEasy header, white card with a sand
/// segmented switcher; each tab asks for its details, then shows the 6-box code step.
class LoginScreen extends ConsumerStatefulWidget {
  /// 0 = Sign In tab, 1 = Create Account tab
  final int initialTab;
  const LoginScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  late int _tab;

  // Sign-in: mobile number, then the code.
  final _loginKey = GlobalKey<FormState>();
  final _loginPhone = TextEditingController();
  bool _loginSending = false;
  int? _loginResendAfter;

  // Register: cafe details and mobile number, then the code.
  final _regKey = GlobalKey<FormState>();
  final _regCafe = TextEditingController();
  final _regName = TextEditingController();
  final _regPhone = TextEditingController();
  bool _regSending = false;
  int? _regResendAfter;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab;
  }

  @override
  void dispose() {
    _loginPhone.dispose();
    _regCafe.dispose();
    _regName.dispose();
    _regPhone.dispose();
    super.dispose();
  }

  // ── Actions ────────────────────────────────────────────────────────────────

  /// Asks the server for a code; returns the seconds before Resend, or null when it failed.
  /// A 429 means a code was sent less than a minute ago, so the code step still opens.
  Future<int?> _sendCode(String phone, String purpose) async {
    try {
      return await ref.read(apiServiceProvider).sendOwnerOtp(phone: phone, purpose: purpose);
    } catch (e) {
      final retryAfter = readRetryAfterSeconds(e);
      if (retryAfter != null) return retryAfter;
      if (mounted) AppSnackBar.error(context, readAuthErrorMessage(e, 'Could not send the code. Please try again.'));
      return null;
    }
  }

  Future<void> _sendLoginCode() async {
    if (!_loginKey.currentState!.validate()) return;
    setState(() => _loginSending = true);
    final resendAfter = await _sendCode(_loginPhone.text.trim(), 'login');
    if (!mounted) return;
    setState(() {
      _loginSending = false;
      _loginResendAfter = resendAfter;
    });
  }

  Future<void> _sendRegisterCode() async {
    if (!_regKey.currentState!.validate()) return;
    setState(() => _regSending = true);
    final resendAfter = await _sendCode(_regPhone.text.trim(), 'register');
    if (!mounted) return;
    setState(() {
      _regSending = false;
      _regResendAfter = resendAfter;
    });
  }

  /// Resend from the code step: errors (including 429) are shown by the step itself.
  Future<int> _resendCode(String phone, String purpose) =>
      ref.read(apiServiceProvider).sendOwnerOtp(phone: phone, purpose: purpose);

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final Widget step;
    final String stepKey;
    if (_tab == 0) {
      stepKey = _loginResendAfter == null ? 'signin' : 'signin-code';
      step = _loginResendAfter == null ? _buildSignInForm() : _buildLoginCodeStep();
    } else {
      stepKey = _regResendAfter == null ? 'register' : 'register-code';
      step = _regResendAfter == null ? _buildRegisterForm() : _buildRegisterCodeStep();
    }
    final onCodeStep = stepKey.endsWith('-code');

    return AuthLayout(
      card: AuthCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The design hides the switcher while the code is entered.
            if (!onCodeStep) ...[
              _AuthSwitcher(selectedIndex: _tab, onChanged: (i) => setState(() => _tab = i)),
              const SizedBox(height: 20),
            ],
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 160),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: SlideTransition(
                  position: Tween<Offset>(
                    begin: Offset((child.key as ValueKey<String>).value.endsWith('-code') ? 0.03 : -0.03, 0),
                    end: Offset.zero,
                  ).animate(anim),
                  child: child,
                ),
              ),
              layoutBuilder: (current, previous) => Stack(
                alignment: Alignment.topCenter,
                children: [...previous, ?current],
              ),
              child: KeyedSubtree(key: ValueKey(stepKey), child: step),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSignInForm() {
    return Form(
      key: _loginKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthPhoneField(
            controller: _loginPhone,
            validator: IndianMobile.validateAccount,
          ),
          const SizedBox(height: 10),
          Row(children: [
            const Icon(LucideIcons.messageCircle, size: 14, color: AppTheme.muted),
            const SizedBox(width: 6),
            Expanded(
              child: Text('We will send a 6-digit code on WhatsApp.',
                  style: AppTheme.sans(11.5, weight: FontWeight.w600, color: AppTheme.muted)),
            ),
          ]),
          const SizedBox(height: 18),
          QeButton(
            label: 'Send OTP',
            iconRight: LucideIcons.arrowRight,
            loading: _loginSending,
            fullWidth: true,
            onPressed: _sendLoginCode,
          ),
          const SizedBox(height: 16),
          AuthPrompt(prompt: 'New to QueueEasy? ', action: 'Create an account', onTap: () => setState(() => _tab = 1)),
        ],
      ),
    );
  }

  Widget _buildRegisterForm() {
    return Form(
      key: _regKey,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthTextField(
            label: 'Cafe Name',
            controller: _regCafe,
            icon: LucideIcons.store,
            hint: 'e.g. The Coffee House',
            capitalization: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Enter your cafe or restaurant name.' : null,
          ),
          const SizedBox(height: 14),
          AuthTextField(
            label: 'Owner Name',
            controller: _regName,
            icon: LucideIcons.userRound,
            hint: 'e.g. Rahul Patel',
            capitalization: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().length < 2) ? 'Enter the owner or manager name.' : null,
          ),
          const SizedBox(height: 14),
          AuthPhoneField(
            controller: _regPhone,
            validator: IndianMobile.validate,
          ),
          const SizedBox(height: 18),
          QeButton(
            label: 'Send Verification OTP',
            iconRight: LucideIcons.arrowRight,
            loading: _regSending,
            fullWidth: true,
            onPressed: _sendRegisterCode,
          ),
          const SizedBox(height: 16),
          AuthPrompt(prompt: 'Already have an account? ', action: 'Sign In', onTap: () => setState(() => _tab = 0)),
        ],
      ),
    );
  }

  Widget _buildLoginCodeStep() {
    final phone = _loginPhone.text.trim();
    return OtpCodeStep(
      phone: phone,
      title: 'Enter 6-Digit OTP',
      verifyLabel: 'Verify & Sign In',
      resendAfterSeconds: _loginResendAfter!,
      onVerify: (otp) => ref.read(authProvider.notifier).loginWithOtp(phone: phone, otp: otp),
      onResend: () => _resendCode(phone, 'login'),
      onChangeNumber: () => setState(() => _loginResendAfter = null),
    );
  }

  Widget _buildRegisterCodeStep() {
    final phone = _regPhone.text.trim();
    return OtpCodeStep(
      phone: phone,
      title: 'Enter 6-Digit OTP',
      verifyLabel: 'Verify & Create Account',
      resendAfterSeconds: _regResendAfter!,
      onVerify: (otp) => ref.read(authProvider.notifier).register(
        cafeName: _regCafe.text.trim(),
        managerName: _regName.text.trim(),
        phone: phone,
        otp: otp,
      ),
      onResend: () => _resendCode(phone, 'register'),
      onChangeNumber: () => setState(() => _regResendAfter = null),
    );
  }
}

// ─── Segmented switcher ───────────────────────────────────────────────────────

/// Sand track with a white pill that slides behind the selected tab.
class _AuthSwitcher extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  const _AuthSwitcher({required this.selectedIndex, required this.onChanged});

  static const _labels = ['Sign In', 'Create Account'];

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(color: AppTheme.sand, borderRadius: BorderRadius.circular(AppTheme.buttonRadius)),
      child: Stack(children: [
        AnimatedAlign(
          duration: const Duration(milliseconds: 320),
          curve: const Cubic(0.16, 1, 0.3, 1),
          alignment: selectedIndex == 0 ? Alignment.centerLeft : Alignment.centerRight,
          child: FractionallySizedBox(
            widthFactor: 0.5,
            child: Container(
              height: 40,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(AppTheme.buttonRadius),
                boxShadow: const [BoxShadow(offset: Offset(0, 1), blurRadius: 2, color: Color(0x0D000000))],
              ),
            ),
          ),
        ),
        Row(children: [
          for (var i = 0; i < _labels.length; i++)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == selectedIndex,
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () => onChanged(i),
                  child: SizedBox(
                    height: 40,
                    child: Center(
                      child: AnimatedDefaultTextStyle(
                        duration: const Duration(milliseconds: 160),
                        style: AppTheme.sans(13,
                            weight: FontWeight.w700, color: i == selectedIndex ? AppTheme.ink : AppTheme.body),
                        child: Text(_labels[i]),
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ]),
      ]),
    );
  }
}

// ─── Auth building blocks ─────────────────────────────────────────────────────

/// Page shell of the auth screens: cream page, QueueEasy header, [card], optional [below]
/// content, and the version footer pinned to the bottom when there is room.
class AuthLayout extends StatelessWidget {
  final Widget card;
  final Widget? below;
  final String title;
  final String subtitle;
  const AuthLayout({
    super.key,
    required this.card,
    this.below,
    this.title = 'Welcome to QueueEasy',
    this.subtitle = 'Manage your cafe queue in one place.',
  });

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.cream,
        body: SafeArea(
          child: CustomScrollView(slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Spacer(),
                        AuthBrandHeader(title: title, subtitle: subtitle),
                        const SizedBox(height: 20),
                        card,
                        if (below != null) ...[const SizedBox(height: 16), below!],
                        const Spacer(),
                        const SizedBox(height: 24),
                        const Center(child: AppVersionFooter()),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

/// White 22-radius card with a hairline border and the design's soft drop shadow.
class AuthCard extends StatelessWidget {
  final Widget child;
  const AuthCard({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: const [BoxShadow(offset: Offset(0, 12), blurRadius: 32, spreadRadius: -12, color: Color(0x1A0F172A))],
      ),
      child: child,
    );
  }
}

/// Labelled sand text field with an optional leading icon or "+91" prefix.
class AuthTextField extends StatelessWidget {
  final String label;
  final TextEditingController controller;
  final String hint;
  final IconData? icon;
  final String? prefix;
  final TextInputType keyboard;
  final TextCapitalization capitalization;
  final List<TextInputFormatter>? inputFormatters;
  final String? Function(String?)? validator;
  const AuthTextField({
    super.key,
    required this.label,
    required this.controller,
    required this.hint,
    this.icon,
    this.prefix,
    this.keyboard = TextInputType.text,
    this.capitalization = TextCapitalization.none,
    this.inputFormatters,
    this.validator,
  });

  @override
  Widget build(BuildContext context) {
    return QeLabeledField(
      label: label,
      child: TextFormField(
        controller: controller,
        keyboardType: keyboard,
        textCapitalization: capitalization,
        inputFormatters: inputFormatters,
        validator: validator,
        style: QeInput.text,
        decoration: QeInput.decoration(hint: hint, icon: icon, prefix: prefix),
      ),
    );
  }
}

/// "Mobile Number" field: +91 prefix, 10 digits only.
class AuthPhoneField extends StatelessWidget {
  final TextEditingController controller;
  final String? Function(String?) validator;
  const AuthPhoneField({super.key, required this.controller, required this.validator});

  @override
  Widget build(BuildContext context) {
    return AuthTextField(
      label: 'Mobile Number',
      controller: controller,
      hint: '98765 43210',
      prefix: IndianMobile.prefix.trim(),
      keyboard: TextInputType.phone,
      inputFormatters: IndianMobile.inputFormatters,
      validator: validator,
    );
  }
}

/// Small bold primary-colour text link (e.g. "Forgot password?", "Resend OTP").
class AuthTextLink extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final double fontSize;
  const AuthTextLink({super.key, required this.label, required this.onTap, this.fontSize = 12.5});

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Text(label,
              style: AppTheme.sans(fontSize,
                  weight: FontWeight.w700, color: onTap == null ? AppTheme.muted : AppTheme.brown)),
        ),
      ),
    );
  }
}

/// Centered "prompt + link" line, e.g. "New to QueueEasy? Create an account".
class AuthPrompt extends StatelessWidget {
  final String prompt;
  final String action;
  final VoidCallback onTap;
  const AuthPrompt({super.key, required this.prompt, required this.action, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Row(mainAxisAlignment: MainAxisAlignment.center, children: [
      Flexible(child: Text(prompt, style: AppTheme.sans(12.5, color: AppTheme.body))),
      AuthTextLink(label: action, onTap: onTap),
    ]);
  }
}
