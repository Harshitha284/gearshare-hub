import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

import '../models/gear_item.dart';
import '../models/user_profile.dart';
import '../services/gear_provider.dart';
import '../widgets/gear_image.dart';

class ListGearScreen extends StatefulWidget {
  const ListGearScreen({super.key});

  @override
  State<ListGearScreen> createState() => _ListGearScreenState();
}

class _ListGearScreenState extends State<ListGearScreen> {
  final _formKey = GlobalKey<FormState>();
  final _picker = ImagePicker();

  GearCategory _category = GearCategory.camera;
  ListingMode _listingMode = ListingMode.rentOnly;
  final Map<String, String> _selectedAttributes = {
    'mount': 'Nikon Z',
    'type': 'Zoom',
  };

  final _titleController = TextEditingController();
  final _subtitleController = TextEditingController();
  final _serialController = TextEditingController(text: 'SN-GS-84920');
  final _dailyRateController = TextEditingController(text: '450');
  final _replacementValueController = TextEditingController();
  final _depositController = TextEditingController(text: '1200');
  final _salePriceController = TextEditingController(text: '8500');
  final _ownerNoteController = TextEditingController();
  final _localityController = TextEditingController(text: 'Jayanagar 4th Block');
  final _fullAddressController = TextEditingController(
    text: '#28, 9th Main, 30th Cross, Jayanagar 4th Block, Bengaluru 560011',
  );
  final _payoutUpiController = TextEditingController(text: 'member@okaxis');
  final _swapWishlistController = TextEditingController();

  int? _suggestedDeposit;
  bool _swapOpen = true;
  String? _pickedImagePath;
  bool _submitting = false;

  static const Map<GearCategory, String> _categoryDefaultImages = {
    GearCategory.camera:
        'https://images.unsplash.com/photo-1502920917128-1aa500764cbd?auto=format&fit=crop&w=1000&q=80',
    GearCategory.camping:
        'https://images.unsplash.com/photo-1478131143081-80f7f84ca84d?auto=format&fit=crop&w=1000&q=80',
    GearCategory.boardgames:
        'https://images.unsplash.com/photo-1585504198199-20277593b94f?auto=format&fit=crop&w=1000&q=80',
    GearCategory.audio:
        'https://images.unsplash.com/photo-1514320291840-2e0a9bf2a9ae?auto=format&fit=crop&w=1000&q=80',
    GearCategory.bharatanatyam:
        'https://images.unsplash.com/photo-1610030469983-98e550d6193c?auto=format&fit=crop&w=1000&q=80',
    GearCategory.dance:
        'https://images.unsplash.com/photo-1508700929628-666bc8bd84ea?auto=format&fit=crop&w=1000&q=80',
    GearCategory.electronics:
        'https://images.unsplash.com/photo-1527443224154-c4a3942d3acf?auto=format&fit=crop&w=1000&q=80',
    GearCategory.furniture:
        'https://images.unsplash.com/photo-1518455027359-f3f8164ba6bd?auto=format&fit=crop&w=1000&q=80',
  };

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _serialController.dispose();
    _dailyRateController.dispose();
    _replacementValueController.dispose();
    _depositController.dispose();
    _salePriceController.dispose();
    _ownerNoteController.dispose();
    _localityController.dispose();
    _fullAddressController.dispose();
    _payoutUpiController.dispose();
    _swapWishlistController.dispose();
    super.dispose();
  }

  void _onReplacementValueChanged(String value) {
    final parsed = int.tryParse(value.trim());
    if (parsed == null || parsed <= 0) {
      setState(() => _suggestedDeposit = null);
      return;
    }
    setState(() {
      _suggestedDeposit = GearItem.calculateSuggestedDeposit(parsed);
    });
  }

  void _onCategoryChanged(GearCategory category) {
    setState(() {
      _category = category;
      _selectedAttributes.clear();
      for (final group in category.filterGroups) {
        _selectedAttributes[group.key] = group.options.first;
      }
      if (GearItem.isSellOnlySubType(_category, _selectedAttributes)) {
        _listingMode = ListingMode.sellOnly;
        _swapOpen = false;
      }
    });
  }

  Future<void> _pickPhoto(ImageSource source) async {
    try {
      final file = await _picker.pickImage(source: source, imageQuality: 80);
      if (file != null) {
        setState(() => _pickedImagePath = file.path);
      }
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Camera unavailable on simulator; using category photo.'),
        ),
      );
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _submitting = true);

    final provider = context.read<GearProvider>();
    final specs = _selectedAttributes.values.where((v) => v.isNotEmpty).toList();

    final effectiveMode =
        GearItem.isSellOnlySubType(_category, _selectedAttributes)
            ? ListingMode.sellOnly
            : _listingMode;
    final showRent = effectiveMode != ListingMode.sellOnly;
    final showSale = effectiveMode != ListingMode.rentOnly;

    final item = GearItem(
      id: 'gear-usr-${DateTime.now().millisecondsSinceEpoch}',
      category: _category,
      listingMode: effectiveMode,
      title: _titleController.text.trim(),
      subtitle: _subtitleController.text.trim().isEmpty
          ? 'Community verified hobby equipment'
          : _subtitleController.text.trim(),
      description:
          'Listed by a Govt ID authenticated local community member. Exact residential street address stays hidden until escrow payment is authorized.',
      condition: 'Newly Listed • Ready for Handover',
      serialNumber: _serialController.text.trim(),
      specTags: specs.isEmpty ? ['Verified Gear'] : specs,
      attributes: Map<String, String>.from(_selectedAttributes),
      includedItems: [
        _titleController.text.trim(),
        'Protective Carry Case',
        '4-Point Handover Check-In Eligible',
      ],
      dailyRate:
          showRent ? (int.tryParse(_dailyRateController.text.trim()) ?? 600) : 0,
      securityDeposit:
          showRent ? (int.tryParse(_depositController.text.trim()) ?? 1000) : 0,
      salePrice: showSale
          ? (double.tryParse(_salePriceController.text.trim()) ?? 5000)
          : null,
      locality: _localityController.text.trim(),
      fullAddress: _fullAddressController.text.trim(),
      landmark: 'Shared automatically on Pickup Pass unlock',
      latitude: provider.currentHub.latitude,
      longitude: provider.currentHub.longitude,
      distanceKm: 0.8,
      hubId: provider.selectedHubId,
      images: [
        _pickedImagePath ?? _categoryDefaultImages[_category]!,
      ],
      lenderId: 'current-user',
      lenderProfile: UserProfile(
        id: 'current-user',
        fullName: 'You (Verified Member)',
        handle: '@you.gearshare',
        phoneNumber: '+91 98450 99120',
        payoutUpiId: _payoutUpiController.text.trim(),
        verifiedGovtId: true,
        verifiedResidentialAddress: true,
        residentialLocality: _localityController.text.trim(),
        fullStreetAddress: _fullAddressController.text.trim(),
        rating: 5.0,
        completedHandovers: 1,
        responseTime: 'Instant',
      ),
      swapOpen: _swapOpen,
      swapWishlist: _swapOpen ? _swapWishlistController.text.trim() : '',
      ownerNote: _ownerNoteController.text.trim().isEmpty
          ? null
          : _ownerNoteController.text.trim(),
    );

    await provider.addListing(item);
    if (!mounted) return;
    setState(() => _submitting = false);
    Navigator.of(context).pop();
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        backgroundColor: Color(0xFF059669),
        content: Text('Gear listing published! Door number stays gated.'),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filterGroups = _category.filterGroups;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'List Your Gear',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Photo Upload Card
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  AspectRatio(
                    aspectRatio: 16 / 9,
                    child: GearImage(
                      imageSource:
                          _pickedImagePath ?? _categoryDefaultImages[_category]!,
                      category: _category,
                      fallbackLabel: _category.label,
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickPhoto(ImageSource.camera),
                            icon: const Icon(Icons.camera_alt_outlined, size: 16),
                            label: const Text('Camera Photo'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            onPressed: () => _pickPhoto(ImageSource.gallery),
                            icon: const Icon(Icons.photo_outlined, size: 16),
                            label: const Text('Upload Gallery'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Category Selection
            const Text(
              'Category',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: GearCategory.values.map((cat) {
                return ChoiceChip(
                  label: Text('${cat.emoji} ${cat.shortLabel}'),
                  selected: _category == cat,
                  onSelected: (_) => _onCategoryChanged(cat),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),

            // Dynamic Category Specs
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFF8F7F4),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Column(
                children: filterGroups.map((group) {
                  final current =
                      _selectedAttributes[group.key] ?? group.options.first;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: DropdownButtonFormField<String>(
                      key: ValueKey('${_category.id}_${group.key}'),
                      initialValue: group.options.contains(current)
                          ? current
                          : group.options.first,
                      decoration: InputDecoration(
                        labelText: group.label,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      items: group.options
                          .map((opt) => DropdownMenuItem(
                                value: opt,
                                child: Text(opt),
                              ))
                          .toList(),
                      onChanged: (val) {
                        if (val != null) {
                          setState(() {
                            _selectedAttributes[group.key] = val;
                            if (GearItem.isSellOnlySubType(
                              _category,
                              _selectedAttributes,
                            )) {
                              _listingMode = ListingMode.sellOnly;
                              _swapOpen = false;
                            }
                          });
                        }
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),

            TextFormField(
              controller: _titleController,
              validator: (v) =>
                  (v == null || v.trim().isEmpty) ? 'Enter gear title' : null,
              decoration: InputDecoration(
                labelText: 'Gear Title *',
                hintText: 'e.g., Nikon Z6 II + 24-70mm f/4 S',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _subtitleController,
              decoration: InputDecoration(
                labelText: 'Condition / Highlights',
                hintText: 'e.g., Mint • Includes 2 batteries & ND filter',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Listing Mode (Rent Only / Sell Only / Rent or Sell)
            // Enforced to Sell Only for Electronics -> Laptops & PCs or Desktops & All-in-Ones
            const Text(
              'Listing Option *',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            if (GearItem.isSellOnlySubType(_category, _selectedAttributes)) ...[
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFF93C5FD)),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 16,
                          color: Color(0xFF1D4ED8),
                        ),
                        SizedBox(width: 6),
                        Text(
                          'Sell Only (Outright Purchase)',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF1E3A8A),
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 6),
                    Text(
                      'For personal data privacy and hardware safety, laptops, desktop PCs, and all-in-ones (including iMacs) are listed for outright sale only. Peripherals like monitors and projectors can be rented or sold.',
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.4,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E40AF),
                      ),
                    ),
                  ],
                ),
              ),
            ] else ...[
              SegmentedButton<ListingMode>(
                segments: ListingMode.values
                    .map(
                      (mode) => ButtonSegment<ListingMode>(
                        value: mode,
                        label: Text(
                          mode.label,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    )
                    .toList(),
                selected: {_listingMode},
                onSelectionChanged: (sel) {
                  setState(() => _listingMode = sel.first);
                },
              ),
            ],
            const SizedBox(height: 14),

            // Owner-Controlled Pricing Inputs & Live Reasonableness Warnings
            Builder(
              builder: (context) {
                final activeMode =
                    GearItem.isSellOnlySubType(_category, _selectedAttributes)
                        ? ListingMode.sellOnly
                        : _listingMode;
                final dailyRateVal =
                    int.tryParse(_dailyRateController.text.trim()) ?? 0;
                final depositVal =
                    int.tryParse(_depositController.text.trim()) ?? 0;
                final replacementVal =
                    int.tryParse(_replacementValueController.text.trim());
                final saleVal =
                    int.tryParse(_salePriceController.text.trim());
                final pricingCheck = GearItem.evaluatePricing(
                  category: _category,
                  listingMode: activeMode,
                  dailyRate: dailyRateVal,
                  securityDeposit: depositVal,
                  estimatedReplacementValue: replacementVal,
                  salePrice: saleVal,
                );

                return Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (activeMode != ListingMode.rentOnly) ...[
                        TextFormField(
                          controller: _salePriceController,
                          keyboardType: TextInputType.number,
                          onChanged: (_) => setState(() {}),
                          validator: (v) {
                            if (activeMode == ListingMode.rentOnly) {
                              return null;
                            }
                            return (double.tryParse(v ?? '') ?? 0) <= 0
                                ? 'Enter valid selling price'
                                : null;
                          },
                          decoration: InputDecoration(
                            labelText: 'Selling Price (₹) *',
                            hintText: 'e.g., 6800 or 62000',
                            helperText:
                                'Held in Razorpay Escrow until 4-point pickup & ownership handover.',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        if (activeMode == ListingMode.rentOrSell)
                          const SizedBox(height: 12),
                      ],
                      if (activeMode != ListingMode.sellOnly) ...[
                        Row(
                          children: [
                            Expanded(
                              child: TextFormField(
                                controller: _dailyRateController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                validator: (v) {
                                  if (activeMode == ListingMode.sellOnly) {
                                    return null;
                                  }
                                  return (int.tryParse(v ?? '') ?? 0) <= 0
                                      ? 'Required'
                                      : null;
                                },
                                decoration: InputDecoration(
                                  labelText: 'Daily Rent (₹/day) *',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: TextFormField(
                                controller: _depositController,
                                keyboardType: TextInputType.number,
                                onChanged: (_) => setState(() {}),
                                validator: (v) {
                                  if (activeMode == ListingMode.sellOnly) {
                                    return null;
                                  }
                                  return (int.tryParse(v ?? '') ?? -1) < 0
                                      ? 'Required'
                                      : null;
                                },
                                decoration: InputDecoration(
                                  labelText: 'Refundable Security Deposit (₹) *',
                                  filled: true,
                                  fillColor: Colors.white,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        TextFormField(
                          controller: _replacementValueController,
                          keyboardType: TextInputType.number,
                          onChanged: _onReplacementValueChanged,
                          decoration: InputDecoration(
                            labelText:
                                'Estimated Item Replacement Value (₹) — Optional',
                            hintText:
                                'Optional reference for pricing tips (never overrides your price)',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                        if (_suggestedDeposit != null) ...[
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFECFDF5),
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(
                                        color: const Color(0xFFA7F3D0)),
                                  ),
                                  child: Text(
                                    'Reference Tip (~9%): ₹$_suggestedDeposit suggested deposit',
                                    style: const TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w700,
                                      color: Color(0xFF047857),
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 6),
                              TextButton(
                                onPressed: () {
                                  setState(() {
                                    _depositController.text =
                                        '$_suggestedDeposit';
                                  });
                                },
                                child: Text(
                                  'Use ₹$_suggestedDeposit',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                        if (pricingCheck.depositTooHigh) ...[
                          const SizedBox(height: 10),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFFFBBF24)),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.warning_amber_rounded,
                                  size: 18,
                                  color: Color(0xFFD97706),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'Reasonableness Tip: High deposits often discourage borrowers. Keeping your deposit proportional helps you get faster bookings while staying protected by Govt ID + Selfie verification and the 4-photo handover.',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      height: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF92400E),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (pricingCheck.dailyRentTooHigh) ...[
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFEFF6FF),
                              borderRadius: BorderRadius.circular(12),
                              border:
                                  Border.all(color: const Color(0xFF93C5FD)),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.tips_and_updates_outlined,
                                  size: 17,
                                  color: Color(0xFF1D4ED8),
                                ),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    "Pricing Tip: Borrowers usually prefer daily rates around 3%–7% of an item's value for multi-day rentals.",
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      height: 1.4,
                                      fontWeight: FontWeight.w600,
                                      color: Color(0xFF1E3A8A),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ],
                  ),
                );
              },
            ),
            const SizedBox(height: 12),

            // Owner's Important Note Input
            TextFormField(
              controller: _ownerNoteController,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: 'Important Note for Borrowers / Buyers (Optional)',
                hintText:
                    'e.g., Care instructions, included cables/accessories, or vehicle needed for pickup...',
                alignLabelWithHint: true,
                prefixIcon: const Padding(
                  padding: EdgeInsets.only(bottom: 36),
                  child: Icon(Icons.sticky_note_2_outlined, size: 19),
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _serialController,
              decoration: InputDecoration(
                labelText: 'Registered Serial Number (For Handover Match)',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _localityController,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter public locality'
                  : null,
              decoration: InputDecoration(
                labelText: 'Public Locality (Visible on Card) *',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _fullAddressController,
              validator: (v) => (v == null || v.trim().isEmpty)
                  ? 'Enter private pickup address'
                  : null,
              decoration: InputDecoration(
                labelText:
                    'Full Door No. & Street Address (Gated until Escrow) *',
                helperText:
                    'Protected automatically — unlocked only after escrow authorization.',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            TextFormField(
              controller: _payoutUpiController,
              validator: (v) {
                final val = (v ?? '').trim();
                if (val.isEmpty) {
                  return 'Enter your UPI ID for split payouts';
                }
                if (!UserProfile.isValidUpiId(val)) {
                  return 'Enter a valid UPI ID (e.g., name@okaxis)';
                }
                return null;
              },
              decoration: InputDecoration(
                labelText: 'Lender Payout UPI ID / Bank Details *',
                hintText: 'e.g., name@okaxis',
                helperText:
                    'Rental amount settles here after 4-point pickup handover verification.',
                prefixIcon: const Icon(Icons.account_balance_rounded, size: 18),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 12),

            if (!GearItem.isSellOnlySubType(_category, _selectedAttributes)) ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _swapOpen,
                onChanged: (v) => setState(() => _swapOpen = v),
                title: const Text(
                  'Open to Peer-to-Peer Gear Swap',
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                ),
              ),
              if (_swapOpen) ...[
                TextFormField(
                  controller: _swapWishlistController,
                  decoration: InputDecoration(
                    labelText: 'Swap Wishlist (Optional)',
                    hintText: 'e.g., DJI Mini 4 Pro or Analog Synth',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],

            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _submitting ? null : _submit,
              icon: const Icon(Icons.publish_rounded),
              label: Text(_submitting ? 'Publishing...' : 'Publish Listing'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEA580C),
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
                textStyle: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
