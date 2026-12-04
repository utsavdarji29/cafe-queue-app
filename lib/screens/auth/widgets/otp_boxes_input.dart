import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../config/app_theme.dart';

/// Six boxes for a one-time code over one hidden field, so typing, paste and SMS autofill all work.
class OtpBoxesInput extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode             focusNode;
  final bool                  hasError;
  final bool                  enabled;

  /// Called on a tap on the boxes; defaults to focusing the field.
  final VoidCallback?         onTap;

  const OtpBoxesInput({
    super.key,
    required this.controller,
    required this.focusNode,
    required this.hasError,
    required this.enabled,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final text = controller.text;

    return GestureDetector(
      onTap: enabled ? (onTap ?? focusNode.requestFocus) : null,
      behavior: HitTestBehavior.opaque,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ── 6 visual boxes ──────────────────────────────────────────────
          Row(
            children: [
              for (var i = 0; i < 6; i++) ...[
                if (i > 0) const SizedBox(width: 8),
                Expanded(
                  child: _OtpBox(
                    digit:    i < text.length ? text[i] : null,
                    isActive: i == text.length && focusNode.hasFocus && enabled,
                    hasError: hasError,
                    enabled:  enabled,
                  ),
                ),
              ],
            ],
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
                  onTap:           enabled ? onTap : null,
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
    // Design OTP box: h50, radius 13, hairline border, sand fill that turns white while active.
    final borderColor = hasError
        ? AppTheme.error
        : isActive
            ? AppTheme.brown.withValues(alpha: 0.6)
            : AppTheme.border;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 150),
      height: 50,
      decoration: BoxDecoration(
        color: isActive || digit != null ? Colors.white : AppTheme.sand,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: borderColor),
      ),
      alignment: Alignment.center,
      child: digit != null
          ? Text(digit!, style: AppTheme.mono(18, weight: FontWeight.w800, color: AppTheme.ink))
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
      child: Container(width: 2, height: 20, color: AppTheme.brown),
    );
  }
}

