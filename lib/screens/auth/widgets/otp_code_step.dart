import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../../../config/app_theme.dart';
import '../../../config/indian_mobile.dart';
import '../../widgets/qe_ui.dart';
import '../../widgets/shared.dart';
import 'otp_boxes_input.dart';

/// The message the server sent with a failed auth call, or [fallback].
String readAuthErrorMessage(Object error, String fallback) {
  final data = error is DioException ? error.response?.data : null;
  if (data is! Map) return fallback;
  if (data['errors'] is Map && (data['errors'] as Map).isNotEmpty) {
    return (data['errors'] as Map).values.first.toString();
  }
  return (data['error'] ?? data['message'] ?? fallback).toString();
}

/// Seconds the server asks to wait before another code (429 answer), or null.
/// Null as well for a "limited" 429 (too many attempts from this phone or number): no code was
/// sent then, so callers show the error instead of opening the code step.
int? readRetryAfterSeconds(Object error) {
  if (error is! DioException || error.response?.statusCode != 429) return null;
  final data = error.response?.data;
  if (data is Map && data['limited'] == true) return null;
  final seconds = data is Map ? data['retry_after_seconds'] : null;
  return seconds is int ? seconds : 60;
}

/// Code step of sign-in and registration: six boxes, how long the code stays valid,
/// and Resend, which unlocks one minute after the last code. Wrong codes never block.
class OtpCodeStep extends StatefulWidget {
  /// The 10-digit mobile number the code was sent to.
  final String phone;
  final String title;
  final String verifyLabel;

  /// Seconds before Resend unlocks, as the server answered.
  final int resendAfterSeconds;

  /// Checks the code; throws when the server rejects it.
  final Future<void> Function(String otp) onVerify;

  /// Sends a new code; returns the seconds before the next Resend.
  final Future<int> Function() onResend;
  final VoidCallback onChangeNumber;

  const OtpCodeStep({
    super.key,
    required this.phone,
    required this.title,
    required this.verifyLabel,
    required this.resendAfterSeconds,
    required this.onVerify,
    required this.onResend,
    required this.onChangeNumber,
  });

  @override
  State<OtpCodeStep> createState() => _OtpCodeStepState();
}

class _OtpCodeStepState extends State<OtpCodeStep> {
  // The server keeps a code valid for 10 minutes.
  static const int _codeValidSeconds = 10 * 60;

  final _otpCtrl = TextEditingController();
  final _otpFocus = FocusNode();
  Timer? _ticker;
  late int _validSecondsLeft;
  late int _resendSecondsLeft;
  String? _otpError;
  bool _verifying = false;
  bool _resending = false;

  @override
  void initState() {
    super.initState();
    _validSecondsLeft = _codeValidSeconds;
    _resendSecondsLeft = widget.resendAfterSeconds;
    _otpCtrl.addListener(_verifyWhenSixDigitsTyped);
    _otpFocus.addListener(() => setState(() {}));
    _startTicker();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _otpFocus.requestFocus();
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    _otpCtrl.removeListener(_verifyWhenSixDigitsTyped);
    _otpCtrl.dispose();
    _otpFocus.dispose();
    super.dispose();
  }

  /// Counts down both the code's validity and the Resend lock, once a second.
  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        if (_validSecondsLeft > 0) _validSecondsLeft--;
        if (_resendSecondsLeft > 0) _resendSecondsLeft--;
      });
    });
  }

  bool get _codeExpired => _validSecondsLeft == 0;

  void _verifyWhenSixDigitsTyped() {
    // Clearing the boxes after a wrong code must not hide that code's error.
    if (_otpCtrl.text.isNotEmpty) setState(() => _otpError = null);
    if (_otpCtrl.text.length == 6 && !_codeExpired && !_verifying) _verifyCode();
  }

  Future<void> _verifyCode() async {
    if (_otpCtrl.text.length < 6 || _verifying) return;
    setState(() { _verifying = true; _otpError = null; });
    try {
      await widget.onVerify(_otpCtrl.text);
    } catch (e) {
      if (!mounted) return;
      // Empty boxes and the keyboard back, so the owner can type the code again at once.
      _otpCtrl.clear();
      setState(() => _otpError = readAuthErrorMessage(e, 'Invalid or expired code.'));
      _showKeyboard();
    } finally {
      if (mounted) setState(() => _verifying = false);
    }
  }

  /// Focuses the code field and opens the keyboard, also when the field kept focus but the keyboard was closed.
  void _showKeyboard() {
    if (_otpFocus.hasFocus) {
      SystemChannels.textInput.invokeMethod<void>('TextInput.show');
    } else {
      _otpFocus.requestFocus();
    }
  }

  Future<void> _resendCode() async {
    setState(() => _resending = true);
    try {
      final waitSeconds = await widget.onResend();
      if (!mounted) return;
      // Unfocus first so Android drops its cached code suggestion and offers the new one.
      _otpFocus.unfocus();
      _otpCtrl.clear();
      setState(() {
        _otpError = null;
        _validSecondsLeft = _codeValidSeconds;
        _resendSecondsLeft = waitSeconds;
      });
      AppSnackBar.success(context, 'A new code has been sent.');
      await Future.delayed(const Duration(milliseconds: 400));
      if (mounted) _otpFocus.requestFocus();
    } catch (e) {
      if (!mounted) return;
      final retryAfter = readRetryAfterSeconds(e);
      if (retryAfter != null) setState(() => _resendSecondsLeft = retryAfter);
      AppSnackBar.error(context, readAuthErrorMessage(e, 'Could not send the code. Please try again.'));
    } finally {
      if (mounted) setState(() => _resending = false);
    }
  }

  String _formatSeconds(int seconds) =>
      '${(seconds ~/ 60).toString().padLeft(2, '0')}:${(seconds % 60).toString().padLeft(2, '0')}';

  @override
  Widget build(BuildContext context) {
    final timerColor = _codeExpired
        ? AppTheme.error
        : _validSecondsLeft <= 60
            ? AppTheme.amberNumber
            : AppTheme.muted;
    final canResend = _resendSecondsLeft == 0 && !_resending && !_verifying;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Back to the phone step, and the shield tile (design OTP step).
        Row(children: [
          QeIconButton(
            icon: LucideIcons.arrowLeft,
            label: 'Change number',
            iconSize: 16,
            onTap: _verifying ? null : widget.onChangeNumber,
          ),
          const Spacer(),
          const QeIconTile(icon: LucideIcons.shieldCheck, size: 40, iconSize: 20, radius: 16, bg: AppTheme.accentSoft),
        ]),
        const SizedBox(height: 16),
        Text(widget.title, style: AppTheme.serif(20, color: AppTheme.ink)),
        const SizedBox(height: 4),
        Text.rich(
          TextSpan(
            style: AppTheme.sans(12.5, color: AppTheme.body),
            children: [
              const TextSpan(text: 'We sent a verification code on WhatsApp to '),
              TextSpan(
                text: '${IndianMobile.prefix}${widget.phone}',
                style: AppTheme.sans(12.5, weight: FontWeight.w700, color: AppTheme.ink),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        OtpBoxesInput(
          controller: _otpCtrl,
          focusNode: _otpFocus,
          hasError: _otpError != null,
          // Not disabled while checking: a disabled field loses focus and the keyboard would not come back.
          enabled: !_codeExpired,
          onTap: _showKeyboard,
        ),
        if (_otpError != null) ...[
          const SizedBox(height: 8),
          Row(children: [
            const Icon(LucideIcons.triangleAlert, size: 14, color: AppTheme.error),
            const SizedBox(width: 6),
            Expanded(
              child: Text(_otpError!, style: AppTheme.sans(12, weight: FontWeight.w500, color: AppTheme.error)),
            ),
          ]),
        ],
        const SizedBox(height: 12),
        // Resend timer / link on the left, how long the code stays valid on the right.
        Row(children: [
          if (_resendSecondsLeft > 0)
            Text.rich(TextSpan(
              style: AppTheme.sans(12, color: AppTheme.muted),
              children: [
                const TextSpan(text: 'Resend OTP in '),
                TextSpan(
                  text: _formatSeconds(_resendSecondsLeft),
                  style: AppTheme.mono(12, weight: FontWeight.w700, color: AppTheme.ink),
                ),
              ],
            ))
          else
            QePressable(
              onTap: canResend ? _resendCode : null,
              child: Text('Resend OTP',
                  style: AppTheme.sans(12, weight: FontWeight.w700,
                      color: canResend ? AppTheme.brown : AppTheme.muted)),
            ),
          const Spacer(),
          Icon(_codeExpired ? LucideIcons.timerOff : LucideIcons.timer, size: 13, color: timerColor),
          const SizedBox(width: 4),
          Text(
            _codeExpired ? 'Expired' : 'Expires in ${_formatSeconds(_validSecondsLeft)}',
            style: AppTheme.mono(12, weight: FontWeight.w600, color: timerColor),
          ),
        ]),
        const SizedBox(height: 16),
        QeButton(
          label: widget.verifyLabel,
          loading: _verifying,
          fullWidth: true,
          onPressed: (_codeExpired || _otpCtrl.text.length < 6) ? null : _verifyCode,
        ),
      ],
    );
  }
}
