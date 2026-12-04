class CafeSettings {
  final int averageMinutesPerParty;
  final bool smsEnabled;
  final String notificationChannel;
  final bool queueEnabled;
  final Map<String, dynamic> support;

  const CafeSettings({
    required this.averageMinutesPerParty,
    required this.smsEnabled,
    required this.notificationChannel,
    required this.queueEnabled,
    this.support = const {},
  });

  factory CafeSettings.fromJson(Map<String, dynamic> json) => CafeSettings(
    averageMinutesPerParty: json['average_minutes_per_party'] as int? ?? 10,
    smsEnabled:             json['sms_enabled'] as bool? ?? true,
    notificationChannel:    json['notification_channel'] as String? ?? 'whatsapp',
    queueEnabled:           json['queue_enabled'] as bool? ?? true,
    support:                (json['support'] as Map?)?.cast<String, dynamic>() ?? const {},
  );
}
