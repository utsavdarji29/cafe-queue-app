enum OwnerNotificationCategory { account, access, queue, security, plan }

class OwnerNotification {
  const OwnerNotification(
    this.id,
    this.title,
    this.createdAt,
    this.read, {
    this.message = 'An administrator made an update to your cafe account.',
    this.category = OwnerNotificationCategory.account,
  });

  factory OwnerNotification.fromJson(Map<String, dynamic> json) {
    final copy =
        _messages[json['type']] ??
        (
          'Account update',
          'An administrator made an update to your cafe account.',
          OwnerNotificationCategory.account,
        );
    return OwnerNotification(
      json['id'] as int,
      copy.$1,
      DateTime.parse(json['created_at'] as String),
      json['read'] as bool,
      message: copy.$2,
      category: copy.$3,
    );
  }

  final int id;
  final String title;
  final DateTime createdAt;
  final bool read;
  final String message;
  final OwnerNotificationCategory category;

  static const _messages = {
    'account_created': (
      'Welcome to Cafe Queue',
      'An administrator created your cafe account. You can review your cafe details in Profile.',
      OwnerNotificationCategory.account,
    ),
    'account_suspended': (
      'Account suspended',
      'An administrator paused access to your account and stopped your customer queue. Contact support if you have questions.',
      OwnerNotificationCategory.access,
    ),
    'account_reactivated': (
      'Account reactivated',
      'An administrator restored your app access. Your queue kept its previous open or closed setting.',
      OwnerNotificationCategory.access,
    ),
    'queue_opened': (
      'Queue setting turned on',
      'An administrator turned on your queue setting. Customers can join when your account is active and the queue is open.',
      OwnerNotificationCategory.queue,
    ),
    'queue_closed': (
      'Queue setting turned off',
      'An administrator turned off your queue setting, so customers could no longer join while it was off.',
      OwnerNotificationCategory.queue,
    ),
    'plan_changed': (
      'Cafe plan updated',
      'An administrator updated your cafe plan or its expiry date. Check Settings for your current plan details.',
      OwnerNotificationCategory.plan,
    ),
    'password_link_sent': (
      'Password link requested',
      'An administrator requested a new password link for your account. Check your account email. If this was unexpected, don’t use the link and contact support.',
      OwnerNotificationCategory.security,
    ),
    'account_archived': (
      'Cafe account archived',
      'An administrator archived your cafe account. App access remained suspended.',
      OwnerNotificationCategory.access,
    ),
    'account_restored': (
      'Cafe restored from archive',
      'An administrator restored your cafe from the archive. This did not reactivate app access.',
      OwnerNotificationCategory.access,
    ),
    'profile_updated': (
      'Cafe profile updated',
      'An administrator changed your cafe or account details. Open Profile to review the current information.',
      OwnerNotificationCategory.account,
    ),
  };
}

typedef OwnerNotificationPage = ({
  List<OwnerNotification> items,
  int? nextCursor,
});
