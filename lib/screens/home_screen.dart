import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../data/seed_data.dart';
import '../models/gear_item.dart';
import '../services/gear_provider.dart';
import '../widgets/gear_card.dart';
import 'item_detail_screen.dart';
import 'list_gear_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _openProtectionGuideModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.verified_user_rounded,
                    color: Color(0xFF059669),
                    size: 22,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'How GearShare Protects You',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const _ProtectionGuideStep(
                step: '1',
                title: 'Residential Address Privacy Gate',
                description:
                    'Exact door numbers and street addresses stay hidden until Receiver KYC, damage agreement, and Razorpay Escrow are authorized.',
              ),
              const SizedBox(height: 10),
              const _ProtectionGuideStep(
                step: '2',
                title: '₹0 Upfront Deposit via Razorpay UPI Mandate',
                description:
                    'Security deposits are frozen via a UPI Mandate (never spent) and automatically unblocked back to your bank on safe return.',
              ),
              const SizedBox(height: 10),
              const _ProtectionGuideStep(
                step: '3',
                title: '4-Point Timestamped Handover Check-In',
                description:
                    'Both parties seal Front, Rear/Mount, Serial Tag, and Flaw Log photos with GPS & timestamps at pickup and return.',
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  style: FilledButton.styleFrom(
                    backgroundColor: const Color(0xFF0F172A),
                    padding: const EdgeInsets.symmetric(vertical: 13),
                  ),
                  child: const Text('Got It'),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openLocationSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        return Consumer<GearProvider>(
          builder: (ctx, provider, _) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Neighborhood Hub & Radius',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  const SizedBox(height: 12),
                  ...bangaloreHubs.map((hub) {
                    final selected =
                        !provider.usingLiveGps && hub.id == provider.selectedHubId;
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.location_city_rounded,
                        color: selected
                            ? const Color(0xFFEA580C)
                            : const Color(0xFF64748B),
                      ),
                      title: Text(
                        hub.label,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      subtitle: Text(hub.areaSubtitle),
                      trailing: selected
                          ? const Icon(Icons.check_circle_rounded,
                              color: Color(0xFFEA580C))
                          : null,
                      onTap: () {
                        provider.selectHub(hub.id);
                      },
                    );
                  }),
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: () => provider.detectLiveLocation(),
                    icon: const Icon(Icons.my_location_rounded, size: 17),
                    label: const Text('Use Live Device GPS (Geolocator)'),
                  ),
                  if (provider.gpsStatusMessage != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      provider.gpsStatusMessage!,
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF059669),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  const Text(
                    'Pickup Radius',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: radiusOptionsKm.map((km) {
                      return ChoiceChip(
                        label: Text('$km km'),
                        selected: provider.radiusKm == km,
                        onSelected: (_) => provider.setRadiusKm(km),
                      );
                    }).toList(),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GearProvider>();
    final visible = provider.visibleListings;
    final fallbackMatches = provider.crossAreaFallbackListings;
    final fallbackAreas = provider.fallbackAvailableAreas;
    final selectedCat = provider.selectedCategory;
    final filterGroups = selectedCat?.filterGroups ?? const <FilterGroup>[];

    return Scaffold(
      backgroundColor: const Color(0xFFF7F6F2),
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        elevation: 0,
        titleSpacing: 16,
        title: Row(
          children: [
            Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFF97316), Color(0xFFEA580C)],
                ),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.explore_rounded,
                color: Colors.white,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'GearShare',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                    ),
                  ),
                  InkWell(
                    onTap: () => _openLocationSheet(context),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          size: 12,
                          color: Color(0xFFEA580C),
                        ),
                        const SizedBox(width: 3),
                        Flexible(
                          child: Text(
                            provider.selectedArea == 'All Areas'
                                ? '${provider.currentHub.label} • within ${provider.radiusKm} km'
                                : '${provider.selectedArea} • Bengaluru',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF475569),
                            ),
                          ),
                        ),
                        const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 15,
                          color: Color(0xFF64748B),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            key: const Key('profile-hub-btn'),
            tooltip: 'Profile, Safety & Legal Hub',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const ProfileScreen()),
              );
            },
            icon: CircleAvatar(
              radius: 15,
              backgroundColor: const Color(0xFFF1F5F9),
              child: Text(
                provider.currentBorrower.initials,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: FilledButton.icon(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ListGearScreen()),
                );
              },
              icon: const Icon(Icons.add_rounded, size: 17),
              label: const Text('List Gear'),
              style: FilledButton.styleFrom(
                backgroundColor: const Color(0xFFEA580C),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                textStyle: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Search Bar, Area Selector & Category Tabs Header
          Container(
            color: Colors.white,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _searchController,
                  onChanged: provider.setSearchQuery,
                  decoration: InputDecoration(
                    hintText:
                        'Search Sony A7 IV, Kempu jewelry, Ghungroo, tents, synths...',
                    hintStyle: const TextStyle(fontSize: 13),
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    suffixIcon: provider.searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close_rounded, size: 18),
                            onPressed: () {
                              _searchController.clear();
                              provider.setSearchQuery('');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                // Quick Transaction-Type Toggle Bar (All / For Rent / For Sale)
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      ...TransactionFilter.values.map((filter) {
                        final selected = provider.transactionFilter == filter;
                        return Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: ChoiceChip(
                            label: Text(
                              filter.label,
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : const Color(0xFF334155),
                              ),
                            ),
                            selected: selected,
                            selectedColor: const Color(0xFF1D4ED8),
                            backgroundColor: const Color(0xFFF1F5F9),
                            visualDensity: VisualDensity.compact,
                            onSelected: (_) =>
                                provider.setTransactionFilter(filter),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 8),

                // Custom Area / Neighborhood Selector Bar
                SizedBox(
                  height: 36,
                  child: ListView.separated(
                    key: const Key('area-selector-list'),
                    scrollDirection: Axis.horizontal,
                    itemCount: areaFilterOptions.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 6),
                    itemBuilder: (_, index) {
                      final area = areaFilterOptions[index];
                      final isSelected = provider.selectedArea == area;
                      return ChoiceChip(
                        avatar: area == 'All Areas'
                            ? null
                            : Icon(
                                Icons.place_outlined,
                                size: 14,
                                color: isSelected
                                    ? Colors.white
                                    : const Color(0xFFEA580C),
                              ),
                        label: Text(
                          area,
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? Colors.white
                                : const Color(0xFF334155),
                          ),
                        ),
                        selected: isSelected,
                        selectedColor: const Color(0xFFEA580C),
                        backgroundColor: const Color(0xFFF8FAFC),
                        visualDensity: VisualDensity.compact,
                        onSelected: (_) => provider.setSelectedArea(area),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),

                // 6 Category Tabs + All Gear
                SizedBox(
                  height: 40,
                  child: ListView(
                    key: const Key('category-tabs-list'),
                    scrollDirection: Axis.horizontal,
                    children: [
                      _CategoryTabChip(
                        label: '✨ All Gear (${provider.countForCategory(null)})',
                        selected: selectedCat == null,
                        onTap: () => provider.selectCategory(null),
                      ),
                      const SizedBox(width: 8),
                      ...GearCategory.values.map((cat) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: _CategoryTabChip(
                            key: Key('category-tab-${cat.name}'),
                            label:
                                '${cat.emoji} ${cat.shortLabel} (${provider.countForCategory(cat)})',
                            selected: selectedCat == cat,
                            onTap: () => provider.selectCategory(cat),
                          ),
                        );
                      }),
                    ],
                  ),
                ),

                // Dynamic Secondary Spec Filters
                if (filterGroups.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF8F7F4),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFE2E8F0)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: filterGroups.map((group) {
                        final activeVal =
                            provider.dynamicFilters[group.key] ?? '';
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: SingleChildScrollView(
                            scrollDirection: Axis.horizontal,
                            child: Row(
                              children: [
                                Text(
                                  '${group.label}: ',
                                  style: const TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: Color(0xFF475569),
                                  ),
                                ),
                                ...group.options.map((option) {
                                  final isSelected = activeVal == option;
                                  return Padding(
                                    padding: const EdgeInsets.only(right: 6),
                                    child: ChoiceChip(
                                      label: Text(
                                        option,
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w600,
                                          color: isSelected
                                              ? Colors.white
                                              : const Color(0xFF334155),
                                        ),
                                      ),
                                      selected: isSelected,
                                      selectedColor: const Color(0xFFEA580C),
                                      backgroundColor: Colors.white,
                                      visualDensity: VisualDensity.compact,
                                      onSelected: (_) => provider
                                          .setDynamicFilter(group.key, option),
                                    ),
                                  );
                                }),
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],
              ],
            ),
          ),

          // Interactive "How GearShare Protects You" Banner
          if (provider.showProtectionBanner)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: const Color(0xFFECFDF5),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: const Color(0xFFA7F3D0)),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.shield_rounded,
                      size: 16,
                      color: Color(0xFF059669),
                    ),
                    const SizedBox(width: 8),
                    const Expanded(
                      child: Text(
                        'How GearShare Protects You • Address Gating & ₹0 Deposit Mandate',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF065F46),
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: () => _openProtectionGuideModal(context),
                      style: TextButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                        padding: const EdgeInsets.symmetric(horizontal: 8),
                      ),
                      child: const Text(
                        'Guide',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF047857),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: provider.dismissProtectionBanner,
                      child: const Icon(
                        Icons.close_rounded,
                        size: 16,
                        color: Color(0xFF047857),
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // Swap Filter & Count Strip
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    '${visible.length} verified ${visible.length == 1 ? 'listing' : 'listings'} in ${provider.selectedArea}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF334155),
                    ),
                  ),
                ),
                Row(
                  children: [
                    FilterChip(
                      label: const Text(
                        'Swap Open',
                        style: TextStyle(fontSize: 11.5),
                      ),
                      selected: provider.onlySwap,
                      visualDensity: VisualDensity.compact,
                      onSelected: (_) => provider.toggleOnlySwap(),
                    ),
                    if (provider.hasActiveFilters) ...[
                      const SizedBox(width: 6),
                      TextButton(
                        onPressed: () {
                          _searchController.clear();
                          provider.resetAllFilters();
                        },
                        child: const Text(
                          'Reset',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFFEA580C),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),

          // Marketplace Grid / List OR Smart Cross-Area Fallback + Zero-Results Bounty
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 220),
              child: (!provider.previewSeedMode && visible.isEmpty)
                  ? Center(
                      key: const ValueKey('live-only-empty'),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.inventory_2_outlined,
                              size: 44,
                              color: Color(0xFF64748B),
                            ),
                            const SizedBox(height: 10),
                            const Text(
                              'Live Launch Feed — No Community Listings Yet',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                            const SizedBox(height: 6),
                            const Text(
                              'Demo Seed Listings are turned off. Publish your own gear or re-enable Preview Mode in Profile.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF64748B),
                              ),
                            ),
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              children: [
                                FilledButton(
                                  onPressed: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => const ListGearScreen(),
                                    ),
                                  ),
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFEA580C),
                                  ),
                                  child: const Text('List Your Gear'),
                                ),
                                OutlinedButton(
                                  onPressed: () =>
                                      provider.setPreviewSeedMode(true),
                                  child: const Text('Enable Demo Listings'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    )
                  : visible.isEmpty
                      ? _ZeroResultsAndSmartFallbackView(
                          key: ValueKey(
                            'empty_${selectedCat?.id ?? 'all'}_${provider.selectedArea}',
                          ),
                          selectedArea: provider.selectedArea,
                          selectedCategory: selectedCat,
                          searchQuery: provider.searchQuery,
                          fallbackMatches: fallbackMatches,
                          fallbackAreas: fallbackAreas,
                          onSwitchArea: (area) => provider.setSelectedArea(area),
                          onReset: () {
                            _searchController.clear();
                            provider.resetAllFilters();
                          },
                        )
                      : LayoutBuilder(
                          key: ValueKey(
                            'grid_${selectedCat?.id ?? 'all'}_${provider.transactionFilter.name}_${provider.selectedArea}',
                          ),
                          builder: (context, constraints) {
                            final crossAxisCount = constraints.maxWidth >= 1000
                                ? 3
                                : constraints.maxWidth >= 650
                                    ? 2
                                    : 1;
                            if (crossAxisCount == 1) {
                              return ListView.separated(
                                padding:
                                    const EdgeInsets.fromLTRB(16, 4, 16, 24),
                                itemCount: visible.length,
                                separatorBuilder: (_, __) =>
                                    const SizedBox(height: 14),
                                itemBuilder: (_, idx) {
                                  final item = visible[idx];
                                  return GearCard(
                                    item: item,
                                    isUnlocked:
                                        provider.isAddressUnlocked(item.id),
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute(
                                        builder: (_) =>
                                            ItemDetailScreen(item: item),
                                      ),
                                    ),
                                  );
                                },
                              );
                            }
                            return GridView.builder(
                              padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                              itemCount: visible.length,
                              gridDelegate:
                                  SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: crossAxisCount,
                                mainAxisSpacing: 14,
                                crossAxisSpacing: 14,
                                mainAxisExtent: 550,
                              ),
                              itemBuilder: (_, idx) {
                                final item = visible[idx];
                                return GearCard(
                                  item: item,
                                  isUnlocked:
                                      provider.isAddressUnlocked(item.id),
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) =>
                                          ItemDetailScreen(item: item),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryTabChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _CategoryTabChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFF0F172A) : const Color(0xFFF1F5F9),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Center(
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: selected ? Colors.white : const Color(0xFF334155),
            ),
          ),
        ),
      ),
    );
  }
}

class _ProtectionGuideStep extends StatelessWidget {
  final String step;
  final String title;
  final String description;

  const _ProtectionGuideStep({
    required this.step,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CircleAvatar(
          radius: 13,
          backgroundColor: const Color(0xFF059669),
          child: Text(
            step,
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
              Text(
                title,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 12,
                  height: 1.4,
                  color: Color(0xFF475569),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ZeroResultsAndSmartFallbackView extends StatefulWidget {
  final String selectedArea;
  final GearCategory? selectedCategory;
  final String searchQuery;
  final List<GearItem> fallbackMatches;
  final List<String> fallbackAreas;
  final ValueChanged<String> onSwitchArea;
  final VoidCallback onReset;

  const _ZeroResultsAndSmartFallbackView({
    super.key,
    required this.selectedArea,
    required this.selectedCategory,
    required this.searchQuery,
    required this.fallbackMatches,
    required this.fallbackAreas,
    required this.onSwitchArea,
    required this.onReset,
  });

  @override
  State<_ZeroResultsAndSmartFallbackView> createState() =>
      _ZeroResultsAndSmartFallbackViewState();
}

class _ZeroResultsAndSmartFallbackViewState
    extends State<_ZeroResultsAndSmartFallbackView> {
  late final TextEditingController _bountyTitleController =
      TextEditingController(text: widget.searchQuery);
  final TextEditingController _budgetController =
      TextEditingController(text: '900');
  bool _posted = false;

  @override
  void dispose() {
    _bountyTitleController.dispose();
    _budgetController.dispose();
    super.dispose();
  }

  String _describeTarget() {
    if (widget.searchQuery.trim().isNotEmpty) {
      return '"${widget.searchQuery.trim()}"';
    }
    if (widget.selectedCategory != null) {
      return widget.selectedCategory!.label;
    }
    return 'gear';
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<GearProvider>();
    final hasFallback = widget.fallbackMatches.isNotEmpty &&
        widget.fallbackAreas.isNotEmpty;
    final primaryArea =
        hasFallback ? widget.fallbackAreas.first : 'All Areas';
    final areaSummary = widget.fallbackAreas.join(', ');

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        if (hasFallback) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFFFBEB), Color(0xFFFFF7ED)],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFFBBF24), width: 1.4),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.auto_awesome_rounded,
                      size: 18,
                      color: Color(0xFFD97706),
                    ),
                    SizedBox(width: 6),
                    Text(
                      'SMART AVAILABILITY SUGGESTION',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'No ${_describeTarget()} available in ${widget.selectedArea} right now — but we found ${widget.fallbackMatches.length} verified ${widget.fallbackMatches.length == 1 ? 'listing' : 'listings'} in $areaSummary.',
                  style: const TextStyle(
                    fontSize: 14,
                    height: 1.4,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    FilledButton.icon(
                      onPressed: () => widget.onSwitchArea(primaryArea),
                      icon: const Icon(Icons.near_me_rounded, size: 16),
                      label: Text('View in $primaryArea'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFEA580C),
                        foregroundColor: Colors.white,
                      ),
                    ),
                    ...widget.fallbackAreas.skip(1).map((area) {
                      return OutlinedButton(
                        onPressed: () => widget.onSwitchArea(area),
                        child: Text('View in $area'),
                      );
                    }),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // Zero-Results Bounty Card
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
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
                      hasFallback
                          ? 'Still want it in ${widget.selectedArea}?'
                          : 'No local gear matched those filters',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: widget.onReset,
                    child: const Text('Reset Filters'),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Post a Gear Bounty to notify verified owners near ${widget.selectedArea}.',
                style:
                    const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 14),
              if (_posted)
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle_rounded,
                          color: Color(0xFF059669)),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Bounty broadcasted to nearby verified owners!',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF065F46),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                TextField(
                  controller: _bountyTitleController,
                  decoration: InputDecoration(
                    labelText: 'Gear needed',
                    hintText: 'e.g., Kempu Temple Jewelry or Nikon Z 24-70mm',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: _budgetController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'Max Daily Budget (₹ INR)',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: () {
                      if (_bountyTitleController.text.trim().isEmpty) return;
                      provider.addBounty(
                        title: _bountyTitleController.text.trim(),
                        category:
                            provider.selectedCategory ?? GearCategory.camera,
                        maxDailyBudget:
                            int.tryParse(_budgetController.text.trim()) ?? 600,
                        neededDates: 'This Weekend',
                        area: widget.selectedArea == 'All Areas'
                            ? provider.currentHub.label
                            : widget.selectedArea,
                        notes: 'Pickup requested in ${widget.selectedArea}.',
                      );
                      setState(() => _posted = true);
                    },
                    style: FilledButton.styleFrom(
                      backgroundColor: const Color(0xFF0F172A),
                    ),
                    child: const Text('Post Gear Bounty'),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
