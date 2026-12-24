class UserModel {
  final int id;
  final String name;
  final String? email;
  final String phone;
  final String role;
  final String status;
  final String? city;
  final String? area;
  final String? referralCode;
  final int? bidsCount;
  final DateTime? createdAt;
  final int biddingLevel;
  final String biddingLevelName;
  final int? biddingLimit;
  final int activeBiddingProductsCount;

  UserModel({
    required this.id,
    required this.name,
    this.email,
    required this.phone,
    required this.role,
    required this.status,
    this.city,
    this.area,
    this.referralCode,
    this.bidsCount,
    this.createdAt,
    this.biddingLevel = 1,
    this.biddingLevelName = 'Basic',
    this.biddingLimit = 5,
    this.activeBiddingProductsCount = 0,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    final lvl = (json['bidding_level'] is num) ? (json['bidding_level'] as num).toInt() : 1;
    final defaultLimit = lvl >= 3 ? null : (lvl == 2 ? 10 : 5);
    final defaultName = lvl >= 3 ? 'VIP' : (lvl == 2 ? 'Advanced' : 'Basic');
    return UserModel(
      id: json['id'] as int,
      name: json['name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String,
      role: json['role'] as String,
      status: json['status'] as String,
      city: json['city'] as String?,
      area: (json['address'] ?? json['area']) as String?,
      referralCode: json['referral_code'] as String?,
      bidsCount: json['bids_count'] as int?,
      createdAt: json['created_at'] != null
          ? DateTime.parse(json['created_at'] as String)
          : null,
      biddingLevel: lvl,
      biddingLevelName: (json['bidding_level_name'] as String?) ?? defaultName,
      biddingLimit: json.containsKey('bidding_limit')
          ? (json['bidding_limit'] is num ? (json['bidding_limit'] as num).toInt() : null)
          : defaultLimit,
      activeBiddingProductsCount: (json['active_bidding_products_count'] is num)
          ? (json['active_bidding_products_count'] as num).toInt()
          : 0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'phone': phone,
      'role': role,
      'status': status,
      'city': city,
      'area': area,
      'referral_code': referralCode,
      'bids_count': bidsCount,
      'created_at': createdAt?.toIso8601String(),
    };
  }
}

