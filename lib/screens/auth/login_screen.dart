import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../config/indian_mobile.dart';
import '../../providers/auth_provider.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';
import 'widgets/otp_code_step.dart';

class LoginScreen extends ConsumerStatefulWidget {
  /// 0 = Sign In tab, 1 = Create Account tab
  final int initialTab;
  const LoginScreen({super.key, this.initialTab = 0});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen>
    with SingleTickerProviderStateMixin {
  late int _tab;

  // Sign-in: mobile number, then the code.
  final _loginKey = GlobalKey<FormState>();
  final _loginPhone = TextEditingController();
  bool _loginSending = false;
  int? _loginResendAfter;

  // Register: café details and mobile number, then the code.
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
      if (mounted) _showError(readAuthErrorMessage(e, 'Could not send the code. Please try again.'));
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

  void _showError(String msg) => AppSnackBar.error(context, msg);

  // ── Build ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFFFFFCF8),
              AppTheme.cream,
              Color(0xFFF4E7D8),
            ],
            stops: [0.0, 0.58, 1.0],
          ),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                minHeight: MediaQuery.sizeOf(context).height
                    - MediaQuery.paddingOf(context).top
                    - MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                const SizedBox(height: 40),

                const AuthBrandHeader(),

                const SizedBox(height: 24),

                // ── Tab switcher ─────────────────────────────
                _TabSwitcher(
                  selectedIndex: _tab,
                  onChanged: (i) => setState(() => _tab = i),
                ),

                const SizedBox(height: 30),

                // ── Form ─────────────────────────────────────
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOut,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, anim) => FadeTransition(
                    opacity: anim,
                    child: SlideTransition(
                      position: Tween<Offset>(
                        begin: const Offset(0, 0.04),
                        end: Offset.zero,
                      ).animate(anim),
                      child: child,
                    ),
                  ),
                  child: _tab == 0
                      ? (_loginResendAfter == null
                          ? _buildSignInForm(key: const ValueKey('signin'))
                          : _buildLoginCodeStep(key: const ValueKey('signin-code')))
                      : (_regResendAfter == null
                          ? _buildRegisterForm(key: const ValueKey('register'))
                          : _buildRegisterCodeStep(key: const ValueKey('register-code'))),
                ),

                const SizedBox(height: 36),
                const Center(child: AppVersionFooter()),
                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

  // ── Sub-forms ──────────────────────────────────────────────────────────────

  Widget _buildSignInForm({Key? key}) {
    return Form(
      key: _loginKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome Back',
            style: AppTheme.serif(
              31,
              weight: FontWeight.w700,
              color: AppTheme.brownDark,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Enter your registered mobile number. We'll send you a 6-digit code.",
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: AppTheme.brown.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 28),
          _buildField(
            label: 'PHONE NUMBER',
            ctrl: _loginPhone,
            icon: Icons.phone_outlined,
            hint: '98765 43210',
            keyboard: TextInputType.number,
            inputFormatters: IndianMobile.inputFormatters,
            prefixText: IndianMobile.prefix,
            validator: IndianMobile.validateAccount,
          ),
          const SizedBox(height: 28),
          _buildCtaButton(
            label: 'Send Code',
            loading: _loginSending,
            onTap: _sendLoginCode,
          ),
        ],
      ),
    );
  }

  Widget _buildRegisterForm({Key? key}) {
    return Form(
      key: _regKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Join QueueEasy',
            style: AppTheme.serif(
              31,
              weight: FontWeight.w700,
              color: AppTheme.brownDark,
              height: 1.1,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Set up your contactless queuing digital storefront.',
            style: TextStyle(
              fontSize: 13,
              height: 1.35,
              color: AppTheme.brown.withValues(alpha: 0.68),
            ),
          ),
          const SizedBox(height: 28),
          _buildField(
            label: 'CAFE NAME',
            ctrl: _regCafe,
            icon: Icons.coffee_outlined,
            hint: 'e.g. The Brew Lab',
            capitalize: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Cafe name is required'
                : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'YOUR NAME',
            ctrl: _regName,
            icon: Icons.person_outline_rounded,
            hint: 'Manager / Owner name',
            capitalize: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty)
                ? 'Your name is required'
                : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label: 'PHONE NUMBER',
            ctrl: _regPhone,
            icon: Icons.phone_outlined,
            hint: '98765 43210',
            keyboard: TextInputType.number,
            inputFormatters: IndianMobile.inputFormatters,
            prefixText: IndianMobile.prefix,
            validator: IndianMobile.validate,
          ),
          const SizedBox(height: 28),
          _buildCtaButton(
            label: 'Send Code',
            loading: _regSending,
            onTap: _sendRegisterCode,
          ),
        ],
      ),
    );
  }

  Widget _buildLoginCodeStep({Key? key}) {
    final phone = _loginPhone.text.trim();
    return OtpCodeStep(
      key: key,
      phone: phone,
      title: 'Enter Code',
      verifyLabel: 'Sign In',
      resendAfterSeconds: _loginResendAfter!,
      onVerify: (otp) => ref.read(authProvider.notifier).loginWithOtp(phone: phone, otp: otp),
      onResend: () => _resendCode(phone, 'login'),
      onChangeNumber: () => setState(() => _loginResendAfter = null),
    );
  }

  Widget _buildRegisterCodeStep({Key? key}) {
    final phone = _regPhone.text.trim();
    return OtpCodeStep(
      key: key,
      phone: phone,
      title: 'Verify Your Number',
      verifyLabel: 'Launch Digital Queue',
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

  // ── Reusable field widget ──────────────────────────────────────────────────

  Widget _buildField({
    required String label,
    required TextEditingController ctrl,
    required IconData icon,
    required String hint,
    TextInputType keyboard = TextInputType.text,
    TextCapitalization capitalize = TextCapitalization.none,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            letterSpacing: 1.4,
            color: AppTheme.brownDark,
          ),
        ),
        const SizedBox(height: 6),
        TextFormField(
          controller: ctrl,
          keyboardType: keyboard,
          textCapitalization: capitalize,
          inputFormatters: inputFormatters,
          validator: validator,
          style: const TextStyle(fontSize: 14, color: AppTheme.brownDark),
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.brown, size: 18),
            prefixText: prefixText,
            prefixStyle: AppTheme.sans(14, weight: FontWeight.w700, color: AppTheme.brown),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.92),
          ),
        ),
      ],
    );
  }

  // ── CTA button ─────────────────────────────────────────────────────────────

  Widget _buildCtaButton({
    required String label,
    required bool loading,
    required VoidCallback onTap,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading ? null : onTap,
        child: loading
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(label),
                  const SizedBox(width: 8),
                  const Text('→', style: TextStyle(fontSize: 17)),
                ],
              ),
      ),
    );
  }
}

// ─── Tab Switcher ─────────────────────────────────────────────────────────────

class _TabSwitcher extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onChanged;
  const _TabSwitcher({required this.selectedIndex, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.82),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFEAD9C4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.05),
            blurRadius: 24,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Row(children: [_tab('Sign In', 0), _tab('Create Account', 1)]),
    );
  }

  Widget _tab(String label, int index) {
    final isSelected = selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        onTap: () => onChanged(index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeInOut,
          decoration: BoxDecoration(
            color: isSelected ? AppTheme.brownDark : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.brownDark.withValues(alpha: 0.18),
                      blurRadius: 14,
                      offset: const Offset(0, 7),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isSelected
                  ? Colors.white
                  : AppTheme.brownDark.withValues(alpha: 0.5),
            ),
          ),
        ),
      ),
    );
  }
}
