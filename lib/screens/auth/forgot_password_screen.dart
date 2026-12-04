import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../config/app_theme.dart';
import '../../config/indian_mobile.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() =>
      _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  int  _step    = 1;
  bool _loading = false;

  // Step 1 — phone
  final _phoneCtrl = TextEditingController();
  final _phoneKey  = GlobalKey<FormState>();

  // Step 2 — OTP
  final _otpCtrl  = TextEditingController();
  final _otpFocus = FocusNode();
  String? _otpError;

  // Step 2 — countdown timer; the server keeps the code valid for 10 minutes.
  static const int _otpValidSeconds = 10 * 60;
  Timer? _timer;
  int _secondsLeft = _otpValidSeconds;

  // Step 3 — new password
  final _passCtrl    = TextEditingController();
  final _confirmCtrl = TextEditingController();
  final _passKey     = GlobalKey<FormState>();
  bool _passObscure    = true;
  bool _confirmObscure = true;

  @override
  void initState() {
    super.initState();
    _otpCtrl.addListener(_onOtpChange);
    _otpFocus.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _timer?.cancel();
    _otpCtrl.removeListener(_onOtpChange);
    _phoneCtrl.dispose();
    _otpCtrl.dispose();
    _otpFocus.dispose();
    _passCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  // ── Timer ─────────────────────────────────────────────────────────────────

  void _startTimer() {
    _timer?.cancel();
    _secondsLeft = _otpValidSeconds;
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_secondsLeft == 0) {
        _timer?.cancel();
        setState(() {});
      } else {
        setState(() => _secondsLeft--);
      }
    });
  }

  String get _timerDisplay {
    final m = (_secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (_secondsLeft  % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  bool get _timerExpired => _secondsLeft == 0;

  // ── OTP listener ──────────────────────────────────────────────────────────

  void _onOtpChange() {
    setState(() => _otpError = null);
    if (_otpCtrl.text.length == 6 && !_timerExpired && !_loading) {
      _verifyOtp();
    }
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _sendOtp() async {
    // When called from Resend (step 2), the Step 1 Form is not in the tree —
    // skip validation and use the already-captured phone value.
    if (_step == 1 && (_phoneKey.currentState?.validate() != true)) return;
    setState(() => _loading = true);
    try {
      await ref.read(apiServiceProvider).forgotPassword(
            phone: _phoneCtrl.text.trim(),
          );
      if (!mounted) return;

      // Unfocus first so Android discards its cached SMS-OTP suggestion,
      // then re-focus after a brief delay so it picks up the new SMS instead.
      _otpFocus.unfocus();
      _otpCtrl.clear();
      setState(() { _step = 2; _otpError = null; });
      _startTimer();
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _otpFocus.requestFocus();
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      String msg = 'Failed to send OTP. Try again.';
      if (data is Map) {
        if (data['errors'] is Map) {
          msg = (data['errors'] as Map).values.first.toString();
        } else {
          msg = (data['error'] ?? data['message'] ?? msg).toString();
        }
      }
      AppSnackBar.error(context, msg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _verifyOtp() async {
    if (_otpCtrl.text.length < 6) return;
    if (_timerExpired) {
      setState(() => _otpError = 'OTP has expired. Please request a new one.');
      return;
    }
    setState(() { _loading = true; _otpError = null; });
    try {
      await ref.read(apiServiceProvider).verifyOtp(
            phone: _phoneCtrl.text.trim(),
            otp:   _otpCtrl.text.trim(),
          );
      if (!mounted) return;
      _timer?.cancel();
      setState(() => _step = 3);
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final msg  = (data is Map)
          ? (data['error'] ?? data['message'] ?? 'Invalid OTP.').toString()
          : 'Invalid OTP.';
      setState(() => _otpError = msg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _resetPassword() async {
    if (!_passKey.currentState!.validate()) return;
    setState(() => _loading = true);
    try {
      await ref.read(apiServiceProvider).resetPassword(
            phone:           _phoneCtrl.text.trim(),
            otp:             _otpCtrl.text.trim(),
            password:        _passCtrl.text,
            passwordConfirm: _confirmCtrl.text,
          );
      if (!mounted) return;
      AppSnackBar.success(context, 'Password reset! Please sign in.');
      context.go('/login');
    } on DioException catch (e) {
      if (!mounted) return;
      final data = e.response?.data;
      final msg  = (data is Map)
          ? (data['error'] ?? data['message'] ?? 'Something went wrong.').toString()
          : 'Something went wrong.';
      AppSnackBar.error(context, msg);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.cream,
      body: DecoratedBox(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin:  Alignment.topCenter,
            end:    Alignment.bottomCenter,
            colors: [Color(0xFFFFFCF8), AppTheme.cream, Color(0xFFF4E7D8)],
            stops:  [0.0, 0.58, 1.0],
          ),
        ),
        child: SafeArea(
          child: Stack(
            children: [
              // ── Scrollable content ────────────────────────────────────
              SingleChildScrollView(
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

                    // Brand header — same as login screen
                    const AuthBrandHeader(),

                    const SizedBox(height: 28),

                    _StepIndicator(currentStep: _step),

                    const SizedBox(height: 32),

                    // Step content
                    AnimatedSwitcher(
                      duration: const Duration(milliseconds: 250),
                      switchInCurve:  Curves.easeOut,
                      switchOutCurve: Curves.easeIn,
                      transitionBuilder: (child, anim) => FadeTransition(
                        opacity: anim,
                        child: SlideTransition(
                          position: Tween<Offset>(
                            begin: const Offset(0, 0.06),
                            end:   Offset.zero,
                          ).animate(anim),
                          child: child,
                        ),
                      ),
                      child: _step == 1
                          ? _buildStep1(key: const ValueKey(1))
                          : _step == 2
                              ? _buildStep2(key: const ValueKey(2))
                              : _buildStep3(key: const ValueKey(3)),
                    ),
                    const SizedBox(height: 24),
                    const Center(child: AppVersionFooter()),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
              ),

              // ── Back button (top-left, floating over content) ─────────
              Positioned(
                top:  4,
                left: 0,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back_rounded),
                  color: AppTheme.brownDark,
                  onPressed: () => context.go('/login'),
                  tooltip: 'Back to Sign In',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Step 1: Phone ─────────────────────────────────────────────────────────

  Widget _buildStep1({Key? key}) {
    return Form(
      key: _phoneKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Forgot Password?',
              style: AppTheme.serif(28, weight: FontWeight.w700, color: AppTheme.brownDark, height: 1.1)),
          const SizedBox(height: 8),
          Text(
            "Enter your registered phone number. We'll send a 6-digit code on WhatsApp or SMS, as set for your café.",
            style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.brown.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 28),
          _buildField(
            label:    'PHONE NUMBER',
            ctrl:     _phoneCtrl,
            icon:     Icons.phone_outlined,
            hint:     '98765 43210',
            keyboard: TextInputType.number,
            inputFormatters: IndianMobile.inputFormatters,
            prefixText: IndianMobile.prefix,
            validator: IndianMobile.validateAccount,
          ),
          const SizedBox(height: 28),
          _buildCtaButton(label: 'Send OTP', loading: _loading, onTap: _sendOtp),
        ],
      ),
    );
  }

  // ── Step 2: OTP boxes + timer ─────────────────────────────────────────────

  Widget _buildStep2({Key? key}) {
    final timerColor = _timerExpired
        ? AppTheme.error
        : _secondsLeft <= 60
            ? const Color(0xFFE87A00)
            : AppTheme.brown;

    return Column(
      key: key,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Enter OTP',
            style: AppTheme.serif(28, weight: FontWeight.w700, color: AppTheme.brownDark, height: 1.1)),
        const SizedBox(height: 8),
        RichText(
          text: TextSpan(
            style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.brown.withValues(alpha: 0.7)),
            children: [
              const TextSpan(text: 'A 6-digit code was sent to '),
              TextSpan(
                text:  '${IndianMobile.prefix}${_phoneCtrl.text.trim()}',
                style: const TextStyle(fontWeight: FontWeight.w700, color: AppTheme.brownDark),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'VERIFICATION CODE',
          style: TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: AppTheme.brownDark),
        ),
        const SizedBox(height: 12),

        // ── 6 OTP boxes ─────────────────────────────────────────────────────
        _OtpBoxesInput(
          controller: _otpCtrl,
          focusNode:  _otpFocus,
          hasError:   _otpError != null,
          enabled:    !_timerExpired && !_loading,
        ),

        // ── Timer — right-aligned below boxes, plain text ────────────────────
        const SizedBox(height: 8),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Icon(
              _timerExpired ? Icons.timer_off_outlined : Icons.timer_outlined,
              size:  13,
              color: timerColor,
            ),
            const SizedBox(width: 4),
            Text(
              _timerExpired ? 'Expired' : _timerDisplay,
              style: TextStyle(
                fontSize:   13,
                fontWeight: FontWeight.w600,
                color:      timerColor,
              ),
            ),
          ],
        ),

        // ── Inline error ─────────────────────────────────────────────────────
        if (_otpError != null) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(Icons.error_outline_rounded, size: 14, color: AppTheme.error),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  _otpError!,
                  style: const TextStyle(color: AppTheme.error, fontSize: 12, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ],

        const SizedBox(height: 28),
        _buildCtaButton(
          label:   'Verify Code',
          loading: _loading,
          onTap:   (_timerExpired || _otpCtrl.text.length < 6) ? null : _verifyOtp,
        ),
        const SizedBox(height: 16),
        Center(
          child: TextButton(
            onPressed: _loading ? null : _sendOtp,
            child: Text(
              "Didn't receive a code? Resend",
              style: TextStyle(color: AppTheme.brown.withValues(alpha: 0.8), fontSize: 13),
            ),
          ),
        ),
      ],
    );
  }

  // ── Step 3: New password ──────────────────────────────────────────────────

  Widget _buildStep3({Key? key}) {
    return Form(
      key: _passKey,
      child: Column(
        key: key,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('New Password',
              style: AppTheme.serif(28, weight: FontWeight.w700, color: AppTheme.brownDark, height: 1.1)),
          const SizedBox(height: 8),
          Text(
            'Choose a strong password for your account.',
            style: TextStyle(fontSize: 13, height: 1.5, color: AppTheme.brown.withValues(alpha: 0.7)),
          ),
          const SizedBox(height: 28),
          _buildField(
            label:           'NEW PASSWORD',
            ctrl:            _passCtrl,
            icon:            Icons.lock_outline_rounded,
            hint:            'Min 6 characters',
            obscure:         _passObscure,
            onToggleObscure: () => setState(() => _passObscure = !_passObscure),
            validator: (v) => (v == null || v.length < 6) ? 'At least 6 characters' : null,
          ),
          const SizedBox(height: 16),
          _buildField(
            label:           'CONFIRM PASSWORD',
            ctrl:            _confirmCtrl,
            icon:            Icons.lock_outline_rounded,
            hint:            'Repeat password',
            obscure:         _confirmObscure,
            onToggleObscure: () => setState(() => _confirmObscure = !_confirmObscure),
            validator: (v) => v != _passCtrl.text ? 'Passwords do not match' : null,
          ),
          const SizedBox(height: 28),
          _buildCtaButton(label: 'Reset Password', loading: _loading, onTap: _resetPassword),
        ],
      ),
    );
  }

  // ── Shared field helper ───────────────────────────────────────────────────

  Widget _buildField({
    required String label,
    required TextEditingController ctrl,
    required IconData icon,
    required String hint,
    TextInputType keyboard = TextInputType.text,
    List<TextInputFormatter>? inputFormatters,
    String? prefixText,
    bool? obscure,
    VoidCallback? onToggleObscure,
    String? Function(String?)? validator,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: AppTheme.brownDark)),
        const SizedBox(height: 6),
        TextFormField(
          controller:      ctrl,
          keyboardType:    keyboard,
          inputFormatters: inputFormatters,
          obscureText:     obscure ?? false,
          validator:       validator,
          style: const TextStyle(fontSize: 14, color: AppTheme.brownDark),
          decoration: InputDecoration(
            hintText:   hint,
            prefixIcon: Icon(icon, color: AppTheme.brown, size: 18),
            prefixText: prefixText,
            prefixStyle: AppTheme.sans(14, weight: FontWeight.w700, color: AppTheme.brown),
            filled:     true,
            fillColor:  Colors.white.withValues(alpha: 0.92),
            suffixIcon: onToggleObscure != null
                ? IconButton(
                    icon: Icon(
                      obscure! ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                      color: AppTheme.brown.withValues(alpha: 0.5),
                      size: 18,
                    ),
                    onPressed: onToggleObscure,
                  )
                : null,
          ),
        ),
      ],
    );
  }

  // ── CTA button ────────────────────────────────────────────────────────────

  Widget _buildCtaButton({
    required String label,
    required bool loading,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      width:  double.infinity,
      height: 52,
      child: ElevatedButton(
        onPressed: loading || onTap == null ? null : onTap,
        child: loading
            ? const SizedBox(
                width: 20, height: 20,
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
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

// ── 6-box OTP input ────────────────────────────────────────────────────────────

class _OtpBoxesInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode             focusNode;
  final bool                  hasError;
  final bool                  enabled;

  const _OtpBoxesInput({
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final text = controller.text;

    return GestureDetector(
      onTap: enabled ? () => focusNode.requestFocus() : null,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ── 6 visual boxes ──────────────────────────────────────────────
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: List.generate(6, (i) {
              final hasDigit = i < text.length;
              final isActive = i == text.length && focusNode.hasFocus && enabled;
              return _OtpBox(
                digit:    hasDigit ? text[i] : null,
                isActive: isActive,
                hasError: hasError,
                enabled:  enabled,
              );
            }),
          ),

          // ── Transparent field on top (captures keyboard + SMS autofill) ─
          Positioned.fill(
            child: Opacity(
              opacity: 0.001,
              child: AutofillGroup(
                child: TextField(
                  controller:      controller,
                  focusNode:       focusNode,
                  enabled:         enabled,
                  keyboardType:    TextInputType.number,
                  autofillHints:   const [AutofillHints.oneTimeCode],
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  maxLength:       6,
                  decoration: const InputDecoration(
                    counterText: '',
                    border:        InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                  ),
                  style: const TextStyle(fontSize: 1, color: Colors.transparent),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Single OTP box ─────────────────────────────────────────────────────────────

class _OtpBox extends StatelessWidget {
  final String? digit;
  final bool    isActive;
  final bool    hasError;
  final bool    enabled;

  const _OtpBox({
    this.digit,
    required this.isActive,
    required this.hasError,
    required this.enabled,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = hasError
        ? AppTheme.error
        : isActive
            ? AppTheme.brown
            : digit != null
                ? AppTheme.brown.withValues(alpha: 0.45)
                : const Color(0xFFEAD9C4);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      width:  46,
      height: 58,
      decoration: BoxDecoration(
        color: digit != null
            ? AppTheme.brown.withValues(alpha: 0.07)
            : enabled
                ? Colors.white
                : AppTheme.creamShade,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: borderColor, width: isActive ? 2 : 1.5),
        boxShadow: isActive
            ? [BoxShadow(color: AppTheme.brown.withValues(alpha: 0.15), blurRadius: 8, offset: const Offset(0, 2))]
            : null,
      ),
      alignment: Alignment.center,
      child: digit != null
          ? Text(
              digit!,
              style: AppTheme.mono(24, weight: FontWeight.w700, color: AppTheme.brownDark),
            )
          : isActive
              ? const _BlinkingCursor()
              : null,
    );
  }
}

// ── Blinking cursor inside active box ─────────────────────────────────────────

class _BlinkingCursor extends StatefulWidget {
  const _BlinkingCursor();

  @override
  State<_BlinkingCursor> createState() => _BlinkingCursorState();
}

class _BlinkingCursorState extends State<_BlinkingCursor>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 550))
      ..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _ctrl,
      child: Container(width: 2, height: 24, color: AppTheme.brown),
    );
  }
}

// ── Step indicator ─────────────────────────────────────────────────────────────

class _StepIndicator extends StatelessWidget {
  final int currentStep;
  const _StepIndicator({required this.currentStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _circle(1),
        _line(1),
        _circle(2),
        _line(2),
        _circle(3),
      ],
    );
  }

  Widget _circle(int step) {
    final isDone   = step < currentStep;
    final isActive = step == currentStep;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width:  36,
      height: 36,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDone || isActive ? AppTheme.brown : Colors.transparent,
        border: isDone || isActive
            ? null
            : Border.all(color: AppTheme.brown.withValues(alpha: 0.3), width: 1.5),
      ),
      alignment: Alignment.center,
      child: isDone
          ? const Icon(Icons.check_rounded, color: Colors.white, size: 18)
          : Text(
              '$step',
              style: TextStyle(
                fontSize:   13,
                fontWeight: FontWeight.w700,
                color: isActive ? Colors.white : AppTheme.brown.withValues(alpha: 0.4),
              ),
            ),
    );
  }

  Widget _line(int afterStep) {
    final isPassed = currentStep > afterStep;
    return Expanded(
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        height: 2,
        color: isPassed ? AppTheme.brown : AppTheme.brown.withValues(alpha: 0.15),
      ),
    );
  }
}
