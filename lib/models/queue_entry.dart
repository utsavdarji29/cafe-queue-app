class QueueEntry {
  final int id;
  final int queueNumber;
  final String? customerName;
  final String displayName;
  final String phone;
  final int partySize;
  final String status;
  final String statusLabel;
  final String source;
  final int position;
  final int peopleAhead;
  final int? estimatedWaitMinutes;
  final String trackingToken;
  final DateTime? calledAt;
  final DateTime? seatedAt;
  final DateTime? cancelledAt;
  final DateTime? noShowAt;
  final DateTime createdAt;

  const QueueEntry({
    required this.id,
    required this.queueNumber,
    this.customerName,
    required this.displayName,
    required this.phone,
    required this.partySize,
    required this.status,
    required this.statusLabel,
    required this.source,
    required this.position,
    required this.peopleAhead,
    this.estimatedWaitMinutes,
    required this.trackingToken,
    this.calledAt,
    this.seatedAt,
    this.cancelledAt,
    this.noShowAt,
    required this.createdAt,
  });

  factory QueueEntry.fromJson(Map<String, dynamic> json) => QueueEntry(
    id:                    json['id'] as int,
    queueNumber:           json['queue_number'] as int,
    customerName:          json['customer_name'] as String?,
    displayName:           json['display_name'] as String? ?? json['phone'] as String? ?? '',
    phone:                 json['phone'] as String? ?? '',
    partySize:             json['party_size'] as int? ?? 1,
    status:                json['status'] as String? ?? '',
    statusLabel:           json['status_label'] as String? ?? json['status'] as String? ?? '',
    source:                json['source'] as String? ?? '',
    position:              json['position'] as int? ?? 0,
    peopleAhead:           json['people_ahead'] as int? ?? 0,
    estimatedWaitMinutes:  json['estimated_wait_minutes'] as int?,
    trackingToken:         json['tracking_token'] as String? ?? '',
    calledAt:              json['called_at'] != null ? DateTime.parse(json['called_at'] as String).toLocal() : null,
    seatedAt:              json['seated_at'] != null ? DateTime.parse(json['seated_at'] as String).toLocal() : null,
    cancelledAt:           json['cancelled_at'] != null ? DateTime.parse(json['cancelled_at'] as String).toLocal() : null,
    noShowAt:              json['no_show_at'] != null ? DateTime.parse(json['no_show_at'] as String).toLocal() : null,
    createdAt:             json['created_at'] != null ? DateTime.parse(json['created_at'] as String).toLocal() : DateTime.now(),
  );

  bool get isActive => ['waiting', 'next', 'called'].contains(status);
}
