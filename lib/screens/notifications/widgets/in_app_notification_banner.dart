import 'dart:async';

import 'package:flutter/material.dart';

import '../../../config/app_theme.dart';

/// Heads-up banner that slides down from the top while the app is open.
/// Only one banner is visible at a time; a new one replaces the old one.
class InAppNotificationBanner {
  InAppNotificationBanner._();

  static OverlayEntry? _current;

  /// Shows the banner on [overlay]; [onOpen] runs when the banner is tapped.
  static void show({
    required OverlayState overlay,
    required String title,
    String? body,
    required VoidCallback onOpen,
    Duration visibleFor = const Duration(seconds: 5),
  }) {
    dismiss();
    late final OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _BannerCard(
        title: title,
        body: body,
        visibleFor: visibleFor,
        onOpen: () {
          _removeEntry(entry);
          onOpen();
        },
        onClosed: () => _removeEntry(entry),
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  /// Removes the visible banner, if any.
  static void dismiss() {
    final entry = _current;
    if (entry != null) _removeEntry(entry);
  }

  /// Removes [entry] from the overlay once.
  static void _removeEntry(OverlayEntry entry) {
    if (_current == entry) _current = null;
    if (entry.mounted) entry.remove();
  }
}

class _BannerCard extends StatefulWidget {
  const _BannerCard({
    required this.title,
    required this.body,
    required this.visibleFor,
    required this.onOpen,
    required this.onClosed,
  });

  final String title;
  final String? body;
  final Duration visibleFor;
  final VoidCallback onOpen;
  final VoidCallback onClosed;

  @override
  State<_BannerCard> createState() => _BannerCardState();
}

class _BannerCardState extends State<_BannerCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _slide = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 380),
    reverseDuration: const Duration(milliseconds: 240),
  );
  Timer? _autoHide;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _slide.forward();
    _autoHide = Timer(widget.visibleFor, _close);
  }

  /// Slides the banner up, then removes it.
  Future<void> _close() async {
    if (_closing) return;
    _closing = true;
    _autoHide?.cancel();
    await _slide.reverse();
    widget.onClosed();
  }

  @override
  void dispose() {
    _autoHide?.cancel();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final position = Tween<Offset>(
      begin: const Offset(0, -1.4),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slide, curve: Curves.easeOutBack));
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: SafeArea(
        bottom: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
          child: SlideTransition(
            position: position,
            child: Dismissible(
              key: const ValueKey('in-app-notification-banner'),
              direction: DismissDirection.up,
              onDismissed: (_) {
                _closing = true;
                _autoHide?.cancel();
                widget.onClosed();
              },
              child: _buildCard(),
            ),
          ),
        ),
      ),
    );
  }

  /// Builds the dark cafe-brown card with app label, title and body.
  Widget _buildCard() => Material(
    color: Colors.transparent,
    child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        if (_closing) return;
        _closing = true;
        _autoHide?.cancel();
        widget.onOpen();
      },
      child: Ink(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF3A2416), Color(0xFF5A3D2A)],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.28),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: AppTheme.amber,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(
                Icons.local_cafe_rounded,
                color: Color(0xFF3A2416),
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      Text(
                        'CAFE QUEUE',
                        style: AppTheme.sans(
                          10.5,
                          weight: FontWeight.w700,
                          color: AppTheme.amber,
                          letterSpacing: 1.2,
                        ),
                      ),
                      Text(
                        '  ·  now',
                        style: AppTheme.sans(
                          10.5,
                          color: Colors.white.withValues(alpha: 0.5),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTheme.sans(
                      15,
                      weight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                  if (widget.body case final String body) ...[
                    const SizedBox(height: 2),
                    Text(
                      body,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: AppTheme.sans(
                        13,
                        color: AppTheme.creamShade.withValues(alpha: 0.85),
                      ).copyWith(height: 1.35),
                    ),
                  ],
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(left: 6, top: 10),
              child: Icon(
                Icons.chevron_right_rounded,
                color: Colors.white.withValues(alpha: 0.55),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
