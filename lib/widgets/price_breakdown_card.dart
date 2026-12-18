import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/rental_booking.dart';

class PriceBreakdownCard extends StatelessWidget {
  final int dailyRate;
  final int durationDays;
  final int securityDeposit;
  final int salePrice;
  final BookingMode mode;

  const PriceBreakdownCard({
    super.key,
    required this.dailyRate,
    required this.durationDays,
    required this.securityDeposit,
    this.salePrice = 0,
    required this.mode,
  });

  static final NumberFormat _inrFormat = NumberFormat('#,##,###', 'en_IN');

  @override
  Widget build(BuildContext context) {
    final breakdown = EscrowFeeBreakdown.calculate(
      dailyRate: dailyRate,
      durationDays: durationDays,
      securityDeposit: securityDeposit,
      mode: mode,
      salePrice: salePrice,
    );

    final isBuy = mode == BookingMode.buy;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Split Fee Breakdown Card (Rent or Buy Escrow)
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF8F7F4),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBuy ? 'BUY ESCROW BREAKDOWN' : 'SPLIT FEE BREAKDOWN',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const Text(
                    'Razorpay Route Escrow',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1D4ED8),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (isBuy) ...[
                _BreakdownRow(
                  label:
                      'Item Sale Price (₹${_inrFormat.format(breakdown.saleTotal)})',
                  subtitle:
                      "Held safely in Razorpay Escrow until 4-point pickup handover is verified, then settled to the seller's UPI ID.",
                  amount: '₹${_inrFormat.format(breakdown.saleTotal)}',
                ),
              ] else if (mode == BookingMode.rent) ...[
                _BreakdownRow(
                  label:
                      'Rental Amount (₹${_inrFormat.format(dailyRate)} × $durationDays ${durationDays == 1 ? 'day' : 'days'})',
                  subtitle:
                      'Held safely in Razorpay Escrow until pickup handover is verified, then settled to the lender.',
                  amount: '₹${_inrFormat.format(breakdown.rentalTotal)}',
                ),
              ] else ...[
                const _BreakdownRow(
                  label: 'Peer-to-Peer Gear Swap',
                  subtitle: 'Zero rental fee for direct swap exchanges.',
                  amount: '₹0',
                  amountColor: Color(0xFFD97706),
                ),
              ],
              const SizedBox(height: 10),
              _BreakdownRow(
                label: 'GearShare Platform Fee',
                subtitle: 'Flat ₹12 fee credited to GearShare',
                amount: '₹${breakdown.platformFee}',
              ),
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 10),
                child: Divider(height: 1, color: Color(0xFFE2E8F0)),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    isBuy
                        ? 'Total Payable Now via UPI'
                        : 'Payable Now via UPI',
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  Text(
                    '₹${_inrFormat.format(breakdown.payableNowUpi)}',
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),

        // 2. Deposit Mandate Card (for Rent/Swap) OR ₹0 Deposit Required (for Buy Outright)
        if (isBuy)
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.verified_user_rounded,
                  size: 18,
                  color: Color(0xFF1D4ED8),
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    '₹0 Deposit Required — Full purchase price is protected in Razorpay Escrow until 4-point pickup handover sign-off.',
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.35,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFECFDF5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFFA7F3D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF059669),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.shield_rounded,
                            size: 13,
                            color: Colors.white,
                          ),
                          SizedBox(width: 5),
                          Text(
                            'Razorpay Buyer & Deposit Protection',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '₹${_inrFormat.format(breakdown.securityDeposit)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF065F46),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  'Refundable Security Deposit (₹0 deducted upfront)',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Your deposit is frozen via Razorpay UPI Mandate (not spent) and is automatically unblocked back to your UPI/bank account upon safe return inspection.',
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.4,
                    color: Color(0xFF047857),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final String amount;
  final Color amountColor;

  const _BreakdownRow({
    required this.label,
    this.subtitle,
    required this.amount,
    this.amountColor = const Color(0xFF0F172A),
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF1E293B),
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 2),
                Text(
                  subtitle!,
                  style: const TextStyle(
                    fontSize: 11,
                    height: 1.35,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
        Text(
          amount,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            color: amountColor,
          ),
        ),
      ],
    );
  }
}
