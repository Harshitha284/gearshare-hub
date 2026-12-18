import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:gearshare_hub/main.dart';
import 'package:gearshare_hub/models/gear_item.dart';
import 'package:gearshare_hub/models/rental_booking.dart';
import 'package:gearshare_hub/models/user_profile.dart';
import 'package:gearshare_hub/services/gear_provider.dart';
import 'package:gearshare_hub/widgets/gear_image.dart';

// 1x1 transparent PNG so Image.network succeeds cleanly during widget tests.
final List<int> _transparentPng = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
);

class _MockHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return _MockHttpClient();
  }
}

class _MockHttpClient implements HttpClient {
  @override
  bool autoUncompress = true;

  @override
  Future<HttpClientRequest> getUrl(Uri url) async =>
      _MockHttpClientRequest(fail: url.host.contains('broken'));

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpClientRequest implements HttpClientRequest {
  _MockHttpClientRequest({this.fail = false});

  final bool fail;

  @override
  final HttpHeaders headers = _MockHttpHeaders();

  @override
  Future<HttpClientResponse> close() async =>
      _MockHttpClientResponse(fail: fail);

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _MockHttpHeaders implements HttpHeaders {
  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _MockHttpClientResponse extends Stream<List<int>>
    implements HttpClientResponse {
  _MockHttpClientResponse({this.fail = false});

  final bool fail;

  @override
  int get statusCode => fail ? 404 : 200;

  @override
  int get contentLength => fail ? 0 : _transparentPng.length;

  @override
  HttpClientResponseCompressionState get compressionState =>
      HttpClientResponseCompressionState.notCompressed;

  @override
  StreamSubscription<List<int>> listen(
    void Function(List<int> event)? onData, {
    Function? onError,
    void Function()? onDone,
    bool? cancelOnError,
  }) {
    final data = fail ? const <int>[] : _transparentPng;
    return Stream<List<int>>.value(data).listen(
      onData,
      onError: onError,
      onDone: onDone,
      cancelOnError: cancelOnError,
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  setUpAll(() {
    HttpOverrides.global = _MockHttpOverrides();
  });

  test(
      'Bangalore seed initializes 16 listings and restricts all Laptops & Desktops to Sell Only',
      () {
    final provider = GearProvider();
    expect(provider.visibleListings.length, 16);

    expect(provider.countForCategory(GearCategory.electronics), 2);

    // Electronics sub-filters: Laptops & PCs and Desktops & All-in-Ones are both Sell Only
    provider.selectCategory(GearCategory.electronics);
    expect(provider.visibleListings.length, 2);
    expect(
      provider.visibleListings.every(
        (item) => item.listingMode == ListingMode.sellOnly && !item.isAvailableForRent,
      ),
      isTrue,
    );

    provider.setDynamicFilter('deviceType', 'Laptops & PCs');
    expect(provider.visibleListings.length, 1);
    expect(
      provider.visibleListings.first.title,
      'MacBook Air M2 (16GB RAM, 512GB SSD)',
    );
    expect(provider.visibleListings.first.listingMode, ListingMode.sellOnly);
    expect(provider.visibleListings.first.salePrice, 62000);
    expect(
      provider.visibleListings.first.ownerNote,
      'Factory-reset and signed out of iCloud. Original box and 35W dual USB-C charger included.',
    );
    expect(provider.visibleListings.first.isHighValueGear, isTrue);

    provider.setDynamicFilter('deviceType', 'Desktops & All-in-Ones');
    expect(provider.visibleListings.length, 1);
    expect(provider.visibleListings.first.listingMode, ListingMode.sellOnly);
    expect(provider.visibleListings.first.salePrice, 54000);

    expect(
      GearItem.isSellOnlySubType(
        GearCategory.electronics,
        {'deviceType': 'Laptops & PCs'},
      ),
      isTrue,
    );
    expect(
      GearItem.isSellOnlySubType(
        GearCategory.electronics,
        {'deviceType': 'Desktops & All-in-Ones'},
      ),
      isTrue,
    );
    expect(
      GearItem.isSellOnlySubType(
        GearCategory.electronics,
        {'deviceType': 'Monitors & Displays'},
      ),
      isFalse,
    );

    // Furniture sub-filters & For Sale filter
    provider.selectCategory(GearCategory.furniture);
    expect(provider.visibleListings.length, 2);
    provider.setDynamicFilter('woodMaterial', 'Solid Teak');
    expect(provider.visibleListings.length, 1);
    expect(provider.visibleListings.first.listingMode, ListingMode.sellOnly);
    expect(provider.visibleListings.first.isAvailableForRent, isFalse);
    expect(provider.visibleListings.first.isAvailableForSale, isTrue);

    provider.selectCategory(null);
    provider.setTransactionFilter(TransactionFilter.forSale);
    expect(provider.visibleListings.length, 4); // Study Table, Bookshelf, MacBook Air M2, Desktop Workstation

    provider.setTransactionFilter(TransactionFilter.all);
    provider.selectCategory(GearCategory.dance);
    provider.setSelectedArea('Brookefield');
    expect(provider.visibleListings.length, 0);
    expect(provider.crossAreaFallbackListings.length, 2);
    expect(provider.fallbackAvailableAreas, ['HSR Layout', 'Indiranagar']);
  });

  test(
      'Razorpay split fee breakdown supports Rent (with deposit) and Buy Outright (₹0 deposit)',
      () {
    final rentBreakdown = EscrowFeeBreakdown.calculate(
      dailyRate: 1200,
      durationDays: 3,
      securityDeposit: 6000,
      mode: BookingMode.rent,
    );

    expect(rentBreakdown.rentalTotal, 3600);
    expect(rentBreakdown.platformFee, 12);
    expect(rentBreakdown.payableNowUpi, 3612);
    expect(rentBreakdown.securityDeposit, 6000);

    final buyBreakdown = EscrowFeeBreakdown.calculate(
      dailyRate: 300,
      durationDays: 2,
      securityDeposit: 1200,
      mode: BookingMode.buy,
      salePrice: 6800,
    );

    expect(buyBreakdown.rentalTotal, 0);
    expect(buyBreakdown.saleTotal, 6800);
    expect(buyBreakdown.securityDeposit, 0);
    expect(buyBreakdown.platformFee, 12);
    expect(buyBreakdown.payableNowUpi, 6812);

    expect(UserProfile.isValidUpiId('rohan.frames@okicici'), isTrue);
    expect(UserProfile.isValidUpiId('invalid-upi'), isFalse);
  });

  testWidgets(
      'Area selector triggers Smart Suggestion Banner and switches area on tap',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.byKey(const Key('category-tab-bharatanatyam')),
      find.byKey(const Key('category-tabs-list')),
      const Offset(-150, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('category-tab-bharatanatyam')));
    await tester.pumpAndSettle();

    await tester.dragUntilVisible(
      find.text('Brookefield'),
      find.byKey(const Key('area-selector-list')),
      const Offset(-150, 0),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Brookefield'));
    await tester.pumpAndSettle();

    expect(find.text('SMART AVAILABILITY SUGGESTION'), findsOneWidget);
    expect(
      find.textContaining('No Bharatanatyam Assets available in Brookefield'),
      findsOneWidget,
    );
    expect(find.text('View in Jayanagar'), findsOneWidget);

    await tester.ensureVisible(find.text('View in Jayanagar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('View in Jayanagar'));
    await tester.pumpAndSettle();

    expect(find.text('Full Kempu Temple Jewelry Set'), findsOneWidget);
  });

  testWidgets(
      'Razorpay UPI checkout + liability gate unlocks Pickup Pass & Return triggers refund banner',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    expect(find.text('GearShare'), findsOneWidget);
    expect(find.textContaining('#18, 2nd Floor'), findsNothing);

    await tester.ensureVisible(find.text('Sony A7 IV Full-Frame Hybrid Body'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sony A7 IV Full-Frame Hybrid Body'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Razorpay Buyer & Deposit Protection'),
      250,
    );
    expect(find.text('GearShare Platform Fee'), findsOneWidget);
    expect(find.text('₹12'), findsOneWidget);
    expect(find.text('Razorpay Buyer & Deposit Protection'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Receiver Verification & Damage Protection'),
      250,
    );

    await tester.tap(
      find.textContaining(
        'I agree to the 4-point photo handover inspection',
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pay via Razorpay UPI & Block Deposit'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulate Razorpay UPI & Mandate Success'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('PICKUP PASS UNLOCKED'),
      -250,
    );
    expect(find.text('PICKUP PASS UNLOCKED'), findsOneWidget);
    expect(find.textContaining('#18, 2nd Floor, 7th Cross'), findsOneWidget);
    expect(find.text('Open in Google Maps'), findsOneWidget);

    await tester.tap(find.text('Return Inspection & Deposit Release'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Auto-Fill Demo Photos'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('4/4 Verified'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('4/4 Verified'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Flaws Log'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('Flaws Log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flaws Log'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirm Return & Release Deposit'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Safe Return Verified — ₹7500 UPI Mandate Unblocked & Refund Initiated to Borrower; ₹3300 Released to Lender.',
      ),
      findsOneWidget,
    );
  });

  testWidgets(
      'Dual Rent/Buy furniture flow supports Buy Outright escrow and Ownership Transfer inspection',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    // Filter feed by For Sale
    await tester.tap(find.text('For Sale'));
    await tester.pumpAndSettle();

    expect(find.text('FOR SALE'), findsWidgets);

    await tester.scrollUntilVisible(
      find.text('Solid Sheesham Wood Study Table + Chair'),
      250,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    expect(find.text('RENT / BUY'), findsWidgets);
    await tester.tap(find.text('Solid Sheesham Wood Study Table + Chair'));
    await tester.pumpAndSettle();

    // Switch to Buy Outright
    await tester.scrollUntilVisible(find.text('Buy Outright'), 200);
    await tester.tap(find.text('Buy Outright'));
    await tester.pumpAndSettle();

    expect(find.text('Rental Duration'), findsNothing);
    expect(find.text('BUY ESCROW BREAKDOWN'), findsOneWidget);
    expect(find.textContaining('₹0 Deposit Required'), findsOneWidget);

    // Owner's Important Note is highlighted right above the confirmation checkbox
    await tester.scrollUntilVisible(
      find.text("OWNER'S IMPORTANT NOTE"),
      200,
    );
    expect(find.text("OWNER'S IMPORTANT NOTE"), findsOneWidget);
    expect(
      find.textContaining('Porter mini-truck or SUV'),
      findsOneWidget,
    );

    // Tick mandatory handover acknowledgment & complete Razorpay Buy Escrow
    await tester.scrollUntilVisible(
      find.textContaining('I agree to the 4-point photo handover inspection'),
      200,
    );
    await tester.ensureVisible(
      find.textContaining('I agree to the 4-point photo handover inspection'),
    );
    await tester.pumpAndSettle();
    await tester.tap(
      find.textContaining('I agree to the 4-point photo handover inspection'),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pay via Razorpay UPI & Buy'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Simulate Razorpay UPI & Mandate Success'));
    await tester.pumpAndSettle();

    // Launch Pickup & Ownership Transfer Inspection
    await tester.tap(find.text('Pickup & Ownership Transfer'));
    await tester.pumpAndSettle();

    expect(find.text('Pickup & Ownership Transfer Inspection'), findsOneWidget);
    expect(find.text("Owner's Important Note"), findsOneWidget);
    expect(find.textContaining('Porter mini-truck or SUV'), findsOneWidget);
    await tester.tap(find.text('Auto-Fill Demo Photos'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Flaws Log'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Flaws Log'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Confirm Pickup & Transfer Ownership'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining(
        "Ownership Transfer Verified — ₹6800 Released to Seller's UPI",
      ),
      findsOneWidget,
    );
  });

  test('evaluatePricing flags unusually high deposits and daily rents without blocking',
      () {
    // Reasonable camera pricing -> no warnings
    final ok = GearItem.evaluatePricing(
      category: GearCategory.camera,
      listingMode: ListingMode.rentOnly,
      dailyRate: 1650,
      securityDeposit: 7500,
      estimatedReplacementValue: 180000,
    );
    expect(ok.hasAnyWarning, isFalse);

    // Non-camera deposit > ₹5,000 triggers warning
    final highNonCam = GearItem.evaluatePricing(
      category: GearCategory.furniture,
      listingMode: ListingMode.rentOnly,
      dailyRate: 800,
      securityDeposit: 6000,
    );
    expect(highNonCam.depositTooHigh, isTrue);

    // Deposit > 8x daily rent & daily rent > 12% of replacement value
    final overBoth = GearItem.evaluatePricing(
      category: GearCategory.camera,
      listingMode: ListingMode.rentOnly,
      dailyRate: 1500,
      securityDeposit: 3000,
      estimatedReplacementValue: 10000,
    );
    expect(overBoth.depositTooHigh, isTrue);
    expect(overBoth.dailyRentTooHigh, isTrue);
  });

  testWidgets(
      'ListGearScreen allows owner-controlled pricing, live warnings & ownerNote',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('List Gear'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Rent or Sell'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Rent or Sell'));
    await tester.pumpAndSettle();

    expect(find.text('Selling Price (₹) *'), findsOneWidget);
    expect(find.text('Daily Rent (₹/day) *'), findsOneWidget);
    expect(find.text('Refundable Security Deposit (₹) *'), findsOneWidget);

    // Trigger live reasonableness warnings (deposit > 20% & rent > 12% of ₹10,000)
    await tester.enterText(
      find.widgetWithText(
        TextFormField,
        'Estimated Item Replacement Value (₹) — Optional',
      ),
      '10000',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Daily Rent (₹/day) *'),
      '1500',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Refundable Security Deposit (₹) *'),
      '3000',
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Reasonableness Tip: High deposits often discourage'),
      findsOneWidget,
    );
    expect(
      find.textContaining('Pricing Tip: Borrowers usually prefer daily rates'),
      findsOneWidget,
    );

    // Owner's Important Note field is present
    await tester.scrollUntilVisible(
      find.text('Important Note for Borrowers / Buyers (Optional)'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.text('Important Note for Borrowers / Buyers (Optional)'),
      findsOneWidget,
    );

    // Switch to Sell Only hides Daily Rent & Deposit inputs
    await tester.scrollUntilVisible(
      find.text('Sell Only'),
      -200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Sell Only'));
    await tester.pumpAndSettle();

    expect(find.text('Selling Price (₹) *'), findsOneWidget);
    expect(find.text('Daily Rent (₹/day) *'), findsNothing);
  });

  testWidgets(
      'ListGearScreen enforces Sell Only for Electronics -> Laptops & Desktops and unlocks for Monitors',
      (WidgetTester tester) async {
    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('List Gear'));
    await tester.pumpAndSettle();

    // Select Electronics category (defaults to Laptops & PCs)
    await tester.scrollUntilVisible(
      find.text('💻 Electronics'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(find.text('💻 Electronics'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('💻 Electronics'));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('For personal data privacy and hardware safety'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(
      find.textContaining('For personal data privacy and hardware safety'),
      findsOneWidget,
    );
    expect(find.text('Rent Only'), findsNothing);
    expect(find.text('Rent or Sell'), findsNothing);
    expect(find.text('Selling Price (₹) *'), findsOneWidget);
    expect(find.text('Daily Rent (₹/day) *'), findsNothing);
    expect(find.text('Refundable Security Deposit (₹) *'), findsNothing);

    // Switch Device Type to Desktops & All-in-Ones -> still strictly Sell Only
    await tester.scrollUntilVisible(
      find.text('Laptops & PCs'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Laptops & PCs'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Desktops & All-in-Ones').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.textContaining('For personal data privacy and hardware safety'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rent Only'), findsNothing);
    expect(find.text('Rent or Sell'), findsNothing);
    expect(find.text('Selling Price (₹) *'), findsOneWidget);
    expect(find.text('Daily Rent (₹/day) *'), findsNothing);
    expect(find.text('Refundable Security Deposit (₹) *'), findsNothing);

    // Switch Device Type to Monitors & Displays -> Rent or Sell unlocks
    await tester.scrollUntilVisible(
      find.text('Desktops & All-in-Ones'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Desktops & All-in-Ones'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Monitors & Displays').last);
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Rent or Sell'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Rent Only'), findsOneWidget);
    expect(find.text('Rent or Sell'), findsOneWidget);
    expect(
      find.textContaining('For personal data privacy and hardware safety'),
      findsNothing,
    );
  });

  testWidgets(
      'Profile Legal Hub, Preview Mode toggle, and Delete Account flow work cleanly',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    // Open "How GearShare Protects You" quick-guide modal from home banner
    expect(
      find.textContaining('How GearShare Protects You'),
      findsOneWidget,
    );
    await tester.tap(find.text('Guide'));
    await tester.pumpAndSettle();
    expect(find.text('Got It'), findsOneWidget);
    await tester.tap(find.text('Got It'));
    await tester.pumpAndSettle();

    // Navigate to Profile, Safety & Legal Hub
    await tester.tap(find.byKey(const Key('profile-hub-btn')));
    await tester.pumpAndSettle();

    expect(find.text('Profile, Safety & Legal Hub'), findsOneWidget);
    expect(find.text('Govt ID + Selfie Liveness Verified'), findsOneWidget);

    // Open Privacy Policy viewer
    await tester.scrollUntilVisible(
      find.text('Privacy Policy'),
      150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Privacy Policy'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Residential Address Gating'), findsOneWidget);
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();

    // Check remaining mandatory legal entries exist
    expect(find.text('Terms of Service & Community Guidelines'), findsOneWidget);
    expect(find.text('Escrow, Security Deposit & Refund Policy'), findsOneWidget);
    expect(find.text('Contact & Grievance Support'), findsOneWidget);

    // Toggle Demo Seed Listings (Preview Mode) off and verify live empty state
    await tester.scrollUntilVisible(
      find.text('Demo Seed Listings (Preview Mode)'),
      -150,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();

    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(
      find.text('Live Launch Feed — No Community Listings Yet'),
      findsOneWidget,
    );

    // Re-open Profile Hub and execute Delete Account & Personal Data
    await tester.tap(find.byKey(const Key('profile-hub-btn')));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Delete Account & Personal Data'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Delete Account & Personal Data'));
    await tester.pumpAndSettle();

    expect(find.text('Delete Account & Personal Data?'), findsOneWidget);
    await tester.tap(find.text('Confirm Delete'));
    await tester.pumpAndSettle();

    expect(find.text('Account & Personal Data Deleted'), findsOneWidget);
  });

  testWidgets('Report Listing flow flags item with safety snackbar',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(const GearShareApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sony A7 IV Full-Frame Hybrid Body'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Report Listing'));
    await tester.pumpAndSettle();
    expect(find.text('Report Listing or Safety Issue'), findsOneWidget);

    await tester.tap(find.text('Submit Safety Report'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Listing reported to GearShare Safety Team'),
      findsOneWidget,
    );
  });

  testWidgets('GearImage renders styled category placeholder on image error',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 240,
            height: 160,
            child: GearImage(
              imageSource: 'https://broken.gearshare.invalid/missing.jpg',
              category: GearCategory.camera,
              fallbackLabel: 'Sony E',
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.photo_camera_outlined), findsOneWidget);
    expect(find.textContaining('Sony E'), findsOneWidget);
  });
}
