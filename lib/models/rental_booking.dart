enum DepositStatus {
  pending,
  held,
  released,
  disputed,
}

extension DepositStatusX on DepositStatus {
  String get dbValue {
    switch (this) {
      case DepositStatus.pending:
        return 'Pending';
      case DepositStatus.held:
        return 'Held';
      case DepositStatus.released:
        return 'Released';
      case DepositStatus.disputed:
        return 'Disputed';
    }
  }

  String get displayLabel {
    switch (this) {
      case DepositStatus.pending:
        return 'Awaiting Razorpay UPI';
      case DepositStatus.held:
        return 'Escrow Authorized';
      case DepositStatus.released:
        return 'Escrow Settled & Released';
      case DepositStatus.disputed:
        return 'Dispute Under Review';
    }
  }

  static DepositStatus fromDb(String? value) {
    switch (value) {
      case 'Held':
        return DepositStatus.held;
      case 'Released':
        return DepositStatus.released;
      case 'Disputed':
        return DepositStatus.disputed;
      default:
        return DepositStatus.pending;
    }
  }
}

enum BookingMode {
  rent,
  swap,
  buy,
}

class EscrowFeeBreakdown {
  final int rentalTotal;
  final int saleTotal;
  final int securityDeposit;
  final int platformFee;
  final int payableNowUpi;
  final int totalAuthorized;

  const EscrowFeeBreakdown({
    required this.rentalTotal,
    this.saleTotal = 0,
    required this.securityDeposit,
    required this.platformFee,
    required this.payableNowUpi,
    required this.totalAuthorized,
  });

  /// Flat ₹12 GearShare platform fee settled directly to the merchant savings account.
  static const int flatPlatformFeeInr = 12;

  factory EscrowFeeBreakdown.calculate({
    required int dailyRate,
    required int durationDays,
    required int securityDeposit,
    required BookingMode mode,
    int salePrice = 0,
  }) {
    const platformFee = flatPlatformFeeInr;
    if (mode == BookingMode.buy) {
      final payableNowUpi = salePrice + platformFee;
      return EscrowFeeBreakdown(
        rentalTotal: 0,
        saleTotal: salePrice,
        securityDeposit: 0,
        platformFee: platformFee,
        payableNowUpi: payableNowUpi,
        totalAuthorized: payableNowUpi,
      );
    }

    final days = durationDays < 1 ? 1 : durationDays;
    final rawRental = dailyRate * days;
    final rentalTotal = mode == BookingMode.rent ? rawRental : 0;
    final payableNowUpi = rentalTotal + platformFee;
    final totalAuthorized = payableNowUpi + securityDeposit;
    return EscrowFeeBreakdown(
      rentalTotal: rentalTotal,
      saleTotal: 0,
      securityDeposit: securityDeposit,
      platformFee: platformFee,
      payableNowUpi: payableNowUpi,
      totalAuthorized: totalAuthorized,
    );
  }
}

class RentalBooking {
  final String id;
  final String itemId;
  final String borrowerId;
  final BookingMode mode;
  final DateTime startDate;
  final int durationDays;
  final int rentalAmount;
  final int saleAmount;
  final int platformFee;
  final int totalFee;
  final int securityDeposit;
  final DepositStatus depositStatus;
  final bool receiverVerified;
  final bool liabilityAccepted;
  final String? razorpayOrderId;
  final String? razorpayPaymentId;
  final String? razorpayMandateId;
  final String? razorpayTransferId;
  final String? upiAppUsed;
  final bool rentReleasedToLender;
  final String swapOfferNote;
  final List<String> handoverPhotoUrls;
  final DateTime createdAt;
  final DateTime? authorizedAt;

  RentalBooking({
    required this.id,
    required this.itemId,
    required this.borrowerId,
    this.mode = BookingMode.rent,
    required this.startDate,
    required this.durationDays,
    int? rentalAmount,
    this.saleAmount = 0,
    this.platformFee = EscrowFeeBreakdown.flatPlatformFeeInr,
    required this.totalFee,
    required this.securityDeposit,
    this.depositStatus = DepositStatus.pending,
    this.receiverVerified = false,
    this.liabilityAccepted = false,
    this.razorpayOrderId,
    this.razorpayPaymentId,
    this.razorpayMandateId,
    this.razorpayTransferId,
    this.upiAppUsed,
    this.rentReleasedToLender = false,
    this.swapOfferNote = '',
    this.handoverPhotoUrls = const [],
    DateTime? createdAt,
    this.authorizedAt,
  })  : rentalAmount = rentalAmount ??
            (mode == BookingMode.buy
                ? 0
                : (totalFee > EscrowFeeBreakdown.flatPlatformFeeInr
                    ? totalFee - EscrowFeeBreakdown.flatPlatformFeeInr
                    : 0)),
        createdAt = createdAt ?? DateTime.now();

  /// Strict 3-gate unlock + Razorpay payment & UPI deposit mandate verification:
  /// (a) Receiver verification complete,
  /// (b) Liability checkbox ticked,
  /// (c) Razorpay UPI payment & Escrow hold authorized.
  bool get isAddressUnlocked =>
      receiverVerified &&
      liabilityAccepted &&
      (depositStatus == DepositStatus.held ||
          depositStatus == DepositStatus.released);

  bool get isPurchase => mode == BookingMode.buy;

  DateTime get endDate => startDate.add(Duration(days: durationDays - 1));

  RentalBooking copyWith({
    DepositStatus? depositStatus,
    bool? receiverVerified,
    bool? liabilityAccepted,
    String? razorpayOrderId,
    String? razorpayPaymentId,
    String? razorpayMandateId,
    String? razorpayTransferId,
    String? upiAppUsed,
    bool? rentReleasedToLender,
    List<String>? handoverPhotoUrls,
    DateTime? authorizedAt,
  }) {
    return RentalBooking(
      id: id,
      itemId: itemId,
      borrowerId: borrowerId,
      mode: mode,
      startDate: startDate,
      durationDays: durationDays,
      rentalAmount: rentalAmount,
      saleAmount: saleAmount,
      platformFee: platformFee,
      totalFee: totalFee,
      securityDeposit: securityDeposit,
      depositStatus: depositStatus ?? this.depositStatus,
      receiverVerified: receiverVerified ?? this.receiverVerified,
      liabilityAccepted: liabilityAccepted ?? this.liabilityAccepted,
      razorpayOrderId: razorpayOrderId ?? this.razorpayOrderId,
      razorpayPaymentId: razorpayPaymentId ?? this.razorpayPaymentId,
      razorpayMandateId: razorpayMandateId ?? this.razorpayMandateId,
      razorpayTransferId: razorpayTransferId ?? this.razorpayTransferId,
      upiAppUsed: upiAppUsed ?? this.upiAppUsed,
      rentReleasedToLender: rentReleasedToLender ?? this.rentReleasedToLender,
      swapOfferNote: swapOfferNote,
      handoverPhotoUrls: handoverPhotoUrls ?? this.handoverPhotoUrls,
      createdAt: createdAt,
      authorizedAt: authorizedAt ?? this.authorizedAt,
    );
  }

  factory RentalBooking.fromJson(Map<String, dynamic> json) {
    final photos = json['handover_photo_urls'];
    final modeStr = json['mode'] as String?;
    final mode = modeStr == 'swap'
        ? BookingMode.swap
        : modeStr == 'buy'
            ? BookingMode.buy
            : BookingMode.rent;
    return RentalBooking(
      id: json['id'] as String? ?? '',
      itemId: json['item_id'] as String? ?? '',
      borrowerId: json['borrower_id'] as String? ?? '',
      mode: mode,
      startDate: DateTime.tryParse(json['start_date'] as String? ?? '') ??
          DateTime.now(),
      durationDays: (json['duration_days'] as num?)?.toInt() ?? 2,
      rentalAmount: (json['rental_amount'] as num?)?.toInt(),
      saleAmount: (json['sale_amount'] as num?)?.toInt() ?? 0,
      platformFee: (json['platform_fee'] as num?)?.toInt() ??
          EscrowFeeBreakdown.flatPlatformFeeInr,
      totalFee: (json['total_fee'] as num?)?.toInt() ?? 0,
      securityDeposit: (json['security_deposit'] as num?)?.toInt() ?? 0,
      depositStatus: DepositStatusX.fromDb(json['deposit_status'] as String?),
      receiverVerified: json['receiver_verified'] as bool? ?? true,
      liabilityAccepted: json['liability_accepted'] as bool? ?? true,
      razorpayOrderId: json['razorpay_order_id'] as String?,
      razorpayPaymentId: json['razorpay_payment_id'] as String?,
      razorpayMandateId: json['razorpay_mandate_id'] as String?,
      razorpayTransferId: json['razorpay_transfer_id'] as String?,
      upiAppUsed: json['upi_app_used'] as String?,
      rentReleasedToLender: json['rent_released_to_lender'] as bool? ?? false,
      swapOfferNote: json['swap_offer_note'] as String? ?? '',
      handoverPhotoUrls:
          photos is List ? photos.map((e) => '$e').toList() : const [],
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
      authorizedAt:
          DateTime.tryParse(json['authorized_at'] as String? ?? ''),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_id': itemId,
      'borrower_id': borrowerId,
      'mode': mode.name,
      'start_date': startDate.toIso8601String(),
      'duration_days': durationDays,
      'rental_amount': rentalAmount,
      'sale_amount': saleAmount,
      'platform_fee': platformFee,
      'total_fee': totalFee,
      'security_deposit': securityDeposit,
      'deposit_status': depositStatus.dbValue,
      'receiver_verified': receiverVerified,
      'liability_accepted': liabilityAccepted,
      'razorpay_order_id': razorpayOrderId,
      'razorpay_payment_id': razorpayPaymentId,
      'razorpay_mandate_id': razorpayMandateId,
      'razorpay_transfer_id': razorpayTransferId,
      'upi_app_used': upiAppUsed,
      'rent_released_to_lender': rentReleasedToLender,
      'swap_offer_note': swapOfferNote,
      'handover_photo_urls': handoverPhotoUrls,
      'created_at': createdAt.toIso8601String(),
      'authorized_at': authorizedAt?.toIso8601String(),
    };
  }
}
