import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/gear_item.dart';
import '../models/rental_booking.dart';
import '../models/user_profile.dart';
import '../services/gear_provider.dart';
import '../services/razorpay_service.dart';
import '../widgets/gear_image.dart';
import '../widgets/price_breakdown_card.dart';
import '../widgets/residential_address_card.dart';
import 'handover_screen.dart';

class ItemDetailScreen extends StatefulWidget {
  final GearItem item;

  const ItemDetailScreen({
    super.key,
    required this.item,
  });

  @override
  State<ItemDetailScreen> createState() => _ItemDetailScreenState();
}

class _ItemDetailScreenState extends State<ItemDetailScreen> {
  late BookingMode _mode = widget.item.listingMode == ListingMode.sellOnly
      ? BookingMode.buy
      : BookingMode.rent;
  DateTime _startDate = DateTime.now().add(const Duration(days: 1));
  int _durationDays = 2;
  final TextEditingController _swapOfferController = TextEditingController();
  bool _liabilityAccepted = false;
  bool _authorizing = false;

  static final NumberFormat _inrFormat = NumberFormat('#,##,###', 'en_IN');

  @override
  void dispose() {
    _swapOfferController.dispose();
    super.dispose();
  }

  Future<void> _pickStartDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _startDate,
      firstDate: now,
      lastDate: now.add(const Duration(days: 90)),
    );
    if (picked != null) {
      setState(() => _startDate = picked);
    }
  }

  Future<void> _openReportListingSheet(GearProvider provider) async {
    const reasons = [
      'Suspicious or misleading pricing',
      'Prohibited or unsafe item',
      'Misleading photos or description',
      'Suspected counterfeit / fraud',
    ];
    String selectedReason = reasons.first;

    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.flag_rounded,
                        color: Color(0xFFDC2626),
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Report Listing or Safety Issue',
                          style: TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Help keep GearShare safe. Select why this listing violates our community guidelines:',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 10),
                  ...reasons.map((reason) {
                    final selected = selectedReason == reason;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      dense: true,
                      leading: Icon(
                        selected
                            ? Icons.radio_button_checked_rounded
                            : Icons.radio_button_off_rounded,
                        color: selected
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF94A3B8),
                      ),
                      title: Text(
                        reason,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onTap: () =>
                          setSheetState(() => selectedReason = reason),
                    );
                  }),
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: () {
                        provider.reportListing(
                          itemId: widget.item.id,
                          reason: selectedReason,
                        );
                        Navigator.of(sheetCtx).pop();
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Color(0xFF0F172A),
                            content: Text(
                              'Listing reported to GearShare Safety Team. Thank you for keeping the community safe.',
                            ),
                          ),
                        );
                      },
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFDC2626),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                      child: const Text('Submit Safety Report'),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _openRazorpayCheckoutSheet(GearProvider provider) async {
    if (!provider.currentBorrower.isReceiverVerified || !_liabilityAccepted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          backgroundColor: Color(0xFFB45309),
          content: Text(
            'Complete Receiver Verification and tick the damage responsibility checkbox first.',
          ),
        ),
      );
      return;
    }

    setState(() => _authorizing = true);
    final order = await provider.prepareRazorpayOrder(
      item: widget.item,
      durationDays: _durationDays,
      mode: _mode,
    );
    if (!mounted) return;
    setState(() => _authorizing = false);

    String selectedUpiApp = 'GPay';
    final customUpiController = TextEditingController();

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final payableInr = (order.payableNowPaise / 100).round();
            final depositInr = (order.depositPaise / 100).round();

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                24 + MediaQuery.of(ctx).viewInsets.bottom,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Row(
                          children: [
                            Icon(
                              Icons.account_balance_wallet_rounded,
                              color: Color(0xFF1D4ED8),
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Flexible(
                              child: Text(
                                'Razorpay UPI & Deposit Mandate',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          RazorpayService.hasLiveKey ? 'LIVE TEST KEY' : 'DEMO MODE',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1D4ED8),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),

                  // Order & Mandate Summary
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8FAFC),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _mode == BookingMode.buy
                                    ? 'Payable Now via UPI (Sale + ₹12 Fee)'
                                    : 'Payable Now via UPI (Rent + ₹12 Fee)',
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '₹${_inrFormat.format(payableInr)}',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                _mode == BookingMode.buy
                                    ? 'Deposit Mandate (Buy Outright)'
                                    : 'UPI Mandate Block (₹0 debited)',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF047857),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              _mode == BookingMode.buy
                                  ? '₹0 Deposit Required'
                                  : '₹${_inrFormat.format(depositInr)}',
                              style: const TextStyle(
                                fontSize: 13.5,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Order: ${order.orderId} • Lender Escrow Split: ${widget.item.lenderProfile.payoutUpiId}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),

                  const Text(
                    'Select UPI App or Enter UPI ID',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: ['GPay', 'PhonePe', 'Paytm', 'UPI ID'].map((app) {
                      final active = selectedUpiApp == app;
                      return ChoiceChip(
                        label: Text(app),
                        selected: active,
                        selectedColor: const Color(0xFF1D4ED8),
                        labelStyle: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? Colors.white : const Color(0xFF334155),
                        ),
                        onSelected: (_) =>
                            setSheetState(() => selectedUpiApp = app),
                      );
                    }).toList(),
                  ),
                  if (selectedUpiApp == 'UPI ID') ...[
                    const SizedBox(height: 10),
                    TextField(
                      controller: customUpiController,
                      decoration: InputDecoration(
                        labelText: 'Your UPI ID',
                        hintText: 'aditi.rao@okicici',
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),

                  if (RazorpayService.hasLiveKey) ...[
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          provider.razorpayService.openNativeUpiCheckout(
                            order: order,
                            itemTitle: widget.item.title,
                            borrowerPhone: provider.currentBorrower.phoneNumber,
                            borrowerEmail: 'borrower@gearshare.in',
                            onComplete: (result) async {
                              if (!result.success) {
                                if (!mounted) return;
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    backgroundColor: const Color(0xFFDC2626),
                                    content: Text(
                                      result.errorMessage ??
                                          'Razorpay payment failed.',
                                    ),
                                  ),
                                );
                                return;
                              }
                              await provider.completeRazorpayEscrowBooking(
                                item: widget.item,
                                startDate: _startDate,
                                durationDays: _durationDays,
                                mode: _mode,
                                liabilityAccepted: _liabilityAccepted,
                                checkoutResult: result,
                                swapOfferNote:
                                    _swapOfferController.text.trim(),
                              );
                              if (sheetCtx.mounted) {
                                Navigator.of(sheetCtx).pop();
                              }
                            },
                          );
                        },
                        icon: const Icon(Icons.payment_rounded, size: 17),
                        label: Text(
                          'Open Razorpay UPI Sheet • ₹${_inrFormat.format(payableInr)}',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          padding: const EdgeInsets.symmetric(vertical: 13),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],

                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: () async {
                        final label = selectedUpiApp == 'UPI ID' &&
                                customUpiController.text.trim().isNotEmpty
                            ? customUpiController.text.trim()
                            : '$selectedUpiApp UPI';
                        final simResult = await provider.razorpayService
                            .simulateUpiAndMandateSuccess(
                          order: order,
                          upiApp: label,
                        );
                        await provider.completeRazorpayEscrowBooking(
                          item: widget.item,
                          startDate: _startDate,
                          durationDays: _durationDays,
                          mode: _mode,
                          liabilityAccepted: _liabilityAccepted,
                          checkoutResult: simResult,
                          swapOfferNote: _swapOfferController.text.trim(),
                        );
                        if (sheetCtx.mounted) {
                          Navigator.of(sheetCtx).pop();
                        }
                        if (!mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            backgroundColor: Color(0xFF059669),
                            content: Text(
                              'Razorpay UPI paid & deposit mandate blocked! Pickup Pass unlocked.',
                            ),
                          ),
                        );
                      },
                      icon: const Icon(Icons.verified_rounded, size: 17),
                      label: const Text(
                        'Simulate Razorpay UPI & Mandate Success',
                      ),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFF059669),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );

    customUpiController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GearProvider>();
    final borrower = provider.currentBorrower;
    final booking = provider.bookingForItem(widget.item.id);
    final isUnlocked = booking?.isAddressUnlocked ?? false;
    final canAuthorize =
        !isUnlocked && borrower.isReceiverVerified && _liabilityAccepted;

    final dateFmt = DateFormat('EEE, d MMM');
    final endDate = _startDate.add(Duration(days: _durationDays - 1));
    final imageSrc = widget.item.primaryImage;
    final isReported = provider.isListingReported(widget.item.id);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        title: Text(
          '${widget.item.category.emoji} ${widget.item.category.shortLabel}',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0F172A),
          ),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 6),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  widget.item.serialNumber,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ),
          ),
          TextButton.icon(
            onPressed: () => _openReportListingSheet(provider),
            icon: Icon(
              Icons.flag_outlined,
              size: 16,
              color: isReported
                  ? const Color(0xFFDC2626)
                  : const Color(0xFF64748B),
            ),
            label: Text(
              isReported ? 'Reported' : 'Report Listing',
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: isReported
                    ? const Color(0xFFDC2626)
                    : const Color(0xFF64748B),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 120),
        children: [
          // Hero Photo
          ClipRRect(
            borderRadius: BorderRadius.circular(20),
            child: AspectRatio(
              aspectRatio: 16 / 10,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  GearImage(
                    imageSource: imageSrc,
                    category: widget.item.category,
                    fallbackLabel: widget.item.category.label,
                  ),
                  Positioned(
                    bottom: 12,
                    left: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xD90F172A),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_on_rounded,
                            size: 14,
                            color: Color(0xFFFB923C),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${widget.item.locality} • ${widget.item.distanceKm.toStringAsFixed(1)} km away',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),

          // Verified Residential Badge & High-Value Protection Badge
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.verified_user_rounded,
                      size: 15,
                      color: Color(0xFF059669),
                    ),
                    SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        'Verified Residential Address (Govt ID Authenticated)',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (widget.item.isHighValueGear)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: const Color(0xFFFDE68A)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.security_rounded,
                        size: 14,
                        color: Color(0xFFD97706),
                      ),
                      SizedBox(width: 5),
                      Flexible(
                        child: Text(
                          'High-Value Gear • Govt ID + Selfie & 4-Photo Check-In Required',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF92400E),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),

          Text(
            widget.item.title,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            widget.item.condition,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            widget.item.description,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.5,
              color: Color(0xFF334155),
            ),
          ),
          const SizedBox(height: 16),

          // Gated Residential Address Card (Protected -> Unlocked Pickup Pass)
          ResidentialAddressCard(
            item: widget.item,
            booking: booking,
          ),
          const SizedBox(height: 18),

          // Spec Tags
          const Text(
            'TECHNICAL SPECS',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.7,
              color: Color(0xFF64748B),
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: widget.item.specTags.map((tag) {
              return Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  tag,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),

          // Included Kit
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8F7F4),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.inventory_2_outlined,
                      size: 16,
                      color: Color(0xFFEA580C),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'INCLUDED IN HANDOVER KIT',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: Color(0xFF475569),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...widget.item.includedItems.map(
                  (kit) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.check_circle_rounded,
                          size: 15,
                          color: Color(0xFF059669),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            kit,
                            style: const TextStyle(
                              fontSize: 12.5,
                              color: Color(0xFF334155),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Lender Profile Card
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 20,
                      backgroundColor: const Color(0xFF0F172A),
                      child: Text(
                        widget.item.lenderProfile.initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.item.lenderProfile.fullName,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            '★ ${widget.item.lenderProfile.rating.toStringAsFixed(1)} • ${widget.item.lenderProfile.completedHandovers} handovers • Replies ${widget.item.lenderProfile.responseTime}',
                            style: const TextStyle(
                              fontSize: 11.5,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (widget.item.swapOpen &&
                    widget.item.swapWishlist.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      'Open to Swap: ${widget.item.swapWishlist}',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 18),

          // Rent vs Buy Outright vs Swap Switcher
          if (widget.item.hasDualOption || widget.item.swapOpen) ...[
            SegmentedButton<BookingMode>(
              segments: [
                if (widget.item.isAvailableForRent)
                  const ButtonSegment(
                    value: BookingMode.rent,
                    label: Text('Rent This Item'),
                    icon: Icon(Icons.payments_outlined, size: 16),
                  ),
                if (widget.item.isAvailableForSale)
                  const ButtonSegment(
                    value: BookingMode.buy,
                    label: Text('Buy Outright'),
                    icon: Icon(Icons.shopping_bag_outlined, size: 16),
                  ),
                if (widget.item.swapOpen && !widget.item.hasDualOption)
                  const ButtonSegment(
                    value: BookingMode.swap,
                    label: Text('Propose Gear Swap'),
                    icon: Icon(Icons.swap_horiz_rounded, size: 16),
                  ),
              ],
              selected: {_mode},
              onSelectionChanged: (selection) {
                setState(() => _mode = selection.first);
              },
            ),
            const SizedBox(height: 14),
          ],

          if (_mode == BookingMode.swap) ...[
            TextField(
              controller: _swapOfferController,
              decoration: InputDecoration(
                labelText: 'Gear offered in exchange',
                hintText: widget.item.swapWishlist.isNotEmpty
                    ? 'e.g., ${widget.item.swapWishlist}'
                    : 'Describe your swap item',
                filled: true,
                fillColor: const Color(0xFFFFFBEB),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Rental Duration Selector (hidden in Buy Outright mode)
          if (_mode != BookingMode.buy) ...[
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.calendar_month_rounded,
                            size: 18,
                            color: Color(0xFFEA580C),
                          ),
                          SizedBox(width: 6),
                          Text(
                            'Rental Duration',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: _pickStartDate,
                        child: Text(
                          '${dateFmt.format(_startDate)} → ${dateFmt.format(endDate)}',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEA580C),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Wrap(
                        spacing: 6,
                        children: [2, 3, 5, 7].map((days) {
                          final selected = _durationDays == days;
                          return ChoiceChip(
                            label: Text('${days}d'),
                            selected: selected,
                            onSelected: (_) =>
                                setState(() => _durationDays = days),
                          );
                        }).toList(),
                      ),
                      Row(
                        children: [
                          IconButton.filledTonal(
                            onPressed: _durationDays > 1
                                ? () => setState(() => _durationDays--)
                                : null,
                            icon: const Icon(Icons.remove, size: 16),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10),
                            child: Text(
                              '$_durationDays ${_durationDays == 1 ? 'day' : 'days'}',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                fontSize: 13,
                              ),
                            ),
                          ),
                          IconButton.filledTonal(
                            onPressed: _durationDays < 14
                                ? () => setState(() => _durationDays++)
                                : null,
                            icon: const Icon(Icons.add, size: 16),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Split Fee / Buy Escrow Breakdown Card & Protected Deposit Card
          PriceBreakdownCard(
            dailyRate: widget.item.dailyRate,
            durationDays: _durationDays,
            securityDeposit: widget.item.securityDeposit,
            salePrice: (widget.item.salePrice ?? 0).round(),
            mode: _mode,
          ),
          const SizedBox(height: 16),

          // Owner's Important Note Callout Card (right above confirmation checkbox)
          if (widget.item.ownerNote != null &&
              widget.item.ownerNote!.trim().isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFF59E0B), width: 1.4),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(
                      Icons.sticky_note_2_rounded,
                      size: 18,
                      color: Color(0xFFD97706),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          "OWNER'S IMPORTANT NOTE",
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.7,
                            color: Color(0xFF92400E),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.item.ownerNote!.trim(),
                          style: const TextStyle(
                            fontSize: 13,
                            height: 1.45,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF451A03),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Strict Receiver Verification & Damage Protection Section
          _ReceiverVerificationSection(
            borrower: borrower,
            liabilityAccepted: isUnlocked ? true : _liabilityAccepted,
            lockedAfterUnlock: isUnlocked,
            onLiabilityChanged: (checked) {
              setState(() => _liabilityAccepted = checked);
            },
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
          decoration: const BoxDecoration(
            color: Colors.white,
            border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
          ),
          child: Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () {
                    final isPurchaseFlow =
                        (booking?.isPurchase ?? false) ||
                            _mode == BookingMode.buy;
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => HandoverScreen(
                          item: widget.item,
                          initialMode: isPurchaseFlow
                              ? HandoverMode.ownershipTransfer
                              : HandoverMode.pickup,
                        ),
                      ),
                    );
                  },
                  icon: const Icon(
                    Icons.camera_alt_outlined,
                    size: 17,
                    color: Color(0xFFEA580C),
                  ),
                  label: const Text('Start Handover Check-In'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    textStyle: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: isUnlocked
                    ? FilledButton.icon(
                        onPressed: () {
                          final isPurchaseFlow =
                              (booking?.isPurchase ?? false) ||
                                  _mode == BookingMode.buy;
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => HandoverScreen(
                                item: widget.item,
                                initialMode: isPurchaseFlow
                                    ? HandoverMode.ownershipTransfer
                                    : HandoverMode.returnInspection,
                              ),
                            ),
                          );
                        },
                        icon: Icon(
                          (booking?.isPurchase ?? false)
                              ? Icons.verified_rounded
                              : Icons.assignment_return_rounded,
                          size: 17,
                        ),
                        label: Text(
                          (booking?.isPurchase ?? false)
                              ? 'Pickup & Ownership Transfer'
                              : 'Return Inspection & Deposit Release',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      )
                    : FilledButton.icon(
                        onPressed: (canAuthorize && !_authorizing)
                            ? () => _openRazorpayCheckoutSheet(provider)
                            : null,
                        icon: const Icon(Icons.account_balance_wallet_rounded,
                            size: 17),
                        label: Text(
                          _authorizing
                              ? 'Creating Order...'
                              : _mode == BookingMode.buy
                                  ? 'Pay via Razorpay UPI & Buy'
                                  : 'Pay via Razorpay UPI & Block Deposit',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF1D4ED8),
                          disabledBackgroundColor: const Color(0xFFCBD5E1),
                          disabledForegroundColor: const Color(0xFF64748B),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            vertical: 13,
                            horizontal: 10,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                          textStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ReceiverVerificationSection extends StatelessWidget {
  final UserProfile borrower;
  final bool liabilityAccepted;
  final bool lockedAfterUnlock;
  final ValueChanged<bool> onLiabilityChanged;

  const _ReceiverVerificationSection({
    required this.borrower,
    required this.liabilityAccepted,
    required this.lockedAfterUnlock,
    required this.onLiabilityChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: liabilityAccepted
              ? const Color(0xFF10B981)
              : const Color(0xFFCBD5E1),
          width: liabilityAccepted ? 1.5 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Expanded(
                child: Row(
                  children: [
                    Icon(
                      Icons.shield_rounded,
                      size: 18,
                      color: Color(0xFF059669),
                    ),
                    SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Receiver Verification & Damage Protection',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  borrower.fullName,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF047857),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _VerificationCheckRow(
            icon: Icons.face_retouching_natural_rounded,
            label: 'Govt ID & Live Selfie Liveness Match',
            badgeText:
                borrower.verifiedGovtId && borrower.selfieLivenessVerified
                    ? 'Verified ✓'
                    : 'Pending',
          ),
          const SizedBox(height: 8),
          _VerificationCheckRow(
            icon: Icons.phonelink_lock_rounded,
            label: 'OTP-Verified Phone Number',
            badgeText:
                borrower.otpPhoneVerified ? 'Verified ✓' : 'Pending',
          ),
          const SizedBox(height: 8),
          _VerificationCheckRow(
            icon: Icons.workspace_premium_rounded,
            label: 'Damage-Free Return Score',
            badgeText:
                '${borrower.damageFreeScore.toStringAsFixed(1)} ★ • ${borrower.damageHistoryLabel}',
          ),
          const SizedBox(height: 12),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          const SizedBox(height: 8),
          Material(
            color: Colors.transparent,
            child: CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              activeColor: const Color(0xFF059669),
              value: liabilityAccepted,
              onChanged: lockedAfterUnlock
                  ? null
                  : (val) => onLiabilityChanged(val ?? false),
              title: const Text(
                'I agree to the 4-point photo handover inspection and take full responsibility for any damage or missing accessories.',
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
            ),
          ),
          if (!liabilityAccepted && !lockedAfterUnlock)
            const Padding(
              padding: EdgeInsets.only(top: 2),
              child: Text(
                'Required: Accept damage responsibility above to enable Razorpay UPI Checkout and unlock exact address.',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFB45309),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _VerificationCheckRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String badgeText;

  const _VerificationCheckRow({
    required this.icon,
    required this.label,
    required this.badgeText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 16, color: const Color(0xFF059669)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: Color(0xFF334155),
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: Text(
            badgeText,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w700,
              color: Color(0xFF047857),
            ),
          ),
        ),
      ],
    );
  }
}
