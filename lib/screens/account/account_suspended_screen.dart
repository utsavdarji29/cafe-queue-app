import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../config/app_theme.dart';
import '../widgets/qe_ui.dart';

/// Full-screen block shown over every screen while the account is suspended.
///
/// The guard places it above the app's router, so it brings its own [Navigator]
/// for the "Contact Support" modal.
class AccountSuspendedScreen extends StatelessWidget {
  final String? reason;
  final Map<String, dynamic> support;
  final Future<String?> Function() onCheckAgain;
  final Future<void> Function() onSignOut;

  const AccountSuspendedScreen({
    super.key,
    this.reason,
    this.support = const {},
    required this.onCheckAgain,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    // The route is built only once, so it reads the latest values through [_SuspendedScope]
    // (support details can arrive after the screen first shows).
    return _SuspendedScope(
      screen: this,
      child: Navigator(
        onGenerateRoute: (_) => PageRouteBuilder<void>(
          pageBuilder: (_, _, _) => Builder(builder: (context) {
            final screen = _SuspendedScope.of(context);
            return _SuspendedPage(
              reason: screen.reason,
              contacts: _SupportContact.fromSupport(screen.support),
              onCheckAgain: screen.onCheckAgain,
              onSignOut: screen.onSignOut,
            );
          }),
        ),
      ),
    );
  }
}

class _SuspendedScope extends InheritedWidget {
  final AccountSuspendedScreen screen;
  const _SuspendedScope({required this.screen, required super.child});

  static AccountSuspendedScreen of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_SuspendedScope>()!.screen;

  @override
  bool updateShouldNotify(_SuspendedScope old) =>
      old.screen.reason != screen.reason || old.screen.support != screen.support;
}

class _SuspendedPage extends StatefulWidget {
  final String? reason;
  final List<_SupportContact> contacts;
  final Future<String?> Function() onCheckAgain;
  final Future<void> Function() onSignOut;

  const _SuspendedPage({
    required this.reason,
    required this.contacts,
    required this.onCheckAgain,
    required this.onSignOut,
  });

  @override
  State<_SuspendedPage> createState() => _SuspendedPageState();
}

class _SuspendedPageState extends State<_SuspendedPage> {
  bool _checking = false;
  bool _signingOut = false;
  String? _result;

  bool get _busy => _checking || _signingOut;

  Future<void> _checkAgain() async {
    setState(() {
      _checking = true;
      _result = null;
    });
    final result = await widget.onCheckAgain();
    if (mounted) {
      setState(() {
        _checking = false;
        _result = result;
      });
    }
  }

  Future<void> _signOut() async {
    setState(() => _signingOut = true);
    await widget.onSignOut();
    if (mounted) setState(() => _signingOut = false);
  }

  void _contactSupport() {
    qeShowModal<void>(context, builder: (_) => _SupportSheet(contacts: widget.contacts));
  }

  @override
  Widget build(BuildContext context) {
    final hasContacts = widget.contacts.isNotEmpty;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: AppTheme.cream,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 32),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const QueueEasyLogo(markSize: 40, fontSize: 21),
                    const SizedBox(height: 20),
                    TweenAnimationBuilder<double>(
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 350),
                      curve: const Cubic(0.16, 1, 0.3, 1),
                      builder: (_, t, child) => Opacity(
                        opacity: t.clamp(0.0, 1.0),
                        child: Transform.translate(offset: Offset(0, 12 * (1 - t)), child: child),
                      ),
                      child: _card(hasContacts),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _card(bool hasContacts) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(AppTheme.cardRadius),
        border: Border.all(color: AppTheme.border),
        boxShadow: const [BoxShadow(offset: Offset(0, 12), blurRadius: 32, spreadRadius: -12, color: Color(0x1A0F172A))],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Center(
            child: QeIconTile(
              icon: LucideIcons.triangleAlert,
              size: 60,
              iconSize: 28,
              radius: 16,
              bg: AppTheme.amberBg,
              fg: AppTheme.amberNumber,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'Account Temporarily Suspended',
            textAlign: TextAlign.center,
            style: AppTheme.serif(22, color: AppTheme.ink, height: 1.375),
          ),
          const SizedBox(height: 8),
          Text(
            'Your cafe account has been temporarily suspended. Please contact our support team for assistance.',
            textAlign: TextAlign.center,
            style: AppTheme.sans(13, color: AppTheme.body).copyWith(height: 1.625),
          ),
          if (widget.reason != null || hasContacts) ...[
            const SizedBox(height: 20),
            _InfoBox(reason: widget.reason, contacts: widget.contacts),
          ],
          const SizedBox(height: 20),
          if (hasContacts) ...[
            QeButton(
              label: 'Contact Support',
              icon: LucideIcons.headset,
              fullWidth: true,
              onPressed: _busy ? null : _contactSupport,
            ),
            const SizedBox(height: 10),
          ],
          QeButton(
            label: 'Check Again',
            icon: LucideIcons.rotateCcw,
            variant: hasContacts ? QeVariant.secondary : QeVariant.primary,
            loading: _checking,
            fullWidth: true,
            onPressed: _busy ? null : _checkAgain,
          ),
          const SizedBox(height: 10),
          QeButton(
            label: 'Sign Out',
            icon: LucideIcons.logOut,
            variant: QeVariant.tertiary,
            loading: _signingOut,
            fullWidth: true,
            onPressed: _busy ? null : _signOut,
          ),
          if (_result != null) ...[
            const SizedBox(height: 12),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              const Icon(LucideIcons.triangleAlert, size: 14, color: AppTheme.red),
              const SizedBox(width: 6),
              Flexible(
                child: Text(_result!, style: AppTheme.sans(12.5, weight: FontWeight.w500, color: AppTheme.red)),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

/// Cream inner box: suspension reason (when given) and the support contacts.
class _InfoBox extends StatelessWidget {
  final String? reason;
  final List<_SupportContact> contacts;
  const _InfoBox({required this.reason, required this.contacts});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cream,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (reason != null) ...[
            Text('SUSPENSION REASON',
                style: AppTheme.sans(11, weight: FontWeight.w700, color: AppTheme.muted, letterSpacing: 0.55)),
            const SizedBox(height: 4),
            Text(reason!, style: AppTheme.sans(13, weight: FontWeight.w600, color: AppTheme.ink)),
          ],
          if (reason != null && contacts.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Divider(height: 1, color: AppTheme.border),
            const SizedBox(height: 10),
          ],
          for (var i = 0; i < contacts.length; i++) ...[
            if (i > 0) const SizedBox(height: 6),
            Row(children: [
              Icon(contacts[i].icon, size: 16, color: AppTheme.brown),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  contacts[i].value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTheme.mono(12.5, weight: FontWeight.w600, color: AppTheme.body),
                ),
              ),
            ]),
          ],
        ],
      ),
    );
  }
}

/// "Contact Support" modal: one row per support contact; tapping opens the phone,
/// WhatsApp or mail app. Support hours are shown as plain text.
class _SupportSheet extends StatefulWidget {
  final List<_SupportContact> contacts;
  const _SupportSheet({required this.contacts});

  @override
  State<_SupportSheet> createState() => _SupportSheetState();
}

class _SupportSheetState extends State<_SupportSheet> {
  String? _error;

  Future<void> _open(_SupportContact contact) async {
    final uri = contact.uri;
    if (uri == null) return;
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication).catchError((_) => false);
    if (!opened && mounted) setState(() => _error = 'Could not open an app for this contact on this device.');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const QeModalHeader(title: 'Contact Support'),
        Text('Reach our support team any of these ways.', style: AppTheme.sans(12.5, color: AppTheme.body)),
        const SizedBox(height: 14),
        for (final contact in widget.contacts) ...[
          QePressable(
            scale: 0.98,
            onTap: contact.uri == null ? null : () => _open(contact),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cream,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppTheme.border),
              ),
              child: Row(children: [
                QeIconTile(icon: contact.icon, size: 36, iconSize: 18, bg: AppTheme.accentSoft),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(contact.label, style: AppTheme.sans(11.5, weight: FontWeight.w600, color: AppTheme.muted)),
                    const SizedBox(height: 2),
                    Text(contact.value, style: AppTheme.mono(13.5, weight: FontWeight.w700, color: AppTheme.ink)),
                  ]),
                ),
                if (contact.uri != null) const Icon(LucideIcons.externalLink, size: 16, color: AppTheme.muted),
              ]),
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (_error != null)
          Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(_error!, style: AppTheme.sans(12, weight: FontWeight.w500, color: AppTheme.red)),
          ),
      ],
    );
  }
}

/// One support entry from the backend's `support` map (phone, whatsapp, email, hours).
class _SupportContact {
  final String label;
  final String value;
  final IconData icon;
  final Uri? uri;
  const _SupportContact(this.label, this.value, this.icon, this.uri);

  static List<_SupportContact> fromSupport(Map<String, dynamic> support) {
    String? text(String key) {
      final v = support[key];
      return v is String && v.trim().isNotEmpty ? v.trim() : null;
    }

    final phone = text('phone');
    final whatsapp = text('whatsapp');
    final email = text('email');
    final hours = text('hours');
    return [
      if (phone != null)
        _SupportContact('Call', phone, LucideIcons.phone, Uri(scheme: 'tel', path: phone.replaceAll(RegExp(r'[^0-9+]'), ''))),
      if (whatsapp != null) _SupportContact('WhatsApp', whatsapp, LucideIcons.messageCircle, _whatsAppUri(whatsapp)),
      if (email != null) _SupportContact('Email', email, LucideIcons.mail, Uri(scheme: 'mailto', path: email)),
      if (hours != null) _SupportContact('Support hours', hours, LucideIcons.clock, null),
    ];
  }

  /// wa.me needs the number with country code and no symbols; bare 10-digit numbers are Indian.
  static Uri _whatsAppUri(String number) {
    var digits = number.replaceAll(RegExp(r'\D'), '');
    if (digits.length == 10) digits = '91$digits';
    return Uri.parse('https://wa.me/$digits');
  }
}
