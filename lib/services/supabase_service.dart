import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/gear_item.dart';
import '../models/handover_report.dart';
import '../models/rental_booking.dart';

/*
===============================================================================
SUPABASE SQL SCHEMA (profiles, gear_listings, rental_contracts)
===============================================================================
-- 1. profiles: user ID, full name, phone number, verified government ID flag,
--    residential locality, and full street address.
CREATE TABLE public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  phone_number TEXT NOT NULL,
  verified_govt_id BOOLEAN NOT NULL DEFAULT FALSE,
  verified_residential_address BOOLEAN NOT NULL DEFAULT FALSE,
  residential_locality TEXT NOT NULL,
  full_street_address TEXT NOT NULL,
  rating NUMERIC(2,1) DEFAULT 5.0,
  completed_handovers INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 2. gear_listings: category, title, spec tags, daily rate, security deposit,
--    locality, full address, images array, and lender ID.
CREATE TABLE public.gear_listings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  lender_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  category TEXT NOT NULL CHECK (category IN ('camera','camping','boardgames','audio','bharatanatyam','dance','electronics','furniture')),
  listing_mode TEXT NOT NULL DEFAULT 'rentOnly',
  sale_price NUMERIC(10,2),
  title TEXT NOT NULL,
  subtitle TEXT,
  description TEXT,
  serial_number TEXT NOT NULL,
  spec_tags TEXT[] NOT NULL DEFAULT '{}',
  attributes JSONB NOT NULL DEFAULT '{}'::jsonb,
  daily_rate INT NOT NULL,
  security_deposit INT NOT NULL,
  locality TEXT NOT NULL,
  full_address TEXT NOT NULL,
  images TEXT[] NOT NULL DEFAULT '{}',
  owner_note TEXT,
  created_at TIMESTAMPTZ DEFAULT NOW()
);

-- 3. rental_contracts: item ID, borrower ID, start date, duration days,
--    total fee, deposit status (Held, Released, Disputed), and handover photo URLs.
CREATE TABLE public.rental_contracts (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  item_id UUID NOT NULL REFERENCES public.gear_listings(id) ON DELETE CASCADE,
  borrower_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  start_date DATE NOT NULL,
  duration_days INT NOT NULL,
  total_fee INT NOT NULL,
  security_deposit INT NOT NULL,
  deposit_status TEXT NOT NULL DEFAULT 'Held'
    CHECK (deposit_status IN ('Pending','Held','Released','Disputed')),
  handover_photo_urls TEXT[] NOT NULL DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT NOW()
);
===============================================================================
*/

class SupabaseService {
  static const String _supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String _supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured =>
      _supabaseUrl.isNotEmpty && _supabaseAnonKey.isNotEmpty;

  static Future<void> initializeIfConfigured() async {
    if (!isConfigured) {
      debugPrint(
        'GearShare: Running in local Bangalore Seed mode (no SUPABASE_URL dart-define provided).',
      );
      return;
    }
    await Supabase.initialize(
      url: _supabaseUrl,
      publishableKey: _supabaseAnonKey,
    );
  }

  SupabaseClient? get _client =>
      isConfigured ? Supabase.instance.client : null;

  /// Fetches listings from `gear_listings` joined with `profiles` when connected.
  Future<List<GearItem>> fetchGearListings() async {
    final client = _client;
    if (client == null) return [];

    final response = await client
        .from('gear_listings')
        .select('*, profiles(*)')
        .order('created_at', ascending: false);

    return (response as List<dynamic>).map((row) {
      final map = row as Map<String, dynamic>;
      return GearItem.fromJson(map);
    }).toList();
  }

  /// Persists a newly listed gear item to Supabase `gear_listings`.
  Future<GearItem> createGearListing(GearItem item) async {
    final client = _client;
    if (client == null) return item;

    final inserted = await client
        .from('gear_listings')
        .insert(item.toJson())
        .select()
        .single();
    return GearItem.fromJson(inserted);
  }

  /// Creates or updates a rental contract in `rental_contracts` with `Held`
  /// escrow status so the residential Pickup Pass unlocks server-side.
  Future<RentalBooking> authorizeEscrowBooking(RentalBooking booking) async {
    final authorized = booking.copyWith(
      depositStatus: DepositStatus.held,
      authorizedAt: DateTime.now(),
    );

    final client = _client;
    if (client == null) return authorized;

    final inserted = await client
        .from('rental_contracts')
        .upsert(authorized.toJson())
        .select()
        .single();
    return RentalBooking.fromJson(inserted);
  }

  /// Uploads a local camera/gallery photo to Supabase Storage bucket `gearshare-media`.
  Future<String> uploadPhotoFile({
    required String localPath,
    required String storageFolder,
  }) async {
    final client = _client;
    if (client == null || kIsWeb) {
      return localPath;
    }

    final file = File(localPath);
    final fileName =
        '$storageFolder/${DateTime.now().millisecondsSinceEpoch}_${file.uri.pathSegments.last}';

    await client.storage.from('gearshare-media').upload(fileName, file);
    return client.storage.from('gearshare-media').getPublicUrl(fileName);
  }

  /// Persists 4-point handover inspection photo URLs onto `rental_contracts`.
  Future<void> saveHandoverReport({
    required String bookingId,
    required HandoverReport report,
  }) async {
    final client = _client;
    if (client == null) return;

    final urls = report.entries.values
        .map((e) => e.remoteUrl ?? e.demoImageUrl ?? e.localFilePath ?? '')
        .where((u) => u.isNotEmpty)
        .toList();

    await client.from('rental_contracts').update({
      'handover_photo_urls': urls,
      'handover_metadata': {
        'serial_matched': report.serialMatched,
        'damage_severity': report.damageSeverity.name,
        'damage_notes': report.damageNotes,
        'sealed_at': report.sealedAt?.toIso8601String(),
        'photos': report.entries.values.map((e) => e.toJson()).toList(),
      },
    }).eq('id', bookingId);
  }
}
