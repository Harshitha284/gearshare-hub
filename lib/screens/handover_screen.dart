import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/gear_item.dart';
import '../models/handover_report.dart';
import '../services/gear_provider.dart';
import '../widgets/gear_image.dart';

enum HandoverMode {
  pickup,
  returnInspection,
  ownershipTransfer,
}

class HandoverScreen extends StatefulWidget {
  final GearItem item;
  final HandoverMode initialMode;

  const HandoverScreen({
    super.key,
    required this.item,
    this.initialMode = HandoverMode.pickup,
  });

  @override
  State<HandoverScreen> createState() => _HandoverScreenState();
}

class _HandoverScreenState extends State<HandoverScreen> {
  final ImagePicker _picker = ImagePicker();
  final TextEditingController _notesController = TextEditingController();

  late HandoverMode _mode =
      widget.item.listingMode == ListingMode.sellOnly &&
              widget.initialMode == HandoverMode.pickup
          ? HandoverMode.ownershipTransfer
          : widget.initialMode;
  int _currentIndex = 0;
  final Map<HandoverSlot, HandoverPhotoEntry> _entries = {};
  bool _serialMatched = true;
  DamageSeverity _damageSeverity = DamageSeverity.none;
  bool _sealed = false;
  String? _releaseBannerMessage;

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<(double, double)> _resolveCoordinates() async {
    try {
      final perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.always ||
          perm == LocationPermission.whileInUse) {
        final pos = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.medium,
            timeLimit: Duration(seconds: 3),
          ),
        );
        return (pos.latitude, pos.longitude);
      }
    } catch (_) {
      // Fallback to item's Bangalore neighborhood coordinate
    }
    return (widget.item.latitude, widget.item.longitude);
  }

  String _generateHash(String prefix) {
    final code = DateTime.now().microsecondsSinceEpoch
        .toRadixString(36)
        .toUpperCase();
    return '$prefix-${code.substring(code.length - 5)}';
  }

  Future<void> _captureFromDevice(HandoverSlot slot, ImageSource source) async {
    try {
      final picked = await _picker.pickImage(
        source: source,
        imageQuality: 80,
      );
      if (picked == null) return;
      final (lat, lng) = await _resolveCoordinates();

      setState(() {
        _entries[slot] = HandoverPhotoEntry(
          slot: slot,
          localFilePath: picked.path,
          isDemo: false,
          capturedAt: DateTime.now(),
          latitude: lat,
          longitude: lng,
          verificationHash: _generateHash('CAM'),
        );
      });
    } catch (_) {
      _fillSingleDemoSlot(slot);
    }
  }

  void _fillSingleDemoSlot(HandoverSlot slot) {
    setState(() {
      _entries[slot] = HandoverPhotoEntry(
        slot: slot,
        demoImageUrl: widget.item.primaryImage,
        isDemo: true,
        capturedAt: DateTime.now(),
        latitude: widget.item.latitude,
        longitude: widget.item.longitude,
        verificationHash: _generateHash('GS'),
      );
    });
  }

  void _autoFillAllDemoPhotos() {
    final now = DateTime.now();
    setState(() {
      for (final slot in HandoverSlot.values) {
        _entries[slot] = HandoverPhotoEntry(
          slot: slot,
          demoImageUrl: widget.item.primaryImage,
          isDemo: true,
          capturedAt: now,
          latitude: widget.item.latitude,
          longitude: widget.item.longitude,
          verificationHash: _generateHash('DEMO'),
        );
      }
      _serialMatched = true;
      if (_mode == HandoverMode.returnInspection ||
          _mode == HandoverMode.ownershipTransfer) {
        _damageSeverity = DamageSeverity.none;
        _notesController.text = _mode == HandoverMode.ownershipTransfer
            ? 'Ownership transfer check passed: All 4 angles verified, item handed over to buyer.'
            : 'Return check passed: All 4 angles clean, zero new damage, accessories complete.';
      } else {
        _damageSeverity = DamageSeverity.minor;
        _notesController.text =
            'Demo baseline: Optics & mount spotless; tiny 1mm surface scuff on baseplate logged.';
      }
    });
  }

  Future<void> _confirmAndFinalize() async {
    final provider = context.read<GearProvider>();
    final report = HandoverReport(
      id: 'hr-${DateTime.now().millisecondsSinceEpoch}',
      bookingId: 'bk-${widget.item.id}',
      itemId: widget.item.id,
      serialNumberExpected: widget.item.serialNumber,
      serialMatched: _serialMatched,
      damageSeverity: _damageSeverity,
      damageNotes: _notesController.text.trim(),
      entries: Map<HandoverSlot, HandoverPhotoEntry>.from(_entries),
      sealedAt: DateTime.now(),
    );

    if (_mode == HandoverMode.returnInspection) {
      final releaseResult = await provider.completeReturnAndReleaseDeposit(
        item: widget.item,
        report: report,
      );
      if (!mounted) return;
      setState(() {
        _releaseBannerMessage = releaseResult.message;
        _sealed = true;
      });
    } else if (_mode == HandoverMode.ownershipTransfer) {
      await provider.saveHandoverReport(report);
      final saleAmount = (widget.item.salePrice ?? 0).round();
      if (!mounted) return;
      setState(() {
        _releaseBannerMessage =
            "Ownership Transfer Verified — ₹$saleAmount Released to Seller's UPI (${widget.item.lenderProfile.payoutUpiId}); No Return Inspection Required.";
        _sealed = true;
      });
    } else {
      await provider.saveHandoverReport(report);
      if (!mounted) return;
      setState(() => _sealed = true);
    }
  }

  @override
  Widget build(BuildContext context) {
    const slots = HandoverSlot.values;
    final activeSlot = slots[_currentIndex];
    final activeEntry = _entries[activeSlot];
    final allCaptured = _entries.length == slots.length;
    final timeFmt = DateFormat('dd MMM, hh:mm:ss a');
    final borrower = context.watch<GearProvider>().currentBorrower;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: Text(
          _mode == HandoverMode.returnInspection
              ? 'Return Inspection & Deposit Release'
              : _mode == HandoverMode.ownershipTransfer
                  ? 'Pickup & Ownership Transfer Inspection'
                  : '4-Point Handover Check-In',
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800),
        ),
        actions: [
          if (!_sealed)
            Padding(
              padding: const EdgeInsets.only(right: 10),
              child: TextButton.icon(
                onPressed: _autoFillAllDemoPhotos,
                icon: const Icon(
                  Icons.bolt_rounded,
                  size: 16,
                  color: Color(0xFFD97706),
                ),
                label: const Text(
                  'Auto-Fill Demo Photos',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
                style: TextButton.styleFrom(
                  backgroundColor: const Color(0xFFFFFBEB),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: _sealed
          ? _SealedReceiptView(
              item: widget.item,
              mode: _mode,
              releaseBannerMessage: _releaseBannerMessage,
              entries: _entries,
              serialMatched: _serialMatched,
              damageSeverity: _damageSeverity,
              notes: _notesController.text.trim(),
              onDone: () => Navigator.of(context).pop(),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                // Pickup vs Return Inspection Mode Toggle (hidden for Buy Outright Ownership Transfer)
                if (_mode == HandoverMode.ownershipTransfer)
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFBFDBFE)),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.shopping_bag_rounded,
                          size: 18,
                          color: Color(0xFF1D4ED8),
                        ),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Pickup & Ownership Transfer Inspection — No return inspection required after sign-off.',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SegmentedButton<HandoverMode>(
                    segments: const [
                      ButtonSegment(
                        value: HandoverMode.pickup,
                        label: Text('Pickup Check-In'),
                        icon: Icon(Icons.login_rounded, size: 16),
                      ),
                      ButtonSegment(
                        value: HandoverMode.returnInspection,
                        label: Text('Return & Deposit Release'),
                        icon: Icon(Icons.assignment_return_rounded, size: 16),
                      ),
                    ],
                    selected: {_mode},
                    onSelectionChanged: (selection) {
                      setState(() {
                        _mode = selection.first;
                        if (_mode == HandoverMode.returnInspection) {
                          _damageSeverity = DamageSeverity.none;
                        }
                      });
                    },
                  ),
                const SizedBox(height: 12),

                Text(
                  '${widget.item.title} • ${widget.item.lenderProfile.fullName}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 10),

                // Owner's Important Note Reminder Banner at Pickup
                if (widget.item.ownerNote != null &&
                    widget.item.ownerNote!.trim().isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFFCD34D)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(
                          Icons.sticky_note_2_rounded,
                          size: 17,
                          color: Color(0xFFD97706),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Owner's Important Note",
                                style: TextStyle(
                                  fontSize: 11.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF92400E),
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.item.ownerNote!.trim(),
                                style: const TextStyle(
                                  fontSize: 12,
                                  height: 1.35,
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
                  const SizedBox(height: 10),
                ],

                // Verified Receiver Badge for Lender Pickup Verification
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: const Color(0xFF059669),
                        child: Text(
                          borrower.initials,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Text(
                                  'Verified Receiver: ${borrower.fullName}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF064E3B),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                const Icon(
                                  Icons.verified_rounded,
                                  size: 14,
                                  color: Color(0xFF059669),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2),
                            Text(
                              'Govt ID & Live Selfie Liveness Match (Verified ✓) • OTP Phone ✓ • ${borrower.damageFreeScore.toStringAsFixed(1)} ★ ${borrower.damageHistoryLabel}',
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),

                // 4-Slot Stepper Pills
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: slots.length,
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 8,
                    crossAxisSpacing: 8,
                    childAspectRatio: 3.1,
                  ),
                  itemBuilder: (_, idx) {
                    final s = slots[idx];
                    final done = _entries.containsKey(s);
                    final active = idx == _currentIndex;
                    return InkWell(
                      onTap: () => setState(() => _currentIndex = idx),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        decoration: BoxDecoration(
                          color: done
                              ? const Color(0xFFECFDF5)
                              : active
                                  ? Colors.white
                                  : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: active
                                ? const Color(0xFFEA580C)
                                : done
                                    ? const Color(0xFF10B981)
                                    : const Color(0xFFE2E8F0),
                            width: active ? 2 : 1,
                          ),
                        ),
                        child: Row(
                          children: [
                            CircleAvatar(
                              radius: 11,
                              backgroundColor: done
                                  ? const Color(0xFF059669)
                                  : active
                                      ? const Color(0xFFEA580C)
                                      : const Color(0xFFCBD5E1),
                              child: Text(
                                done ? '✓' : '${idx + 1}',
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w800,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.shortTitle,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
                const SizedBox(height: 18),

                // Step Instructions
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'STEP ${_currentIndex + 1} OF 4 • ${activeSlot.tagCode}',
                      style: const TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFEA580C),
                      ),
                    ),
                    Text(
                      '${_entries.length}/4 Verified',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  activeSlot.title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  activeSlot.instruction,
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF475569),
                  ),
                ),
                const SizedBox(height: 14),

                // Photo Preview & Capture Frame
                Container(
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: const Color(0xFFCBD5E1)),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    children: [
                      if (activeEntry != null)
                        AspectRatio(
                          aspectRatio: 16 / 10,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              GearImage(
                                imageSource: activeEntry.localFilePath ??
                                    activeEntry.demoImageUrl ??
                                    widget.item.primaryImage,
                                category: widget.item.category,
                                fallbackLabel: activeSlot.shortTitle,
                                darkSurface: true,
                              ),
                              Container(
                                decoration: const BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: [
                                      Color(0x440F172A),
                                      Colors.transparent,
                                      Color(0xCC0F172A),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 10,
                                left: 10,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF059669),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: const Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.check_circle_rounded,
                                        size: 13,
                                        color: Colors.white,
                                      ),
                                      SizedBox(width: 4),
                                      Text(
                                        'Timestamped & GPS Tagged',
                                        style: TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              Positioned(
                                bottom: 10,
                                left: 10,
                                right: 10,
                                child: Row(
                                  mainAxisAlignment:
                                      MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        '${timeFmt.format(activeEntry.capturedAt)} • ${activeEntry.gpsCoordinates}',
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 7,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color:
                                            Colors.white.withValues(alpha: 0.2),
                                        borderRadius: BorderRadius.circular(6),
                                      ),
                                      child: Text(
                                        activeEntry.verificationHash,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 10,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        )
                      else
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 20,
                            vertical: 28,
                          ),
                          child: Column(
                            children: [
                              const Icon(
                                Icons.camera_alt_outlined,
                                size: 40,
                                color: Color(0xFF64748B),
                              ),
                              const SizedBox(height: 10),
                              Text(
                                'Capture ${activeSlot.shortTitle} photo',
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                              const SizedBox(height: 4),
                              const Text(
                                'Use Camera, Gallery, or tap Auto-Fill Demo Photos above.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                        ),
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(12),
                        child: Row(
                          children: [
                            Expanded(
                              child: FilledButton.icon(
                                onPressed: () => _captureFromDevice(
                                  activeSlot,
                                  ImageSource.camera,
                                ),
                                icon: const Icon(Icons.camera_alt_rounded,
                                    size: 16),
                                label: const Text('Camera'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFF0F172A),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: OutlinedButton.icon(
                                onPressed: () => _captureFromDevice(
                                  activeSlot,
                                  ImageSource.gallery,
                                ),
                                icon: const Icon(Icons.photo_library_outlined,
                                    size: 16),
                                label: const Text('Gallery'),
                              ),
                            ),
                            const SizedBox(width: 8),
                            IconButton.filledTonal(
                              tooltip: 'Simulate Demo Capture',
                              onPressed: () => _fillSingleDemoSlot(activeSlot),
                              icon: const Icon(Icons.bolt_rounded, size: 18),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Step-specific verification controls
                if (activeSlot == HandoverSlot.serialLabel)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F7F4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: _serialMatched,
                        onChanged: (v) =>
                            setState(() => _serialMatched = v ?? true),
                        title: const Text(
                          'Physical serial label matches registered ID',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        subtitle: Text(
                          'Registered Serial: ${widget.item.serialNumber}',
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ),
                  ),

                if (activeSlot == HandoverSlot.damageLog)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F7F4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          _mode == HandoverMode.returnInspection
                              ? 'Return Condition Check (Confirm Zero New Damage)'
                              : 'Pre-Existing Scratches, Dents, or Flaws',
                          style: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 8,
                          children: DamageSeverity.values.map((sev) {
                            return ChoiceChip(
                              label: Text(sev.label),
                              selected: _damageSeverity == sev,
                              onSelected: (_) =>
                                  setState(() => _damageSeverity = sev),
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 10),
                        TextField(
                          controller: _notesController,
                          maxLines: 2,
                          decoration: InputDecoration(
                            hintText: _mode == HandoverMode.returnInspection
                                ? 'Confirm clean return with zero new damage...'
                                : 'Log any pre-existing wear (e.g., 2mm paint rub on baseplate)...',
                            filled: true,
                            fillColor: Colors.white,
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: _sealed
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  border: Border(top: BorderSide(color: Color(0xFFE2E8F0))),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    OutlinedButton(
                      onPressed: _currentIndex > 0
                          ? () => setState(() => _currentIndex--)
                          : null,
                      child: const Text('Previous'),
                    ),
                    if (_currentIndex < slots.length - 1)
                      FilledButton(
                        onPressed: () => setState(() => _currentIndex++),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF0F172A),
                        ),
                        child: const Text('Next Step'),
                      )
                    else
                      FilledButton.icon(
                        onPressed: allCaptured ? _confirmAndFinalize : null,
                        icon: Icon(
                          _mode == HandoverMode.returnInspection
                              ? Icons.lock_open_rounded
                              : _mode == HandoverMode.ownershipTransfer
                                  ? Icons.verified_rounded
                                  : Icons.lock_rounded,
                          size: 16,
                        ),
                        label: Text(
                          _mode == HandoverMode.returnInspection
                              ? 'Confirm Return & Release Deposit'
                              : _mode == HandoverMode.ownershipTransfer
                                  ? 'Confirm Pickup & Transfer Ownership'
                                  : 'Confirm Handover & Lock Escrow',
                        ),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          disabledBackgroundColor: const Color(0xFFCBD5E1),
                        ),
                      ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _SealedReceiptView extends StatelessWidget {
  final GearItem item;
  final HandoverMode mode;
  final String? releaseBannerMessage;
  final Map<HandoverSlot, HandoverPhotoEntry> entries;
  final bool serialMatched;
  final DamageSeverity damageSeverity;
  final String notes;
  final VoidCallback onDone;

  const _SealedReceiptView({
    required this.item,
    required this.mode,
    this.releaseBannerMessage,
    required this.entries,
    required this.serialMatched,
    required this.damageSeverity,
    required this.notes,
    required this.onDone,
  });

  @override
  Widget build(BuildContext context) {
    final timeFmt = DateFormat('hh:mm:ss a');
    final isReturn = mode == HandoverMode.returnInspection;
    final isTransfer = mode == HandoverMode.ownershipTransfer;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: const Color(0xFFECFDF5),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFA7F3D0)),
          ),
          child: Column(
            children: [
              const CircleAvatar(
                radius: 26,
                backgroundColor: Color(0xFF059669),
                child: Icon(Icons.verified_user_rounded,
                    color: Colors.white, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                (isReturn || isTransfer)
                    ? (releaseBannerMessage ??
                        'Safe Return Verified — ₹${item.securityDeposit} UPI Mandate Unblocked & Refund Initiated to Borrower; ₹${item.dailyRate * 2} Released to Lender.')
                    : '4-Point Handover Sealed & Escrow Locked',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF064E3B),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                isTransfer
                    ? 'Ownership transferred to buyer. No return inspection required for ${item.title}.'
                    : isReturn
                        ? 'Razorpay UPI deposit mandate unblocked and held rent settled for ${item.title}.'
                        : 'Timestamped inspection photos are locked for ${item.title} (${item.serialNumber}).',
                textAlign: TextAlign.center,
                style:
                    const TextStyle(fontSize: 12.5, color: Color(0xFF047857)),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: HandoverSlot.values.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.05,
          ),
          itemBuilder: (_, i) {
            final slot = HandoverSlot.values[i];
            final cap = entries[slot]!;
            return Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: SizedBox(
                      width: double.infinity,
                      child: GearImage(
                        imageSource: cap.localFilePath ??
                            cap.demoImageUrl ??
                            item.primaryImage,
                        category: item.category,
                        fallbackLabel: slot.shortTitle,
                        darkSurface: true,
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          slot.shortTitle,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          '${timeFmt.format(cap.capturedAt)} • ${cap.verificationHash}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 10,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F7F4),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Serial Match: ${serialMatched ? 'Confirmed ✓' : 'Flagged'}',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(
                'Condition Baseline: ${damageSeverity.label}',
                style: const TextStyle(
                    fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
              if (notes.isNotEmpty) ...[
                const SizedBox(height: 4),
                Text(
                  'Notes: "$notes"',
                  style: const TextStyle(
                    fontSize: 12,
                    fontStyle: FontStyle.italic,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: onDone,
          style: FilledButton.styleFrom(
            backgroundColor: const Color(0xFF0F172A),
            padding: const EdgeInsets.symmetric(vertical: 14),
          ),
          child: const Text('Done & Return to Gear'),
        ),
      ],
    );
  }
}
