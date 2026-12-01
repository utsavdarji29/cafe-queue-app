import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../config/app_theme.dart';
import '../../models/cafe_settings.dart';
import '../../providers/queue_provider.dart';
import '../../providers/providers.dart';
import '../widgets/shared.dart';
import 'widgets/settings_skeleton.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsAsync = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: settingsAsync.when(
        loading: () => const SettingsSkeleton(),
        error:   (e, _) => Center(child: Text('Error: $e')),
        data:    (settings) => _SettingsForm(settings: settings),
      ),
    );
  }
}

class _SettingsForm extends ConsumerStatefulWidget {
  final CafeSettings settings;
  const _SettingsForm({required this.settings});

  @override
  ConsumerState<_SettingsForm> createState() => _SettingsFormState();
}

class _SettingsFormState extends ConsumerState<_SettingsForm> {
  late int    _avgMinutes;
  late bool   _smsEnabled;
  late String _notificationChannel;
  late bool   _queueEnabled;
  bool        _saving = false;

  @override
  void initState() {
    super.initState();
    _avgMinutes          = widget.settings.averageMinutesPerParty;
    _smsEnabled          = widget.settings.smsEnabled;
    _notificationChannel = widget.settings.notificationChannel;
    _queueEnabled        = widget.settings.queueEnabled;
  }

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      await ref.read(apiServiceProvider).updateSettings({
        'average_minutes_per_party': _avgMinutes,
        'sms_enabled':               _smsEnabled,
        'notification_channel':      _notificationChannel,
        'queue_enabled':             _queueEnabled,
      });
      ref.invalidate(settingsProvider);
      ref.invalidate(qrCodeProvider);
      if (!mounted) return;
      AppSnackBar.success(context, 'Settings saved successfully');
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.error(context, 'Failed to save settings. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _section('Queue'),
        Card(
          child: Column(children: [
            SwitchListTile(
              title: const Text('Queue enabled', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('When off, customers cannot join via QR code'),
              value: _queueEnabled,
              onChanged: (v) => setState(() => _queueEnabled = v),
              activeThumbColor: AppTheme.brown,
            ),
            const Divider(height: 1),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text('Avg. minutes per party', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                    SizedBox(height: 2),
                    Text('Used to calculate estimated wait times', style: TextStyle(color: Colors.grey, fontSize: 13)),
                  ])),
                  Text('$_avgMinutes min', style: AppTheme.mono(16, weight: FontWeight.w700, color: AppTheme.brown)),
                ]),
                const SizedBox(height: 8),
                Slider(
                  value: _avgMinutes.toDouble(),
                  min: 1,
                  max: 60,
                  divisions: 59,
                  activeColor: AppTheme.brown,
                  inactiveColor: AppTheme.brownLite,
                  onChanged: (v) => setState(() => _avgMinutes = v.round()),
                ),
                Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: const [
                  Text('1 min', style: TextStyle(color: Colors.grey, fontSize: 11)),
                  Text('60 min', style: TextStyle(color: Colors.grey, fontSize: 11)),
                ]),
              ]),
            ),
          ]),
        ),
        const SizedBox(height: 16),
        _section('Notifications'),
        Card(
          child: Column(children: [
            SwitchListTile(
              title: const Text('Notifications', style: TextStyle(fontWeight: FontWeight.w600)),
              subtitle: const Text('Notify customers automatically on status changes'),
              value: _smsEnabled,
              onChanged: (v) => setState(() => _smsEnabled = v),
              activeThumbColor: AppTheme.brown,
            ),
            if (_smsEnabled) ...[
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Send via', style: TextStyle(fontWeight: FontWeight.w600, fontSize: 15)),
                  const SizedBox(height: 2),
                  const Text('Choose how customers receive their notifications', style: TextStyle(color: Colors.grey, fontSize: 13)),
                  const SizedBox(height: 12),
                  _channelOption('sms', Icons.sms_outlined, 'SMS', 'Text message'),
                  _channelOption('whatsapp', Icons.chat_outlined, 'WhatsApp', 'Message via WhatsApp'),
                  _channelOption('both', Icons.forward_to_inbox_outlined, 'Both', 'Send via SMS and WhatsApp'),
                ]),
              ),
            ],
          ]),
        ),
        const SizedBox(height: 28),
        if (widget.settings.support.isNotEmpty) ...[
          _section('Help & Support'),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Text('Need help?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                const SizedBox(height: 8),
                if (widget.settings.support['phone'] case final String value) _supportRow(context, Icons.phone_outlined, 'Phone', value),
                if (widget.settings.support['whatsapp'] case final String value) _supportRow(context, Icons.chat_outlined, 'WhatsApp', value),
                if (widget.settings.support['email'] case final String value) _supportRow(context, Icons.email_outlined, 'Email', value),
                if (widget.settings.support['hours'] case final String value) _supportRow(context, Icons.schedule_outlined, 'Hours', value, copy: false),
              ]),
            ),
          ),
          const SizedBox(height: 12),
        ],
        ElevatedButton.icon(
          onPressed: _saving ? null : _save,
          icon: _saving
              ? const SizedBox(
                  width: 18, height: 18,
                  child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                )
              : const Icon(Icons.save_outlined, size: 18),
          label: const Text('Save Settings'),
        ),
      ],
    );
  }

  Widget _supportRow(BuildContext context, IconData icon, String label, String value, {bool copy = true}) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      dense: true,
      leading: Icon(icon, color: AppTheme.brown),
      title: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      subtitle: Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: copy ? IconButton(
        tooltip: 'Copy',
        icon: const Icon(Icons.copy_outlined, size: 18),
        onPressed: () {
          Clipboard.setData(ClipboardData(text: value));
          AppSnackBar.success(context, '$label copied');
        },
      ) : null,
    );
  }

  Widget _channelOption(String value, IconData icon, String title, String subtitle) {
    final selected = _notificationChannel == value;
    return InkWell(
      onTap: () => setState(() => _notificationChannel = value),
      borderRadius: BorderRadius.circular(10),
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? AppTheme.brownLite : Colors.transparent,
          border: Border.all(color: selected ? AppTheme.brown : Colors.grey.shade300),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(children: [
          Icon(icon, size: 20, color: selected ? AppTheme.brown : Colors.grey),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(title, style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14, color: selected ? AppTheme.brownDark : Colors.black87)),
            Text(subtitle, style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ])),
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 20,
            color: selected ? AppTheme.brown : Colors.grey,
          ),
        ]),
      ),
    );
  }

  Widget _section(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 8, left: 4),
    child: Text(
      title.toUpperCase(),
      style: AppTheme.serif(11, weight: FontWeight.w700, color: AppTheme.brown, letterSpacing: 1.2),
    ),
  );
}
