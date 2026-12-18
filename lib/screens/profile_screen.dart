import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../models/gear_item.dart';
import '../models/rental_booking.dart';
import '../models/user_profile.dart';
import '../services/gear_provider.dart';
import 'item_detail_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static final NumberFormat _inrFormat = NumberFormat('#,##,###', 'en_IN');

  void _openPolicyViewer(
    BuildContext context, {
    required String title,
    required IconData icon,
    required List<({String heading, String body})> sections,
  }) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => Scaffold(
          backgroundColor: Colors.white,
          appBar: AppBar(
            backgroundColor: Colors.white,
            surfaceTintColor: Colors.white,
            title: Text(
              title,
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Close'),
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.all(20),
            children: [
              Row(
                children: [
                  CircleAvatar(
                    radius: 22,
                    backgroundColor: const Color(0xFFFFF7ED),
                    child: Icon(icon, color: const Color(0xFFEA580C)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              const Divider(height: 1, color: Color(0xFFE2E8F0)),
              const SizedBox(height: 16),
              ...sections.map(
                (sec) => Padding(
                  padding: const EdgeInsets.only(bottom: 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        sec.heading,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        sec.body,
                        style: const TextStyle(
                          fontSize: 13,
                          height: 1.5,
                          color: Color(0xFF334155),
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
    );
  }

  Future<void> _editPayoutUpiDialog(
    BuildContext context,
    GearProvider provider,
  ) async {
    final controller =
        TextEditingController(text: provider.currentBorrower.payoutUpiId);
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text(
          'Update Payout UPI ID',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        content: Form(
          key: formKey,
          child: TextFormField(
            controller: controller,
            validator: (v) {
              final val = (v ?? '').trim();
              if (!UserProfile.isValidUpiId(val)) {
                return 'Enter valid UPI ID (e.g., name@okicici)';
              }
              return null;
            },
            decoration: const InputDecoration(
              labelText: 'UPI ID',
              hintText: 'aditi.rao@okicici',
              border: OutlineInputBorder(),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              provider.updateBorrowerUpi(controller.text.trim());
              Navigator.of(dlgCtx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: Color(0xFF059669),
                  content: Text('Payout UPI ID updated.'),
                ),
              );
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
    controller.dispose();
  }

  Future<void> _confirmDeleteAccount(
    BuildContext context,
    GearProvider provider,
  ) async {
    await showDialog<void>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.delete_forever_rounded, color: Color(0xFFDC2626)),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'Delete Account & Personal Data?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
        content: const Text(
          'This permanently deletes your GearShare profile, Govt ID + selfie liveness verification tokens, saved Payout UPI ID, local bookings, and user-created listings from this device. Active Razorpay UPI mandates must be closed prior to account removal.',
          style: TextStyle(fontSize: 13, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dlgCtx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              provider.deleteAccountAndPersonalData();
              Navigator.of(dlgCtx).pop();
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  backgroundColor: Color(0xFFDC2626),
                  content: Text(
                    'Account & personal data permanently cleared.',
                  ),
                ),
              );
            },
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
            ),
            child: const Text('Confirm Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GearProvider>();
    final profile = provider.currentBorrower;
    final bookings = provider.activeBookings;

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6F2),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        title: const Text(
          'Profile, Safety & Legal Hub',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Verification Tier & User Card
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    CircleAvatar(
                      radius: 26,
                      backgroundColor: provider.accountDeleted
                          ? const Color(0xFF64748B)
                          : const Color(0xFF0F172A),
                      child: Text(
                        profile.initials,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 16,
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            profile.fullName,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${profile.handle} • ${profile.phoneNumber}',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: provider.accountDeleted
                        ? const Color(0xFFFEF2F2)
                        : const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: provider.accountDeleted
                          ? const Color(0xFFFECACA)
                          : const Color(0xFFA7F3D0),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        provider.accountDeleted
                            ? Icons.person_off_rounded
                            : Icons.verified_user_rounded,
                        size: 20,
                        color: provider.accountDeleted
                            ? const Color(0xFFDC2626)
                            : const Color(0xFF059669),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              provider.accountDeleted
                                  ? 'Verification Cleared (Deleted)'
                                  : 'Govt ID + Selfie Liveness Verified',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w800,
                                color: provider.accountDeleted
                                    ? const Color(0xFF991B1B)
                                    : const Color(0xFF065F46),
                              ),
                            ),
                            Text(
                              provider.accountDeleted
                                  ? 'Personal KYC & address data wiped from device.'
                                  : 'OTP Phone Verified • ${profile.damageFreeScore.toStringAsFixed(1)} ★ ${profile.damageHistoryLabel}',
                              style: TextStyle(
                                fontSize: 11.5,
                                color: provider.accountDeleted
                                    ? const Color(0xFFB91C1C)
                                    : const Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'SAVED PAYOUT UPI ID',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.6,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            profile.payoutUpiId.isEmpty
                                ? 'Not set'
                                : profile.payoutUpiId,
                            style: const TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (!provider.accountDeleted)
                      OutlinedButton(
                        onPressed: () =>
                            _editPayoutUpiDialog(context, provider),
                        child: const Text('Update UPI'),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Preview Seed Mode Toggle
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: SwitchListTile(
              value: provider.previewSeedMode,
              onChanged: provider.setPreviewSeedMode,
              title: const Text(
                'Demo Seed Listings (Preview Mode)',
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800),
              ),
              subtitle: const Text(
                'Show sample Bengaluru listings alongside your live items. Turn off for a clean live-only launch feed.',
                style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
              ),
              activeThumbColor: const Color(0xFFEA580C),
            ),
          ),
          const SizedBox(height: 16),

          // Active Escrow Bookings
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ACTIVE ESCROW BOOKINGS (${bookings.length})',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.7,
                    color: Color(0xFF64748B),
                  ),
                ),
                const SizedBox(height: 10),
                if (bookings.isEmpty)
                  const Text(
                    'No active escrow contracts yet. Rent or buy an item to unlock its Pickup Pass here.',
                    style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
                  )
                else
                  ...bookings.map((bk) {
                    final item = provider.findItemById(bk.itemId);
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: const Color(0xFFECFDF5),
                        child: Text(item?.category.emoji ?? '📦'),
                      ),
                      title: Text(
                        item?.title ?? bk.itemId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      subtitle: Text(
                        '${bk.depositStatus.displayLabel} • Paid ₹${_inrFormat.format(bk.totalFee)}',
                        style: const TextStyle(fontSize: 11.5),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: item == null
                          ? null
                          : () => Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => ItemDetailScreen(item: item),
                                ),
                              ),
                    );
                  }),
              ],
            ),
            ),
          ),
          const SizedBox(height: 16),

          // Mandatory Legal & Policy Hub
          Material(
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
              side: const BorderSide(color: Color(0xFFE2E8F0)),
            ),
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.fromLTRB(16, 14, 16, 6),
                  child: Text(
                    'LEGAL, ESCROW & GRIEVANCE SUPPORT',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ),
                _LegalTile(
                  icon: Icons.privacy_tip_outlined,
                  title: 'Privacy Policy',
                  subtitle: 'GPS radius usage, encrypted ID & address gating',
                  onTap: () => _openPolicyViewer(
                    context,
                    title: 'Privacy Policy',
                    icon: Icons.privacy_tip_outlined,
                    sections: const [
                      (
                        heading: '1. Location & Neighborhood Radius',
                        body:
                            'GearShare uses foreground location (when permitted) strictly to calculate pickup distances within your chosen Bengaluru radius (2 km – 25 km). We do not track background movement.',
                      ),
                      (
                        heading: '2. Encrypted KYC & Selfie Liveness Storage',
                        body:
                            'Government ID and live selfie liveness verification badges are authenticated via encrypted tokens. Raw identity documents are never shared publicly with other users.',
                      ),
                      (
                        heading: '3. Residential Address Gating',
                        body:
                            'To protect neighborhood privacy, exact flat/door numbers and street addresses remain hidden until Borrower Verification, the 4-point inspection agreement, and Razorpay Escrow authorization are all complete.',
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _LegalTile(
                  icon: Icons.gavel_rounded,
                  title: 'Terms of Service & Community Guidelines',
                  subtitle: 'Prohibited items, honest listings & UGC safety',
                  onTap: () => _openPolicyViewer(
                    context,
                    title: 'Terms of Service & Community Guidelines',
                    icon: Icons.gavel_rounded,
                    sections: const [
                      (
                        heading: '1. Permitted Hobby & Lifestyle Gear',
                        body:
                            'Only lawful, safe personal equipment (cameras, camping gear, board games, musical instruments, classical dance assets, electronics, and furniture) may be listed. Laptops & PCs are restricted to Sell Only for user data privacy.',
                      ),
                      (
                        heading: '2. Honest Condition & 4-Point Handover',
                        body:
                            'Lenders must disclose all pre-existing flaws. Both parties must verify the 4-point timestamped photo inspection (Front/Optics, Rear/Mount, Serial Tag, Damage Log) at pickup and return.',
                      ),
                      (
                        heading: '3. User-Generated Content Moderation',
                        body:
                            'Users can flag suspicious pricing, prohibited items, or misleading photos via Report Listing. Flagged listings are reviewed within 24 hours.',
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _LegalTile(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'Escrow, Security Deposit & Refund Policy',
                  subtitle: 'UPI Mandate unblocking, ₹12 fee & disputes',
                  onTap: () => _openPolicyViewer(
                    context,
                    title: 'Escrow, Security Deposit & Refund Policy',
                    icon: Icons.account_balance_wallet_outlined,
                    sections: const [
                      (
                        heading: '1. Rent & Flat ₹12 Platform Fee',
                        body:
                            'Borrowers pay Rental Amount + flat ₹12 GearShare fee via Razorpay UPI. The rental amount is held in Razorpay Route Escrow and settled to the lender after 4-point pickup handover verification.',
                      ),
                      (
                        heading: '2. UPI One-Time Mandate Security Deposit',
                        body:
                            'Security deposits (₹500 – ₹7,500) are placed via a Razorpay UPI One-Time Mandate pre-auth block—₹0 is deducted upfront from your bank account. On safe return sign-off, the mandate is immediately unblocked.',
                      ),
                      (
                        heading: '3. Buy Outright & Dispute Resolution',
                        body:
                            'Outright purchases require ₹0 deposit; the sale price is held in Razorpay Escrow until 4-point pickup & ownership transfer. Damage disputes are adjudicated using the pickup vs. return timestamped photo baseline.',
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                _LegalTile(
                  icon: Icons.support_agent_rounded,
                  title: 'Contact & Grievance Support',
                  subtitle: 'Bengaluru support desk & 24h grievance SLA',
                  onTap: () => _openPolicyViewer(
                    context,
                    title: 'Contact & Grievance Support',
                    icon: Icons.support_agent_rounded,
                    sections: const [
                      (
                        heading: 'GearShare Bengaluru Support Desk',
                        body:
                            'Email: support@gearshare.in\nHours: Mon – Sun, 9:00 AM – 9:00 PM IST\nResponse SLA: Under 4 hours for active handover issues.',
                      ),
                      (
                        heading: 'Grievance Officer (IT Rules & Payment Disputes)',
                        body:
                            'Grievance Email: grievance@gearshare.in\nAddress: GearShare Trust & Safety Hub, Koramangala 4th Block, Bengaluru 560034\nAcknowledgment SLA: Within 24 hours; resolution within 7 business days.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // Mandatory Account & Data Deletion Button
          OutlinedButton.icon(
            onPressed: provider.accountDeleted
                ? null
                : () => _confirmDeleteAccount(context, provider),
            icon: const Icon(Icons.delete_forever_rounded, size: 18),
            label: Text(
              provider.accountDeleted
                  ? 'Account & Personal Data Deleted'
                  : 'Delete Account & Personal Data',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFDC2626),
              side: const BorderSide(color: Color(0xFFFCA5A5)),
              backgroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
              textStyle: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }
}

class _LegalTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _LegalTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFFEA580C), size: 21),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: Color(0xFF0F172A),
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
      ),
      trailing: const Icon(Icons.chevron_right_rounded, size: 20),
      onTap: onTap,
    );
  }
}
