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

  /// Saves run one after another, so quick taps reach the server in the order they were made.
  Future<void> _saveQueue = Future.value();

  @override
  void initState() {
    super.initState();
    _avgMinutes          = widget.settings.averageMinutesPerParty;
    _smsEnabled          = widget.settings.smsEnabled;
    _notificationChannel = widget.settings.notificationChannel;
    _queueEnabled        = widget.settings.queueEnabled;
  }

  /// Saves one changed setting at once (no Save button). The screen already shows the new value;
  /// if the server refuses it, [revert] puts the old value back and an error is shown.
  ///
  /// The server answers with the saved settings, and the screen is checked against that answer, so
  /// what is shown is always what was stored. A save keeps going if the screen is closed meanwhile.
  void _saveChange(String field, Object value, String savedMessage, VoidCallback revert) {
    final api = ref.read(apiServiceProvider);
    final container = ProviderScope.containerOf(context, listen: false);
    _saveQueue = _saveQueue.then((_) async {
      try {
        final saved = await api.updateSettings({field: value});
        // Reopening Settings and the QR screen (can customers join?) read the stored values.
        container.invalidate(settingsProvider);
        if (field == 'queue_enabled') container.invalidate(qrCodeProvider);
        if (!mounted) return;
        if (_storedValue(saved, field) != value) {
          setState(() => _applyStored(saved, field));
          AppSnackBar.error(context, 'This setting was not saved. Please try again.');
          return;
        }
        AppSnackBar.success(context, savedMessage);
      } catch (_) {
        if (!mounted) return;
        setState(revert);
        AppSnackBar.error(context, 'Could not save. Please try again.');
      }
    });
  }

  static Object _storedValue(CafeSettings saved, String field) => switch (field) {
        'queue_enabled'             => saved.queueEnabled,
        'average_minutes_per_party' => saved.averageMinutesPerParty,
        'sms_enabled'               => saved.smsEnabled,
        _                           => saved.notificationChannel,
      };

  void _applyStored(CafeSettings saved, String field) {
    switch (field) {
      case 'queue_enabled':
        _queueEnabled = saved.queueEnabled;
      case 'average_minutes_per_party':
        _avgMinutes = saved.averageMinutesPerParty;
      case 'sms_enabled':
        _smsEnabled = saved.smsEnabled;
      default:
        _notificationChannel = saved.notificationChannel;
    }
  }

  void _setQueueEnabled(bool value) {
    final old = _queueEnabled;
    setState(() => _queueEnabled = value);
    _saveChange('queue_enabled', value, value ? 'Queue turned on' : 'Queue turned off', () => _queueEnabled = old);
  }

  /// Called when the slider is released, so one drag is one save.
  void _saveAvgMinutes(int value, int old) {
    if (value == old) return;
    _saveChange('average_minutes_per_party', value, 'Avg. time set to $value min', () => _avgMinutes = old);
  }

  void _setSmsEnabled(bool value) {
    final old = _smsEnabled;
    setState(() => _smsEnabled = value);
    _saveChange('sms_enabled', value, value ? 'Notifications turned on' : 'Notifications turned off', () => _smsEnabled = old);
  }

  /// Channels a café can pick now. SMS waits for DLT approval; add 'sms' and 'both' back when it is approved.
  static const Set<String> _availableChannels = {'whatsapp'};

  void _setChannel(String value, String label) {
    final old = _notificationChannel;
    if (value == old) return;
    setState(() => _notificationChannel = value);
    _saveChange('notification_channel', value, 'Notifications will be sent via $label', () => _notificationChannel = old);
  }

  /// The value before a slider drag, to put back if saving fails.
  int _avgMinutesAtDragStart = 0;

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
              onChanged: _setQueueEnabled,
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
                  onChangeStart: (_) => _avgMinutesAtDragStart = _avgMinutes,
                  onChanged: (v) => setState(() => _avgMinutes = v.round()),
                  onChangeEnd: (v) => _saveAvgMinutes(v.round(), _avgMinutesAtDragStart),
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
              onChanged: _setSmsEnabled,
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

  /// One channel row; a channel that is not available yet is greyed out, cannot be tapped and says "Coming soon".
  Widget _channelOption(String value, IconData icon, String title, String subtitle) {
    final available = _availableChannels.contains(value);
    final selected = _notificationChannel == value;
    return InkWell(
      onTap: available ? () => _setChannel(value, title) : null,
      borderRadius: BorderRadius.circular(10),
      child: Opacity(
        opacity: available ? 1 : 0.5,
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
            Text(available ? subtitle : 'Coming soon', style: const TextStyle(color: Colors.grey, fontSize: 12)),
          ])),
          Icon(
            selected ? Icons.radio_button_checked : Icons.radio_button_off,
            size: 20,
            color: selected ? AppTheme.brown : Colors.grey,
          ),
        ]),
        ),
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
