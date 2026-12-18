import 'user_profile.dart';

enum ListingMode {
  rentOnly,
  sellOnly,
  rentOrSell,
}

extension ListingModeX on ListingMode {
  String get label {
    switch (this) {
      case ListingMode.rentOnly:
        return 'Rent Only';
      case ListingMode.sellOnly:
        return 'Sell Only';
      case ListingMode.rentOrSell:
        return 'Rent or Sell';
    }
  }

  String get cardBadge {
    switch (this) {
      case ListingMode.rentOnly:
        return 'FOR RENT';
      case ListingMode.sellOnly:
        return 'FOR SALE';
      case ListingMode.rentOrSell:
        return 'RENT / BUY';
    }
  }

  static ListingMode fromString(String? value) {
    switch (value) {
      case 'sellOnly':
        return ListingMode.sellOnly;
      case 'rentOrSell':
        return ListingMode.rentOrSell;
      default:
        return ListingMode.rentOnly;
    }
  }
}

enum GearCategory {
  camera,
  camping,
  boardgames,
  audio,
  bharatanatyam,
  dance,
  electronics,
  furniture,
}

class FilterGroup {
  final String key;
  final String label;
  final List<String> options;

  const FilterGroup({
    required this.key,
    required this.label,
    required this.options,
  });
}

extension GearCategoryX on GearCategory {
  String get id => name;

  String get emoji {
    switch (this) {
      case GearCategory.camera:
        return '📷';
      case GearCategory.camping:
        return '⛺';
      case GearCategory.boardgames:
        return '🎲';
      case GearCategory.audio:
        return '🎸';
      case GearCategory.bharatanatyam:
        return '🪷';
      case GearCategory.dance:
        return '🩰';
      case GearCategory.electronics:
        return '💻';
      case GearCategory.furniture:
        return '🪑';
    }
  }

  String get label {
    switch (this) {
      case GearCategory.camera:
        return 'Camera & Video Gear';
      case GearCategory.camping:
        return 'Camping & Trekking';
      case GearCategory.boardgames:
        return 'Board Games & Tabletop';
      case GearCategory.audio:
        return 'Audio & Instruments';
      case GearCategory.bharatanatyam:
        return 'Bharatanatyam Assets';
      case GearCategory.dance:
        return 'Dance & Performance';
      case GearCategory.electronics:
        return 'Electronics';
      case GearCategory.furniture:
        return 'Wooden Furniture';
    }
  }

  String get shortLabel {
    switch (this) {
      case GearCategory.camera:
        return 'Camera Gear';
      case GearCategory.camping:
        return 'Camping & Trek';
      case GearCategory.boardgames:
        return 'Board Games';
      case GearCategory.audio:
        return 'Audio & Music';
      case GearCategory.bharatanatyam:
        return 'Bharatanatyam';
      case GearCategory.dance:
        return 'Dance & Stage';
      case GearCategory.electronics:
        return 'Electronics';
      case GearCategory.furniture:
        return 'Furniture';
    }
  }

  List<FilterGroup> get filterGroups {
    switch (this) {
      case GearCategory.camera:
        return const [
          FilterGroup(
            key: 'mount',
            label: 'Mount',
            options: ['Sony E', 'Canon RF', 'Nikon Z', 'Fuji X'],
          ),
          FilterGroup(
            key: 'type',
            label: 'Item Type',
            options: ['Body', 'Prime', 'Zoom', 'Gimbal'],
          ),
        ];
      case GearCategory.camping:
        return const [
          FilterGroup(
            key: 'capacity',
            label: 'Tent Capacity',
            options: ['1-2 person', '4-person', '6-person'],
          ),
          FilterGroup(
            key: 'seasonRating',
            label: 'Season / Waterproof',
            options: [
              '3-Season / 3000mm',
              '4-Season / 5000mm',
              'Ultralight / 2000mm',
            ],
          ),
        ];
      case GearCategory.boardgames:
        return const [
          FilterGroup(
            key: 'playerCount',
            label: 'Player Count',
            options: ['2p', '3-4p', '5+'],
          ),
          FilterGroup(
            key: 'complexity',
            label: 'Complexity',
            options: ['Casual', 'Strategy', 'Heavy'],
          ),
        ];
      case GearCategory.audio:
        return const [
          FilterGroup(
            key: 'audioCategory',
            label: 'Gear Type',
            options: [
              'Guitar Pedals',
              'Synthesizers',
              'Audio Interfaces',
              'Mics',
            ],
          ),
        ];
      case GearCategory.bharatanatyam:
        return const [
          FilterGroup(
            key: 'assetType',
            label: 'Asset Type',
            options: [
              'Temple Jewelry Set',
              'Salangai / Ghungroo',
              'Silk Costume',
              'Hair & Jadai',
            ],
          ),
          FilterGroup(
            key: 'occasion',
            label: 'Occasion',
            options: ['Arangetram', 'Stage Performance', 'Practice'],
          ),
        ];
      case GearCategory.dance:
        return const [
          FilterGroup(
            key: 'style',
            label: 'Style',
            options: [
              'Kathak / Kuchipudi',
              'Contemporary / Western',
              'Folk / Stage Props',
            ],
          ),
          FilterGroup(
            key: 'gearType',
            label: 'Gear Type',
            options: ['Ghungroo', 'Props', 'Portable Audio/Mat'],
          ),
        ];
      case GearCategory.electronics:
        return const [
          FilterGroup(
            key: 'deviceType',
            label: 'Device Type',
            options: [
              'Laptops & PCs',
              'Desktops & All-in-Ones',
              'Monitors & Displays',
              'Projectors & TVs',
              'Home Appliances',
            ],
          ),
          FilterGroup(
            key: 'conditionGrade',
            label: 'Condition',
            options: ['Like New', 'Gently Used'],
          ),
        ];
      case GearCategory.furniture:
        return const [
          FilterGroup(
            key: 'furnitureType',
            label: 'Furniture Type',
            options: [
              'Study Tables & Desks',
              'Chairs & Seating',
              'Bookshelves & Storage',
              'Beds & Wardrobes',
            ],
          ),
          FilterGroup(
            key: 'woodMaterial',
            label: 'Wood Material',
            options: ['Solid Teak', 'Sheesham Wood', 'Engineered Wood'],
          ),
        ];
    }
  }

  static GearCategory fromString(String value) {
    return GearCategory.values.firstWhere(
      (c) => c.name == value,
      orElse: () => GearCategory.camera,
    );
  }
}

class GearItem {
  final String id;
  final GearCategory category;
  final ListingMode listingMode;
  final String title;
  final String subtitle;
  final String description;
  final String condition;
  final String serialNumber;
  final List<String> specTags;
  final Map<String, String> attributes;
  final List<String> includedItems;
  final int dailyRate;
  final int securityDeposit;
  final double? salePrice;
  final String locality;
  final String areaKey;
  final String fullAddress;
  final String landmark;
  final double latitude;
  final double longitude;
  final double distanceKm;
  final String hubId;
  final List<String> images;
  final String lenderId;
  final UserProfile lenderProfile;
  final bool swapOpen;
  final String swapWishlist;
  final List<int> unavailableDays;
  final String? ownerNote;
  final DateTime createdAt;

  GearItem({
    required this.id,
    required this.category,
    this.listingMode = ListingMode.rentOnly,
    required this.title,
    required this.subtitle,
    required this.description,
    required this.condition,
    required this.serialNumber,
    required this.specTags,
    required this.attributes,
    required this.includedItems,
    required this.dailyRate,
    required this.securityDeposit,
    this.salePrice,
    required this.locality,
    String? areaKey,
    required this.fullAddress,
    required this.landmark,
    required this.latitude,
    required this.longitude,
    required this.distanceKm,
    required this.hubId,
    required this.images,
    required this.lenderId,
    required this.lenderProfile,
    this.swapOpen = false,
    this.swapWishlist = '',
    this.unavailableDays = const [],
    this.ownerNote,
    DateTime? createdAt,
  })  : areaKey = areaKey ?? _inferAreaKey(locality),
        createdAt = createdAt ?? DateTime.now();

  bool get isAvailableForRent =>
      listingMode == ListingMode.rentOnly ||
      listingMode == ListingMode.rentOrSell;

  bool get isAvailableForSale =>
      (listingMode == ListingMode.sellOnly ||
          listingMode == ListingMode.rentOrSell) &&
      (salePrice ?? 0) > 0;

  bool get hasDualOption =>
      listingMode == ListingMode.rentOrSell && (salePrice ?? 0) > 0;

  static String _inferAreaKey(String locality) {
    const knownAreas = [
      'Koramangala',
      'Jayanagar',
      'HSR Layout',
      'JP Nagar',
      'Indiranagar',
      'Malleshwaram',
      'Brookefield',
    ];
    final lower = locality.toLowerCase();
    for (final area in knownAreas) {
      if (lower.contains(area.toLowerCase())) {
        return area;
      }
    }
    return locality;
  }

  String get primaryImage => images.isNotEmpty
      ? images.first
      : 'https://images.unsplash.com/photo-1516035069371-29a1b244cc32?auto=format&fit=crop&w=1000&q=80';

  static const Set<String> sellOnlyElectronicsSubTypes = {
    'Laptops & PCs',
    'Desktops & All-in-Ones',
  };

  /// Personal computers, desktops, iMacs, and laptops are restricted to Sell Only
  /// for user data privacy and hardware safety.
  static bool isSellOnlySubType(
    GearCategory category,
    Map<String, String> attributes,
  ) {
    return category == GearCategory.electronics &&
        sellOnlyElectronicsSubTypes.contains(attributes['deviceType']);
  }

  /// Items with ₹5,000+ deposit (₹60k+ replacement tier) show extra high-value verification badge.
  bool get isHighValueGear =>
      (isAvailableForRent && securityDeposit >= 5000) ||
      ((salePrice ?? 0) >= 60000);

  /// Calculates a borrower-friendly suggested deposit (~9% of replacement value,
  /// rounded to nearest ₹50, minimum ₹500 and capped at ₹10,000).
  static int calculateSuggestedDeposit(int estimatedReplacementValue) {
    if (estimatedReplacementValue <= 0) return 500;
    final raw = (estimatedReplacementValue * 0.09).round();
    final roundedTo50 = ((raw + 25) ~/ 50) * 50;
    if (roundedTo50 < 500) return 500;
    if (roundedTo50 > 10000) return 10000;
    return roundedTo50;
  }

  /// Evaluates live owner-set pricing against reasonableness guidelines without
  /// blocking submission.
  static PricingReasonableness evaluatePricing({
    required GearCategory category,
    required ListingMode listingMode,
    required int dailyRate,
    required int securityDeposit,
    int? estimatedReplacementValue,
    int? salePrice,
  }) {
    if (listingMode == ListingMode.sellOnly) {
      return const PricingReasonableness(
        depositTooHigh: false,
        dailyRentTooHigh: false,
      );
    }

    final refValue = (estimatedReplacementValue != null &&
            estimatedReplacementValue > 0)
        ? estimatedReplacementValue
        : (salePrice != null && salePrice > 0 ? salePrice : 0);

    final depositOverNonCameraCap =
        category != GearCategory.camera && securityDeposit > 5000;
    final depositOver20Pct =
        refValue > 0 && securityDeposit > (refValue * 0.20);
    final depositOver8xRent =
        dailyRate > 0 && securityDeposit > (dailyRate * 8);

    final rentOver12Pct =
        refValue > 0 && dailyRate > (refValue * 0.12);

    return PricingReasonableness(
      depositTooHigh:
          securityDeposit > 0 &&
          (depositOverNonCameraCap || depositOver20Pct || depositOver8xRent),
      dailyRentTooHigh: dailyRate > 0 && rentOver12Pct,
    );
  }

  GearItem copyWith({
    double? distanceKm,
    List<String>? images,
    String? ownerNote,
  }) {
    return GearItem(
      id: id,
      category: category,
      listingMode: listingMode,
      title: title,
      subtitle: subtitle,
      description: description,
      condition: condition,
      serialNumber: serialNumber,
      specTags: specTags,
      attributes: attributes,
      includedItems: includedItems,
      dailyRate: dailyRate,
      securityDeposit: securityDeposit,
      salePrice: salePrice,
      locality: locality,
      areaKey: areaKey,
      fullAddress: fullAddress,
      landmark: landmark,
      latitude: latitude,
      longitude: longitude,
      distanceKm: distanceKm ?? this.distanceKm,
      hubId: hubId,
      images: images ?? this.images,
      lenderId: lenderId,
      lenderProfile: lenderProfile,
      swapOpen: swapOpen,
      swapWishlist: swapWishlist,
      unavailableDays: unavailableDays,
      ownerNote: ownerNote ?? this.ownerNote,
      createdAt: createdAt,
    );
  }

  factory GearItem.fromJson(
    Map<String, dynamic> json, {
    UserProfile? lender,
  }) {
    final rawSpecs = json['spec_tags'];
    final rawImages = json['images'];
    final rawAttrs = json['attributes'];
    final rawIncluded = json['included_items'];
    final localityStr = json['locality'] as String? ?? 'Bangalore South';

    return GearItem(
      id: json['id'] as String? ?? '',
      category: GearCategoryX.fromString(json['category'] as String? ?? 'camera'),
      listingMode:
          ListingModeX.fromString(json['listing_mode'] as String?),
      title: json['title'] as String? ?? '',
      subtitle: json['subtitle'] as String? ?? '',
      description: json['description'] as String? ?? '',
      condition: json['condition'] as String? ?? 'Mint',
      serialNumber: json['serial_number'] as String? ?? 'SN-00000',
      specTags: rawSpecs is List ? rawSpecs.map((e) => '$e').toList() : const [],
      attributes: rawAttrs is Map
          ? rawAttrs.map((k, v) => MapEntry('$k', '$v'))
          : const {},
      includedItems:
          rawIncluded is List ? rawIncluded.map((e) => '$e').toList() : const [],
      dailyRate: (json['daily_rate'] as num?)?.toInt() ?? 500,
      securityDeposit: (json['security_deposit'] as num?)?.toInt() ?? 2000,
      salePrice: (json['sale_price'] as num?)?.toDouble(),
      locality: localityStr,
      areaKey: json['area_key'] as String? ?? _inferAreaKey(localityStr),
      fullAddress: json['full_address'] as String? ?? '',
      landmark: json['landmark'] as String? ?? '',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 12.9352,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 77.6245,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 1.5,
      hubId: json['hub_id'] as String? ?? 'blr-south',
      images:
          rawImages is List ? rawImages.map((e) => '$e').toList() : const [],
      lenderId: json['lender_id'] as String? ?? '',
      lenderProfile: lender ??
          UserProfile(
            id: json['lender_id'] as String? ?? 'lender-1',
            fullName: 'Verified Owner',
            handle: '@owner',
            phoneNumber: '+91 98450 00000',
            residentialLocality: localityStr,
            fullStreetAddress: json['full_address'] as String? ?? '',
          ),
      swapOpen: json['swap_open'] as bool? ?? false,
      swapWishlist: json['swap_wishlist'] as String? ?? '',
      ownerNote: json['owner_note'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category.id,
      'listing_mode': listingMode.name,
      'title': title,
      'subtitle': subtitle,
      'description': description,
      'condition': condition,
      'serial_number': serialNumber,
      'spec_tags': specTags,
      'attributes': attributes,
      'included_items': includedItems,
      'daily_rate': dailyRate,
      'security_deposit': securityDeposit,
      'sale_price': salePrice,
      'locality': locality,
      'full_address': fullAddress,
      'landmark': landmark,
      'latitude': latitude,
      'longitude': longitude,
      'hub_id': hubId,
      'images': images,
      'lender_id': lenderId,
      'swap_open': swapOpen,
      'swap_wishlist': swapWishlist,
      'owner_note': ownerNote,
      'created_at': createdAt.toIso8601String(),
    };
  }
}

class PricingReasonableness {
  final bool depositTooHigh;
  final bool dailyRentTooHigh;

  const PricingReasonableness({
    required this.depositTooHigh,
    required this.dailyRentTooHigh,
  });

  bool get hasAnyWarning => depositTooHigh || dailyRentTooHigh;
}
