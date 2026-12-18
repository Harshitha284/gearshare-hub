import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';

import '../data/seed_data.dart';
import '../models/gear_item.dart';
import '../models/handover_report.dart';
import '../models/rental_booking.dart';
import '../models/user_profile.dart';
import 'razorpay_service.dart';
import 'supabase_service.dart';

enum TransactionFilter {
  all,
  forRent,
  forSale,
}

extension TransactionFilterX on TransactionFilter {
  String get label {
    switch (this) {
      case TransactionFilter.all:
        return 'All';
      case TransactionFilter.forRent:
        return 'For Rent';
      case TransactionFilter.forSale:
        return 'For Sale';
    }
  }
}

class GearProvider extends ChangeNotifier {
  final SupabaseService _supabaseService;
  final RazorpayService _razorpayService;

  GearProvider({
    SupabaseService? supabaseService,
    RazorpayService? razorpayService,
  })  : _supabaseService = supabaseService ?? SupabaseService(),
        _razorpayService = razorpayService ?? RazorpayService() {
    final seeded = buildBangaloreSeedListings();
    _seedIds = seeded.map((e) => e.id).toSet();
    _listings = seeded;
    _bounties = List<GearBounty>.from(initialBounties);
  }

  late final Set<String> _seedIds;
  late List<GearItem> _listings;
  late List<GearBounty> _bounties;

  final Map<String, RentalBooking> _bookingsByItemId = {};
  final Map<String, HandoverReport> _reportsByItemId = {};
  final Map<String, String> _reportedListingReasons = {};

  UserProfile _borrowerProfile = currentBorrowerProfile;
  bool _previewSeedMode = true;
  bool _accountDeleted = false;
  bool _showProtectionBanner = true;

  String _selectedHubId = 'blr-south';
  String _selectedArea = 'All Areas';
  int _radiusKm = 5;
  String _searchQuery = '';
  bool _onlySwap = false;
  TransactionFilter _transactionFilter = TransactionFilter.all;
  GearCategory? _selectedCategory; // null means All Gear
  final Map<String, String> _dynamicFilters = {};
  bool _usingLiveGps = false;
  Position? _livePosition;
  String? _gpsStatusMessage;

  // Getters
  String get selectedHubId => _selectedHubId;
  String get selectedArea => _selectedArea;
  int get radiusKm => _radiusKm;
  String get searchQuery => _searchQuery;
  bool get onlySwap => _onlySwap;
  TransactionFilter get transactionFilter => _transactionFilter;
  GearCategory? get selectedCategory => _selectedCategory;
  Map<String, String> get dynamicFilters => Map.unmodifiable(_dynamicFilters);
  bool get usingLiveGps => _usingLiveGps;
  String? get gpsStatusMessage => _gpsStatusMessage;
  List<GearBounty> get bounties => List.unmodifiable(_bounties);
  UserProfile get currentBorrower => _borrowerProfile;
  RazorpayService get razorpayService => _razorpayService;
  bool get previewSeedMode => _previewSeedMode;
  bool get accountDeleted => _accountDeleted;
  bool get showProtectionBanner => _showProtectionBanner;
  List<RentalBooking> get activeBookings =>
      _bookingsByItemId.values.toList(growable: false);
  int get reportedListingCount => _reportedListingReasons.length;

  bool isListingReported(String itemId) =>
      _reportedListingReasons.containsKey(itemId);

  GearItem? findItemById(String itemId) {
    for (final item in _listings) {
      if (item.id == itemId) return item;
    }
    return null;
  }

  NeighborhoodHub get currentHub => bangaloreHubs.firstWhere(
        (h) => h.id == _selectedHubId,
        orElse: () => bangaloreHubs.first,
      );

  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _onlySwap ||
      _transactionFilter != TransactionFilter.all ||
      _dynamicFilters.isNotEmpty ||
      _selectedArea != 'All Areas';

  /// Listings filtered by previewSeedMode and localized relative to active GPS or hub.
  List<GearItem> get _localizedListings {
    final activeSource = _previewSeedMode
        ? _listings
        : _listings.where((item) => !_seedIds.contains(item.id)).toList();

    final baseLat = _usingLiveGps && _livePosition != null
        ? _livePosition!.latitude
        : currentHub.latitude;
    final baseLng = _usingLiveGps && _livePosition != null
        ? _livePosition!.longitude
        : currentHub.longitude;

    return activeSource.map((item) {
      if (_usingLiveGps && _livePosition != null) {
        final meters = Geolocator.distanceBetween(
          baseLat,
          baseLng,
          item.latitude,
          item.longitude,
        );
        return item.copyWith(
          distanceKm: double.parse((meters / 1000).toStringAsFixed(1)),
        );
      }
      if (_selectedHubId == 'blr-south') {
        return item;
      }
      final meters = Geolocator.distanceBetween(
        baseLat,
        baseLng,
        item.latitude,
        item.longitude,
      );
      return item.copyWith(
        distanceKm: double.parse((meters / 1000).toStringAsFixed(1)),
      );
    }).toList();
  }

  bool _matchesTransactionMode(GearItem item) {
    switch (_transactionFilter) {
      case TransactionFilter.all:
        return true;
      case TransactionFilter.forRent:
        return item.isAvailableForRent;
      case TransactionFilter.forSale:
        return item.isAvailableForSale;
    }
  }

  bool _matchesSearchAndSwap(GearItem item) {
    if (_onlySwap && !item.swapOpen) return false;
    if (!_matchesTransactionMode(item)) return false;
    final q = _searchQuery.trim().toLowerCase();
    if (q.isNotEmpty) {
      final haystack = [
        item.title,
        item.subtitle,
        item.locality,
        item.areaKey,
        item.lenderProfile.fullName,
        item.description,
        ...item.specTags,
      ].join(' ').toLowerCase();
      if (!haystack.contains(q)) return false;
    }
    return true;
  }

  bool _matchesCategoryAndSpecs(GearItem item) {
    if (_selectedCategory != null && item.category != _selectedCategory) {
      return false;
    }
    for (final entry in _dynamicFilters.entries) {
      if (entry.value.isNotEmpty &&
          item.attributes[entry.key] != entry.value) {
        return false;
      }
    }
    return true;
  }

  bool _matchesSelectedArea(GearItem item) {
    if (_selectedArea == 'All Areas') {
      return item.distanceKm <= _radiusKm;
    }
    return item.areaKey.toLowerCase() == _selectedArea.toLowerCase() ||
        item.locality.toLowerCase().contains(_selectedArea.toLowerCase());
  }

  List<GearItem> get _baseFilteredListings {
    return _localizedListings
        .where((item) => _matchesSelectedArea(item) && _matchesSearchAndSwap(item))
        .toList();
  }

  int countForCategory(GearCategory? category) {
    if (category == null) return _baseFilteredListings.length;
    return _baseFilteredListings.where((i) => i.category == category).length;
  }

  List<GearItem> get visibleListings {
    final filtered =
        _baseFilteredListings.where(_matchesCategoryAndSpecs).toList();
    filtered.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return filtered;
  }

  List<GearItem> get crossAreaFallbackListings {
    if (visibleListings.isNotEmpty || _selectedArea == 'All Areas') {
      return const [];
    }
    final matches = _localizedListings.where((item) {
      if (_matchesSelectedArea(item)) return false;
      return _matchesSearchAndSwap(item) && _matchesCategoryAndSpecs(item);
    }).toList();
    matches.sort((a, b) => a.distanceKm.compareTo(b.distanceKm));
    return matches;
  }

  List<String> get fallbackAvailableAreas {
    final seen = <String>{};
    final areas = <String>[];
    for (final item in crossAreaFallbackListings) {
      if (seen.add(item.areaKey)) {
        areas.add(item.areaKey);
      }
    }
    return areas;
  }

  RentalBooking? bookingForItem(String itemId) => _bookingsByItemId[itemId];

  bool isAddressUnlocked(String itemId) =>
      _bookingsByItemId[itemId]?.isAddressUnlocked ?? false;

  HandoverReport? reportForItem(String itemId) => _reportsByItemId[itemId];

  void setPreviewSeedMode(bool enabled) {
    _previewSeedMode = enabled;
    notifyListeners();
  }

  void dismissProtectionBanner() {
    _showProtectionBanner = false;
    notifyListeners();
  }

  void updateBorrowerUpi(String upiId) {
    _borrowerProfile = UserProfile(
      id: _borrowerProfile.id,
      fullName: _borrowerProfile.fullName,
      handle: _borrowerProfile.handle,
      phoneNumber: _borrowerProfile.phoneNumber,
      payoutUpiId: upiId.trim(),
      verifiedGovtId: _borrowerProfile.verifiedGovtId,
      selfieLivenessVerified: _borrowerProfile.selfieLivenessVerified,
      otpPhoneVerified: _borrowerProfile.otpPhoneVerified,
      verifiedResidentialAddress: _borrowerProfile.verifiedResidentialAddress,
      residentialLocality: _borrowerProfile.residentialLocality,
      fullStreetAddress: _borrowerProfile.fullStreetAddress,
      rating: _borrowerProfile.rating,
      damageFreeScore: _borrowerProfile.damageFreeScore,
      damageHistoryLabel: _borrowerProfile.damageHistoryLabel,
      completedHandovers: _borrowerProfile.completedHandovers,
      responseTime: _borrowerProfile.responseTime,
    );
    notifyListeners();
  }

  /// Google Play policy-compliant local account & personal data deletion.
  void deleteAccountAndPersonalData() {
    _bookingsByItemId.clear();
    _reportsByItemId.clear();
    _reportedListingReasons.clear();
    _bounties.clear();
    _listings.removeWhere((item) => !_seedIds.contains(item.id));
    _accountDeleted = true;
    _borrowerProfile = const UserProfile(
      id: 'deleted-user',
      fullName: 'Account Deleted',
      handle: '@deleted',
      phoneNumber: 'Removed',
      payoutUpiId: '',
      verifiedGovtId: false,
      selfieLivenessVerified: false,
      otpPhoneVerified: false,
      verifiedResidentialAddress: false,
      residentialLocality: 'Not verified',
      fullStreetAddress: '',
      rating: 0,
      damageFreeScore: 0,
      damageHistoryLabel: 'Data Cleared',
      completedHandovers: 0,
      responseTime: '-',
    );
    notifyListeners();
  }

  void reportListing({
    required String itemId,
    required String reason,
  }) {
    _reportedListingReasons[itemId] = reason;
    notifyListeners();
  }

  void selectHub(String hubId) {
    _selectedHubId = hubId;
    _usingLiveGps = false;
    _gpsStatusMessage = null;
    notifyListeners();
  }

  void setSelectedArea(String area) {
    _selectedArea = area;
    notifyListeners();
  }

  void setRadiusKm(int km) {
    _radiusKm = km;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  void toggleOnlySwap() {
    _onlySwap = !_onlySwap;
    notifyListeners();
  }

  void setTransactionFilter(TransactionFilter filter) {
    _transactionFilter = filter;
    notifyListeners();
  }

  void selectCategory(GearCategory? category) {
    _selectedCategory = category;
    _dynamicFilters.clear();
    notifyListeners();
  }

  void setDynamicFilter(String key, String value) {
    if (_dynamicFilters[key] == value || value.isEmpty) {
      _dynamicFilters.remove(key);
    } else {
      _dynamicFilters[key] = value;
    }
    notifyListeners();
  }

  void resetAllFilters() {
    _searchQuery = '';
    _onlySwap = false;
    _transactionFilter = TransactionFilter.all;
    _selectedArea = 'All Areas';
    _dynamicFilters.clear();
    _radiusKm = 10;
    notifyListeners();
  }

  Future<void> detectLiveLocation() async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        _gpsStatusMessage =
            'Location services disabled; using ${currentHub.label} hub.';
        notifyListeners();
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _gpsStatusMessage =
            'Location permission declined; using ${currentHub.label} hub.';
        notifyListeners();
        return;
      }

      _livePosition = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
          timeLimit: Duration(seconds: 6),
        ),
      );
      _usingLiveGps = true;
      _gpsStatusMessage =
          'Live GPS active (${_livePosition!.latitude.toStringAsFixed(3)}°N, ${_livePosition!.longitude.toStringAsFixed(3)}°E)';
      notifyListeners();
    } catch (_) {
      _gpsStatusMessage =
          'GPS unavailable in simulator; using ${currentHub.label} hub.';
      notifyListeners();
    }
  }

  Future<void> addListing(GearItem newItem) async {
    GearItem saved = newItem;
    if (newItem.images.isNotEmpty &&
        !newItem.images.first.startsWith('http')) {
      final uploadedUrl = await _supabaseService.uploadPhotoFile(
        localPath: newItem.images.first,
        storageFolder: 'listings',
      );
      saved = newItem.copyWith(images: [uploadedUrl]);
    }

    final persisted = await _supabaseService.createGearListing(saved);
    _listings.insert(0, persisted);
    _selectedCategory = persisted.category;
    _selectedArea = 'All Areas';
    _transactionFilter = TransactionFilter.all;
    _dynamicFilters.clear();
    notifyListeners();
  }

  Future<RazorpayOrderPayload> prepareRazorpayOrder({
    required GearItem item,
    required int durationDays,
    required BookingMode mode,
  }) {
    final saleInt = (item.salePrice ?? 0).round();
    final breakdown = EscrowFeeBreakdown.calculate(
      dailyRate: item.dailyRate,
      durationDays: durationDays,
      securityDeposit: item.securityDeposit,
      mode: mode,
      salePrice: saleInt,
    );
    return _razorpayService.createOrderAndMandate(
      bookingId: 'bk-${DateTime.now().millisecondsSinceEpoch}',
      itemId: item.id,
      rentInr: mode == BookingMode.buy
          ? breakdown.saleTotal
          : breakdown.rentalTotal,
      depositInr: breakdown.securityDeposit,
      lenderUpiId: item.lenderProfile.payoutUpiId,
      borrowerName: currentBorrower.fullName,
      borrowerPhone: currentBorrower.phoneNumber,
    );
  }

  Future<RentalBooking> completeRazorpayEscrowBooking({
    required GearItem item,
    required DateTime startDate,
    required int durationDays,
    required BookingMode mode,
    required bool liabilityAccepted,
    required RazorpayCheckoutResult checkoutResult,
    String swapOfferNote = '',
  }) async {
    if (!currentBorrower.isReceiverVerified) {
      throw StateError(
        'Receiver identity verification must be complete before authorizing escrow.',
      );
    }
    if (!liabilityAccepted) {
      throw StateError(
        'Receiver must accept the 4-point inspection acknowledgment.',
      );
    }
    if (!checkoutResult.success) {
      throw StateError(
        checkoutResult.errorMessage ?? 'Razorpay UPI checkout did not succeed.',
      );
    }

    final saleInt = (item.salePrice ?? 0).round();
    final breakdown = EscrowFeeBreakdown.calculate(
      dailyRate: item.dailyRate,
      durationDays: durationDays,
      securityDeposit: item.securityDeposit,
      mode: mode,
      salePrice: saleInt,
    );

    final pending = RentalBooking(
      id: 'bk-${DateTime.now().millisecondsSinceEpoch}',
      itemId: item.id,
      borrowerId: currentBorrower.id,
      mode: mode,
      startDate: startDate,
      durationDays: mode == BookingMode.buy ? 1 : durationDays,
      rentalAmount: breakdown.rentalTotal,
      saleAmount: breakdown.saleTotal,
      platformFee: breakdown.platformFee,
      totalFee: breakdown.payableNowUpi,
      securityDeposit: breakdown.securityDeposit,
      depositStatus: DepositStatus.pending,
      receiverVerified: currentBorrower.isReceiverVerified,
      liabilityAccepted: liabilityAccepted,
      razorpayOrderId: checkoutResult.orderId,
      razorpayPaymentId: checkoutResult.paymentId,
      razorpayMandateId:
          mode == BookingMode.buy ? null : checkoutResult.mandateId,
      razorpayTransferId: checkoutResult.transferId,
      upiAppUsed: checkoutResult.upiApp,
      swapOfferNote: swapOfferNote,
    );

    final authorized = await _supabaseService.authorizeEscrowBooking(pending);
    _bookingsByItemId[item.id] = authorized;
    notifyListeners();
    return authorized;
  }

  Future<void> saveHandoverReport(HandoverReport report) async {
    final existingBooking = _bookingsByItemId[report.itemId];
    final bookingId = existingBooking?.id ?? report.bookingId;
    await _supabaseService.saveHandoverReport(
      bookingId: bookingId,
      report: report,
    );
    _reportsByItemId[report.itemId] = report;

    if (existingBooking != null) {
      await _razorpayService.releaseHeldRentOnPickup(
        bookingId: bookingId,
        transferId: existingBooking.razorpayTransferId,
      );
      final urls = report.entries.values
          .map((e) => e.remoteUrl ?? e.demoImageUrl ?? e.localFilePath ?? '')
          .where((u) => u.isNotEmpty)
          .toList();
      _bookingsByItemId[report.itemId] = existingBooking.copyWith(
        handoverPhotoUrls: urls,
        rentReleasedToLender: true,
        depositStatus: existingBooking.isPurchase
            ? DepositStatus.released
            : existingBooking.depositStatus,
      );
    }
    notifyListeners();
  }

  Future<RazorpayReleaseResult> completeReturnAndReleaseDeposit({
    required GearItem item,
    required HandoverReport report,
  }) async {
    final existingBooking = _bookingsByItemId[item.id];
    final bookingId = existingBooking?.id ?? report.bookingId;
    final rentAmount = existingBooking?.rentalAmount ?? item.dailyRate * 2;

    await _supabaseService.saveHandoverReport(
      bookingId: bookingId,
      report: report,
    );
    _reportsByItemId[item.id] = report;

    final result = await _razorpayService.releaseDepositAndSettleRent(
      bookingId: bookingId,
      depositInr: item.securityDeposit,
      rentInr: rentAmount,
      mandateId: existingBooking?.razorpayMandateId,
      transferId: existingBooking?.razorpayTransferId,
    );

    if (existingBooking != null) {
      final urls = report.entries.values
          .map((e) => e.remoteUrl ?? e.demoImageUrl ?? e.localFilePath ?? '')
          .where((u) => u.isNotEmpty)
          .toList();
      _bookingsByItemId[item.id] = existingBooking.copyWith(
        depositStatus: DepositStatus.released,
        rentReleasedToLender: true,
        handoverPhotoUrls: urls,
      );
    }

    notifyListeners();
    return result;
  }

  void addBounty({
    required String title,
    required GearCategory category,
    required int maxDailyBudget,
    required String neededDates,
    required String area,
    required String notes,
  }) {
    _bounties.insert(
      0,
      GearBounty(
        id: 'bounty-${DateTime.now().millisecondsSinceEpoch}',
        title: title,
        category: category,
        maxDailyBudget: maxDailyBudget,
        neededDates: neededDates,
        area: area,
        notes: notes,
        createdAtLabel: 'Just now',
      ),
    );
    notifyListeners();
  }
}
