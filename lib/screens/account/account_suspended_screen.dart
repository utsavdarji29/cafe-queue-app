import 'package:flutter/material.dart';
import '../../config/app_theme.dart';

/// Full-screen block shown over every screen while the account is suspended.
class AccountSuspendedScreen extends StatefulWidget {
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
  State<AccountSuspendedScreen> createState() => _AccountSuspendedScreenState();
}

class _AccountSuspendedScreenState extends State<AccountSuspendedScreen> {
  bool _busy = false;
  String? _result;

  Future<void> _checkAgain() async {
    setState(() {
      _busy = true;
      _result = null;
    });
    final result = await widget.onCheckAgain();
    if (mounted)
      setState(() {
        _busy = false;
        _result = result;
      });
  }

  Future<void> _signOut() async {
    setState(() => _busy = true);
    await widget.onSignOut();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: Column(
              children: [
                const Icon(
                  Icons.block_rounded,
                  size: 72,
                  color: AppTheme.error,
                ),
                const SizedBox(height: 20),
                Text(
                  'Account Suspended',
                  style: AppTheme.serif(26),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  'Your account has been suspended by the admin. Please contact the admin.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, height: 1.5),
                ),
                const SizedBox(height: 8),
                if (widget.reason case final reason?) ...[
                  Card(
                    color: AppTheme.creamShade,
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Reason for suspension',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                          const SizedBox(height: 6),
                          Text(reason),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                ],
                const Text(
                  'Your queue is stopped and cannot accept customers.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 14, height: 1.5),
                ),
                const SizedBox(height: 28),
                if (widget.support.isNotEmpty) ...[
                  _supportCard(),
                  const SizedBox(height: 20),
                ],
                ElevatedButton(
                  onPressed: _busy ? null : _checkAgain,
                  child: Text(_busy ? 'Please wait...' : 'Check Again'),
                ),
                const SizedBox(height: 12),
                OutlinedButton(
                  onPressed: _busy ? null : _signOut,
                  child: const Text('Sign Out'),
                ),
                if (_result != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _result!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: AppTheme.error),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _supportCard() {
    final entries = <MapEntry<String, String>>[
      if (widget.support['phone'] is String) MapEntry('Phone', widget.support['phone'] as String),
      if (widget.support['whatsapp'] is String) MapEntry('WhatsApp', widget.support['whatsapp'] as String),
      if (widget.support['email'] is String) MapEntry('Email', widget.support['email'] as String),
      if (widget.support['hours'] is String) MapEntry('Hours', widget.support['hours'] as String),
    ];
    if (entries.isEmpty) return const SizedBox.shrink();
    return Card(
      color: AppTheme.creamShade,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Need help?', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          ...entries.map((entry) => Padding(
            padding: const EdgeInsets.symmetric(vertical: 3),
            child: Row(children: [
              SizedBox(width: 72, child: Text(entry.key, style: const TextStyle(color: Colors.grey, fontSize: 12))),
              Expanded(child: SelectableText(entry.value, style: const TextStyle(fontWeight: FontWeight.w600))),
            ]),
          )),
        ]),
      ),
    );
  }
}
