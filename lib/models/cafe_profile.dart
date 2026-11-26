class CafeProfile {
  final int id;
  final String name;
  final String slug;
  final String? phone;
  final String? address;
  final String? logoUrl;
  final String plan;

  const CafeProfile({
    required this.id,
    required this.name,
    required this.slug,
    this.phone,
    this.address,
    this.logoUrl,
    required this.plan,
  });

  factory CafeProfile.fromJson(Map<String, dynamic> json) => CafeProfile(
    id:      json['id'] as int,
    name:    json['name'] as String,
    slug:    json['slug'] as String,
    phone:   json['phone'] as String?,
    address: json['address'] as String?,
    logoUrl: (json['logo_url'] as String?)?.isNotEmpty == true ? json['logo_url'] as String : null,
    plan:    json['plan'] as String? ?? 'free',
  );
}
