class UserProfile {
  final String id;
  final String fullName;
  final String handle;
  final String phoneNumber;
  final String payoutUpiId;
  final bool verifiedGovtId;
  final bool selfieLivenessVerified;
  final bool otpPhoneVerified;
  final bool verifiedResidentialAddress;
  final String residentialLocality;
  final String fullStreetAddress;
  final double rating;
  final double damageFreeScore;
  final String damageHistoryLabel;
  final int completedHandovers;
  final String responseTime;

  const UserProfile({
    required this.id,
    required this.fullName,
    required this.handle,
    required this.phoneNumber,
    this.payoutUpiId = 'gearshare.lender@okaxis',
    this.verifiedGovtId = true,
    this.selfieLivenessVerified = true,
    this.otpPhoneVerified = true,
    this.verifiedResidentialAddress = true,
    required this.residentialLocality,
    required this.fullStreetAddress,
    this.rating = 4.9,
    this.damageFreeScore = 4.9,
    this.damageHistoryLabel = 'Zero Damage History',
    this.completedHandovers = 12,
    this.responseTime = '~15 mins',
  });

  static final RegExp upiRegex =
      RegExp(r'^[a-zA-Z0-9._-]{2,}@[a-zA-Z0-9]{2,}$');

  static bool isValidUpiId(String value) => upiRegex.hasMatch(value.trim());

  bool get isReceiverVerified =>
      verifiedGovtId && selfieLivenessVerified && otpPhoneVerified;

  String get initials {
    final parts = fullName.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty) return 'GS';
    if (parts.length == 1) return parts.first.substring(0, 1).toUpperCase();
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String? ?? '',
      fullName: json['full_name'] as String? ?? 'Verified Member',
      handle: json['handle'] as String? ?? '@member',
      phoneNumber: json['phone_number'] as String? ?? '+91 98450 00000',
      payoutUpiId:
          json['payout_upi_id'] as String? ?? 'gearshare.lender@okaxis',
      verifiedGovtId: json['verified_govt_id'] as bool? ?? true,
      selfieLivenessVerified:
          json['selfie_liveness_verified'] as bool? ?? true,
      otpPhoneVerified: json['otp_phone_verified'] as bool? ?? true,
      verifiedResidentialAddress:
          json['verified_residential_address'] as bool? ?? true,
      residentialLocality:
          json['residential_locality'] as String? ?? 'Bangalore South',
      fullStreetAddress: json['full_street_address'] as String? ?? '',
      rating: (json['rating'] as num?)?.toDouble() ?? 4.9,
      damageFreeScore: (json['damage_free_score'] as num?)?.toDouble() ?? 4.9,
      damageHistoryLabel:
          json['damage_history_label'] as String? ?? 'Zero Damage History',
      completedHandovers: json['completed_handovers'] as int? ?? 0,
      responseTime: json['response_time'] as String? ?? '~20 mins',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'full_name': fullName,
      'handle': handle,
      'phone_number': phoneNumber,
      'payout_upi_id': payoutUpiId,
      'verified_govt_id': verifiedGovtId,
      'selfie_liveness_verified': selfieLivenessVerified,
      'otp_phone_verified': otpPhoneVerified,
      'verified_residential_address': verifiedResidentialAddress,
      'residential_locality': residentialLocality,
      'full_street_address': fullStreetAddress,
      'rating': rating,
      'damage_free_score': damageFreeScore,
      'damage_history_label': damageHistoryLabel,
      'completed_handovers': completedHandovers,
      'response_time': responseTime,
    };
  }
}
