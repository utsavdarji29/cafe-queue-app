import 'dart:async';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../../config/app_theme.dart';
import '../../providers/queue_provider.dart';
import '../widgets/shared.dart';
import 'widgets/qr_code_skeleton.dart';

class QrCodeScreen extends ConsumerStatefulWidget {
  const QrCodeScreen({super.key});

  @override
  ConsumerState<QrCodeScreen> createState() => _QrCodeScreenState();
}

class _QrCodeScreenState extends ConsumerState<QrCodeScreen> {
  final _cardKey = GlobalKey();
  String? _activeAction; // 'download' | 'share' | null

  // Feedback shown right at the buttons (not a toast at the top, which was easy to miss).
  static const Duration _feedbackDuration = Duration(milliseconds: 2500);
  String? _doneAction;       // 'download' | 'copy' — that button shows ✓ Saved / ✓ Copied
  String? _feedbackMessage;  // one line under the buttons
  bool _feedbackIsError = false;
  Timer? _feedbackTimer;

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    super.dispose();
  }

  /// Shows [message] under the buttons for a moment; on success [doneAction] also turns that button green.
  void _showFeedback(String message, {String? doneAction, bool isError = false}) {
    _feedbackTimer?.cancel();
    setState(() {
      _doneAction = doneAction;
      _feedbackMessage = message;
      _feedbackIsError = isError;
    });
    _feedbackTimer = Timer(_feedbackDuration, () {
      if (mounted) setState(() { _doneAction = null; _feedbackMessage = null; });
    });
  }

  // ── Capture ───────────────────────────────────────────────────────────────

  Future<Uint8List?> _captureCard() async {
    final boundary =
        _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
    if (boundary == null) return null;
    final image = await boundary.toImage(pixelRatio: 3.0);
    final data = await image.toByteData(format: ui.ImageByteFormat.png);
    return data?.buffer.asUint8List();
  }

  // ── Actions ───────────────────────────────────────────────────────────────

  Future<void> _download(String cafeName) async {
    if (_activeAction != null) return;
    setState(() => _activeAction = 'download');
    try {
      final bytes = await _captureCard();
      if (bytes == null) throw Exception('Could not capture card');
      final fileName = '${cafeName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}_qr';
      await Gal.putImageBytes(bytes, name: fileName);
      if (mounted) _showFeedback('QR code saved to your gallery', doneAction: 'download');
    } catch (e) {
      if (mounted) _showFeedback('Could not save the QR code. Check storage permission and try again.', isError: true);
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }
  }

  Future<void> _share(String cafeName) async {
    if (_activeAction != null) return;
    setState(() => _activeAction = 'share');
    try {
      final bytes = await _captureCard();
      if (bytes == null) throw Exception('Could not capture card');
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/${cafeName.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '_')}_qr.png';
      await File(path).writeAsBytes(bytes);
      await Share.shareXFiles(
        [XFile(path, mimeType: 'image/png')],
        text: 'Scan to join the queue at $cafeName',
      );
    } catch (e) {
      if (mounted) _showFeedback('Could not open sharing. Try again.', isError: true);
    } finally {
      if (mounted) setState(() => _activeAction = null);
    }
  }

  Future<void> _copyLink(String qrUrl) async {
    await Clipboard.setData(ClipboardData(text: qrUrl));
    if (mounted) _showFeedback('Join link copied. Paste it anywhere to share.', doneAction: 'copy');
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final qrAsync      = ref.watch(qrCodeProvider);
    final profileAsync = ref.watch(profileProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('QR Code')),
      body: qrAsync.when(
        loading: () => const QrCodeSkeleton(),
        error: (e, _) => Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Icon(Icons.wifi_off_rounded, size: 48, color: Colors.grey),
            const SizedBox(height: 12),
            const Text('Could not load QR code',
                style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            TextButton(
              onPressed: () => ref.refresh(qrCodeProvider),
              child: const Text('Retry'),
            ),
          ]),
        ),
        data: (data) {
          final profile  = profileAsync.valueOrNull;
          final cafeName = profile?.name ?? 'Cafe';
          final logoUrl  = profile?.logoUrl;
          return _body(data, cafeName, logoUrl);
        },
      ),
      bottomNavigationBar: BottomNav(currentIndex: 2),
    );
  }

  Widget _body(Map<String, dynamic> data, String cafeName, String? logoUrl) {
    final qrUrl        = data['qr_url'] as String;
    final queueEnabled =
        data['queue_enabled'] == true || data['queue_enabled'] == 1;

    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        const Text(
          'Customer Scan Code',
          style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w800,
              color: AppTheme.brownDark),
        ),
        const SizedBox(height: 6),
        const Text(
          'Display this at your counter — customers scan to join without staff help.',
          style: TextStyle(color: Colors.grey, fontSize: 13, height: 1.5),
        ),
        const SizedBox(height: 28),

        // ── Branded card (also the capture target) ──────────────────────────
        Center(
          child: RepaintBoundary(
            key: _cardKey,
            child: _BrandedQrCard(
              cafeName: cafeName,
              logoUrl: logoUrl,
              qrUrl: qrUrl,
              queueEnabled: queueEnabled,
            ),
          ),
        ),

        const SizedBox(height: 28),

        // ── Action buttons ──────────────────────────────────────────────────
        Row(children: [
          Expanded(
            child: _ActionBtn(
              icon: Icons.download_rounded,
              label: 'Download',
              doneLabel: 'Saved',
              done: _doneAction == 'download',
              loading: _activeAction == 'download',
              onTap: queueEnabled && _activeAction == null ? () => _download(cafeName) : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionBtn(
              icon: Icons.share_rounded,
              label: 'Share',
              loading: _activeAction == 'share',
              onTap: queueEnabled && _activeAction == null ? () => _share(cafeName) : null,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _ActionBtn(
              icon: Icons.copy_rounded,
              label: 'Copy Link',
              doneLabel: 'Copied',
              done: _doneAction == 'copy',
              onTap: queueEnabled && _activeAction == null ? () => _copyLink(qrUrl) : null,
            ),
          ),
        ]),

        // ── What just happened, right under the buttons ─────────────────────
        // Space is kept so the screen does not jump when the message appears.
        const SizedBox(height: 12),
        SizedBox(
          height: 40,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _feedbackMessage == null
                ? const SizedBox.shrink()
                : _ActionFeedback(
                    key: ValueKey('$_feedbackMessage$_feedbackIsError'),
                    message: _feedbackMessage!,
                    isError: _feedbackIsError,
                  ),
          ),
        ),

        // ── Queue disabled notice ───────────────────────────────────────────
        if (!queueEnabled) ...[
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF0DF),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF2BE7C)),
            ),
            child: const Row(children: [
              Icon(Icons.info_outline, color: Color(0xFF8A5016), size: 18),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Enable the queue in Settings to activate the QR code.',
                  style: TextStyle(color: Color(0xFF8A5016), fontSize: 13),
                ),
              ),
            ]),
          ),
        ],
      ],
    );
  }
}

// ── Branded QR card ────────────────────────────────────────────────────────────

class _BrandedQrCard extends StatelessWidget {
  final String  cafeName;
  final String? logoUrl;
  final String  qrUrl;
  final bool    queueEnabled;

  const _BrandedQrCard({
    required this.cafeName,
    required this.logoUrl,
    required this.qrUrl,
    required this.queueEnabled,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 280,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: const Color(0xFFEAD9C4)),
        boxShadow: [
          BoxShadow(
            color: AppTheme.brownDark.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // ── Top: cafe name ─────────────────────────────────────────────
          Container(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _CafeLogo(logoUrl: logoUrl, name: cafeName),
                const SizedBox(width: 10),
                Flexible(
                  child: Text(
                    cafeName,
                    style: AppTheme.serif(
                      18,
                      color: AppTheme.brownDark,
                      weight: FontWeight.w700,
                    ),
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),

          // Subtle divider between header and QR
          Container(
            height: 1,
            color: const Color(0xFFF4E7D8),
          ),

          // ── Middle: QR code ────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.all(20),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.creamShade,
                borderRadius: BorderRadius.circular(16),
              ),
              child: queueEnabled
                  ? QrImageView(
                      data: qrUrl,
                      version: QrVersions.auto,
                      size: 200,
                      eyeStyle: const QrEyeStyle(
                        eyeShape: QrEyeShape.square,
                        color: AppTheme.brownDark,
                      ),
                      dataModuleStyle: const QrDataModuleStyle(
                        dataModuleShape: QrDataModuleShape.square,
                        color: AppTheme.brown,
                      ),
                    )
                  : SizedBox(
                      width: 200,
                      height: 200,
                      child: Center(
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.qr_code_outlined,
                              size: 64, color: Colors.grey),
                          const SizedBox(height: 8),
                          Text(
                            'Queue disabled',
                            style: TextStyle(
                                color: Colors.grey.shade500, fontSize: 13),
                          ),
                        ]),
                      ),
                    ),
            ),
          ),

          // ── Bottom: tagline ────────────────────────────────────────────
          Container(
            height: 1,
            color: const Color(0xFFF4E7D8),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.qr_code_scanner_rounded,
                    size: 14, color: AppTheme.brown),
                const SizedBox(width: 6),
                Text(
                  'Scan QR code to join the queue',
                  style: AppTheme.sans(
                    12,
                    color: AppTheme.brownDark.withValues(alpha: 0.65),
                    weight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ── Cafe logo (circular) ───────────────────────────────────────────────────────

class _CafeLogo extends StatelessWidget {
  final String? logoUrl;
  final String  name;

  const _CafeLogo({required this.logoUrl, required this.name});

  @override
  Widget build(BuildContext context) {
    const size = 36.0;
    if (logoUrl != null) {
      return ClipOval(
        child: Image.network(
          logoUrl!,
          width: size,
          height: size,
          fit: BoxFit.cover,
          errorBuilder: (context, err, st) => _initials(size),
        ),
      );
    }
    return _initials(size);
  }

  Widget _initials(double size) => Container(
        width: size,
        height: size,
        decoration: const BoxDecoration(
          color: AppTheme.brown,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text(
          name.isNotEmpty ? name[0].toUpperCase() : 'C',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.w800,
          ),
        ),
      );
}

// ── Action button ──────────────────────────────────────────────────────────────

class _ActionBtn extends StatelessWidget {
  final IconData    icon;
  final String      label;
  final VoidCallback? onTap;
  final bool        loading;
  /// True for a moment after the action worked: the button turns green and shows [doneLabel].
  final bool        done;
  final String?     doneLabel;

  const _ActionBtn({
    required this.icon,
    required this.label,
    this.onTap,
    this.loading = false,
    this.done = false,
    this.doneLabel,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null && !loading;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: enabled ? onTap : null,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: done ? AppTheme.success.withValues(alpha: 0.08) : Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: done
                  ? AppTheme.success
                  : enabled
                      ? const Color(0xFFEAD9C4)
                      : const Color(0xFFF4E7D8),
            ),
            boxShadow: enabled
                ? [
                    BoxShadow(
                      color: AppTheme.brownDark.withValues(alpha: 0.04),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    )
                  ]
                : null,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.brown,
                      ),
                    )
                  : Icon(
                      done ? Icons.check_circle_rounded : icon,
                      size: 22,
                      color: done
                          ? AppTheme.success
                          : enabled ? AppTheme.brown : Colors.grey.shade300,
                    ),
              const SizedBox(height: 6),
              Text(
                done ? (doneLabel ?? label) : label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: done ? FontWeight.w800 : FontWeight.w600,
                  color: done
                      ? AppTheme.success
                      : enabled ? AppTheme.brownDark : Colors.grey.shade300,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// One line under the action buttons saying what just happened (green) or what went wrong (red).
class _ActionFeedback extends StatelessWidget {
  final String message;
  final bool isError;

  const _ActionFeedback({super.key, required this.message, required this.isError});

  @override
  Widget build(BuildContext context) {
    final color = isError ? AppTheme.error : AppTheme.success;

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(children: [
          Icon(isError ? Icons.error_rounded : Icons.check_circle_rounded, size: 18, color: color),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: color),
            ),
          ),
        ]),
      ),
    );
  }
}
