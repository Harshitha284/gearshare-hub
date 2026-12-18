import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/gear_item.dart';
import '../models/rental_booking.dart';

class ResidentialAddressCard extends StatelessWidget {
  final GearItem item;
  final RentalBooking? booking;

  const ResidentialAddressCard({
    super.key,
    required this.item,
    this.booking,
  });

  static final NumberFormat _inrFormat = NumberFormat('#,##,###', 'en_IN');

  bool get _isUnlocked => booking?.isAddressUnlocked ?? false;

  Future<void> _launchUri(BuildContext context, Uri uri, String label) async {
    final launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not open $label on this device.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_isUnlocked) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: const Color(0xFF0F172A),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                color: const Color(0x3310B981),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: const Color(0x5534D399)),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 20,
                color: Color(0xFF34D399),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text(
                        'Residential Address Protected',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          'Locality: ${item.locality}',
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFFE2E8F0),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    "To protect neighborhood privacy, the lender's exact flat/door number and street address remain hidden until the security deposit is authorized in escrow.",
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.45,
                      color: Color(0xFFCBD5E1),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    // Unlocked Pickup Pass State
    final rawDigits =
        item.lenderProfile.phoneNumber.replaceAll(RegExp(r'[^0-9]'), '');
    final phoneUri = Uri.parse('tel:${item.lenderProfile.phoneNumber}');
    final whatsappUri = Uri.parse(
      'https://wa.me/$rawDigits?text=${Uri.encodeComponent("Hi ${item.lenderProfile.fullName}, I just authorized escrow on GearShare for your ${item.title}!")}',
    );
    final mapsUri = Uri.parse(
      'https://www.google.com/maps/search/?api=1&query=${Uri.encodeComponent(item.fullAddress)}',
    );

    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFECFDF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFF10B981), width: 1.6),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            color: const Color(0xFF059669),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.confirmation_number_rounded,
                      size: 16,
                      color: Colors.white,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'PICKUP PASS UNLOCKED',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    booking?.depositStatus.displayLabel ?? 'Escrow Authorized',
                    style: const TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'EXACT DOOR NO. & STREET ADDRESS',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.6,
                    color: Color(0xFF065F46),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  item.fullAddress,
                  style: const TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F172A),
                  ),
                ),
                if (item.landmark.isNotEmpty) ...[
                  const SizedBox(height: 3),
                  Text(
                    'Landmark: ${item.landmark}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
                const SizedBox(height: 12),

                // Phone & WhatsApp Contact Row
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFA7F3D0)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Verified Lender Contact • ${item.lenderProfile.phoneNumber}',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _launchUri(context, phoneUri, 'Phone Dialer'),
                              icon: const Icon(Icons.phone_rounded, size: 15),
                              label: const Text('Call Lender'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF065F46),
                                side: const BorderSide(
                                  color: Color(0xFF6EE7B7),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                textStyle: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: OutlinedButton.icon(
                              onPressed: () =>
                                  _launchUri(context, whatsappUri, 'WhatsApp'),
                              icon: const Icon(Icons.chat_rounded, size: 15),
                              label: const Text('WhatsApp'),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFF047857),
                                side: const BorderSide(
                                  color: Color(0xFF6EE7B7),
                                ),
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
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
                    ],
                  ),
                ),
                const SizedBox(height: 10),

                // Open in Google Maps Intent Button
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    onPressed: () =>
                        _launchUri(context, mapsUri, 'Google Maps'),
                    icon: const Icon(Icons.map_rounded, size: 17),
                    label: const Text('Open in Google Maps'),
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      textStyle: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  booking?.depositStatus == DepositStatus.released
                      ? 'Safe Return Verified — ₹${_inrFormat.format(item.securityDeposit)} Deposit Unblocked & ₹${_inrFormat.format(booking?.rentalAmount ?? 0)} Settled'
                      : 'UPI Mandate Held: ₹${_inrFormat.format(item.securityDeposit)} • Auto-unblocked on safe return',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF065F46),
                  ),
                ),
                if (booking?.razorpayPaymentId != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    'Payment: ${booking?.razorpayPaymentId} • Mandate: ${booking?.razorpayMandateId ?? ''}',
                    style: const TextStyle(
                      fontSize: 10.5,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
